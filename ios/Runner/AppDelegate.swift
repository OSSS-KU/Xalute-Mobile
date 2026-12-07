import Flutter
import UIKit
import HealthKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let healthStore = HKHealthStore()
  private var watchChannel: FlutterMethodChannel?
  private var observersSetUp = false
  private var authInFlight = false
  private var authWaiters: [(Bool, Error?) -> Void] = []

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene 생명주기(iOS 27 SDK 필수)에서는 window가 SceneDelegate에 생기므로,
  // 엔진이 만들어진 시점에 플러그인과 채널을 등록한다.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    // ── ECG channel (existing) ──────────────────────────────────────
    let ecgChannel = FlutterMethodChannel(
      name: "com.example.health/ecg",
      binaryMessenger: messenger
    )
    ecgChannel.setMethodCallHandler { [weak self] call, flutterResult in
      guard let self = self else { return }
      if call.method == "getECGData" {
        if #available(iOS 14.0, *) {
          self.fetchECGData(flutterResult: flutterResult)
        } else {
          flutterResult(FlutterError(code: "UNSUPPORTED", message: "ECG requires iOS 14.0 or later", details: nil))
        }
      } else {
        flutterResult(FlutterMethodNotImplemented)
      }
    }

    // ── Vital signs channel (same name as Android) ─────────────────
    let vitalChannel = FlutterMethodChannel(
      name: "com.example.xalute/watch",
      binaryMessenger: messenger
    )
    self.watchChannel = vitalChannel
    vitalChannel.setMethodCallHandler { [weak self] call, flutterResult in
      guard let self = self else { return }
      if call.method == "fetchVitalSigns" {
        self.fetchVitalSigns(completion: flutterResult)
      } else if call.method == "fetchHcsInputs" {
        let days = (call.arguments as? [String: Any])?["days"] as? Int ?? 60
        self.fetchHcsInputs(days: days, completion: flutterResult)
      } else {
        flutterResult(FlutterMethodNotImplemented)
      }
    }
  }

  // ─── HealthKit 권한 ─────────────────────────────────────────────
  // 바이탈·HCS·ECG 조회가 앱 시작 시 동시에 권한을 요청하면 시트가 겹쳐 실패할 수 있으므로,
  // 앱이 읽는 타입 전체를 한 번에 요청하고 진행 중인 요청에는 대기열로 합류시킨다.

  private func allReadTypes() -> Set<HKObjectType> {
    var types: Set<HKObjectType> = [
      HKCharacteristicType.characteristicType(forIdentifier: .biologicalSex)!,
      HKCharacteristicType.characteristicType(forIdentifier: .dateOfBirth)!,
      HKQuantityType.quantityType(forIdentifier: .heartRate)!,
      HKQuantityType.quantityType(forIdentifier: .restingHeartRate)!,
      HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)!,
      HKQuantityType.quantityType(forIdentifier: .respiratoryRate)!,
      HKQuantityType.quantityType(forIdentifier: .oxygenSaturation)!,
      HKQuantityType.quantityType(forIdentifier: .vo2Max)!,
      HKQuantityType.quantityType(forIdentifier: .bodyMassIndex)!,
      HKQuantityType.quantityType(forIdentifier: .height)!,
      HKQuantityType.quantityType(forIdentifier: .bodyMass)!,
      HKCategoryType.categoryType(forIdentifier: .sleepAnalysis)!,
      HKObjectType.electrocardiogramType(),
    ]
    if #available(iOS 16.0, *) {
      types.insert(HKQuantityType.quantityType(forIdentifier: .appleSleepingWristTemperature)!)
    }
    return types
  }

  private func authorizeHealthKit(_ completion: @escaping (Bool, Error?) -> Void) {
    DispatchQueue.main.async {
      self.authWaiters.append(completion)
      guard !self.authInFlight else { return }
      self.authInFlight = true
      self.healthStore.requestAuthorization(toShare: nil, read: self.allReadTypes()) { success, error in
        DispatchQueue.main.async {
          let waiters = self.authWaiters
          self.authWaiters = []
          self.authInFlight = false
          waiters.forEach { $0(success, error) }
        }
      }
    }
  }

  // ─── Vital Signs ────────────────────────────────────────────────

  private func fetchVitalSigns(completion: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      completion(FlutterError(code: "UNAVAILABLE", message: "HealthKit을 사용할 수 없는 기기입니다", details: nil))
      return
    }

    authorizeHealthKit { [weak self] success, error in
      guard let self = self else { return }
      guard success else {
        DispatchQueue.main.async {
          completion(FlutterError(code: "AUTH_FAILED", message: error?.localizedDescription ?? "HealthKit 권한 거부", details: nil))
        }
        return
      }
      if !self.observersSetUp {
        self.setupObservers()
        self.observersSetUp = true
      }
      self.queryVitalSigns { payload in
        DispatchQueue.main.async {
          if let payload = payload {
            completion(payload)
          } else {
            completion(FlutterError(code: "NO_DATA", message: "최근 24시간 내 바이탈 데이터가 없습니다", details: nil))
          }
        }
      }
    }
  }

  private func queryVitalSigns(completion: @escaping ([String: Any]?) -> Void) {
    let group = DispatchGroup()
    var hrSamples: [Int] = []
    var spo2Samples: [Int] = []
    var tempSamples: [Double] = []
    var latestDate: Date? = nil

    group.enter()
    let hrUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
    querySamples(.heartRate, unit: hrUnit, limit: 20) { values, date in
      hrSamples = values.map { Int($0.rounded()) }
      if let d = date { latestDate = latestDate.map { max($0, d) } ?? d }
      group.leave()
    }

    group.enter()
    querySamples(.oxygenSaturation, unit: .percent(), limit: 20) { values, date in
      // HealthKit stores SpO2 as 0.0–1.0
      spo2Samples = values.map { Int(($0 * 100).rounded()) }
      if let d = date { latestDate = latestDate.map { max($0, d) } ?? d }
      group.leave()
    }

    if #available(iOS 16.0, *) {
      group.enter()
      querySamples(.appleSleepingWristTemperature, unit: .degreeCelsius(), limit: 20) { values, date in
        tempSamples = values
        if let d = date { latestDate = latestDate.map { max($0, d) } ?? d }
        group.leave()
      }
    }

    group.notify(queue: .main) {
      guard !hrSamples.isEmpty || !spo2Samples.isEmpty || !tempSamples.isEmpty else {
        completion(nil)
        return
      }
      let ts = Int((latestDate ?? Date()).timeIntervalSince1970 * 1000)
      completion([
        "heart_rate_data": hrSamples,
        "spo2_data":       spo2Samples,
        "skin_temp_data":  tempSamples,
        "timestamp":       ts,
      ])
    }
  }

  private func querySamples(
    _ identifier: HKQuantityTypeIdentifier,
    unit: HKUnit,
    limit: Int,
    completion: @escaping ([Double], Date?) -> Void
  ) {
    guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else {
      completion([], nil)
      return
    }
    let since = Date().addingTimeInterval(-86400) // last 24h
    let predicate = HKQuery.predicateForSamples(withStart: since, end: Date(), options: .strictStartDate)
    let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

    let query = HKSampleQuery(
      sampleType: type, predicate: predicate, limit: limit, sortDescriptors: [sort]
    ) { _, samples, _ in
      let typed = (samples as? [HKQuantitySample]) ?? []
      let values = typed.map { $0.quantity.doubleValue(for: unit) }
      completion(values, typed.first?.startDate)
    }
    healthStore.execute(query)
  }

  // Push new data to Flutter whenever HealthKit notifies of updates
  private func setupObservers() {
    let ids: [HKQuantityTypeIdentifier] = [.heartRate, .oxygenSaturation]
    for id in ids {
      guard let type = HKQuantityType.quantityType(forIdentifier: id) else { continue }
      let query = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] _, _, error in
        guard error == nil else { return }
        self?.pushVitalSignsToFlutter()
      }
      healthStore.execute(query)
      // Hourly background delivery — enough for wellness/NEWS2 baseline
      healthStore.enableBackgroundDelivery(for: type, frequency: .hourly) { _, _ in }
    }
  }

  private func pushVitalSignsToFlutter() {
    queryVitalSigns { [weak self] payload in
      guard let self = self, let payload = payload else { return }
      DispatchQueue.main.async {
        self.watchChannel?.invokeMethod("onVitalSignsReceived", arguments: payload)
      }
    }
  }

  // ─── HCS 입력 (심장 건강 점수) ─────────────────────────────────────
  // 집계·점수 계산은 Dart(lib/hcs)에서 하고, 여기서는 HealthKit 원본 샘플만 넘긴다.
  // 수면 의존 변수(HR, SDNN, RR, SpO2)는 asleep 구간 안의 샘플만 조회한다.

  private func fetchHcsInputs(days: Int, completion: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      completion(FlutterError(code: "UNAVAILABLE", message: "HealthKit is not available on this device", details: nil))
      return
    }

    authorizeHealthKit { [weak self] success, error in
      guard let self = self else { return }
      guard success else {
        DispatchQueue.main.async {
          completion(FlutterError(code: "AUTH_FAILED", message: error?.localizedDescription ?? "HealthKit authorization failed", details: nil))
        }
        return
      }
      self.queryHcsInputs(days: days) { payload in
        DispatchQueue.main.async { completion(payload) }
      }
    }
  }

  private func queryHcsInputs(days: Int, completion: @escaping ([String: Any]) -> Void) {
    let now = Date()
    let since = now.addingTimeInterval(-Double(days + 1) * 86400)
    var payload: [String: Any] = [:]
    let lock = NSLock()
    func put(_ key: String, _ value: Any) {
      lock.lock(); payload[key] = value; lock.unlock()
    }

    // 프로필 (성별·생년월일)
    if let sex = try? healthStore.biologicalSex().biologicalSex {
      switch sex {
      case .male: put("sex", "male")
      case .female: put("sex", "female")
      case .other: put("sex", "other")
      default: put("sex", "notSet")
      }
    }
    if let dob = try? healthStore.dateOfBirthComponents(),
       let y = dob.year, let m = dob.month, let d = dob.day {
      put("birthDate", String(format: "%04d-%02d-%02d", y, m, d))
    }

    let sleepType = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis)!
    let sleepPredicate = HKQuery.predicateForSamples(withStart: since, end: now, options: [])
    let sleepQuery = HKSampleQuery(sampleType: sleepType, predicate: sleepPredicate,
                                   limit: HKObjectQueryNoLimit, sortDescriptors: nil) { [weak self] _, samples, _ in
      guard let self = self else { return }
      // asleep 계열: asleepUnspecified(1), asleepCore(3), asleepDeep(4), asleepREM(5)
      let asleepValues: Set<Int> = [1, 3, 4, 5]
      let asleep = ((samples as? [HKCategorySample]) ?? []).filter { asleepValues.contains($0.value) }
      put("sleep", asleep.map { s -> [String: Any] in
        ["start": self.ms(s.startDate), "end": self.ms(s.endDate), "watch": self.isWatch(s)]
      })

      let group = DispatchGroup()
      let bpm = HKUnit.count().unitDivided(by: .minute())

      // asleep 구간 합집합으로 조회 범위를 좁힌다
      let spans = self.mergedSpans(asleep.map { ($0.startDate, $0.endDate) })
      if !spans.isEmpty {
        let inSleep = NSCompoundPredicate(orPredicateWithSubpredicates:
          spans.map { HKQuery.predicateForSamples(withStart: $0.0, end: $0.1, options: []) })
        let sleepVars: [(String, HKQuantityTypeIdentifier, HKUnit, Double)] = [
          ("heartRate", .heartRate, bpm, 1),
          ("sdnn", .heartRateVariabilitySDNN, HKUnit.secondUnit(with: .milli), 1),
          ("respiratoryRate", .respiratoryRate, bpm, 1),
          ("spo2", .oxygenSaturation, .percent(), 100), // 0–1 → %
        ]
        for (key, id, unit, scale) in sleepVars {
          group.enter()
          self.queryQuantity(id, unit: unit, predicate: inSleep) { values in
            put(key, values.map { ["t": $0.t, "v": $0.v * scale, "watch": $0.watch] })
            group.leave()
          }
        }
      }

      let range = HKQuery.predicateForSamples(withStart: since, end: now, options: [])
      if #available(iOS 16.0, *) {
        group.enter()
        self.queryQuantity(.appleSleepingWristTemperature, unit: .degreeCelsius(), predicate: range) { values in
          put("wristTemp", values.map { ["t": $0.t, "v": $0.v, "watch": $0.watch] })
          group.leave()
        }
      }
      group.enter()
      self.queryQuantity(.restingHeartRate, unit: bpm, predicate: range) { values in
        put("restingHeartRate", values.map { ["t": $0.t, "v": $0.v, "watch": $0.watch] })
        group.leave()
      }
      group.enter()
      let vo2Range = HKQuery.predicateForSamples(withStart: now.addingTimeInterval(-90 * 86400), end: now, options: [])
      self.queryQuantity(.vo2Max, unit: HKUnit(from: "ml/kg*min"), predicate: vo2Range) { values in
        put("vo2max", values.map { ["t": $0.t, "v": $0.v, "watch": $0.watch] })
        group.leave()
      }
      // BMI·키·체중은 기간 제한 없이 최신값 1개
      let latest: [(String, HKQuantityTypeIdentifier, HKUnit)] = [
        ("bmi", .bodyMassIndex, .count()),
        ("heightM", .height, .meter()),
        ("bodyMassKg", .bodyMass, .gramUnit(with: .kilo)),
      ]
      for (key, id, unit) in latest {
        group.enter()
        self.queryQuantity(id, unit: unit, predicate: nil, limit: 1) { values in
          if let v = values.first { put(key, ["t": v.t, "v": v.v]) }
          group.leave()
        }
      }

      group.notify(queue: .main) {
        lock.lock(); let result = payload; lock.unlock()
        completion(result)
      }
    }
    healthStore.execute(sleepQuery)
  }

  private func queryQuantity(
    _ identifier: HKQuantityTypeIdentifier,
    unit: HKUnit,
    predicate: NSPredicate?,
    limit: Int = HKObjectQueryNoLimit,
    completion: @escaping ([(t: Int, v: Double, watch: Bool)]) -> Void
  ) {
    guard let type = HKQuantityType.quantityType(forIdentifier: identifier) else {
      completion([])
      return
    }
    let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
    let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: limit, sortDescriptors: [sort]) { [weak self] _, samples, _ in
      guard let self = self else { completion([]); return }
      let typed = (samples as? [HKQuantitySample]) ?? []
      completion(typed.map { (t: self.ms($0.startDate), v: $0.quantity.doubleValue(for: unit), watch: self.isWatch($0)) })
    }
    healthStore.execute(query)
  }

  private func mergedSpans(_ spans: [(Date, Date)]) -> [(Date, Date)] {
    let sorted = spans.sorted { $0.0 < $1.0 }
    var out: [(Date, Date)] = []
    for s in sorted {
      if let last = out.last, s.0 <= last.1 {
        out[out.count - 1].1 = max(last.1, s.1)
      } else {
        out.append(s)
      }
    }
    return out
  }

  private func isWatch(_ sample: HKSample) -> Bool {
    sample.sourceRevision.productType?.hasPrefix("Watch") ?? false
  }

  private func ms(_ date: Date) -> Int {
    Int(date.timeIntervalSince1970 * 1000)
  }

  // ─── ECG (existing, unchanged) ───────────────────────────────────

  @available(iOS 14.0, *)
  private func fetchECGData(flutterResult: @escaping FlutterResult) {
    guard HKHealthStore.isHealthDataAvailable() else {
      flutterResult(FlutterError(code: "UNAVAILABLE", message: "HealthKit을 사용할 수 없는 기기입니다", details: nil))
      return
    }

    authorizeHealthKit { [weak self] success, error in
      guard let self = self else { return }
      guard success else {
        DispatchQueue.main.async {
          flutterResult(FlutterError(code: "AUTH_FAILED", message: error?.localizedDescription ?? "권한 거부", details: nil))
        }
        return
      }
      self.queryECGSamples(flutterResult: flutterResult)
    }
  }

  @available(iOS 14.0, *)
  private func queryECGSamples(flutterResult: @escaping FlutterResult) {
    let ecgType = HKObjectType.electrocardiogramType()
    let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)

    let query = HKSampleQuery(sampleType: ecgType, predicate: nil, limit: 50, sortDescriptors: [sort]) { [weak self] _, samples, error in
      guard let self = self else { return }
      if let error = error {
        DispatchQueue.main.async {
          flutterResult(FlutterError(code: "QUERY_FAILED", message: error.localizedDescription, details: nil))
        }
        return
      }
      guard let ecgs = samples as? [HKElectrocardiogram], !ecgs.isEmpty else {
        DispatchQueue.main.async { flutterResult(NSArray()) }
        return
      }
      self.processECGsSequentially(ecgs: ecgs, index: 0, accumulated: [], flutterResult: flutterResult)
    }
    healthStore.execute(query)
  }

  @available(iOS 14.0, *)
  private func processECGsSequentially(
    ecgs: [HKElectrocardiogram],
    index: Int,
    accumulated: [[String: Any]],
    flutterResult: @escaping FlutterResult
  ) {
    guard index < ecgs.count else {
      DispatchQueue.main.async { flutterResult(accumulated) }
      return
    }

    let ecg = ecgs[index]
    let mVUnit = HKUnit(from: "mV")
    let formatter = ISO8601DateFormatter()

    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }

      var samples = [Double]()

      let voltageQuery = HKElectrocardiogramQuery(ecg) { [weak self] _, voltageResult in
        guard let self = self else { return }
        switch voltageResult {
        case .measurement(let m):
          if let qty = m.quantity(for: .appleWatchSimilarToLeadI) {
            samples.append(qty.doubleValue(for: mVUnit))
          }
        case .done:
          let prediction: String
          switch ecg.classification {
          case .sinusRhythm: prediction = "normal"
          default:           prediction = "abnormal"
          }
          var next = accumulated
          next.append([
            "date": formatter.string(from: ecg.startDate),
            "prediction": prediction,
            "samples": samples,
            "samplingRate": 512,
          ])
          self.processECGsSequentially(ecgs: ecgs, index: index + 1, accumulated: next, flutterResult: flutterResult)
        case .error(let err):
          print("ECG voltage error at index \(index): \(err)")
          self.processECGsSequentially(ecgs: ecgs, index: index + 1, accumulated: accumulated, flutterResult: flutterResult)
        @unknown default:
          self.processECGsSequentially(ecgs: ecgs, index: index + 1, accumulated: accumulated, flutterResult: flutterResult)
        }
      }
      self.healthStore.execute(voltageQuery)
    }
  }
}

// Required by the iOS 27 SDK (UIScene life cycle); referenced from Info.plist.
class SceneDelegate: FlutterSceneDelegate {
}

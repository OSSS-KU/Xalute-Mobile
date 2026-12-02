# Xalute 심장 건강 점수(HCS) 개발 명세서 — iOS / HealthKit

| 항목 | 내용 |
|---|---|
| 문서 버전 | v0.1 (Draft) |
| 작성일 | 2026-10-23 |
| 대상 | iOS 앱 개발 (Swift, HealthKit) |
| 범위 | HCS-A (인구집단 대비 점수), HCS-B (개인 baseline 대비 이상 탐지) |
| 상태 표기 | **[확정]** 구현 가능 / **[TBD]** 연구팀 값 확정 대기 → Remote Config로 주입 |

> 원칙: 연구 단계에서 바뀔 수 있는 모든 수치(기준값, RCS 계수, 가중치, 임계값)는 **앱에 하드코딩하지 않고 Remote Config(JSON)로 내려받는다.** 앱은 계산 엔진만 갖는다.

---

## 1. 개요

HCS는 성격이 다른 두 지표로 분리한다. "평상시 대비 이상 징후"와 "개인의 전반적 건강 상태"를 하나의 지표로 표현하기 어렵기 때문이다.

| 구분 | HCS-A | HCS-B |
|---|---|---|
| 질문 | 같은 성별·나이대 사람들과 비교해 내 심장 건강은? | 내 평소 상태와 비교해 오늘 이상한가? |
| 비교 기준 | 대규모 코호트의 사망률 곡선 (성별 × 나이군 6그룹) | 사용자 본인의 과거 28일 baseline |
| 입력 | Pulse, SpO2, Temperature, RR, HRV, ECG, BMI, VO2max | HRV, Pulse, RR, SpO2, Temperature (별도 측정 불필요한 변수만) |
| 방법 | RCS(restricted cubic spline) 사망 위험 곡선 → 항목별 0–10점 | 가중 Mahalanobis distance |
| 출력 | 0–70점 (+ ECG 모델 결과) | 이상 수준 3단계 + 편차 지수 + 주요 기여 변수 |
| 갱신 주기 | 1일 1회 | 1일 1회 (기상 후, 전날 밤 데이터 기준) |
| 성격 | 장기 상태 지표 (천천히 변함) | 단기 경보 지표 (급변 감지) |

---

## 2. HealthKit 데이터 매핑

### 2.1 변수별 매핑

| 변수 | HealthKit 타입 | 단위 (HKUnit) | 측정 특성 | 사용 |
|---|---|---|---|---|
| 성별 | `HKCharacteristicType.biologicalSex` | — | 사용자 프로필 | A |
| 나이 | `HKCharacteristicType.dateOfBirth` | — | 사용자 프로필 | A |
| Pulse (안정시) | `.restingHeartRate` | `count/min` | 일 1회 Apple 산출 | A |
| Pulse (야간) | `.heartRate` | `count/min` | 수면 구간 샘플 집계 | B |
| HRV | `.heartRateVariabilitySDNN` | `ms` | SDNN만 제공, 간헐 측정 | A, B |
| HRV (RMSSD, 선택) | `HKSeriesType.heartbeat()` → `HKHeartbeatSeriesSample` | — | IBI 시계열 파싱 후 직접 계산 | A, B (v1) |
| RR | `.respiratoryRate` | `count/min` | **수면 중에만 기록** | A, B |
| SpO2 | `.oxygenSaturation` | `%` | 스팟 + 백그라운드. **기기 판매 지역·모델별 가용성 상이** | A, B |
| Temperature | `.appleSleepingWristTemperature` | `degC` | 수면 중 손목 피부온 (iOS 16+, 지원 기기 한정) | A, B |
| VO2max | `.vo2Max` | `ml/(kg·min)` | 야외 걷기/달리기 후 자동 산출 | A |
| BMI | `.bodyMassIndex` | `count` | 수기 입력 또는 연동 체중계 | A |
| ECG | `HKObjectType.electrocardiogramType()` | 전압 µV | 사용자가 직접 측정 (Lead I, 30초) | A |
| 수면 구간 | `HKCategoryType(.sleepAnalysis)` | — | 집계 윈도우 산출용 | 공통 |

### 2.2 구현 시 주의사항 (Gotchas)

- **SpO2 단위**: `HKUnit.percent()`로 읽으면 `0.97`처럼 **0–1 비율**로 반환된다. 내부 표준은 % (97.0)로 변환해서 저장한다.
- **HRV**: HealthKit 기본값은 SDNN뿐이다. v0은 SDNN을 쓰고, RMSSD는 v1에서 `HKHeartbeatSeriesQuery`로 IBI를 받아 직접 계산한다. SDNN과 RMSSD는 **절대 섞지 않는다.** baseline도 지표별로 따로 유지한다.
- **HRV 분포**: 오른쪽으로 긴 꼬리 분포이므로 **로그 변환(ln) 후** 통계를 계산한다.
- **Temperature**: 샘플 값이 절대 손목온도인지 Apple baseline 대비 편차인지 **실기기에서 확인 필요 [TBD]**. 어느 경우든 앱은 **자체 개인 baseline 대비 편차(ΔT)**로 다시 계산해서 사용한다. 절대 심부체온으로 해석하지 않는다.
- **RR**: 수면 중에만 값이 생기므로 낮 시간 결측은 정상이다.
- **소스 혼재**: iPhone, Apple Watch, 서드파티 앱이 같은 타입에 쓸 수 있다. `HKSource`로 **Apple Watch 소스를 우선**하고, 소스 정보는 원본과 함께 저장한다.

### 2.3 권한 요청

```swift
import HealthKit

let readTypes: Set<HKObjectType> = [
    HKCharacteristicType(.biologicalSex),
    HKCharacteristicType(.dateOfBirth),
    HKQuantityType(.heartRate),
    HKQuantityType(.restingHeartRate),
    HKQuantityType(.heartRateVariabilitySDNN),
    HKQuantityType(.respiratoryRate),
    HKQuantityType(.oxygenSaturation),
    HKQuantityType(.appleSleepingWristTemperature),
    HKQuantityType(.vo2Max),
    HKQuantityType(.bodyMassIndex),
    HKCategoryType(.sleepAnalysis),
    HKSeriesType.heartbeat(),
    HKObjectType.electrocardiogramType()
]

try await healthStore.requestAuthorization(toShare: [], read: readTypes)
```

> HealthKit은 읽기 권한 거부 여부를 앱에 알려주지 않는다(데이터가 없는 것처럼 보임). 따라서 "권한 없음"과 "측정값 없음"을 구분할 수 없다는 전제로 UI 문구를 설계한다.

### 2.4 단위 상수

```swift
enum HCSUnit {
    static let bpm   = HKUnit.count().unitDivided(by: .minute())
    static let ms    = HKUnit.secondUnit(with: .milli)
    static let pct   = HKUnit.percent()            // 0–1 반환 → ×100
    static let degC  = HKUnit.degreeCelsius()
    static let vo2   = HKUnit(from: "ml/kg*min")
    static let count = HKUnit.count()
}
```

---

## 3. 공통 전처리: 야간 집계 **[확정]**

RR, HRV, SpO2, 손목온도는 움직임에 매우 취약하다. 그래서 **수면 구간 값으로 통일**하고, 하루에 한 개의 "야간 레코드(NightlyRecord)"를 만든다.

### 3.1 수면 윈도우 정의

1. `sleepAnalysis` 샘플 중 asleep 계열(`asleepCore`, `asleepDeep`, `asleepREM`, `asleepUnspecified`)만 사용한다.
2. 18:00–익일 14:00 사이의 asleep 구간을 합쳐 하나의 수면 세션으로 본다.
3. 세션의 **종료일**을 그 레코드의 날짜 키(`nightDate`)로 쓴다.
4. 총 수면 시간이 `minSleepHours`(기본 3시간) 미만이면 그 밤은 품질 불량으로 표시한다.

### 3.2 변수별 집계

| 변수 | 집계 방법 | 최소 샘플 수 |
|---|---|---|
| Pulse (야간) | 수면 구간 `heartRate` 샘플의 **중앙값** | 10 |
| HRV | 수면 구간 SDNN 샘플의 ln 변환 후 중앙값 | 1 |
| RR | 수면 구간 `respiratoryRate` 중앙값 | 1 |
| SpO2 | 수면 구간 중앙값 (%) | 1 |
| Temperature | 해당 밤의 `appleSleepingWristTemperature` 값 | 1 |

### 3.3 생리적 범위 필터

아래 범위를 벗어난 샘플은 집계 전에 버린다.

| 변수 | 허용 범위 |
|---|---|
| Pulse | 30–200 bpm |
| HRV (SDNN) | 5–300 ms |
| RR | 6–40 회/분 |
| SpO2 | 70–100 % |
| Temperature | 실기기 값 확인 후 확정 [TBD] |

### 3.4 데이터 모델

```swift
struct NightlyRecord: Codable {
    let nightDate: Date              // 수면 세션 종료일 (local)
    var pulse: Double?               // bpm
    var lnHRV: Double?               // ln(SDNN ms)
    var rr: Double?                  // breaths/min
    var spo2: Double?                // % (0–100)
    var temp: Double?                // °C (원값)
    var sleepHours: Double
    var qualityOK: Bool              // 수면 시간·샘플 수 기준 충족 여부
    var excludedFromBaseline: Bool   // 경보 발생 밤 등 baseline 제외 플래그
}
```

---

## 4. HCS-A: 인구집단 대비 점수

### 4.1 그룹 정의 **[확정]**

| 나이군 | 범위 | 성별 | 그룹 키 |
|---|---|---|---|
| 청년 | 18–39세 | 남 / 여 | `young_m`, `young_f` |
| 중장년 | 40–64세 | 남 / 여 | `middle_m`, `middle_f` |
| 노년 | 65세 이상 | 남 / 여 | `old_m`, `old_f` |

- 18세 미만은 HCS-A를 계산하지 않는다.
- `biologicalSex`가 `.notSet`이거나 `.other`이면 앱 내 프로필 입력값을 사용하고, 그것도 없으면 HCS-A를 계산하지 않는다.

### 4.2 항목별 최적값 (현재 연구 결과)

사망 위험(HR, hazard ratio)이 가장 낮은 지점을 100%(=10점)로 둔다.

| 항목 | 청년 남 | 청년 여 | 중장년 남 | 중장년 여 | 노년 남 | 노년 여 | 상태 |
|---|---|---|---|---|---|---|---|
| SpO2 (%) | 100 | 100 | 100 | 100 | 100 | 100 | 경계값 (검증 중) |
| Pulse (bpm) | 48.0 | 54.0 | 57.7 | 63.9 | 54.8 | 69.5 | 일부 경계값 |
| BMI | 23.5 | 24.7 | 26.5 | 24.7 | 25.7 | 25.9 | 일부 경계값 |
| Respiration rate | — | — | — | — | — | — | [TBD] UKB ECG 기반 추정 |
| HRV | — | — | — | — | — | — | [TBD] UKB ECG 기반 추정 |
| VO2max | — | — | — | — | — | — | [TBD] UKB 접근 필요 |
| Temperature | 개인 baseline 대비 편차 | | | | | | 아래 4.5 참고 |
| ECG | 내부 ECG 모델 출력 | | | | | | 아래 4.7 참고 |

> 위 값은 앱에 하드코딩하지 않고 Remote Config로 받는다. 값이 비어 있는 항목은 "준비 중"으로 표시하고 합산에서 제외한다.

### 4.3 RCS 함수 평가 **[확정, 계수는 TBD]**

연구팀이 5-knot RCS로 적합한 log-hazard 곡선 $f(x)$를 앱에서 재현한다. Config로 **knot 5개 $t_1..t_5$와 계수 $\beta_0..\beta_4$**를 받는다.

$$
f(x) = \beta_0 + \beta_1 x + \sum_{j=1}^{3} \beta_{j+1}\, h_j(x)
$$

$$
h_j(x) = \frac{(x-t_j)_+^3 - (x-t_4)_+^3\,\frac{t_5-t_j}{t_5-t_4} + (x-t_5)_+^3\,\frac{t_4-t_j}{t_5-t_4}}{(t_5-t_1)^2}
$$

여기서 $(u)_+ = \max(0, u)$이다.

> **중요**: 분모의 정규화 $(t_5-t_1)^2$ 여부는 연구팀이 적합에 쓴 소프트웨어 설정과 **반드시 일치**해야 한다. R `rms::rcs`는 기본적으로 정규화한다. Config에 `normalize: true/false`로 명시하고, 연구팀이 준 테스트 벡터로 검증한다(9장).

```swift
struct RCSModel: Codable {
    let knots: [Double]       // 5개, 오름차순
    let betas: [Double]       // β0...β4
    let normalize: Bool

    func f(_ x: Double) -> Double {
        let t = knots, k = t.count       // k = 5
        func p3(_ u: Double) -> Double { let v = max(0, u); return v * v * v }
        let norm = normalize ? pow(t[k-1] - t[0], 2) : 1.0
        var y = betas[0] + betas[1] * x
        for j in 0..<(k - 2) {
            let h = p3(x - t[j])
                  - p3(x - t[k-2]) * (t[k-1] - t[j]) / (t[k-1] - t[k-2])
                  + p3(x - t[k-1]) * (t[k-2] - t[j]) / (t[k-1] - t[k-2])
            y += betas[j + 2] * h / norm
        }
        return y
    }
}
```

### 4.4 항목 점수 (0–10점)

1. 최적값에서의 위험 대비 현재 값의 초과 log-hazard를 구한다.
   $$\Delta_i = f_i(x_i) - f_i(x_i^{\text{opt}}) \quad (\ge 0)$$
2. $\Delta_i$를 0–10점으로 선형 변환한다.
   $$s_i = 10 \times \text{clamp}\left(1 - \frac{\Delta_i}{\Delta_i^{\text{cap}}},\ 0,\ 1\right)$$
3. $\Delta^{\text{cap}}$은 0점이 되는 초과 위험 수준이다. 예를 들어 위험비 2배에서 0점으로 하려면 $\Delta^{\text{cap}} = \ln 2$이다. **[TBD, 기본값 ln 2]**
4. 입력값은 RCS 적합 범위(첫 knot ~ 마지막 knot 바깥 일정 범위)로 clamp한 뒤 평가한다. 외삽하지 않는다.

### 4.5 항목별 입력값 규칙

| 항목 | 앱이 넣는 값 | 비고 |
|---|---|---|
| Pulse | 최근 7일 `restingHeartRate` 중앙값 | |
| SpO2 | 최근 7일 야간 SpO2 중앙값 | 최적값이 범위 끝(100%)이므로 사실상 단조 감소 점수 |
| HRV | 최근 7일 야간 ln(SDNN) 중앙값 | 코호트 기준값의 HRV 지표(SDNN/RMSSD)와 일치시켜야 함 [TBD] |
| RR | 최근 7일 야간 RR 중앙값 | |
| VO2max | 최근 90일 내 최신값 | Apple 추정치. 실험실 측정값과 편향 있음 |
| BMI | 최신값 | 키·체중 기반 계산값 우선 |
| Temperature | 최근 7일 ΔT의 절댓값 중앙값 | 개인 baseline 대비. 코호트 곡선 대신 단순 규칙 적용 [TBD] |

- 최근 7일 값이 하나도 없으면 가져온 기간(60일) 안에서 가장 최근 하루 값을 쓴다. 하루치만 있어도 점수를 낸다.
- Temperature baseline은 `hcsA.temperature.minBaselineNights`(기본 1)개 이상의 밤이 필요하다. 최근 7일 온도가 없으면 가장 최근 온도가 있는 밤을 평가일로 삼아 baseline 기간을 잡는다.
- 야간 항목(SpO2·HRV·RR·Temperature)은 수면 3시간 이상인 밤의 수면 구간 샘플만 쓴다. 깨어 있을 때 직접 잰 SpO2는 쓰지 않는다.

#### 항목별 수집 조건 (앱 화면에도 표시)

| 항목 | 조건 |
|---|---|
| Pulse | Apple Watch 평소 착용 (`restingHeartRate` 자동 기록) |
| SpO2 | Series 6 이상(SE 제외), 혈중 산소 백그라운드 측정 켜짐, 착용한 채 수면 |
| HRV / RR | 수면 추적 켜짐, 착용한 채 3시간 이상 수면 |
| VO2max | 워치로 실외 걷기·달리기·하이킹 운동 기록 |
| BMI | 건강 앱에 키·체중(또는 BMI) 입력 |
| Temperature | Series 8 이상 또는 Ultra, 수면 추적 켜짐, 최근 기록보다 이틀 이상 앞선 온도 기록 1일 이상 |

### 4.6 합산

$$
\text{HCS-A}_{\text{raw}} = \sum_{i \in \text{가용 항목}} s_i \quad (\text{최대 } 70)
$$

- 가용 항목이 일부일 때는 70점 만점으로 환산해 보여준다.
  $$\text{HCS-A} = 70 \times \frac{\sum s_i}{10 \times n_{\text{available}}}$$
- 함께 **커버리지**(`n_available / 7`)를 표시한다. 예: "7개 중 4개 지표로 계산됨"
- `n_available < minItemsA`(기본 1)이면 점수를 내지 않는다. 즉 측정값이 하나라도 있으면 점수를 낸다.
- ECG 모델 결과는 0–70 점수와 **별도로** 표시한다. 합산 방식은 [TBD].

### 4.7 ECG 항목 **[TBD]**

- `HKElectrocardiogramQuery`로 30초 Lead I 전압 시계열(약 512Hz)을 읽는다.
- 내부 ECG 모델로 추론한다. 온디바이스(Core ML) 또는 서버 추론 중 결정 [TBD].
- Apple의 `classification`(sinus rhythm, AF 등)은 참고 정보로만 저장한다.
- ECG가 30일 이상 없으면 "최근 ECG 측정 필요" 안내를 띄운다.

---

## 5. HCS-B: 개인 baseline 대비 이상 탐지

### 5.1 입력

야간 레코드(3장)의 5개 변수 $x = (\text{lnHRV}, \text{Pulse}, \text{RR}, \text{SpO2}, \text{Temp})$.

### 5.2 개인 baseline **[확정, 파라미터는 Config]**

| 파라미터 | 기본값 | 설명 |
|---|---|---|
| `baselineWindowDays` | 28 | baseline 계산 기간 |
| `baselineGapDays` | 2 | 평가일 직전 며칠은 baseline에서 제외 (발병 초기값이 섞이는 것 방지) |
| `minBaselineNights` | 1 | 변수별 유효한 밤이 이 수 미만이면 그 변수는 결측 처리 |
| `minVarsB` | 1 | 가용 변수가 이 수 미만이면 HCS-B 미산출 |

평가일 $T$에 대해, 기간 $[T - \text{gap} - \text{window},\ T - \text{gap})$ 안에서 `qualityOK == true`이고 `excludedFromBaseline == false`인 밤만 사용한다.

변수별 robust 통계:

$$
\mu_i = \text{median}(x_i), \qquad \sigma_i = 1.4826 \times \text{MAD}(x_i)
$$

$\sigma_i$가 너무 작아지는 것을 막기 위해 하한 `sigmaFloor`를 둔다 [TBD, 변수별 Config].

### 5.3 표준화 편차

$$
z_i = \frac{x_i - \mu_i}{\sigma_i}
$$

**방향성 옵션** (`directional: true`일 때): 건강에 해로운 방향의 편차만 반영한다.

| 변수 | 해로운 방향 $s_i$ |
|---|---|
| lnHRV | −1 (감소) |
| Pulse | +1 (증가) |
| RR | +1 (증가) |
| SpO2 | −1 (감소) |
| Temp | +1 (증가) |

$$
\tilde z_i = \max(0,\ s_i z_i)
$$

> 방향성을 끄면 잘 자고 난 날 HRV가 크게 오른 것도 "이상"으로 잡힌다. **기본값은 `true`를 권장한다.**

### 5.4 상관행렬

개인 데이터 28개 안팎으로 5×5 상관행렬을 추정하면 불안정하다. 그래서 집단 상관행렬 $R_0$(Config 제공)로 수축(shrinkage)한다.

$$
R = (1-\lambda)\, R_{\text{personal}} + \lambda\, R_0
$$

- $R_{\text{personal}}$: baseline 기간의 $z$로 계산한 Pearson 상관행렬
- $\lambda$: 기본 0.5 [TBD]
- $R_0$: 일반인 평상시 데이터(예: LifeSnaps)로 연구팀이 추정해 제공 [TBD]. 제공 전까지는 단위행렬 $I$를 쓴다.
- 결측 변수가 있으면 가용 변수에 해당하는 부분행렬만 사용한다.

### 5.5 가중치

$$
w = \text{normalize}(w^{\text{config}}_{\text{available}}), \qquad \sum_{i \in \text{available}} w_i = 1
$$

결측 변수는 빼고 **남은 변수의 가중치를 합이 1이 되도록 재정규화**한다.

Config 프리셋:

| 프리셋 | HRV | Pulse | RR | SpO2 | Temp | 근거 |
|---|---|---|---|---|---|---|
| `team_initial` | 0.45 | 0.15 | 0.15 | 0.15 | 0.10 | 현재 팀 초기값 (문헌 기반 prior) |
| `uniform` | 0.20 | 0.20 | 0.20 | 0.20 | 0.20 | 가중치 없는 Mahalanobis와 동일 |
| `effect_size` | [TBD] | [TBD] | [TBD] | [TBD] | [TBD] | 문헌 효과크기 메타분석, $w_i \propto d_i^2$ |
| `learned` | [TBD] | [TBD] | [TBD] | [TBD] | [TBD] | 자체 데이터로 학습 (향후) |

- 기본 프리셋: `team_initial`
- 앱은 프리셋 이름이 아니라 **숫자 벡터를 받아 쓴다.** 프리셋 교체는 Config 변경만으로 끝나야 한다.

### 5.6 점수 계산

$$
u = \sqrt{w} \odot \tilde z, \qquad d^2 = u^\top R^{-1} u
$$

$R$은 최대 5×5이므로 **Cholesky 분해**로 $R^{-1}u$를 푼다(역행렬을 직접 만들지 않는다). Cholesky가 실패하면(양정치가 아니면) $\lambda$를 1로 올려 $R = R_0$로 다시 계산한다.

```swift
/// 대칭 양정치 행렬 A에 대해 A x = b 를 푼다. 실패 시 nil.
func choleskySolve(_ A: [[Double]], _ b: [Double]) -> [Double]? {
    let n = b.count
    var L = Array(repeating: Array(repeating: 0.0, count: n), count: n)
    for i in 0..<n {
        for j in 0...i {
            var s = A[i][j]
            for k in 0..<j { s -= L[i][k] * L[j][k] }
            if i == j {
                guard s > 1e-10 else { return nil }
                L[i][i] = s.squareRoot()
            } else {
                L[i][j] = s / L[j][j]
            }
        }
    }
    var y = b                                   // L y = b
    for i in 0..<n {
        for k in 0..<i { y[i] -= L[i][k] * y[k] }
        y[i] /= L[i][i]
    }
    var x = y                                   // Lᵀ x = y
    for i in stride(from: n - 1, through: 0, by: -1) {
        for k in (i + 1)..<n { x[i] -= L[k][i] * x[k] }
        x[i] /= L[i][i]
    }
    return x
}

func weightedMahalanobis(zTilde: [Double], w: [Double], R: [[Double]]) -> (d2: Double, contrib: [Double])? {
    let u = zip(zTilde, w).map { $0 * $1.squareRoot() }
    guard let v = choleskySolve(R, u) else { return nil }   // v = R⁻¹ u
    let contrib = zip(u, v).map { $0 * $1 }                  // 합 = d²
    return (contrib.reduce(0, +), contrib)
}
```

### 5.7 변수별 기여도 (UI 설명용)

$$
c_i = u_i\,[R^{-1}u]_i, \qquad \sum_i c_i = d^2
$$

- 기여 비율 $c_i / d^2$가 가장 큰 변수를 "주요 원인"으로 보여준다. 예: "평소보다 야간 심박이 높고 HRV가 낮아요"
- $c_i$는 상관 때문에 음수가 될 수 있다. UI에는 양수인 항목만 표시한다.

### 5.8 이상 수준 판정

$d^2$의 분포는 가중치·방향성 때문에 카이제곱을 따르지 않는다. 그래서 **사용자 본인의 baseline 기간 $d^2$ 분포**로 임계값을 정한다.

| 수준 | 조건 (기본값) | 표시 |
|---|---|---|
| 정상 | $d^2 \le P_{90}$ | 평소와 비슷해요 |
| 주의 | $P_{90} < d^2 \le P_{99}$ | 평소와 조금 달라요 |
| 경고 | $d^2 > P_{99}$ **이고 2일 연속** | 평소와 많이 달라요. 컨디션을 확인하세요 |

- $P_{90}, P_{99}$: baseline 기간의 각 밤에 대해 같은 방식으로 계산한 $d^2$의 분위수 (leave-one-out 권장)
- baseline 밤 수가 부족해 분위수가 불안정하면 Config의 고정 임계값 `fallbackThresholds`를 쓴다 [TBD].
- "2일 연속" 규칙(`consecutiveNightsForAlert`, 기본 2)은 단발성 오경보를 줄이기 위한 것이다.
- **경고**가 난 밤은 `excludedFromBaseline = true`로 표시해 이후 baseline 오염을 막는다.

### 5.9 편차 지수 (선택, 0–100)

연속값을 보여줘야 하면 다음을 쓴다. 높을수록 평소와 비슷하다.

$$
\text{HCS-B index} = 100 \times \left(1 - \text{clamp}\left(\frac{d^2}{P_{99}^{\text{base}} \times k},\ 0,\ 1\right)\right)
$$

$k$는 기본 2 [TBD]. 이 지수는 사용자 간 비교용이 아니다(개인 기준이므로).

### 5.10 활성화 조건과 콜드 스타트

- 앱 설치 후 HealthKit 과거 데이터로 baseline을 바로 구성할 수 있으면 즉시 활성화한다.
- 과거 데이터가 부족하면 "baseline 학습 중 (n/14일)" 진행 상태를 보여준다.

---

## 6. Remote Config 스키마

```json
{
  "configVersion": "2026-10-23.1",
  "hcsA": {
    "minItems": 1,
    "deltaCapDefault": 0.6931,
    "groups": {
      "young_m": {
        "pulse":  { "opt": 48.0, "rcs": { "knots": [0,0,0,0,0], "betas": [0,0,0,0,0], "normalize": true }, "deltaCap": 0.6931, "clampRange": [35, 110] },
        "spo2":   { "opt": 100.0, "rcs": null },
        "bmi":    { "opt": 23.5, "rcs": null },
        "rr":     null,
        "hrv":    null,
        "vo2max": null
      }
    },
    "temperature": { "rule": "abs_delta_median_7d", "thresholds": [0.3, 0.6, 1.0] }
  },
  "hcsB": {
    "baselineWindowDays": 28,
    "baselineGapDays": 2,
    "minBaselineNights": 1,
    "minVarsB": 1,
    "minSleepHours": 3.0,
    "directional": true,
    "direction": { "lnHRV": -1, "pulse": 1, "rr": 1, "spo2": -1, "temp": 1 },
    "weights": { "lnHRV": 0.45, "pulse": 0.15, "rr": 0.15, "spo2": 0.15, "temp": 0.10 },
    "weightPreset": "team_initial",
    "shrinkageLambda": 0.5,
    "R0": null,
    "sigmaFloor": { "lnHRV": 0.05, "pulse": 1.0, "rr": 0.3, "spo2": 0.5, "temp": 0.1 },
    "percentileNormal": 90,
    "percentileAlert": 99,
    "consecutiveNightsForAlert": 2,
    "fallbackThresholds": { "caution": 6.0, "alert": 12.0 },
    "indexScaleK": 2.0
  }
}
```

- 변수 순서는 항상 `[lnHRV, pulse, rr, spo2, temp]`로 고정한다.
- `R0`가 `null`이면 단위행렬을 쓴다.
- 0으로 채운 RCS 계수, `sigmaFloor`, `thresholds`, `fallbackThresholds` 값은 **자리표시자**다. 연구팀 확정값으로 교체한다.
- 계산 결과에는 반드시 `configVersion`을 함께 저장한다. 나중에 점수 재현과 비교에 필요하다.

---

## 7. 앱 아키텍처 (권장)

```
HealthKitRepository        HealthKit 쿼리, 단위 변환, 소스 필터
        │
NightlyAggregator          수면 윈도우 산출 → NightlyRecord 생성 (3장)
        │
LocalStore                 NightlyRecord, 점수 이력 저장 (SwiftData / Core Data)
        │
 ┌──────┴──────┐
HCSAEngine   HCSBEngine    순수 계산 로직 (HealthKit 의존성 없음)
 └──────┬──────┘
ScoreService               Config 적용, 일 1회 계산 스케줄
        │
UI                         점수, 커버리지, 주요 원인, 안내 문구
```

- **엔진은 HealthKit을 import하지 않는 순수 Swift 모듈**로 만든다. 그래야 단위 테스트와 서버(Python) 구현과의 교차검증이 쉽다.
- 새 데이터 감지는 `HKObserverQuery` + `enableBackgroundDelivery`(수면, 심박 타입)로 하고, 실제 계산은 기상 이후 1회로 묶는다.
- 증분 동기화는 `HKAnchoredObjectQuery`로 한다.

```swift
protocol HCSBEngineProtocol {
    func evaluate(night: NightlyRecord,
                  history: [NightlyRecord],
                  config: HCSBConfig) -> HCSBResult
}

struct HCSBResult: Codable {
    let nightDate: Date
    let level: Level                 // .normal / .caution / .alert / .insufficientData
    let d2: Double?
    let index: Double?               // 0–100, 선택
    let contributions: [String: Double]
    let availableVars: [String]
    let configVersion: String
    enum Level: String, Codable { case normal, caution, alert, insufficientData }
}
```

---

## 8. 결측·예외 처리

| 상황 | 처리 |
|---|---|
| Apple Watch 미착용으로 잔 밤 | 레코드 `qualityOK = false`, HCS-B 미산출 ("어젯밤 데이터 없음") |
| SpO2 미지원 기기·지역 | SpO2를 영구 결측으로 보고 가중치 재정규화 |
| 손목온도 미지원 기기 (iOS 16 미만, 구형 워치) | Temp 영구 결측 처리 |
| HRV 샘플이 매우 적음 | 그 밤 HRV 결측. baseline 유효 밤 수에서 제외 |
| 가용 변수 < `minVarsB` | `.insufficientData` |
| Cholesky 실패 | $R = R_0$ (또는 $I$)로 재계산, 로그 기록 |
| 시간대 변경(해외여행) | 수면 세션은 기기 local time 기준. 세션 경계가 겹치면 긴 쪽 채택 |
| 연령 그룹 경계 (생일) | 계산 시점 나이로 그룹 재판정 |
| Config 다운로드 실패 | 마지막 성공 Config 사용, 최초 실행이면 번들 기본 Config |

---

## 9. 검증 체크리스트

- [ ] **RCS 재현성**: 연구팀(R/Python)이 준 테스트 벡터 (x, 기대 f(x)) 20개 이상에서 오차 < 1e-6
- [ ] **HCS-B 재현성**: 동일 입력 CSV로 Swift 엔진과 Python 레퍼런스 구현의 $d^2$, 기여도 일치
- [ ] SpO2 단위 변환 (0–1 → %) 확인
- [ ] 결측 조합(5변수 중 1–2개 결측) 전 경우에 대해 가중치 재정규화 동작 확인
- [ ] 방향성 옵션 on/off 시 HRV 상승 밤이 정상으로 판정되는지 확인
- [ ] baseline gap이 실제로 적용되는지 (평가일 직전 2일 미포함) 확인
- [ ] 경고 발생 밤이 이후 baseline에서 제외되는지 확인
- [ ] 콜드 스타트: 과거 데이터 0일 / 7일 / 30일 시나리오
- [ ] 실기기 확인: `appleSleepingWristTemperature` 값의 의미 (절대값/편차)

---

## 10. 미결정 사항 (TBD)

| # | 항목 | 담당 | 비고 |
|---|---|---|---|
| 1 | RR, HRV, VO2max의 그룹별 최적값과 RCS 계수 | 연구 | UK Biobank 접근 후 |
| 2 | Pulse, SpO2, BMI의 RCS 계수 및 $\Delta^{\text{cap}}$ | 연구 | 경계값 항목 검증 포함 |
| 3 | HRV 지표 통일 (SDNN vs RMSSD) | 연구 + 개발 | 코호트 기준과 앱 입력이 같아야 함 |
| 4 | ECG 모델 배포 방식 및 HCS-A 합산 방식 | 연구 + 개발 | Core ML vs 서버 |
| 5 | HCS-B 가중치 프리셋 최종 선택 | 연구 | 현재 `team_initial`. `uniform`/`effect_size` 대안 검토 중 |
| 6 | 집단 상관행렬 $R_0$ | 연구 | 일반인 평상시 웨어러블 데이터로 추정 |
| 7 | `sigmaFloor`, 고정 임계값, Temperature 규칙 | 연구 | 파일럿 데이터로 조정 |
| 8 | 손목온도 HealthKit 값 의미 | 개발 | 실기기 확인 |
| 9 | 사용자 증상 기록 기능 (향후 가중치 학습용 라벨) | 기획 + 개발 | 경고 화면에 "실제로 몸이 안 좋았나요?" 피드백 버튼 |

---

## 11. 고지 문구 (UI)

- HCS는 의료기기가 아니며 질병을 진단하지 않습니다.
- HCS-B 경고는 "평소와 다르다"는 의미이며, 원인은 수면 부족·음주·운동·스트레스 등 다양할 수 있습니다.
- 가슴 통증, 호흡 곤란 등 증상이 있으면 점수와 관계없이 의료기관에 문의하세요.

---

## 참고문헌

1. Royal College of Physicians. (2017). *National Early Warning Score (NEWS) 2: Standardising the assessment of acute-illness severity in the NHS.*
2. Lopez-Ayala, P., Riley, R. D., Collins, G. S., & Zimmermann, T. (2025). Dealing with continuous variables and modelling non-linear associations in healthcare data: practical guide. *BMJ, 390.*
3. Tarassenko, L., Hann, A., & Young, D. (2006). Integrated monitoring and analysis for early warning of patient deterioration. *British Journal of Anaesthesia, 97*(1), 64–68. https://doi.org/10.1093/bja/ael113
4. Clifton, L., Clifton, D. A., Watkinson, P. J., & Tarassenko, L. (2011). Identification of patient deterioration in vital-sign data using one-class support vector machines. *Proceedings of FedCSIS 2011*, 125–131.
5. Mishra, T., et al. (2020). Pre-symptomatic detection of COVID-19 from smartwatch data. *Nature Biomedical Engineering, 4*(12), 1208–1220. https://doi.org/10.1038/s41551-020-00640-6
6. Cho, H. R., et al. (2022). Machine learning-based optimization of pre-symptomatic COVID-19 detection through smartwatch. *Scientific Reports, 12.* https://doi.org/10.1038/s41598-022-11329-y
7. Mitratza, M., et al. (2022). The performance of wearable sensors in the detection of SARS-CoV-2 infection: A systematic review. *The Lancet Digital Health, 4*(5), e370–e383. https://doi.org/10.1016/S2589-7500(22)00019-X
8. Harrell, F. E. (2015). *Regression Modeling Strategies* (2nd ed.). Springer. — RCS 정의

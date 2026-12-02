# 점수 계산 방식 문서

일일 리포트에 표시되는 점수들의 weight와 계산식 정리.
(UI에서는 이 설명을 제거했으며, 실제 산정 로직은 본 문서를 기준으로 한다.)

관련 코드:
- Heart Centric Score(HCS-A / HCS-B): `lib/hcs/` (계산 엔진), `ios/Runner/AppDelegate.swift`의 `fetchHcsInputs` (HealthKit 원본 조회)
- 에너지 / 수면 점수: `lib/screens/samsung_health_service.dart`, `android/app/src/main/kotlin/com/example/xalute/MainActivity.kt`

---

## 1. Heart Centric Score (HCS)

기존 건강점수(단기 24h / 장기 28일)와 건강 위험도(개선 NEWS2)는 제거하고 HCS로 대체했다.
정의와 수식은 `HCS_spec_iOS_HealthKit.md`(v0.1)를 따른다. 여기에는 구현상 결정 사항만 적는다.

- **HCS-A** (인구집단 대비, **0–100**): 성별 × 나이군 6그룹, 항목별 0–10점 → 가중 평균 `100 × Σwᵢsᵢ / (10 × Σwᵢ)` (가용 항목끼리 가중치 재정규화). 명세의 0–70 합산 대신 100점 가중 평균을 쓰고, ECG는 HCS-A에서 제외했다.
- **HCS-B** (개인 baseline 대비): 야간 레코드 5변수의 가중 Mahalanobis 거리 → 정상 / 주의 / 경고 + 편차 지수(0–100).

### 구현 메모
- 계산 엔진은 Flutter 앱 구조에 맞춰 **Dart**(`lib/hcs`)로 구현했다. Swift는 HealthKit 샘플만 넘긴다.
- 파라미터는 `assets/hcs/hcs_config.json`(번들 기본값)에서 읽는다. Remote Config 다운로드는 아직 미연동.
- 번들 기본값의 RCS 계수는 미확정이라 `null`로 두고, 대신 **임시 선형 규칙(`provisional`)**으로 점수를 낸다. RCS 계수가 들어오면 그 항목은 RCS가 우선한다. 화면에 "임시"로 표시된다.
  | 항목 | 가중치(임시) | 임시 규칙 |
  |---|---|---|
  | 안정시 심박 | 0.20 | 그룹 최적값 ±25 bpm에서 0점 |
  | 야간 SpO2 | 0.15 | 100%에서 10점, 90%에서 0점 |
  | 야간 HRV (SDNN) | 0.20 | 60 ms 이상 10점, 15 ms 이하 0점 |
  | 야간 호흡수 | 0.10 | 14회/분 ±8에서 0점 |
  | VO2max | 0.15 | 그룹별 good/bad (예: 청년 남 45/25) |
  | BMI | 0.10 | 그룹 최적값 ±8에서 0점 |
  | 손목 온도 변화 | 0.10 | 아래 단순 규칙 |
- Temperature 단순 규칙: `|ΔT|` 중앙값이 `thresholds[i]` 이하이면 `scores[i]`점 (기본 `[0.3, 0.6, 1.0]` → `[10, 6.67, 3.33, 0]`). 자리표시자.
- HCS-B 분위수 임계값은 baseline 각 밤을 leave-one-out으로 평가한 d² 분포에서 구한다(상관행렬 R은 전체 baseline 것을 재사용). 표본이 `minNightsForPercentile`(기본 20) 미만이면 `fallbackThresholds`를 쓴다.
- 데이터 소스는 현재 HealthKit(iOS)만 지원한다. Android에서는 Heart Centric Score 카드를 표시하지 않는다.

---

## 2. 에너지 점수 (Samsung Health)

헤드라인 점수는 **Samsung Health SDK가 산출한 완성값**을 그대로 읽어온다
(`DataType.EnergyScoreType.ENERGY_SCORE`, 전날~오늘 중 최신 1건). 내부 알고리즘은 비공개.

### 서브 항목
| 항목 | 산출 | 비고 |
|------|------|------|
| 활동 | 전날 칼로리/활동시간 기반(삼성 내부) | SDK 서브점수 미제공 |
| 수면 | 삼성 수면 점수 입력 | 아래 4) 참고 |
| 수면 중 HR | 수면 세션 구간 평균 심박수 | 낮을수록 회복 양호 |
| 수면 중 HRV | 자율신경 회복 지표 | **SDK 1.1.0 미노출** |

---

## 3. 수면 점수 (Samsung Health)

헤드라인 점수는 **Samsung SDK `SLEEP_SCORE`** 값을 그대로 사용. 서브컴포넌트는 단계별 시간으로 자체 계산.

### 서브컴포넌트 점수식
| 컴포넌트 | 계산 |
|----------|------|
| 총 수면 시간 | 7–9h=100 / 6–7h·9–10h=80 / 5–6h·10–11h=60 / 그 외=30 |
| 수면 주기 | REM 진입 횟수: 5회=100 / 4=85 / 3=70 / 2=50 / 1=30 / 0=0 |
| 깨거나 뒤척임 | AWAKE/총수면: <5%=100 / <10%=80 / <20%=60 / 그 외=30 |
| 신체 회복 | `clamp((deep%/20)*100, 0, 100)` — 딥슬립 20%가 만점 |
| 정신 회복 | `clamp((rem%/25)*100, 0, 100)` — REM 25%가 만점 |

### 단계 시간 정의
- `totalSleep = deep + rem + light` (AWAKE 제외)
- `total = SDK duration ?? (totalSleep + awake)`
- `cycleCount` = 수면 세션 내 REM 단계 진입 횟수
- 단계 데이터 출처: Samsung 수면 세션(`SleepSession.stages`: DEEP/REM/LIGHT/AWAKE)

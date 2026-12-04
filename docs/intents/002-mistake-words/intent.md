# 많이 틀린 단어 60% 기준 변경 의도

- 작성: 2026-12-02
- 이어지는 문서: 같은 폴더의 `spec.md`, `plan.md` (작성 예정)

## 1. 배경

학습 통계 화면의 "많이 틀린 단어" 카드는 정답률 70%·40%·20% 이하 중 하나를 선택 칩(segmented Picker)으로 고르게 한다.

- Domain이 정답률 70% 이하 단어를 먼저 거른다 (`StudyStats.mistakeWords`).
- 화면이 칩에서 고른 기준으로 한 번 더 거른다 (`StudyStatsView`).
- 판정은 화면에 표시하는 반올림 값(`VocabStats.accuracyPercent`)으로 한다.

변경 이유: (작성 필요)

## 2. 목표

- 많이 틀린 단어 카드에 정답률 60% 이하 단어만 보여 준다.
- 기준 선택 칩을 없앤다.

## 3. 결정

### 3.1 기준을 60% 이하 하나로 고정한다

- 70%·40%·20% 선택 칩을 없앤다.
- 리듀서의 `State.mistakeThreshold`와 `Action.mistakeThresholdChanged`도 함께 없앤다.
- 반올림 값으로 판정하는 방식과 정렬 순서(오답 횟수 → 낮은 정답률 → 최근 풀이 → id)는 바꾸지 않는다.

### 3.2 수정할 Domain 타입

| 타입 | 지금 하는 일 | 수정 |
|---|---|---|
| `StudyStatsMistakeThreshold` (`Domain/StudyRecord/StudyStatsMistakeThreshold.swift`) | 70·40·20 세 기준과 누적 필터 `contains(_:)` | 60% 하나만 남긴다. 타입을 남길지, 상수로 줄일지는 spec에서 정한다. |
| `StudyStatsCategoryKind` (`Domain/StudyRecord/StudyStatsCategoryKind.swift`) | 도넛 차트(주제·품사)의 표시 순서를 정하고, 모르는 값을 `unknown`으로 묶는다. 많이 틀린 단어 카드에서는 쓰지 않는다. | 수정 대상이다. 무엇을 바꿀지는 spec에서 정한다. |

## 4. 영향받는 곳 (2026-12-02 코드 기준)

- `Domain/StudyRecord/StudyStats.swift:30`: `mistakeWords`를 `.seventy`로 거른다.
- `Feature/StudyStats/View/StudyStatsView.swift:87-103`: 칩, 부제("정답률 N% 이하 · N개"), 빈 상태 문구
- `Feature/StudyStats/Reducer/StudyStatsFeature.swift:18, 33, 80`: 기준 상태와 액션
- `StudyStatsCategoryKind` 사용처: `StudyStats.swift:25-28, 41-45`, `Feature/StudyStats/Components/StudyStatsDonutChart.swift`
- 단위 테스트: `DanogotchiTests/StudyStatsTests.swift:98-131`, `DanogotchiTests/StudyStatsFeatureTests.swift:133`
- UI 테스트: `DanogotchiUITests/StudyStatsUITests.swift` (`test_mistakeThresholdFiltersRowsAndShowsEmptyGuidance`가 칩을 누른다)
- 지역화: `App/Localizable.xcstrings`의 "% 이하" 문구

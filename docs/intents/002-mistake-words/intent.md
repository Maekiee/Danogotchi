# Intent: 많이 틀린 단어를 누적 학습 단어 화면으로 옮기기
Author: Maekiee / Status: approved / Created: 2026-12-02

## 문제 (Problem)

학습한 단어를 보는 곳이 두 군데로 나뉘어 있다.

- 학습 통계 화면의 "많이 틀린 단어" 카드: 정답률 70%·40%·20% 이하 중 하나를 선택 칩(segmented Picker)으로 고른다.
- 누적 학습 단어 화면(`StudyStatsWordListView`): 모든 단어를 정답 횟수순으로만 보여 준다. 순서를 바꿀 수 없다.

## 원하는 결과 (Proposed outcome)

- 많이 틀린 단어와 많이 맞춘 단어를 누적 학습 단어 화면에서 본다.
- 정답률 기준을 고르는 대신, 정렬 버튼으로 순서와 품사를 고른다.

## 영향받는 사용자와 시스템 (Affected users and systems)

2026-12-04 코드 기준이다.

### 앱 코드

- `Feature/StudyStats/View/StudyStatsView.swift:87-112, 148-175`: 카드와 `mistakeRow`
- `Feature/StudyStats/View/StudyStatsView.swift:13-36, 73-85`: "더보기 >" 버튼, 도넛 차트 제목
- `Feature/StudyStats/Components/StudyStatsDonutChart.swift`: 도넛과 항목 배치
- `Feature/StudyStats/View/StudyStatsWordListView.swift:11-18`: 없앨 문구, 정렬 버튼을 넣을 화면
- `Feature/StudyStats/Reducer/StudyStatsFeature.swift`: `mistakeThreshold`, `mistakeThresholdChanged`, 카드에서만 보내는 `wordTapped`
- `Feature/StudyStats/Reducer/StudyStatsWordList.swift`: 기간 문구에만 쓰는 `start`, `end`, `calendar`
- `Domain/StudyRecord/StudyStats.swift:15, 29-36`: `mistakeWords`
- `Domain/StudyRecord/StudyStatsMistakeThreshold.swift`: 쓰는 곳이 없어진다.
- `Domain/StudyRecord/StudyStatsCategoryKind.swift`: 도넛 차트의 품사 구분이다.
- `App/Localizable.xcstrings`: 없앤 문구를 지우고, 정렬 항목을 일본어 번역과 함께 추가한다.

### 테스트

- 단위 테스트: `StudyStatsTests`의 `mistakeWords` 테스트 3개와 빈 기록 테스트, `StudyStatsFeatureTests`의 `wordsTapped`·`mistakeThreshold` 테스트 2개
- UI 테스트: `StudyStatsUITests`의 아래 4개가 실패하게 된다.
  - `test_mistakeThresholdFiltersRowsAndShowsEmptyGuidance`: 기준 칩을 누른다.
  - `test_mistakeRowOpensDetailSheetWithLifetimeCounts`: 카드의 단어를 누른다.
  - `test_allWordsListKeepsSubtitleAndOpensSameDetailCard`: 없앨 제목과 단어 수를 확인한다.
  - `test_partSelectionStaysAfterTouchEnds`: "많이 틀린 단어" 제목까지 스크롤한다.

## 제약 (Constraints)

- 단어 카드(`StudyStatsWordCard`)와, 카드를 누르면 상세가 열리는 동작은 바꾸지 않는다.
- `[LearningHistory].vocabStats()`의 정답 횟수순 정렬은 캘린더도 쓰므로 바꾸지 않는다.
- UI 테스트 파일은 확인받은 뒤에만 수정한다.

## 열린 질문 (Open questions)

- 이 변경을 하는 이유는 무엇인가?
- 정렬 버튼의 품사 항목에 `StudyStatsCategoryKind`를 함께 쓸 것인가?

## (추가) 결정

### 학습 통계 화면에서 "많이 틀린 단어" 카드를 없앤다

- 70%·40%·20% 이하 카테고리도 함께 없앤다. 60% 고정 기준도 두지 않는다.
- 누적 학습 단어 화면은 흰 섹션 밖 오른쪽 위의 "더보기 >" 버튼으로 연다. "누적 학습 단어"는 누를 수 없는 일반 텍스트로 바꾼다.
- 도넛 차트 두 개의 배치를 바꾼다.
  - 제목은 흰 섹션 밖 왼쪽 위에 둔다.
  - 부제 "풀이 횟수 기준"과 "고유 단어 기준"을 없앤다.
  - 도넛은 가운데에 두고, 항목은 그 아래에 "여행 17 28%" 형식으로 2열 배치한다.

### 누적 학습 단어 화면은 전체 단어를 보여 준다

- 정답률로 단어를 거르지 않는다. 많이 틀린 단어와 많이 맞춘 단어는 정렬로 찾는다.
- 목록 위의 문구를 모두 없앤다.
  - 제목 "전체 학습 단어"
  - 기간과 단어 수 ("… · 중복 제외 N개")
  - "정답 횟수순 · 단어를 누르면 상세 내용을 볼 수 있어요."

### 정렬 버튼을 추가한다

| 종류 | 항목 |
|---|---|
| 순서 | 정답률 높은순, 정답률 낮은순 |
| 품사 | 전체 품사, 명사만, 동사만, 형용사만, 부사만 |

- 처음에는 정답률 낮은순, 전체 품사로 보여 준다. 없앤 "많이 틀린 단어" 카드를 대신한다.
- 순서와 품사는 함께 적용한다. 버튼에 "정답률 높은순 · 동사만"처럼 표시한다.
- 품사가 미분류인 단어는 전체 품사에서만 보인다.
- 정답률이 같으면 낮은순은 오답이 많은 단어, 높은순은 정답이 많은 단어를 먼저 보여 준다.
- 정렬 버튼은 목록과 함께 스크롤된다.
- 고른 품사의 단어가 없으면 화면 가운데에 "아직 학습한 부사가 없습니다"처럼 보여 준다.

## (추가) 문서 정보

- 수정: 2026-12-04 (정답률 60% 기준 고정안을 화면 이동안으로 바꿈)
- 디자인: 같은 폴더의 `design.html`
- 이어지는 문서: 같은 폴더의 `spec.md`, `plan.md` (작성 예정)

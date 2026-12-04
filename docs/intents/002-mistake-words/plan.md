# Plan: 누적 학습 단어 정렬 (from intent.md 2026-12-04)
Source: ./spec.md
Status: approved

## 바뀌는 파일 (Files that change)

`Danogotchi/` 기준이다. 괄호 안 숫자는 작업 순서의 단계다.

- `Domain/StudyRecord/VocabStats.swift` (modified, 1)
- `Domain/StudyRecord/StudyStats.swift` (modified, 3·5)
- `Domain/StudyRecord/StudyStatsMistakeThreshold.swift` (deleted, 3)
- `Domain/StudyRecord/FetchStudyStatsUseCase.swift` (modified, 5)
- `Feature/StudyStats/View/StudyStatsWordListView.swift` (modified, 2)
- `Feature/StudyStats/View/StudyStatsView.swift` (modified, 3)
- `Feature/StudyStats/View/StudyStatsPreviews.swift` (modified, 5)
- `Feature/StudyStats/Components/StudyStatsDonutChart.swift` (modified, 4)
- `Feature/StudyStats/Components/StudyStatsStyle.swift` (modified, 2)
- `Feature/StudyStats/Reducer/StudyStatsFeature.swift` (modified, 2·3·5)
- `Feature/StudyStats/Reducer/StudyStatsDestination.swift` (modified, 2)
- `Feature/StudyStats/Reducer/StudyStatsWordList.swift` (deleted, 2)
- `App/Coordinator/MainCoordinator.swift` (modified, 2)
- `App/DI/MainDIContainer.swift` (modified, 5)
- `App/UITesting/StudyStatsUITestingSupport.swift` (modified, 2·5)
- `App/Localizable.xcstrings` (modified, 2·3)

테스트:

- `DanogotchiTests/VocabStatsTests.swift` (new, 1)
- `DanogotchiTests/StudyStatsTests.swift` (modified, 3·5)
- `DanogotchiTests/StudyStatsFeatureTests.swift` (modified, 2·3·5)
- `DanogotchiUITests/StudyStatsUITests.swift` (modified, 2·3)

## 작업 순서 (Order of work)

순서대로 구현하고, 단계마다 아래 규칙을 지킨다.

- 빌드와 테스트가 통과하면 체크박스를 표시하고 커밋 하나로 남긴다.
- 테스트가 실패하면 고친다. 두 번 시도해도 안 되면 멈추고 알린다.
- 3단계는 가장 위험하므로 시작하기 전에 멈추고 사용자에게 확인받는다.
- 계획과 다르게 구현해야 하면 "계획 변경 기록"에 이유를 적고 진행한다.
- 화면을 바꾸는 2~4단계는 `design.html`을 보고 맞춘다.

- [x] **1. 정렬 규칙을 Domain에 추가한다** (R8, R9)
  - `VocabStats.swift`에 추가한다.

    ```swift
    extension VocabStats {
        enum Order: Sendable { case highAccuracy, lowAccuracy }
    }

    extension Array where Element == VocabStats {
        // part가 nil이면 전체 품사
        func sorted(by order: VocabStats.Order, part: PartOfSpeech?) -> [VocabStats]
    }
    ```

  - 품사는 `snapshot.partOfSpeechSnapshot == part.rawValue`로 거른다.
  - 비교 순서: `accuracyPercent` → 낮은순은 오답 수, 높은순은 정답 수가 많은 쪽 → `snapshot.createAt`이 최근인 쪽 → `id.uuidString`
  - `VocabStatsTests`에 spec의 A1~A7을 하나씩 테스트로 쓴다. A3과 A7은 목록 결과만 검사한다.
  - 확인: `VocabStatsTests` 통과

- [x] **2. 누적 학습 단어 목록 화면을 구현한다** (design.html의 "누적 학습 단어", "정렬 메뉴", "고른 품사의 단어가 없을 때" 화면 기준, R6, R7, R10, R11)
  - `StudyStatsWordList`를 지우고 단어 배열만 넘긴다: `StudyStatsDestination.words([VocabStats])`, `StudyStatsWordListView(words:onSelect:onClose:)`. `MainCoordinator.swift:88`과 리듀서의 `wordsTapped`도 맞춘다.
  - `StudyStatsWordListView`의 상단 문구(11~19행)를 지운다. 쓰는 곳이 없어지는 `StudyStatsStyle.range`, `date`, `formatters`도 지운다.
  - 선택은 뷰의 `@State private var order = VocabStats.Order.lowAccuracy`, `@State private var part: PartOfSpeech?`에 둔다. 화면을 열 때마다 새 뷰가 만들어져 R6이 지켜진다.
  - `LazyVStack`의 첫 항목으로 `Menu`를 오른쪽에 둔다. 그래야 목록과 함께 스크롤된다.

    ```swift
    Menu {
        Picker("순서", selection: $order) { /* 높은순, 낮은순 */ }.pickerStyle(.inline)
        Picker("품사", selection: $part) {
            Text("전체 품사").tag(PartOfSpeech?.none)
            ForEach([PartOfSpeech.noun, .verb, .adj, .adv], id: \.self) {
                Text("\(StudyStatsStyle.partTitle($0.rawValue))만").tag(Optional($0))
            }
        }.pickerStyle(.inline)
    } label: { /* arrow.up.arrow.down 아이콘과 현재 선택 */ }
    .accessibilityIdentifier("studyStats.sort")
    ```

  - 고른 품사의 단어가 없으면 `ScrollView`의 `.overlay`에 안내 문구를 `AppFont.title3`로 보여 준다.
  - 문구 추가: 순서, 품사, 정답률 높은순, 정답률 낮은순, 전체 품사, `%@만`, `아직 학습한 %@가 없습니다`. 번역은 spec의 "새 문구"를 따른다.
  - 문구 삭제: `전체 학습 단어`, `%@ · 중복 제외 %lld개`, `정답 횟수순 · …`, `아직 학습한 단어가 없어요.`
  - 단위 테스트: `StudyStatsFeatureTests`의 `wordsTapped` 테스트에서 `list.start`, `list.end` 검사를 지운다.
  - UI 테스트: `test_allWordsListKeepsSubtitleAndOpensSameDetailCard`에서 제목과 단어 수 검사를 지우고 `test_allWordsListOpensSameDetailCard`로 바꾼다. journey는 네 번째 카드가 되므로 `app.scroll(to:)`로 찾는다.
  - 확인: `StudyStatsFeatureTests`, `StudyStatsUITests` 통과

- [x] **3. 학습 통계 화면에서 "많이 틀린 단어" 카드를 없앤다** (design.html의 "학습 통계" 화면 기준, R1, R2, R3)
  - `StudyStatsView`: 카드(87~112행)와 `mistakeRow`를 지운다. 요약 카드의 "누적 학습 단어"는 `Button`에서 일반 `VStack`으로 바꾼다.
  - 요약 카드 위 오른쪽에 "더보기 >" 버튼을 둔다. `wordsTapped`를 보내고, 지금처럼 `loadStatus == .failed`면 비활성화한다. VoiceOver 이름은 "누적 학습 단어 더보기"다.
  - 글자 크기는 그대로 두고 `.contentShape(Rectangle().inset(by: -12))`로 누르는 영역만 넓힌다.
  - 도넛 카드 두 개의 제목을 카드 밖 왼쪽 위로 옮긴다. `AppFont.bodyEmphasis`와 `.isHeader`를 쓰고 부제는 없앤다.
  - 리듀서에서 `mistakeThreshold`, `mistakeThresholdChanged`, `wordTapped`를, Domain에서 `mistakeWords`와 `StudyStatsMistakeThreshold`를 지운다.
  - 문구 추가: `더보기 >`, `누적 학습 단어`, `누적 학습 단어 더보기`(累計学習単語をもっと見る)
  - 문구 삭제: `누적 학습 단어 ›`, `풀이 횟수 기준`, `고유 단어 기준`, `많이 틀린 단어`, `%lld%% 이하`, `정답률 기준`, `정답률 %lld%% 이하 · %lld개`, `정답률 %lld%% 이하인 단어가 없어요`, `오답 %lld회`, `정답률 %@ · 전체 %lld회 풀이`
  - 예시 데이터: `StudyStatsUITestingSupport.swift:46`의 happily 품사를 `adv`에서 `unknown`으로 바꾼다. 부사가 없는 상태(A7)를 UI 테스트로 확인하기 위해서다. A1~A3의 결과는 바뀌지 않는다.
  - 단위 테스트: `mistakeWords` 테스트 3개를 지우고, 나머지 테스트에서 지운 타입과 액션을 뺀다. 도넛 선택이 새로고침 뒤 초기화되는지는 계속 검사한다.
  - UI 테스트:

    | 지금 테스트 | 바꿀 내용 |
    |---|---|
    | `test_mistakeThresholdFiltersRowsAndShowsEmptyGuidance` | `test_sortMenuReordersFiltersAndShowsEmptyGuidance`. A1~A3의 첫 카드와 버튼 글자, A7의 문구를 확인한다. 이 테스트만 쓰던 `scrollBackTo`는 지운다. |
    | `test_mistakeRowOpensDetailSheetWithLifetimeCounts` | `test_wordDetailKeepsSelectedSort`. 명사만을 고르고 moment 상세를 열었다 닫은 뒤 버튼 글자가 그대로인지 확인한다(R11). |
    | `test_allWordsListOpensSameDetailCard` | 버튼 이름에 "5개"가 있는지 보는 검사를 지운다. |
    | `test_partSelectionStaysAfterTouchEnds` | 스크롤 목표를 `studyStats.parts.unknown` 버튼으로 바꾼다. |

  - 확인: `StudyStatsTests`, `StudyStatsFeatureTests`, `StudyStatsUITests`, `ExploreNavigationUITests` 통과

- [x] **4. 도넛 차트를 가운데에 두고 항목을 2열로 배치한다** (design.html의 "학습 통계" 화면 기준, R4, R5)
  - `StudyStatsDonutChart`의 가로 배치를 차트와 `LazyVGrid`의 세로 배치로 바꾼다. 열은 2개, `dynamicTypeSize.isAccessibilitySize`면 1개다.
  - 항목은 이름, 숫자, 퍼센트만 보여 준다. `.lineLimit(1)`과 `.minimumScaleFactor(0.7)`로 잘리지 않게 한다.
  - 버튼의 VoiceOver 이름은 지금처럼 "여행, 342회 · 96%"로 지정한다. `test_topicSelectionStaysAfterTouchEndsAndLegendSelects`가 "0회"를 검사한다.
  - 확인: `StudyStatsUITests` 통과

- [ ] **5. 쓰지 않게 된 기간 정보를 지운다**
  - 2단계에서 기간 문구가 사라져 `StudyStats`의 `start`, `now`, `calendar`를 쓰는 화면이 없다. 세 속성과 `calendar` 매개변수를 지운다.
  - `calendar`를 넘기던 곳도 맞춘다: `FetchStudyStatsUseCase`, `StudyStatsFeature.fetch`, `MainDIContainer`, `StudyStatsUITestingSupport`, `StudyStatsPreviews`, 단위 테스트
  - 캘린더 화면의 `StudyCalendar`와 `FetchCalendarUseCase`는 건드리지 않는다.
  - 확인: 단위 테스트 전체와 린트 통과

- [ ] **6. 전체를 확인한다**
  - 아래 "증명"을 모두 실행하고 결과를 보고한다.

## 위험 (Risks)

- **가장 위험한 단계는 3단계다.** 화면, 리듀서, Domain, 테스트를 함께 지운다. 1·2단계를 먼저 끝내면 카드를 없애도 많이 틀린 단어를 볼 방법이 남는다.
- **정렬 메뉴 모양:** 인라인 `Picker`의 제목("순서", "품사")이 메뉴에 보이는지 iOS 17과 최신 iOS에서 확인한다. 보이지 않으면 `Section`으로 감싼다.
- **정렬 버튼 글자:** "정답률 높은순 · 형용사만"처럼 길어질 때 잘릴 수 있다. 잘리면 `.fixedSize()`를 쓴다.
- **UI 테스트 수정 범위:** 승인받은 것은 위 4개뿐이다. 다른 UI 테스트가 실패하면 고치지 말고 이유를 보고한다.

## 선택하지 않은 방법 (Alternatives not chosen)

- 정렬 선택을 TCA 리듀서에 두기: 선택을 저장하지 않고 이 화면에서만 쓰므로 `@State`로 충분하다.
- 품사 항목에 `StudyStatsCategoryKind` 쓰기: 미분류 항목이 섞여 있고 주제까지 다루는 타입이다. `PartOfSpeech`로 충분하다. (intent의 열린 질문)
- `vocabStats()`의 정렬을 바꾸기: 캘린더의 단어 순서까지 바뀐다.
- `StudyStats`의 기간 정보를 남겨 두기: 변경은 줄지만 쓰지 않는 코드가 남는다.

## 증명 (Proof)

명령은 `CLAUDE.md`의 `xcodebuild` 명령 뒤에 붙인다.

- 단위 테스트: `test -only-testing:DanogotchiTests`
- 린트: `CLAUDE.md`의 린트 명령
- 스모크 UI 테스트: `test -testPlan Smoke -retry-tests-on-failure -test-iterations 2`
- 화면 UI 테스트: `test -only-testing:DanogotchiUITests/StudyStatsUITests -only-testing:DanogotchiUITests/ExploreNavigationUITests -retry-tests-on-failure -test-iterations 2`
- 스크린샷: 학습 통계, 누적 학습 단어, 열린 정렬 메뉴, 빈 상태를 라이트·다크 모드로 찍어 `design.html`과 레이아웃·색·간격·타이포를 비교한다. 내비게이션 바와 정렬 메뉴는 iOS 기본 모양을 따른다. 학습 통계는 손쉬운 사용 글자 크기로도 찍는다.

spec의 A3 버튼 글자와 A7 안내 문구는 화면에 있는 글자라서 단위 테스트 대신 3단계의 UI 테스트로 확인한다.

## (추가) 시작하기 전에

`Danogotchi/App/Secret/`은 Git에 없어서 이 워크트리에 없으면 빌드가 실패한다. Claude는 이 폴더를 읽을 수 없으므로 사용자가 복사한다.

```sh
cp -R /Users/cookie/workspace/Danogotchi/Danogotchi/App/Secret /Users/cookie/workspace/Danogotchi-mistake-words/Danogotchi/App/
```

## 계획 변경 기록 (Deviations)

- 2단계: 정렬 메뉴를 인라인 `Picker` 대신 `Section`과 `Toggle`로 만들었다. `Picker`는 `Section`으로 감싸도 "순서", "품사" 제목이 보이지 않는다.
- 2단계: 3단계에 있던 예시 데이터 변경(happily 품사를 `unknown`으로)을 먼저 했다. 빈 상태 화면을 확인하려면 필요하다.
- 3단계: "더보기 >"의 누르는 영역을 12pt 대신 14pt씩 넓혔다. 12pt로는 높이가 44pt에 못 미친다.

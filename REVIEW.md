# 리뷰 지침

## Important 기준
다음만 Important로 올린다. 이름·스타일·리팩터링 제안은 최대 Nit이다.
- 사용자 데이터(단어장·학습 기록·펫 상태)를 잃거나 깨뜨리는 변경
- 배포된 Core Data 모델(`Model`, `ModelV2`)을 직접 고치거나, 새 모델 버전에 마이그레이션 경로가 없는 변경
- 크래시가 나는 경로: 메인 스레드 밖 UI 갱신, Core Data 컨텍스트를 다른 스레드에서 쓰는 코드
- `Secret/`의 키, API 키, 사용자 입력 단어가 로그·Crashlytics·Amplitude 이벤트에 들어가는 변경
- 이전 버전 앱에서 업데이트한 사용자에게만 깨지는 동작 (UserDefaults 키 변경, 저장 형식 변경)
- 기존 단위·UI 테스트를 깨뜨리는 변경
- 레이어 의존 방향을 어기는 변경 (`docs/rules/architecture-rules.md` P1, A3)

## Nit 제한
Nit는 리뷰당 최대 5개까지만 보고한다.

## 보고하지 않을 것
- SwiftLint·SwiftFormat이 이미 잡는 것: 포맷, 강제 언래핑, 줄 길이 등
- `*+CoreDataClass.swift`, `*+CoreDataProperties.swift`의 생성 코드 형태
- `Localizable.xcstrings`의 번역 문장 품질
- PR이 건드리지 않은 기존 코드의 문제 (Pre-existing은 한 줄 요약만)

## 항상 확인할 것
- 바뀐 코드가 `docs/rules/`의 규칙 중 린트가 잡지 못하는 것을 지킨다. 어긴 곳에는 규칙 번호나 절 이름을 붙이고, 같은 규칙을 어긴 곳은 한 줄로 묶는다. Nit으로 올리되 Nit 개수 제한에 넣지 않는다.
- Unit·Integration·UI 테스트가 실제 API를 호출하지 않는다. 실제 API를 부르는 테스트는 `*LiveTests` 이름이고 `LIVE_TESTS=1`일 때만 돈다.
- Integration 테스트 suite를 추가했으면 `@Suite(.tags(.integration))`가 붙어 있다. 테스트 플랜은 태그로 거르므로 클래스 목록을 고치지 않는다(`docs/rules/test-types.md`).
- 새 분석 이벤트의 속성에 사용자가 입력한 텍스트나 식별 가능한 정보가 없다.
- 새 `swiftlint:disable:next`에 적은 이유가 코드와 맞다. `concurrency_escape_hatch`를 끈 곳은 잠금이나 SDK 보장이 실제로 있는지 본다.

## 근거와 요약
- 동작에 대한 주장에는 `파일:줄`을 붙인다. 이름만 보고 추측한 지적은 하지 않는다.
- 요약은 지적 개수로 시작하고, 고칠 게 없으면 "고칠 것 없음"이라고 쓴다.

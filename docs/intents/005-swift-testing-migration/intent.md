# Intent: 단위 테스트를 Swift Testing으로 옮기기
Author: Maekiee / Status: approved / Created: 2026-12-11

## 문제 (Problem)

단위 테스트 타깃(`DanogotchiTests`)의 테스트는 모두 XCTest로 쓰여 있다. 2026-12-11 `develop/v2.5.0` 기준으로 90개 파일, 86개 클래스, 테스트 메서드 474개다(1단계 xcresult로 다시 셈).

- 테스트 코드를 더 짧고 읽기 쉽게 쓰고 싶다.
- 테스트 실행 시간을 줄이고 싶다.
- 애플이 권장하는 새 테스트 방식을 적용해 보고, 옮긴 과정과 전후 차이를 자료로 남겨 비교하고 싶다.

## 원하는 결과 (Proposed outcome)

- `DanogotchiTests`의 Unit, Integration, Live 테스트가 Swift Testing으로 돌아간다.
- 옮긴 뒤에도 기존 테스트가 확인하던 내용을 모두 그대로 확인한다.
- `docs/rules/test-types.md` 규칙대로, Integration 테스트를 클래스 이름 목록이 아니라 테스트에 붙인 표시로 구분해 Unit과 따로 돌린다.
- 옮기기 전과 후의 차이를 비교할 수 있는 기록이 남는다.

## 영향받는 사용자와 시스템 (Affected users and systems)

앱 사용자에게는 바뀌는 것이 없다. 테스트를 쓰고 돌리는 개발자와 Claude, 그리고 CI가 영향을 받는다.

### 테스트

- Unit: Integration·측정 테스트를 뺀 나머지 클래스
- Integration 15개 클래스: `Unit.xctestplan`의 `skippedTests`와 `Integration.xctestplan`의 `selectedTests`에 손으로 적어 둔 목록
- Live 3개: `DefaultWeatherRepositoryLiveTests`, `DefaultSearchThemeRepositoryLiveTests`, `FirestoreVocabBookRepositoryLiveTests`. `LIVE_TESTS=1`일 때만 실행되고, 아니면 건너뛴다.
- 측정 테스트 1개: `ImagePipelineMeasurementTests`. 성능 측정 기능을 쓰고, Unit·Integration 어느 플랜에도 없다.
- 공용 도우미 4개: `ImageTestSupport`, `PhotoThemeTestSupport`, `NetworkTestSupport`, `RemoteVocabBookTestSupport`
- 바뀌지 않는 것: UI 테스트 타깃 `DanogotchiUITests`(`LiveSmokeUITests` 포함)

### 테스트 플랜·CI

- 테스트 플랜: `Unit.xctestplan`, `Integration.xctestplan`, `AllTests.xctestplan`
- CI: `ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml`
  - Unit·Integration은 병렬 실행을 끄고, 테스트 하나당 시간 제한 60초로 돈다(`TEST_OPTIONS`).
  - main PR의 `live` job은 Live 클래스 이름을 `-only-testing`으로 하나씩 지정한다.
- 현재 시간(`docs/records/ci-speed.md`, 2026-12-10): CI Unit 1분 23초~2분 6초, Integration 56초~1분 3초

### 문서·명령

- `CLAUDE.md`: 단위 테스트 하나를 실행하는 명령(`/test_이름` 형식)
- `docs/rules/test-types.md`: Integration 클래스 추가 규칙, 마이그레이션 뒤 규칙
- `.claude/skills/verify/SKILL.md`: Unit·Integration 플랜 실행

## 제약 (Constraints)

- v2.5.0에 함께 출시한다. 작업 브랜치는 `develop/v2.5.0`에서 만들어 `develop/v2.5.0`으로 PR을 보낸다.
- UI 테스트 파일은 수정하지 않는다.
- Integration과 Unit은 실제 API를 호출하지 않는다. 실제 API는 Live만, `LIVE_TESTS=1`일 때만 호출한다.
- 최소 지원은 iOS 17.0이고, 로컬과 CI는 Xcode 27.2를 쓴다.

## 열린 질문 (Open questions)

- 90개 파일을 한 PR로 옮길 것인가, 나눠서 옮길 것인가?
- 기존 테스트를 하나씩 그대로 옮길 것인가, 비슷한 테스트를 하나로 합칠 것인가? 합치면 테스트 수가 바뀌어 빠진 테스트가 없는지 확인하기 어려워진다.
- 테스트 이름을 지금의 `test_...` 형식으로 둘 것인가, 읽기 쉬운 설명을 붙일 것인가?
- Swift Testing은 기본으로 한 프로세스 안에서 테스트를 동시에 돌린다. Core Data·임시 폴더·UserDefaults처럼 상태를 함께 쓰는 테스트는 어떻게 다룰 것인가?
- 실행 시간을 무엇으로 비교하고, 얼마나 줄면 성공으로 볼 것인가? CI는 지금 Unit·Integration의 병렬 실행을 끄고 돌린다.
- CI의 테스트 시간 제한(60초)과 병렬 실행 끄기 옵션이 Swift Testing 테스트에도 그대로 적용되는가?
- Xcode 27.2의 Swift Testing에 성능 측정 기능이 없다면 `ImagePipelineMeasurementTests`는 XCTest로 남길 것인가?
- 전후 비교 자료로 무엇을 남길 것인가? 예: 실행 시간, 코드 줄 수, 옮기며 바꾼 패턴

## (추가) 결정

- 2026-12-11 사용자 결정: 테스트 타깃과 폴더는 나누지 않는다. Unit·Integration·Live는 `DanogotchiTests` 한 타깃, 한 폴더에 두고 태그로만 구분한다.
  - spec을 쓸 때 "기각한 대안"으로 옮긴다.

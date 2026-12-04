# 화면별 UI 테스트

커밋하기 전에 수정한 화면의 클래스를 실행한다. 화면을 추가하면 이 표도 갱신한다.

| 수정한 폴더 (`Danogotchi/Feature/`) | UI 테스트 클래스 |
|---|---|
| `Onboarding`, `EggSelection` | `OnboardingFlowUITests` |
| `SearchTheme` | `OnboardingFlowUITests`, `SettingUITests` |
| `PhotoTheme` | `PhotoThemeOnboardingUITests` |
| `ExploreVocab` | `ExploreNavigationUITests`, `VocabBookFlowUITests` |
| `Quiz`, `CompleteQuiz` | `QuizFlowUITests` |
| `Library`, `VocabBookDetail` | `VocabBookFlowUITests`, `VocabBookEditUITests` |
| `AddVocab` | `VocabBookEditUITests` |
| `Pet` | `PetUITests` |
| `Calendar` | `CalendarUITests`, `ExploreNavigationUITests` |
| `StudyStats` | `StudyStatsUITests`, `ExploreNavigationUITests` |
| `Setting` | `SettingUITests` |

`DesignSystem`이나 `Feature/Common`을 수정했으면 그 코드를 쓰는 화면의 클래스를 실행한다.

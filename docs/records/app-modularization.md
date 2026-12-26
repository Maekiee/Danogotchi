# 앱 모듈화 전후 비교

타깃 하나이던 앱을 Tuist로 여러 모듈로 나누며 전후를 비교한 자료다. 기능 문서는 `docs/intents/007-app-modularization/`에 있다.

- **나누기 전:** 2026-12-26, `develop/v2.7.0`(`a77f3f5`)
- **1차 뒤:** 레이어로 나눈 상태(`Feature`는 모듈 하나)
- **2차 뒤:** `Feature`를 흐름 묶음 6개로 나눈 상태

## 측정 조건

- **로컬:** Apple M5 Pro, Xcode 27.3, Debug, iPhone 17 시뮬레이터(iOS 27.2). 시뮬레이터를 켜 두고, 재는 동안 다른 빌드를 돌리지 않는다.
- **시간:** `scripts/measure-build.py <DerivedData 폴더>`. 경우마다 3번 재서 중앙값을 쓴다.
- **CI:** GitHub Actions의 `test` job 전체 시간. 나누기 전 실행과 나눈 뒤 실행을 같은 날 번갈아 5번씩 다시 돌려 중앙값을 쓴다.
  - 나누기 전 실행은 run 51901823866(#90)이다. 앱 코드가 `a77f3f5`와 같다.

## 시간 (로컬)

괄호는 나누기 전에 대한 비율이다.

| 항목 | 나누기 전 | 1차 뒤 | 2차 뒤 | 목표 |
|---|---|---|---|---|
| `Domain` 한 줄 고치고 테스트 하나 | 19.2초 | 6.6초 (34%) | | 50% 이하 (9.6초) |
| `Data` 한 줄 고치고 테스트 하나 | 18.8초 | 6.6초 (35%) | | 50% 이하 (9.4초) |
| `Feature` 한 줄 고치고 테스트 하나 | 18.9초 | 13.1초 (69%) | | 70% 이하 (13.2초) |
| `Domain` 한 줄 고치고 앱 빌드 | 14.5초 | 10.0초 (69%) | | |
| `Domain` 공개 선언 고치고 앱 빌드 | 15.8초 | 15.9초 (101%) | | |
| `Data` 한 줄 고치고 앱 빌드 | 14.8초 | 10.2초 (69%) | | |
| `Feature` 한 줄 고치고 앱 빌드 | 14.7초 | 14.3초 (97%) | | |
| 앱만 클린 빌드 | 16.3초 | 17.9초 (110%) | | 115% 이하 (18.7초) |

## 시간 (CI)

| 항목 | 나누기 전 | 1차 뒤 | 2차 뒤 | 목표 |
|---|---|---|---|---|
| develop PR의 `test` job | | | | 115% 이하 |

## 구조와 크기

| 항목 | 나누기 전 | 1차 뒤 | 2차 뒤 | 세는 방법 |
|---|---|---|---|---|
| 모듈 수(앱 타깃 포함) | 1 | 9 | | `Project.swift`의 앱과 framework 타깃 |
| `public` 선언 수 | 0 | 815 | | 아래 |
| 레이어 의존 방향을 검사하는 린트 규칙 | 7 | 3 | | `architecture-rules.md` 끝의 표에서 "레이어 의존 방향을 지킨다" 줄 |
| Release 앱 크기 | 89,016KB | 89,216KB | | 아래 |
| 테스트 수: Unit, Integration, UI | 442, 92, 43 | 444, 93, 43 | | xcresult의 `totalTestCount` |

- **`public` 선언 수:** 나누기 전에는 Xcode가 만든 Core Data 클래스(`*Entity`)에만 `public`이 붙어 있었으므로 0으로 적었다.

  ```sh
  grep -rE --include='*.swift' --exclude-dir=Secret '^\s*(@\w+(\([^)]*\))?\s+)*(override )?public ' Danogotchi | wc -l
  ```

- **Release 앱 크기:** 서명하지 않고(`CODE_SIGNING_ALLOWED=NO`) `generic/platform=iOS`로 빌드한 `Danogotchi.app`의 `du -sk` 값이다. 로컬에서 재면 Crashlytics 스크립트가 심볼을 올릴 수 있으므로, 새 DerivedData에 복사한 `SourcePackages`의 `upload-symbols`를 빈 스크립트로 바꾸고 빌드한다.

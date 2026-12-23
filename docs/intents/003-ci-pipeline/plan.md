# Plan: CI를 테스트 실행 시점표대로 돌리기 (from intent.md 2026-12-09)
Source: ./spec.md
Status: approved

## 바뀌는 파일 (Files that change)

경로는 저장소 루트 기준이고, 괄호 안 숫자는 작업 순서의 단계다.

- `Unit.xctestplan` (new, 1)
- `Integration.xctestplan` (new, 1)
- `Danogotchi.xcodeproj/xcshareddata/xcschemes/Danogotchi-dev.xcscheme` (modified, 1)
- `.github/scripts/check-format.sh` (new, 2)
- `.github/scripts/wait-for-ci.sh` (new, 3)
- `.github/actions/setup/action.yml` (new, 4)
- `.github/actions/changes/action.yml` (new, 4)
- `.github/workflows/ci-develop-pr.yml` (new, 4)
- `.github/workflows/ci-main-pr.yml` (new, 5)
- `.github/workflows/ci-main-push.yml` (new, 5)
- `.github/workflows/ci.yml` (deleted, 5)
- `fastlane/Fastfile` (modified, 5)
- `docs/rules/test-types.md` (modified, 5)
- `.github/workflows/release.yml` (modified, 6)
- `.github/scripts/boot-simulator.sh` (new, 8, 계획 변경 기록 참고)

spec 설계의 Format 검사와 태그 커밋 CI 확인은 YAML 안에 쓰지 않고 스크립트 파일(2·3단계)로 뺀다. spec 성공 기준에 있는 로컬 확인을 하려면 스크립트를 로컬에서 실행할 수 있어야 하기 때문이다.

## 작업 순서 (Order of work)

순서대로 구현하고, 단계마다 아래 규칙을 지킨다.

- 구현을 시작하기 전에 intent·spec·plan을 커밋한다. 커밋 메시지는 `docs: CI 파이프라인 intent, spec, plan 작성`이다.
- 확인이 통과하면 체크박스를 표시하고 커밋 하나로 남긴다.
- 확인이 실패하면 고친다. 두 번 시도해도 안 되면 멈추고 알린다.
- 6단계(`release.yml`)는 가장 위험하므로 시작하기 전에 멈추고 사용자에게 확인받는다.
- push와 PR 생성(8단계)은 사용자에게 확인받은 뒤에 한다.
- 계획과 다르게 구현해야 하면 "계획 변경 기록"에 이유를 적고 같은 커밋에 넣는다.

### 공통 xcodebuild 인자

4~6단계 워크플로는 아래 값을 워크플로 수준 `env`에 두고 `xcodebuild $XCODEBUILD …`처럼 따옴표 없이 펼쳐 쓴다. 기기 이름에는 공백이 있으므로 `-destination "$DESTINATION"`만 따옴표로 감싼다.

```yaml
env:
  XCODEBUILD: -project Danogotchi.xcodeproj -scheme Danogotchi-dev -skipMacroValidation -skipPackagePluginValidation -quiet
  # 기존 Fastfile 값: CI 러너의 시뮬레이터 클론 멈춤 방지, 멈춘 테스트는 1분 뒤 실패
  TEST_OPTIONS: -parallel-testing-enabled NO -test-timeouts-enabled YES -default-test-execution-time-allowance 60
  DESTINATION: platform=iOS Simulator,name=iPhone 17,OS=27.2
```

- [x] **1. Unit·Integration 테스트 플랜을 만들고 스킴에 붙인다** (R6, A11)
  - `AllTests.xctestplan`과 같은 형식으로 만든다.
    - 설정 `id`는 `uuidgen`으로 새로 만든다.
    - `defaultOptions`는 `language: ko`, `region: KR`이다.
    - 대상은 `DanogotchiTests` 하나(`identifier: 5A153F47302F01CC0091AB19`)이고 `parallelizable: true`다.

    ```json
    "testTargets" : [
      {
        "parallelizable" : true,
        "skippedTests" : [ "ApiClientTests", "CoreDataPreparerTests", … ],
        "target" : {
          "containerPath" : "container:Danogotchi.xcodeproj",
          "identifier" : "5A153F47302F01CC0091AB19",
          "name" : "DanogotchiTests"
        }
      }
    ]
    ```

  - `Unit.xctestplan`에는 spec R6의 15개 클래스를 `skippedTests`에 넣는다. `Integration.xctestplan`에는 같은 목록을 `selectedTests`에 넣는다.
  - `Danogotchi-dev.xcscheme`의 `<TestPlans>`에서 Smoke 아래에 `container:Unit.xctestplan`과 `container:Integration.xctestplan`의 `<TestPlanReference>`를 추가한다. 기본 플랜(`default = "YES"`)은 `AllTests`에 그대로 둔다.
  - 확인: 로컬에서 CI와 같은 순서로 실행한다. `-quiet`는 빼도 된다.

    ```sh
    X="-project Danogotchi.xcodeproj -scheme Danogotchi-dev -skipMacroValidation -skipPackagePluginValidation"
    D='platform=iOS Simulator,name=iPhone 17'
    R=/private/tmp/claude-501/s/504652420373/scratchpad/results   # 실행 전에 비운다
    xcodebuild $X build-for-testing -destination "$D"
    xcodebuild $X test-without-building -destination "$D" -testPlan Unit -resultBundlePath $R/Unit.xcresult
    xcodebuild $X test-without-building -destination "$D" -testPlan Integration -resultBundlePath $R/Integration.xcresult
    xcodebuild $X test-without-building -destination "$D" -only-testing:DanogotchiTests -resultBundlePath $R/All.xcresult
    ```

    - 세 실행 모두 통과한다.
    - `xcrun xcresulttool get test-results summary --path <xcresult>`의 `totalTestCount`에서 Unit과 Integration의 합이 All과 같다.
    - `xcrun xcresulttool get test-results tests --path $R/Integration.xcresult`의 테스트 스위트가 R6의 15개 클래스와 정확히 같다. 이름을 틀리게 적은 클래스는 어느 플랜에서도 돌지 않으므로 반드시 확인한다.

- [x] **2. 바뀐 Swift 파일만 검사하는 스크립트를 만든다** (R4, A3)
  - `.github/scripts/check-format.sh` (실행 권한 `chmod +x`)

    ```bash
    #!/usr/bin/env bash
    # base 브랜치와 갈라진 뒤 바뀐 Swift 파일만 SwiftFormat으로 검사한다
    # 사용: check-format.sh <base 커밋>, 실행 파일은 SWIFTFORMAT로 바꿀 수 있다
    set -euo pipefail
    # 작업 트리와 비교하므로 로컬에서는 커밋 전 변경도 검사한다
    # shortcut: 추적하지 않는 새 파일은 빠진다, 로컬 커밋 전 검사로도 쓰게 되면 git ls-files --others를 더한다
    files=$(git diff --name-only --diff-filter=d "$(git merge-base "$1" HEAD)" -- '*.swift')
    if [ -z "$files" ]; then echo "검사할 Swift 파일 없음"; exit 0; fi
    tr '\n' '\0' <<< "$files" | xargs -0 "${SWIFTFORMAT:-swiftformat}" --lint
    ```

  - 파일 경로를 직접 넘겨도 `.swiftformat`의 `--exclude`는 적용된다. 2026-12-09에 Core Data 생성 파일로 확인했다(`1 file skipped`).
  - 확인:
    - `check-format.sh HEAD` → "검사할 Swift 파일 없음", 종료 코드 0
    - `swiftformat --lint`를 통과하는 파일 하나의 끝에 `// check` 줄을 더한다 → 종료 코드 0
    - 같은 파일의 한 줄 들여쓰기를 망가뜨린다 → 종료 코드 1, 그 파일 이름이 나온다
    - `git checkout -- <파일>`로 되돌린다
    - `check-format.sh main` → 종료 코드 1, 177개 파일 (spec 수치와 같다)

- [x] **3. 태그 커밋의 CI 결과를 기다리는 스크립트를 만든다** (R7, A8~A10)
  - `.github/scripts/wait-for-ci.sh` (실행 권한 `chmod +x`)

    ```bash
    #!/usr/bin/env bash
    # 커밋에서 돈 워크플로가 성공했는지 확인한다, 실행 중이거나 아직 없으면 기다린다
    # 사용: wait-for-ci.sh <워크플로 파일> <커밋 SHA> [최대 대기 초, 기본 3600]
    set -euo pipefail
    workflow=$1 sha=$2 deadline=$((SECONDS + ${3:-3600}))
    while :; do
      # 변수에 먼저 담아야 gh 실패 시 set -e가 멈춘다
      run=$(gh run list --workflow "$workflow" --commit "$sha" --limit 1 \
        --json status,conclusion,url -q '.[0] | "\(.status)|\(.conclusion)|\(.url)"')
      # 실행이 없으면 status가 "null", 진행 중이면 conclusion이 빈 문자열
      IFS='|' read -r status conclusion url <<< "$run"
      if [ "$status" = completed ]; then
        [ "$conclusion" = success ] && { echo "CI 통과: $url"; exit 0; }
        echo "::error::태그 커밋의 CI가 통과하지 않았습니다 ($conclusion): $url"; exit 1
      fi
      if [ "$SECONDS" -ge "$deadline" ]; then
        echo "::error::태그 커밋의 $workflow 실행이 없거나 끝나지 않았습니다 ($status)"; exit 1
      fi
      sleep 30
    done
    ```

  - `gh` 조회가 실패하면 `set -e`로 바로 실패한다. 이 경우 배포하지 않는 쪽으로 끝난다.
  - 확인: 로컬에서 기존 `ci.yml` 실행 기록으로 세 경우를 확인한다.
    - `wait-for-ci.sh ci.yml $(git rev-parse 2cce58c)` → "CI 통과", 종료 코드 0 (main push 성공 기록)
    - `wait-for-ci.sh ci.yml d2265d2d9339b2f871ae04d9ac21dda3e4578a2b` → 종료 코드 1, `cancelled`
    - `wait-for-ci.sh ci.yml $(git rev-parse HEAD) 5` → 약 30초 뒤 종료 코드 1, `null`

- [x] **4. 공용 action 두 개와 develop PR 워크플로를 만든다** (R1~R5, R8, R9, A1~A3)
  - `.github/actions/setup/action.yml` (composite)
    - 입력 `app-secrets`를 받는다(required). composite action은 `secrets`를 직접 읽지 못한다.
    - 단계 1: `maxim-lobanov/setup-xcode@v1`, `xcode-version: "27.2"`
    - 단계 2: 기존 "Restore secrets" 명령을 그대로 옮긴다. `shell: bash`이고, `env.APP_SECRETS`는 `${{ inputs.app-secrets }}`다.
  - `.github/actions/changes/action.yml` (composite)
    - 기존 `ci.yml`의 `filter` 단계(`BASE` env와 스크립트)를 그대로 옮기고 `shell: bash`를 붙인다.
    - 출력은 `code: ${{ steps.filter.outputs.code }}`다.
    - 호출하는 job이 먼저 `actions/checkout@v6`을 `fetch-depth: 0`으로 실행해야 한다.
  - `.github/workflows/ci-develop-pr.yml`
    - `name: CI (develop PR)`
    - 트리거는 `on.pull_request.branches: ["develop/**"]`이다.
    - `concurrency`는 group `${{ github.workflow }}-${{ github.ref }}`, `cancel-in-progress: true`다.
    - `env`는 위 공통 인자를 그대로 쓴다.
    - `changes` (ubuntu-latest): checkout(`fetch-depth: 0`) 뒤에 `./.github/actions/changes`를 부르고, 그 출력을 job 출력 `code`로 내보낸다.
    - `format` (ubuntu-latest, `timeout-minutes: 10`)
      - `needs: changes`, `if: ${{ !cancelled() && needs.changes.outputs.code != 'false' }}`. 기존 규칙이다.
      - checkout(`fetch-depth: 0`)을 한다.
      - `curl -sSL https://github.com/nicklockwood/SwiftFormat/releases/download/0.64.8/swiftformat_linux.zip`으로 내려받아 `$RUNNER_TEMP`에 압축을 푼다. 압축 안의 파일 이름은 `swiftformat_linux`다.
      - `SWIFTFORMAT=$RUNNER_TEMP/swiftformat_linux .github/scripts/check-format.sh "${{ github.event.pull_request.base.sha }}"`
    - `test` (`runs-on: xcode-27`, `timeout-minutes: 90`, `needs`·`if`는 `format`과 같다)
      1. checkout을 한다.
      2. `./.github/actions/setup`을 `app-secrets: ${{ secrets.APP_SECRETS }}`로 부른다.
      3. `xcodebuild $XCODEBUILD build-for-testing -destination "$DESTINATION"`
      4. Unit: `xcodebuild $XCODEBUILD $TEST_OPTIONS test-without-building -destination "$DESTINATION" -testPlan Unit -resultBundlePath results/Unit.xcresult`
      5. Integration: 4와 같고 `-testPlan Integration`, `results/Integration.xcresult`
      6. UI: 4와 같고 `-only-testing:DanogotchiUITests -retry-tests-on-failure -test-iterations 2`, `results/UI.xcresult`
      7. `if: failure()`일 때 `actions/upload-artifact@v7`로 `results/`를 올린다. 이름은 `xcresult-${{ github.job }}`이다.
  - 확인: `actionlint`가 오류를 내지 않는다. 설치되어 있지 않으면 `brew install actionlint`로 설치한다.

- [x] **5. main PR·main push 워크플로로 바꾸고 기존 CI를 지운다** (R1, R2, R10, A4~A7)
  - `.github/workflows/ci-main-pr.yml`: `name: CI (main PR)`, 트리거는 `on.pull_request.branches: [main]`이다. `concurrency`, `env`, `changes`, `format`은 4단계와 같다.
    - `DESTINATION`의 기기는 `iPhone 17e`로 바꾼다.
    - `test` (`timeout-minutes: 120`): 4단계와 같다. 다만 6번 UI를 두 번 돌린다.
      - `iPhone 17e`: `results/UI-iPhone17e.xcresult`
      - `iPhone 18 Pro Max`: `-destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.2'`, `results/UI-iPhone18ProMax.xcresult`
      - job id는 `test`로 둔다. main ruleset의 필수 체크 이름이다.
    - `live` (`xcode-27`, `timeout-minutes: 60`, `needs`·`if`는 `format`과 같다)
      1. checkout을 하고 setup action을 부른 뒤 `build-for-testing`을 한다.
      2. `TEST_RUNNER_LIVE_TESTS=1 xcodebuild $XCODEBUILD $TEST_OPTIONS test-without-building -destination "$DESTINATION"`에 아래 `-only-testing`을 붙인다.
         - `DanogotchiTests/DefaultWeatherRepositoryLiveTests`
         - `DanogotchiTests/DefaultSearchThemeRepositoryLiveTests`
         - `DanogotchiTests/FirestoreVocabBookRepositoryLiveTests`
         - `DanogotchiUITests/LiveSmokeUITests`
      3. 결과는 `-resultBundlePath results/Live.xcresult`로 남기고, 실패하면 xcresult를 올린다.
    - `release-build` (`xcode-27`, `timeout-minutes: 60`, `needs`·`if`는 `format`과 같다)
      - checkout과 setup action 뒤에 아래 명령을 실행한다.

        ```sh
        xcodebuild -project Danogotchi.xcodeproj -scheme Danogotchi -configuration Release \
          -destination 'generic/platform=iOS' -skipMacroValidation -skipPackagePluginValidation -quiet \
          CODE_SIGNING_ALLOWED=NO build
        ```

  - `.github/workflows/ci-main-push.yml`: `name: CI (main push)`, 트리거는 `on.push.branches: [main]`이다. `concurrency`, `env`, `changes`는 위와 같다.
    - `unit` (`xcode-27`, `timeout-minutes: 60`): checkout과 setup action 뒤에 `xcodebuild $XCODEBUILD $TEST_OPTIONS test -destination "$DESTINATION" -testPlan Unit -resultBundlePath results/Unit.xcresult`를 실행한다. 실패하면 xcresult를 올린다.
    - `release-build`: `ci-main-pr.yml`과 같다.
  - `.github/workflows/ci.yml`을 지운다.
  - `fastlane/Fastfile`: CI 블록 주석과 `lane :test`를 지운다. `SKIP_VALIDATION`은 `release`가 쓰므로 남긴다.
  - `docs/rules/test-types.md` 3행의 "CI(`ci.yml`, `release.yml`)"를 "CI(`ci-develop-pr.yml`, `ci-main-pr.yml`, `ci-main-push.yml`, `release.yml`)"로 바꾼다.
  - 확인:
    - `actionlint`가 오류를 내지 않는다.
    - `git grep -n "fastlane test\|lane :test"`에는 `README.md`만 나온다. spec 밖의 일로 남겨 둔 것이다.

- [x] **6. 배포 전에 태그 커밋의 CI를 확인한다** (R7, R9, A8~A10). ⚠️ 시작 전에 확인받는다.
  - `release.yml`에 아래 job을 `testflight` 앞에 추가한다.

    ```yaml
    ci-check:
      runs-on: ubuntu-latest
      timeout-minutes: 70
      permissions:
        contents: read
        actions: read
      steps:
        - uses: actions/checkout@v6
        - name: 태그 커밋의 main push CI 통과 확인
          env:
            GH_TOKEN: ${{ github.token }}
          run: .github/scripts/wait-for-ci.sh ci-main-push.yml "$GITHUB_SHA"
    ```

  - `testflight`에서 바꾸는 것:
    - `needs: ci-check`를 추가한다.
    - `runs-on: xcode-27`로 바꾼다.
    - `setup-xcode`와 "Restore secrets" 단계를 `./.github/actions/setup` 호출(`app-secrets: ${{ secrets.APP_SECRETS }}`) 하나로 바꾼다. 위치는 "Verify tag commit is on main" 뒤다.
    - 나머지 단계(main 확인, Ruby, 배포, dSYM 보관)와 `concurrency`는 그대로 둔다.
  - 확인:
    - `actionlint`가 오류를 내지 않는다.
    - `git diff`에서 `testflight`의 배포 단계와 env가 바뀌지 않았다.

- [x] **7. Release 빌드 명령을 로컬에서 확인한다** (A4, A7). ⚠️ 실행 전에 확인받는다.
  - 5단계의 `release-build` 명령을 로컬에서 그대로 실행한다. `BUILD SUCCEEDED`가 나와야 한다.
  - Release 구성이라 Crashlytics 스크립트가 이 빌드의 dSYM을 올린다(spec 우려사항). 그래서 실행하기 전에 확인받는다. 사용자가 원하지 않으면 건너뛰고 v2.5.0 main PR에서 처음 확인한다.

- [x] **8. develop PR을 올리고 CI를 확인한다** (A1). ⚠️ push와 PR 생성 전에 확인받는다.
  - `ci/pipeline`을 push하고 `develop/v2.5.0`으로 PR을 만든다. 본문은 문제, 결과 동작, 검증 순서로 쓴다.
  - 확인: `ci-develop-pr.yml`이 돈다.
    - `changes`가 `code=true`다. `.github/`와 플랜 파일이 바뀌었기 때문이다.
    - `format`은 바뀐 Swift 파일이 없어 통과한다.
    - `test`의 Unit, Integration, UI 단계가 모두 통과한다.
  - 각 단계에 걸린 시간을 PR 본문에 적는다. 다음 작업(CI 속도 측정)의 기준값이다.
  - PR 링크와 결과를 사용자에게 전달한다. 머지는 사용자가 한다.

## 위험 (Risks)

- **6단계 `release.yml`이 가장 위험하다.** 출시 태그 전에는 실행해 볼 수 없다.
  - 스크립트는 실패하면 배포하지 않는 쪽으로 끝난다. 3단계에서 세 경우를 로컬로 확인한다.
  - `needs: ci-check`가 빠지면 확인 없이 배포되므로 diff로 다시 본다.
  - 출시 때 `ci-check`가 잘못 동작하면 `main`에서 브랜치를 만들어 고치고 `main`으로 PR을 보낸 뒤 태그를 다시 찍는다.
- **러너 이미지가 다를 수 있다.** iPhone 17e와 iPhone 18 Pro Max 시뮬레이터는 runner-images 문서로만 확인했다. 8단계 run은 iPhone 17만 검증한다.
  - 미리 확인하려면 draft PR(`ci/pipeline` → `main`)을 열 수 있다(spec Ask first).
  - 열지 않으면 v2.5.0 main PR에서 처음 확인한다.
- **UI 전체가 90분 안에 끝나지 않을 수 있다.** 8단계 run에서 시간이 넘으면 `timeout-minutes`를 늘리고 "계획 변경 기록"에 적는다. 줄이는 일은 다음 작업에서 한다.
- **플랜의 클래스 이름이 틀리면 그 테스트가 조용히 사라진다.** 1단계에서 테스트 수 합계와 Integration 스위트 목록으로 막는다.
- **composite action에 secret을 넘기지 않으면 빌드가 실패한다.** 이때 `Secrets.xcconfig`가 없다는 빌드 오류가 나므로, 실패가 바로 보인다.
- **`-quiet` 때문에 로그에 진행 상황이 거의 없다.** 실패 문구는 xcresult artifact로 확인한다(R8).

## 선택하지 않은 방법 (Alternatives not chosen)

- **스크립트를 YAML 안에 인라인으로 쓰기:** 로컬에서 실행해 확인할 수 없다.
- **main PR의 UI 기기를 `strategy.matrix` job으로 나누기:** 기기마다 빌드(약 30분)를 다시 한다. 한 job 안에서 빌드 1회로 두 기기를 차례로 돌린다.
- **빌드 산출물을 artifact로 넘겨 job끼리 함께 쓰기:** 다음 작업(CI 속도)에서 캐시와 함께 다룬다.
- **`-derivedDataPath` 지정:** 빌드와 테스트가 같은 job 안에 있어 기본 경로로 충분하다.
- **`gh run watch`로 기다리기:** 실행이 아직 만들어지지 않은 경우를 처리하지 못하고, 대기 제한도 없다.
- **xcbeautify로 로그 정리:** 도구가 하나 더 늘어난다. `-quiet`와 xcresult로 충분하다.
- **Format 검사에서 `git diff "$BASE"...HEAD`(커밋끼리 비교) 쓰기:** CI 결과는 같지만, 로컬에서 커밋 전 변경을 확인할 수 없다.

## 증명 (Proof)

- 1단계: 로컬에서 Unit·Integration·All이 통과하고, Unit과 Integration의 테스트 수 합이 All과 같다. Integration 스위트는 15개 클래스와 정확히 같다 (A11).
- 2단계: `check-format.sh`가 바뀐 파일 없음, 통과, 실패, main 대비 177개 경우를 예상대로 처리한다 (A3).
- 3단계: `wait-for-ci.sh`가 성공, 취소, 실행 없음 경우를 예상대로 처리한다 (A8, A9).
- 4~6단계: `actionlint`가 오류를 내지 않는다.
- 7단계: 로컬 Release 빌드가 성공한다(승인한 경우).
- 8단계: 이 PR의 `ci-develop-pr.yml`에서 `format`과 `test`(Unit·Integration·UI)가 통과한다 (A1). PR 링크와 단계별 시간을 남긴다.
- 이번 작업에서 실제로 돌려 볼 수 없는 것:
  - A2(문서만 바뀐 PR)는 다음 문서 전용 develop PR에서 확인한다.
  - A4~A10은 v2.5.0 출시 PR, 병합, 태그에서 확인한다.

## 계획 변경 기록 (Deviations)
- 2026-12-09, 4단계: actionlint는 `-ignore 'label "xcode-27" is unknown' -ignore SC2086`을 붙여 실행한다.
  - 이유: actionlint 1.7.12는 `xcode-27` 라벨을 모른다. 이 라벨은 runner-images 문서에서 확인했다.
  - 이유: SC2086은 공통 인자를 일부러 따옴표 없이 펼쳐 쓴 곳이라 알림이 뜬다. 이 방식은 plan의 "공통 xcodebuild 인자"에서 정했다.
  - 다른 오류는 그대로 검사한다.
- 2026-12-09, 8단계: UI·Live 단계는 테스트 시간 제한을 60초 대신 180초로 둔다(`UI_TEST_OPTIONS`). Unit·Integration은 60초 그대로다.
  - 이유: 첫 CI 실행(run 48258002745)에서 UI 테스트 6개(CalendarUITests 4개, QuizFlowUITests 2개)가 재시도까지 60초 제한에 걸려 실패했다.
  - CI에서는 앱 실행에만 중간값 10초, 최대 51초가 걸렸고, 통과한 테스트도 최대 56초였다. 진행 기록상 멈춘 것이 아니라 느렸다.
- 2026-12-10, 8단계: 시뮬레이터 테스트 전에 `.github/scripts/boot-simulator.sh`로 시뮬레이터를 미리 부팅하고 부팅이 끝날 때까지 기다린다(`simctl bootstatus -b`).
  - 적용: develop PR·main PR의 `test`, main PR의 `live`, main push의 `unit` job은 빌드 전에, main PR의 두 번째 기기(iPhone 18 Pro Max)는 그 UI 단계 직전에 부팅한다.
  - 이유: run 48462584429에서 Unit이 "The test runner hung before establishing connection."으로 실패했다. 테스트는 하나도 실행되지 않았다.
  - 첨부 spindump상 앱 메인 스레드가 시작 중 `StudyReminderUseCase.refresh()`의 `UNUserNotificationCenter.removePendingNotificationRequests` 동기 XPC에서 5분 넘게 멈췄다. 시뮬레이터는 6초 만에 Booted로 보였지만 시스템 서비스는 아직 준비되지 않았다.
  - `SystemSpeechSynthesizerTests`가 음성 조회에서 멈춘 것(PR #27로 수정)과 같은 종류의 문제다.

import ProjectDescription
import ProjectDescriptionHelpers

let deploymentTargets: DeploymentTargets = .iOS("17.0")
let swiftLint: TargetDependency = .package(product: "SwiftLintBuildToolPlugin", type: .plugin)

/// 앱 스킴, run은 앱을 실행할 때 쓰는 구성
func appScheme(_ name: String, run: ConfigurationName, test: TestAction) -> Scheme {
    .scheme(
        name: name,
        buildAction: .buildAction(targets: ["Danogotchi"]),
        testAction: test,
        runAction: .runAction(configuration: run, executable: "Danogotchi"),
        archiveAction: .archiveAction(configuration: .release),
        profileAction: .profileAction(configuration: .release, executable: "Danogotchi"),
        analyzeAction: .analyzeAction(configuration: .debug)
    )
}

let project = Project(
    name: "Danogotchi",
    options: .options(
        automaticSchemesOptions: .disabled,
        defaultKnownRegions: ["Base", "ko", "ja"],
        developmentRegion: "ko"
    ),
    packages: [
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "12.4.0"),
        .package(
            url: "https://github.com/pointfreeco/swift-composable-architecture",
            from: "1.27.1",
            traits: ["ComposableArchitecture2Deprecations"]
        ),
        .package(url: "https://github.com/SimplyDanny/SwiftLintPlugins", from: "0.65.1"),
        .package(url: "https://github.com/amplitude/Amplitude-Swift", from: "1.20.2")
    ],
    settings: BuildSettings.project,
    targets: [
        .target(
            name: "Danogotchi",
            destinations: [.iPhone],
            product: .app,
            bundleId: "com.maekie.Danogotchi$(APP_BUNDLE_ID_SUFFIX)",
            deploymentTargets: deploymentTargets,
            infoPlist: .file(path: "Danogotchi/Info.plist"),
            buildableFolders: [
                .folder("Danogotchi", exceptions: .exceptions([
                    .exception(excluded: [
                        "App/Secret/Firebase/Debug/GoogleService-Info.plist",
                        "App/Secret/Firebase/Release/GoogleService-Info.plist",
                        "App/Secret/Secrets.xcconfig",
                        "Info.plist"
                    ])
                ]))
            ],
            scripts: [
                .post(
                    script: #"""
                    
                    set -eu
                    set -x
                    
                    case "${CONFIGURATION}" in
                      *Debug*)  SRC="${PROJECT_DIR}/${PROJECT_NAME}/App/Secret/Firebase/Debug/GoogleService-Info.plist" ;;
                      *)        SRC="${PROJECT_DIR}/${PROJECT_NAME}/App/Secret/Firebase/Release/GoogleService-Info.plist" ;;
                    esac
                    
                    if [ ! -r "$SRC" ]; then
                      echo "Source not readable: $SRC"
                      exit 2
                    fi
                    
                    DEST="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"
                    mkdir -p "$(dirname "$DEST")"
                    cp -f "$SRC" "$DEST"
                    echo "Using: $SRC"
                    echo "Placed: $DEST"
                    
                    """#,
                    name: "Copy Firebase Config",
                    inputPaths: [
                        "$(PROJECT_DIR)/Danogotchi/App/Secret/Firebase/Debug/GoogleService-Info.plist",
                        "$(PROJECT_DIR)/Danogotchi/App/Secret/Firebase/Release/GoogleService-Info.plist"
                    ],
                    outputPaths: ["$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist"]
                ),
                .post(
                    script: #"""
                    "${BUILD_DIR%Build/*}"/SourcePackages/checkouts/firebase-ios-sdk/Crashlytics/run \
                      -gsp "${PROJECT_DIR}/Danogotchi/App/Secret/Firebase/${CONFIGURATION}/GoogleService-Info.plist"
                    
                    """#,
                    name: "Upload Crashlytics dSYM",
                    inputPaths: [
                        "$(SRCROOT)/Danogotchi/App/Secret/Firebase/$(CONFIGURATION)/GoogleService-Info.plist",
                        "${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}"
                    ],
                    outputPaths: ["$(DERIVED_FILE_DIR)/crashlytics-upload.stamp"]
                )
            ],
            dependencies: [
                .package(product: "AmplitudeSwift"),
                .package(product: "ComposableArchitecture"),
                .package(product: "FirebaseAnalyticsCore"),
                .package(product: "FirebaseCrashlytics"),
                .package(product: "FirebaseFirestore"),
                .package(product: "FirebaseMessaging"),
                .package(product: "FirebaseRemoteConfig"),
                swiftLint
            ],
            settings: BuildSettings.app
        ),
        .target(
            name: "DanogotchiTests",
            destinations: [.iPhone, .iPad],
            product: .unitTests,
            bundleId: "personal.DanogotchiTests",
            deploymentTargets: deploymentTargets,
            infoPlist: nil,
            buildableFolders: ["DanogotchiTests"],
            dependencies: [.target(name: "Danogotchi"), swiftLint],
            settings: BuildSettings.unitTests
        ),
        .target(
            name: "DanogotchiUITests",
            destinations: [.iPhone, .iPad],
            product: .uiTests,
            bundleId: "com.maekie.DanogotchiUITests",
            deploymentTargets: deploymentTargets,
            infoPlist: nil,
            buildableFolders: ["DanogotchiUITests"],
            dependencies: [.target(name: "Danogotchi"), swiftLint],
            settings: BuildSettings.uiTests
        )
    ],
    schemes: [
        appScheme(
            "Danogotchi",
            run: .release,
            test: .targets(
                [
                    .testableTarget(target: "DanogotchiTests", parallelization: .enabled),
                    .testableTarget(target: "DanogotchiUITests", parallelization: .enabled)
                ],
                options: .options(language: "ko", region: "KR")
            )
        ),
        appScheme(
            "Danogotchi-dev",
            run: .debug,
            test: .testPlans(["AllTests.xctestplan", "Smoke.xctestplan", "Unit.xctestplan", "Integration.xctestplan"])
        )
    ],
    resourceSynthesizers: []
)

import ProjectDescription
import ProjectDescriptionHelpers

let deploymentTargets: DeploymentTargets = .iOS("17.0")
let swiftLint: TargetDependency = .package(product: "SwiftLintBuildToolPlugin", type: .plugin)

/// 모듈, 폴더를 적지 않으면 이름이 같은 폴더를 통째로 넣음, 리소스가 있으면 하위 폴더를 하나씩 적음
func module(
    _ name: String, folders: [String]? = nil, _ dependencies: [TargetDependency] = [], settings: Settings = BuildSettings.module
) -> Target {
    .target(
        name: name,
        destinations: [.iPhone],
        product: .staticFramework,
        bundleId: "com.maekie.Danogotchi.\(name)",
        deploymentTargets: deploymentTargets,
        infoPlist: nil,
        buildableFolders: (folders ?? [name]).map { .folder("Danogotchi/\($0)") },
        dependencies: dependencies + [swiftLint],
        settings: settings
    )
}

/// 화면 묶음 모듈, 모든 묶음이 함께 쓰는 모듈에 그 묶음만 쓰는 모듈을 더함
func featureModule(_ name: String, _ dependencies: [TargetDependency] = []) -> Target {
    module(name, folders: ["Feature/\(name)"], dependencies + [
        .target(name: "DesignSystem"),
        .target(name: "Domain"),
        .target(name: "DomainTesting"),
        .target(name: "FeatureSupport"),
        .target(name: "Util"),
        .package(product: "ComposableArchitecture")
    ])
}

/// 앱을 띄우지 않는 모듈 테스트
func moduleTests(_ name: String, folders: [String], _ dependencies: [TargetDependency]) -> Target {
    .target(
        name: "\(name)Tests",
        destinations: [.iPhone],
        product: .unitTests,
        bundleId: "com.maekie.Danogotchi.\(name)Tests",
        deploymentTargets: deploymentTargets,
        infoPlist: nil,
        buildableFolders: folders.map { .folder("DanogotchiTests/\($0)") },
        dependencies: dependencies + [swiftLint],
        settings: BuildSettings.moduleTests
    )
}

/// 모듈 스킴, 앱을 빌드하지 않고 그 모듈의 테스트만 실행, 커버리지는 앱 스킴과 맞춤(다르면 오갈 때마다 다시 컴파일함)
func moduleScheme(_ name: String, skippedTests: [String] = []) -> Scheme {
    .scheme(
        name: name,
        buildAction: .buildAction(targets: ["\(name)Tests"]),
        testAction: .targets(
            ["\(name)Tests"],
            options: .options(language: "ko", region: "KR", coverage: true),
            skippedTests: skippedTests
        )
    )
}

/// 앱 스킴, run은 앱을 실행할 때 쓰는 구성
func appScheme(_ name: String, run: ConfigurationName) -> Scheme {
    .scheme(
        name: name,
        buildAction: .buildAction(targets: ["Danogotchi"]),
        testAction: .testPlans(["AllTests.xctestplan", "Smoke.xctestplan", "Unit.xctestplan", "Integration.xctestplan"]),
        runAction: .runAction(configuration: run)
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
        .package(url: "https://github.com/amplitude/Amplitude-Swift", from: "1.20.2"),
        .package(url: "https://github.com/pointfreeco/swift-concurrency-extras", from: "1.4.1"),
        .package(url: "https://github.com/pointfreeco/swift-issue-reporting", from: "2.1.2")
    ],
    settings: BuildSettings.project,
    targets: [
        module("Domain", settings: BuildSettings.extensionSafeModule),
        module("Util", settings: BuildSettings.extensionSafeModule),
        module("Core", [.target(name: "Util")], settings: BuildSettings.extensionSafeModule),
        module("Data", folders: ["Data/Analytics", "Data/Device", "Data/Local", "Data/Remote", "Data/Repositories"], [
            .target(name: "Core"),
            .target(name: "Domain"),
            .target(name: "Util")
        ], settings: BuildSettings.extensionSafeModule),
        module("DesignSystem", folders: ["DesignSystem/Colors", "DesignSystem/Components", "DesignSystem/Sprites", "DesignSystem/Tokens"], [
            .target(name: "Domain"),
            .target(name: "Util")
        ]),
        module("FeatureSupport", folders: ["Feature/FeatureSupport"], [.package(product: "ComposableArchitecture")]),
        featureModule("FeatureLibrary"),
        featureModule("FeatureQuiz"),
        featureModule("FeatureSetup"),
        featureModule("FeatureStudyStats"),
        featureModule("FeatureMain", [
            .target(name: "FeatureLibrary"),
            .target(name: "FeatureQuiz"),
            .target(name: "FeatureSetup"),
            .target(name: "FeatureStudyStats")
        ]),
        module("Vendor", [
            .target(name: "Domain"),
            .target(name: "Util"),
            .package(product: "AmplitudeSwift"),
            .package(product: "FirebaseCrashlytics"),
            .package(product: "FirebaseFirestore")
        ]),
        module("DomainTesting", [
            .target(name: "Domain"),
            .package(product: "ConcurrencyExtras"),
            .package(product: "IssueReporting")
        ]),
        .target(
            name: "Danogotchi",
            destinations: [.iPhone],
            product: .app,
            bundleId: "com.maekie.Danogotchi$(APP_BUNDLE_ID_SUFFIX)",
            deploymentTargets: deploymentTargets,
            infoPlist: .file(path: "Danogotchi/Info.plist"),
            buildableFolders: [
                .folder("Danogotchi/App", exceptions: .exceptions([
                    .exception(excluded: [
                        "Secret/Firebase/Debug/GoogleService-Info.plist",
                        "Secret/Firebase/Release/GoogleService-Info.plist",
                        "Secret/Secrets.xcconfig"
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
                .target(name: "Core"),
                .target(name: "Data"),
                .target(name: "DesignSystem"),
                .target(name: "Domain"),
                .target(name: "DomainTesting"),
                .target(name: "FeatureLibrary"),
                .target(name: "FeatureMain"),
                .target(name: "FeatureQuiz"),
                .target(name: "FeatureSetup"),
                .target(name: "FeatureStudyStats"),
                .target(name: "Util"),
                .target(name: "Vendor"),
                .package(product: "ComposableArchitecture"),
                .package(product: "FirebaseAnalyticsCore"),
                .package(product: "FirebaseFirestore"),
                .package(product: "FirebaseMessaging"),
                .package(product: "FirebaseRemoteConfig"),
                swiftLint
            ],
            settings: BuildSettings.app
        ),
        .target(
            name: "DanogotchiPreviews",
            destinations: [.iPhone],
            product: .app,
            bundleId: "com.maekie.Danogotchi.Previews",
            deploymentTargets: deploymentTargets,
            infoPlist: .extendingDefault(with: [
                "UIAppFonts": ["PretendardJP-Regular.otf", "PretendardJP-Medium.otf", "PretendardJP-SemiBold.otf", "PretendardJP-Bold.otf"]
            ]),
            resources: ["Danogotchi/App/Fonts/**", "Danogotchi/App/Assets.xcassets", "Danogotchi/App/Localizable.xcstrings"],
            buildableFolders: ["DanogotchiPreviews"],
            dependencies: [.target(name: "FeatureMain", status: .none)],
            settings: BuildSettings.module
        ),
        moduleTests("Domain", folders: ["Domain", "Support/Base", "Support/Domain"], [
            .target(name: "Domain"),
            .target(name: "DomainTesting"),
            .package(product: "ConcurrencyExtras")
        ]),
        moduleTests("Data", folders: ["Data", "Support/Base", "Support/Core", "Support/Data", "Support/Domain"], [
            .target(name: "Core"),
            .target(name: "Data"),
            .target(name: "Domain"),
            .target(name: "DomainTesting"),
            .target(name: "Util"),
            .package(product: "ConcurrencyExtras")
        ]),
        moduleTests("Feature", folders: ["Feature", "Support/Base", "Support/Domain", "Support/Feature"], [
            .target(name: "DesignSystem"),
            .target(name: "Domain"),
            .target(name: "DomainTesting"),
            .target(name: "FeatureLibrary"),
            .target(name: "FeatureMain"),
            .target(name: "FeatureQuiz"),
            .target(name: "FeatureSetup"),
            .target(name: "FeatureStudyStats"),
            .target(name: "FeatureSupport"),
            .package(product: "ComposableArchitecture"),
            .package(product: "ConcurrencyExtras")
        ]),
        .target(
            name: "DanogotchiTests",
            destinations: [.iPhone, .iPad],
            product: .unitTests,
            bundleId: "personal.DanogotchiTests",
            deploymentTargets: deploymentTargets,
            infoPlist: nil,
            buildableFolders: [
                "DanogotchiTests/App",
                "DanogotchiTests/Support/Base",
                "DanogotchiTests/Support/Core",
                "DanogotchiTests/Support/Domain"
            ],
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
        appScheme("Danogotchi", run: .release),
        appScheme("Danogotchi-dev", run: .debug),
        .scheme(
            name: "Previews",
            buildAction: .buildAction(targets: ["DanogotchiPreviews"]),
            runAction: .runAction(configuration: .debug, executable: "DanogotchiPreviews")
        ),
        moduleScheme("Domain"),
        moduleScheme("Data", skippedTests: ["ImagePipelineMeasurementTests"]),
        moduleScheme("Feature")
    ],
    resourceSynthesizers: [.assets()]
)

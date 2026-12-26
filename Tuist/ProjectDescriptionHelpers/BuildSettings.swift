import ProjectDescription

/// 빌드 설정 값, Tuist 기본값을 쓰지 않으므로 여기에 적은 것만 적용됨
public enum BuildSettings {
    private static let secrets: Path = "Danogotchi/App/Secret/Secrets.xcconfig"

    public static let project = settings(
        base: [
            "ALWAYS_SEARCH_USER_PATHS": "NO",
            "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
            "CLANG_ANALYZER_LOCALIZABILITY_NONLOCALIZED": "YES",
            "CLANG_ANALYZER_NONNULL": "YES",
            "CLANG_ANALYZER_NUMBER_OBJECT_CONVERSION": "YES_AGGRESSIVE",
            "CLANG_CXX_LANGUAGE_STANDARD": "gnu++20",
            "CLANG_ENABLE_MODULES": "YES",
            "CLANG_ENABLE_OBJC_ARC": "YES",
            "CLANG_ENABLE_OBJC_WEAK": "YES",
            "CLANG_WARN_BLOCK_CAPTURE_AUTORELEASING": "YES",
            "CLANG_WARN_BOOL_CONVERSION": "YES",
            "CLANG_WARN_COMMA": "YES",
            "CLANG_WARN_CONSTANT_CONVERSION": "YES",
            "CLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS": "YES",
            "CLANG_WARN_DIRECT_OBJC_ISA_USAGE": "YES_ERROR",
            "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
            "CLANG_WARN_EMPTY_BODY": "YES",
            "CLANG_WARN_ENUM_CONVERSION": "YES",
            "CLANG_WARN_INFINITE_RECURSION": "YES",
            "CLANG_WARN_INT_CONVERSION": "YES",
            "CLANG_WARN_NON_LITERAL_NULL_CONVERSION": "YES",
            "CLANG_WARN_OBJC_IMPLICIT_RETAIN_SELF": "YES",
            "CLANG_WARN_OBJC_LITERAL_CONVERSION": "YES",
            "CLANG_WARN_OBJC_ROOT_CLASS": "YES_ERROR",
            "CLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER": "YES",
            "CLANG_WARN_RANGE_LOOP_ANALYSIS": "YES",
            "CLANG_WARN_STRICT_PROTOTYPES": "YES",
            "CLANG_WARN_SUSPICIOUS_MOVE": "YES",
            "CLANG_WARN_UNGUARDED_AVAILABILITY": "YES_AGGRESSIVE",
            "CLANG_WARN_UNREACHABLE_CODE": "YES",
            "CLANG_WARN__DUPLICATE_METHOD_MATCH": "YES",
            "COPY_PHASE_STRIP": "NO",
            "CURRENT_PROJECT_VERSION": "1",
            "ENABLE_STRICT_OBJC_MSGSEND": "YES",
            "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
            "GCC_C_LANGUAGE_STANDARD": "gnu17",
            "GCC_NO_COMMON_BLOCKS": "YES",
            "GCC_WARN_64_TO_32_BIT_CONVERSION": "YES",
            "GCC_WARN_ABOUT_RETURN_TYPE": "YES_ERROR",
            "GCC_WARN_UNDECLARED_SELECTOR": "YES",
            "GCC_WARN_UNINITIALIZED_AUTOS": "YES_AGGRESSIVE",
            "GCC_WARN_UNUSED_FUNCTION": "YES",
            "GCC_WARN_UNUSED_VARIABLE": "YES",
            "GENERATE_INFOPLIST_FILE": "YES",
            "LOCALIZATION_PREFERS_STRING_CATALOGS": "YES",
            "MTL_FAST_MATH": "YES",
            "PRODUCT_NAME": "$(TARGET_NAME)",
            "SDKROOT": "iphoneos",
            "STRING_CATALOG_GENERATE_SYMBOLS": "NO",
            "SWIFT_APPROACHABLE_CONCURRENCY": "YES",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
            "SWIFT_VERSION": "6.0"
        ],
        debug: [
            "APP_BUNDLE_ID_SUFFIX": ".dev",
            "APP_DISPLAY_NAME": "단어고치[DEV]",
            "DEBUG_INFORMATION_FORMAT": "dwarf",
            "ENABLE_TESTABILITY": "YES",
            "GCC_DYNAMIC_NO_PIC": "NO",
            "GCC_OPTIMIZATION_LEVEL": "0",
            "GCC_PREPROCESSOR_DEFINITIONS": ["DEBUG=1", "$(inherited)"],
            "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
            "ONLY_ACTIVE_ARCH": "YES",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG $(inherited)",
            "SWIFT_OPTIMIZATION_LEVEL": "-Onone"
        ],
        release: [
            "APP_BUNDLE_ID_SUFFIX": "",
            "APP_DISPLAY_NAME": "단어고치",
            "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
            "ENABLE_NS_ASSERTIONS": "NO",
            "MTL_ENABLE_DEBUG_INFO": "NO",
            "SWIFT_COMPILATION_MODE": "wholemodule",
            "VALIDATE_PRODUCT": "YES"
        ],
        xcconfig: secrets
    )

    public static let module = settings(base: framework)

    public static let extensionSafeModule = settings(base: framework.merging(["APPLICATION_EXTENSION_API_ONLY": "YES"]))

    public static let designSystem = settings(base: framework.merging(["ASSETCATALOG_COMPILER_GENERATE_ASSET_SYMBOLS": "NO"]))

    public static let app = settings(
        base: [
            "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
            "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "AccentColor",
            "DIAGNOSE_MISSING_TARGET_DEPENDENCIES": "YES_ERROR",
            "INFOPLIST_KEY_LSApplicationCategoryType": "public.app-category.lifestyle",
            "INFOPLIST_KEY_NSLocationWhenInUseUsageDescription": "현재 위치의 날씨를 보여주기 위해 위치 정보를 사용합니다.",
            "INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents": "YES",
            "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait",
            "INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone": "",
            "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
            "MARKETING_VERSION": "2.2.0",
            "OTHER_LDFLAGS": "-Objc",
            "UNSPLASH_BASE_URL": "api.unsplash.com/"
        ],
        debug: [
            "CODE_SIGN_ENTITLEMENTS": "Danogotchi/DanogotchiDebug.entitlements",
            "CODE_SIGN_STYLE": "Automatic",
            "DEVELOPMENT_TEAM": "HVS8D6M24R",
            "INFOPLIST_KEY_CFBundleDisplayName": "단어고치[DEV]"
        ],
        release: [
            "CODE_SIGN_ENTITLEMENTS": "Danogotchi/DanogotchiRelease.entitlements",
            "CODE_SIGN_IDENTITY": "Apple Development",
            "CODE_SIGN_IDENTITY[sdk=iphoneos*]": "iPhone Distribution",
            "CODE_SIGN_STYLE": "Manual",
            "DEVELOPMENT_TEAM": "",
            "DEVELOPMENT_TEAM[sdk=iphoneos*]": "HVS8D6M24R",
            "INFOPLIST_KEY_CFBundleDisplayName": "단어고치",
            "INFOPLIST_KEY_CFBundleDisplayName[sdk=*]": "$(APP_DISPLAY_NAME)",
            "PROVISIONING_PROFILE_SPECIFIER": "",
            "PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]": "match AppStore com.maekie.Danogotchi"
        ],
        xcconfig: secrets
    )

    public static let unitTests = settings(base: tests.merging([
        "BUNDLE_LOADER": "$(TEST_HOST)",
        "DEVELOPMENT_TEAM": "DH5B8S4TKM",
        "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Danogotchi.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/Danogotchi"
    ]))

    public static let moduleTests = settings(base: tests)

    public static let uiTests = settings(base: tests.merging([
        "DEVELOPMENT_TEAM": "HVS8D6M24R",
        "TEST_TARGET_NAME": "Danogotchi"
    ]))

    private static let framework: SettingsDictionary = [
        "CODE_SIGNING_ALLOWED": "NO",
        "DIAGNOSE_MISSING_TARGET_DEPENDENCIES": "YES_ERROR",
        "SKIP_INSTALL": "YES"
    ]

    private static let tests: SettingsDictionary = [
        "CODE_SIGN_STYLE": "Automatic",
        "MARKETING_VERSION": "1.0",
        "SWIFT_EMIT_LOC_STRINGS": "NO",
        "SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY": "YES"
    ]

    private static func settings(
        base: SettingsDictionary, debug: SettingsDictionary = [:], release: SettingsDictionary = [:], xcconfig: Path? = nil
    ) -> Settings {
        .settings(
            base: base,
            configurations: [
                .debug(name: .debug, settings: debug, xcconfig: xcconfig),
                .release(name: .release, settings: release, xcconfig: xcconfig)
            ],
            defaultSettings: .none
        )
    }
}

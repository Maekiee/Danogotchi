import Testing

/// 테스트 플랜이 거르는 테스트 종류 — docs/rules/test-types.md
extension Tag {
    @Tag static var integration: Self
    @Tag static var live: Self
}

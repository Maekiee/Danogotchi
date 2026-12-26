#if DEBUG
    import Foundation

    /// 동작을 설정하지 않은 Mock의 메서드가 던지는 에러
    public struct UnimplementedError: Error {
        public init() {}
    }
#endif

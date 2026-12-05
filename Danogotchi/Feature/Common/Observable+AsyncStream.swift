import RxSwift

extension Observable {
    /// 구독마다 새 AsyncStream을 만들어 메인에서 방출
    static func onMain(_ make: @escaping () -> AsyncStream<Element>) -> Observable<Element> {
        deferred { make().asObservable() }.observe(on: MainScheduler.instance)
    }
}

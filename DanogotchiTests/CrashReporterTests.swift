import CoreData
@testable import Danogotchi
import Foundation
import Testing

final class CrashReporterTests {
    @Test func sanitizedDropsRequestURLAndKeepsAllowedKeys() throws {
        let secretURL = "https://api.example.test/weather?lat=37.5&lon=127.0&appid=SECRET"
        let urlError = URLError(.timedOut, userInfo: [
            NSURLErrorFailingURLStringErrorKey: secretURL,
            NSLocalizedDescriptionKey: "요청 \(secretURL) 시간 초과"
        ])

        let sanitized = CrashReporter.sanitized(NetworkError.transport(urlError))

        #expect(sanitized.domain == "danogotchi.network")
        #expect(sanitized.code == 2)
        #expect(sanitized.userInfo[CrashReporter.InfoKey.urlErrorCode] as? Int == URLError.timedOut.rawValue)
        #expect(sanitized.userInfo[CrashReporter.InfoKey.underlyingDomain] as? String == NSURLErrorDomain)
        #expect(sanitized.userInfo[CrashReporter.InfoKey.underlyingCode] as? Int == URLError.timedOut.rawValue)
        let underlying = try #require(sanitized.userInfo[NSUnderlyingErrorKey] as? NSError)
        #expect(underlying.userInfo.isEmpty, "원인 에러는 domain/code만 남긴다")
        // SDK는 값을 description째 보낸다 — 보내는 문자열 어디에도 URL이 없어야 한다
        for value in sanitized.userInfo.values {
            #expect(!String(describing: value).contains("SECRET"))
            #expect(!String(describing: value).contains("lat="))
        }
    }

    @Test func sanitizedDropsManagedObjectValuesButKeepsCoreDataCodes() {
        let error = NSError(domain: NSCocoaErrorDomain, code: NSValidationMissingMandatoryPropertyError, userInfo: [
            NSValidationObjectErrorKey: "<VocabEntity word=apple meaning=사과>",
            NSValidationKeyErrorKey: "meaning",
            NSSQLiteErrorDomain: 13
        ])

        let sanitized = CrashReporter.sanitized(error)

        #expect(sanitized.domain == NSCocoaErrorDomain)
        #expect(sanitized.code == NSValidationMissingMandatoryPropertyError)
        #expect(sanitized.userInfo[NSValidationObjectErrorKey] == nil)
        #expect(sanitized.userInfo[NSValidationKeyErrorKey] as? String == "meaning")
        #expect(sanitized.userInfo[NSSQLiteErrorDomain] as? Int == 13)
    }

    /// DB 준비 실패는 원인 쪽에 SQLite 코드가 있다 — 원인도 허용 키만 남기고 경로는 버린다
    @Test func sanitizedKeepsAllowedKeysOfUnderlyingError() throws {
        let storeError = NSError(domain: NSCocoaErrorDomain, code: NSPersistentStoreOpenError, userInfo: [
            NSSQLiteErrorDomain: 11,
            NSFilePathErrorKey: "/var/mobile/Containers/Data/Application/SECRET/Model.sqlite"
        ])

        let sanitized = CrashReporter.sanitized(DatabasePreparationError(stage: .loadStore, underlying: storeError))

        let underlying = try #require(sanitized.userInfo[NSUnderlyingErrorKey] as? NSError)
        #expect(underlying.userInfo[NSSQLiteErrorDomain] as? Int == 11)
        #expect(underlying.userInfo[NSFilePathErrorKey] == nil)
    }

    @Test func sanitizedKeepsDecodingKindAndPathWithoutValues() {
        let context = DecodingError.Context(
            codingPath: [StubKey("main"), StubKey("temp")], debugDescription: "found 'abc' instead of number"
        )

        let sanitized = CrashReporter.sanitized(NetworkError.decoding(.typeMismatch(Double.self, context)))

        #expect(sanitized.userInfo[CrashReporter.InfoKey.decodingKind] as? String == "typeMismatch")
        #expect(sanitized.userInfo[CrashReporter.InfoKey.codingPath] as? String == "main.temp")
        #expect(!sanitized.userInfo.values.contains { String(describing: $0).contains("abc") })
    }
}

private struct StubKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }
    init(_ value: String) { stringValue = value }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue _: Int) { nil }
}

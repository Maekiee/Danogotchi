# iOS 코드 규칙: Clean Architecture + TCA

## 개요

- 아키텍처: Clean Architecture + TCA, UI는 SwiftUI
- 이 문서는 SwiftLint 규칙, SwiftFormat 설정, `CLAUDE.md`의 규칙을 쓸 때 기준으로 삼는다.
- 규칙을 지키게 하는 방법
  - SwiftLint와 SwiftFormat으로 설정할 수 있는 규칙은 최대한 설정한다.
  - 도구로 설정하지 못하는 규칙은 `docs/rules/`에 적고, 매번 필요한 것만 `CLAUDE.md`에 적는다.
  - 코드 리뷰에서도 검사한다.
- 규칙 구분
  - **권장 패턴(P)**: 조사 결과에서 온 규칙
  - **안티 패턴(A)**: 하지 않는 규칙
  - **트레이드 오프 선택(D)**: 직접 결정한 규칙
  - **UseCase 권장(U)·안티 패턴(UA)**: UseCase 부분을 구체화한 규칙

---

## 권장 패턴

### 레이어와 의존성 방향

- **P1. 의존성은 `Presentation(Reducer/View) → Domain ← Data` 한 방향으로만 향한다**
  - 모듈마다 `Project.swift`에 적은 모듈만 import할 수 있다. 적지 않은 모듈을 import하면 빌드가 실패한다.
  - 컴파일러가 막지 못하는 것만 SwiftLint로 검사한다. 예를 들어 `Feature`는 `Domain`을 쓰므로, `Domain`의 저장소 프로토콜까지 쓰는 것은 린트가 막는다.
  - 모듈의 선언은 `internal`로 두고, 다른 모듈이 쓰는 것에만 `public`을 붙인다.
    - `public` struct와 `case`가 있는 enum에는 `Sendable`을 직접 적는다. 컴파일러는 `public`이 아닌 타입에만 자동으로 붙여 준다.
      - `View`, `ViewModifier`, `ButtonStyle`에는 적지 않는다. `@MainActor`라 이미 `Sendable`이다.
      - TCA의 `@Reducer` 타입과 `Action`, `Delegate`에는 적지 않는다. TCA가 요구하지 않는다. 대신 `public` Reducer의 `.run`에서 `self`를 잡으면 컴파일 오류가 나므로 필요한 값만 캡처한다(`tca-rules.md` 1-2).
    - 다른 모듈에서 만드는 struct에는 `public init`을 쓴다.
    - 앱 코드에 `@testable import`를 쓰지 않는다. Debug에서는 빌드되고 Release에서만 실패한다.
  - `@NSManaged`는 확장이 아니라 클래스 안에 쓴다. 확장은 Release 링크에서 빠질 수 있고, 그러면 정수 값이 오류 없이 잘못 읽힌다.
- **P2. Repository와 UseCase의 계약(protocol)은 Domain이 소유한다**
  - Repository 구현은 Data에 둔다. Firebase를 쓰는 구현(Firestore 단어장)만 Vendor에 둔다.
- **P3. Domain은 순수 Swift로 유지한다**
  - SwiftUI, Combine, SwiftData/CoreData, TCA, Dependencies를 import하지 않는다.
  - Entity는 `Sendable` 값 타입으로 만든다.

### 책임 분리

- **P4. 도메인 규칙은 Entity/UseCase에, Reducer에는 상태 전이와 Effect 흐름만 둔다**
- **P5. DTO → Domain 변환은 DTO가 있는 레이어 안에서 한다**
  - Repository 구현은 Domain 타입만 돌려준다.
  - 변환 코드는 DTO·Mapper 파일의 `toDomain`에 둔다.
  - Firestore의 DTO는 그 구현과 함께 Vendor에 둔다.
  - DTO에는 `public`을 붙이지 않는다. Data와 Vendor 밖에서 쓰면 컴파일이 실패한다.

### TCA 의존성

- **P6. Domain 계약 protocol은 `Sendable`을 상속한다**
  - UseCase와 Repository는 `DependencyValues`에 등록하지 않는다. `App/DI`가 생성자로 넘긴다.
- **P7. `DependencyKey` 채택과 `DependencyValues` 확장은 Domain 밖에 둔다**
- **P8. live 값은 앱 시작 때 `App/DI`에서 한 번에 설치한다**
  - Client에 `liveValue`를 두지 않는다.
  - `testValue`는 아무 동작도 설정하지 않은 `Self()`로 둔다.
  - 프리뷰는 `withDependencies`로 필요한 클로저를 넣는다.
  - 설치 누락은 `LiveClientsTests`가 검사한다.
- **P11. Reducer는 Feature Client를 거쳐 UseCase를 부른다**
  - Client는 `@DependencyClient` 구조체로 만든다.
- **P12. Client의 `live`는 전달만 한다**
  - 분기, 여러 호출의 순서, 값 조립을 넣지 않는다.
  - 디버그 로그(`AppLogger`, `CrashReporter.log`), 현재 시각·UUID·난수 생성기 주입, 결과에서 필드 하나 꺼내기는 허용한다.
  - 분석 이벤트는 여기서 보내지 않는다. UseCase가 `AnalyticsTracking`으로 보낸다.

### TCA와 SwiftUI

- **P9. TCA 1.x 최신 API만 쓴다**
  - `@Reducer`, `@ObservableState`, `@Dependency`
- **P10. Store의 State가 유일한 source of truth다**
  - 같은 값을 View의 `@State`로 복제하지 않는다.
  - 세부 규칙은 `docs/rules/swiftui-style.md`를 따른다.

---

## 안티 패턴

### 의존성 방향 위반

- **A1. Domain이 Data를 import하거나 구체 타입을 직접 생성하는 것**
- **A2. Repository 계약을 Data 구현 쪽이 소유하는 것**
- **A3. Reducer가 Repository를 직접 의존하는 것**

### 도메인 오염

- **A4. 도메인 모델에 프레임워크 의존성이 새는 것**
  - 예: SwiftData `@Model`, SwiftUI `Color`, Combine `@Published`, TCA·Dependencies 타입
- **A5. Reducer에서 JSON을 디코딩하거나 DTO를 State에 그대로 보관하는 것**
- **A6. 도메인 규칙이 Reducer에 박히거나, 같은 판단이 Reducer와 UseCase에 이중으로 있는 것**
  - 무엇이 도메인 규칙인지는 D5로 판단한다.

### 과한 구조

- **A8. 이름이 모호한 거대한 `Shared`/`Common` 모듈이나 폴더**
  - 폴더 이름은 하는 일로 붙인다.
  - 여러 곳이 쓰는 코드는 하는 일에 따라 둘 곳이 정해져 있다.
    - 여러 화면이 쓰는 뷰와 modifier, 환경 값: `DesignSystem/Components/`
    - Domain 타입의 표시 이름: `DesignSystem/Tokens/`
    - 알림(`AlertState+Notice`, `Duration+AlertDismissal`): `Feature/FeatureSupport/Alert/`
    - 화면 이동(`VisibleScreen`): `Feature/FeatureSupport/Navigation/`
  - `Core`와 `Util`은 레이어 이름이라 대상이 아니다.

### TCA 사용 실수

- **A10. 레거시 TCA API로 신규 코드를 쓰는 것**
  - 쓰지 않을 API 목록은 `tca-rules.md` 8-2를 따른다.
- **A11. 테스트 더블에서 `fatalError`나 `XCTFail`로 실패를 처리하는 것**
  - `fatalError`는 테스트와 Preview를 크래시시킨다.
  - `XCTFail`은 XCTest API라 Swift Testing에서 교체 경고가 나오고, 앱 타깃에서 쓸 수 없다.
  - 대신 `reportIssue`를 쓴다.

---

## 트레이드 오프 선택

### 아키텍처

- **D1. UseCase는 항상 만든다**
  - 단순 전달만 하는 경우에도 만든다.
  - UseCase에 둘 로직이면 Repository가 없어도 만든다.
  - Domain 프로토콜로 표현한 기기 기능(DB 준비, 발음 재생, 앱 정보 조회)도 UseCase로 감싼다.
  - Domain 프로토콜이 없는 시스템 호출(메일 전송 가능 여부, 화면 크기, 오류 보고)은 Client의 클로저로 둔다.
- **D2. DTO는 항상 분리한다**
- **D3. Domain 계약은 protocol로, Feature Client는 구조체로 표현한다**
- **D4. 네이밍은 Clean Architecture 용어를 쓴다**
  - `XxxRepository`, `XxxUseCase`
- **D5. 비즈니스 로직 경계는 아래 기준으로 나눈다**
  - **입력 검증:** 정책(예: 비밀번호 8자 이상)은 도메인, 화면 표시(예: 빨간 테두리)는 Reducer
  - **정렬·필터:** 정책으로 정한 순서는 도메인, 사용자가 고르는 정렬 토글은 Reducer
  - **캐시 만료:** 보통은 Data, 결제 금지 같은 정책이 걸리면 도메인
- **D15. 모듈은 레이어로 나누고, 화면은 흐름 묶음으로 나눈다**
  - 화면은 `Feature/` 아래 모듈 5개(`FeatureLibrary`, `FeatureQuiz`, `FeatureStudyStats`, `FeatureSetup`, `FeatureMain`)에 둔다. 새 화면은 그 화면을 띄우는 흐름의 모듈에 넣는다.
  - `FeatureMain`만 나머지 넷을 쓴다. 넷은 서로 쓰지 않는다.
  - 나누는 단위는 화면이 아니라 흐름이다. 서로 참조하거나 같은 화면을 띄우는 흐름은 한 모듈에 둔다. 예를 들어 온보딩과 설정은 배경 테마 화면을 함께 띄워서 `FeatureSetup`에 있다.
  - 여러 묶음이 함께 쓰는 TCA 코드는 `FeatureSupport`에 둔다. (A8)
  - 다른 모듈에는 흐름(`~FlowFeature`, `~FlowView`), Client, `AppView`만 공개한다. TCA에서는 부모의 State와 Action이 자식 것을 담으므로, 흐름이 담는 하위 화면의 State와 Action도 `public`이 된다.
  - `Domain`은 모든 레이어가 함께 쓰는 모듈 하나로 둔다. Feature마다 Interface 모듈을 만들지 않는다.

### 환경

- **D6. 최소 지원 iOS는 17.0이다**
- **D7. TCA는 최신 버전 중 안정 버전을 유지한다**

### 이름

- **D8. 구현과 테스트 더블의 이름은 접두어로 구분한다**
  - 예: `DefaultOrderRepository`, `MockOrderRepository`, `FakeOrderRepository`
- **D9. 실제 구현의 이름은 `Default`로 시작한다**
  - `Live`는 실제 API를 부르는 테스트(`*LiveTests`, `.live` 태그)에만 쓴다.

### 테스트 더블

- **D10. Mock 타입은 `#if DEBUG`로 감싼다**
  - `DomainTesting`이 앱에 링크되므로 이 조건이 Release 앱에서 Mock을 뺀다.
  - Mock, Fake, Entity의 예시 값(`.mock`)은 `Danogotchi/DomainTesting/`에 `#if DEBUG`로 둔다.
  - `DomainTesting`은 Domain과 테스트 지원 라이브러리(`IssueReporting`, `ConcurrencyExtras`)만 쓴다.
  - `DomainTesting`은 App, 테스트, `#Preview`에서만 쓴다.
- **D11. 테스트 더블은 protocol마다 closure 설정형 Mock 하나로 통일한다**
  - 메서드마다 `메서드명 + Handler` closure 프로퍼티를 둔다.
  - closure의 기본값은 `reportIssue`를 호출한 뒤 `UnimplementedError`를 던지는 것이다.
  - 던지지 않는 메서드는 `reportIssue`만 호출하고, 반환값이 있으면 빈 값(`[]`, `.finished`)을 돌려준다.
  - 아무것도 설정하지 않은 `MockXxx()`가 Unimplemented 역할을 하므로, Unimplemented 타입은 따로 만들지 않는다.
  - 상황별 Mock 타입도 만들지 않는다.
- **D12. Fake는 "저장 후 조회" 흐름을 테스트해야 하는 Repository에만 둔다**
  - Fake는 필요할 때만 새로 쓴다. 기본은 Mock이다.
  - Repository 자체의 테스트는 실제 구현을 인메모리 저장소에 올려 통합 테스트로 둔다.
- **D13. 각 계층은 바로 아래 의존성만 바꿔 테스트한다**
  - Reducer 테스트에서는 Client의 클로저를 바꾼다.
  - UseCase 테스트에서는 Repository를 Mock으로 바꾼다.
  - UseCase용 Mock은 만들지 않는다.
  - 계층 사이 연결은 소수의 통합 테스트로 보완한다.
- **D14. Spy는 생성 도구 없이 Mock 안에 직접 작성한다**
  - 호출 검증이 필요할 때만 호출 기록 프로퍼티를 추가한다.
  - 호출 기록은 `let saveCalls = LockIsolated<[Order]>([])`처럼 둔다. Mock이 struct라 `var`는 메서드 안에서 바꿀 수 없다.
  - Mockable, Spyable 같은 매크로 도구는 쓰지 않는다. 생성 도구가 필요해지면 Mockolo를 검토한다.

---

## UseCase 규칙

### 권장 사항

- **U1. UseCase 하나는 사용자 작업 하나만 담당한다**
  - 예: `FetchOrderUseCase`, `CancelOrderUseCase`를 따로 둔다.
  - 이름은 `동사 + 대상 + UseCase` 형태로 짓는다.
- **U2. 공개 메서드는 `execute(...)` 하나만 둔다**
  - 호출하는 쪽 모양이 모든 UseCase에서 같아진다.
- **U3. protocol과 Default 구현 모두 Domain에 둔다**
  - UseCase는 Repository protocol에만 의존하므로 Domain 안에서 완결된다.
  - 조립만 `App/DI`에서 한다. (P8)
- **U4. Repository는 `init`으로 주입받는다**
  - UseCase 안에서 `@Dependency`를 쓰면 Domain이 Dependencies를 import하게 되어 P3를 어긴다.
  - 조립은 `App/DI`에서 한다.
    - 예: `DefaultFetchOrderUseCase(repository: DefaultOrderRepository())`
- **U5. 상태를 갖지 않는 `Sendable` struct로 만든다**
  - 캐시나 가변 값은 Data 쪽에 둔다.
- **U6. 입력과 출력은 Entity나 도메인 타입만 쓴다**
  - DTO나 UI 타입은 들어오지도 나가지도 않는다.
- **U7. 던지는 에러는 도메인 에러로 정의한다**
  - 기술 실패(네트워크, 저장)는 공통 `DomainError`로 두고, 원래 에러를 함께 담는다.
    - 예: `DomainError.network(underlying: error)`
    - 담은 에러는 오류 보고에만 쓴다. 그래야 오프라인이나 권한 거부를 보고에서 걸러 낼 수 있다. 화면 분기나 문구에는 쓰지 않는다.
  - 업무 실패는 기능별 에러로 둔다.
    - 예: `TransferError.insufficientBalance`
  - Data 쪽 에러는 Repository 구현에서 `DomainError`로 바꾼다. HTTP 상태 코드 같은 Data 쪽 에러를 그대로 노출하지 않는다.
  - 업무 에러는 UseCase나 Entity에서 던진다.
  - 사용자 문구로 바꾸는 일은 Reducer에서 한다.
  - untyped throws를 쓴다. 빠짐없는 처리를 컴파일러로 강제해야 하면 typed throws와 `case common(DomainError)`를 검토한다.
- **U8. 객체 하나로 판단할 수 있는 규칙은 Entity에 묻고, UseCase는 흐름을 조율한다**
  - 예: `account.canTransfer(amount)`
- **U9. 다른 UseCase에 의존해도 된다**
  - 공통 로직을 재사용할 때 쓴다.
- **U10. Repository가 없는 UseCase도 같은 형태로 만든다**
  - protocol과 Default 구현을 똑같이 둔다.
- **U11. 시각, UUID, 난수는 밖에서 받는다**
  - UseCase와 Entity 안에서 `Date()`, `UUID()`, `shuffled()`를 직접 부르지 않는다. 테스트에서 결과를 고정할 수 없다.
  - UseCase는 인자나 `init`의 클로저로, Entity는 인자로 받는다. 실제 값은 `App/DI`나 Client의 `live`가 넣는다.

### 안티 패턴

- **UA1. 화면 관심사를 넣는 것**
  - 로딩 상태, 알럿 문구, 내비게이션, SwiftUI 타입
- **UA2. 데이터 접근 기술을 넣는 것**
  - `URLSession`, JSON 디코딩, DTO 매핑
- **UA3. TCA 타입을 알거나 반환하는 것**
  - `Reducer`의 State, Action, `Effect`
- **UA4. UseCase 안에서 `@Dependency`로 의존성을 꺼내는 것**
- **UA5. 여러 작업을 메서드로 묶은 거대 UseCase**
  - 예: `OrderUseCase`에 `fetch`, `cancel`, `refund`가 모두 있는 형태
- **UA6. Entity가 판단해야 할 규칙을 UseCase에 풀어 쓰는 것**
  - 같은 규칙이 여러 UseCase에 복사되는 원인이 된다.
- **UA7. 가변 상태나 캐시를 보관하는 것**

### UseCase에 들어가는 것

- **조회·저장 조율:** Repository를 호출하고, 여러 Repository의 결과를 합친다.
- **검증:** 요청 전에 정책을 확인한다.
  - 예: 잔액 확인, 비밀번호 정책
- **계산:** 여러 Entity의 값이 있어야 나오는 계산. Entity 하나로 되는 계산은 Entity에 둔다.
  - 예: 장바구니와 회원 등급으로 정하는 배송비
- **순서 제어:** 여러 단계를 정해진 순서로 실행한다.
  - 예: 세션 확인 → 결제 → 영수증 저장
- **공통 부수 효과:** 작업마다 반드시 따라붙는 일
  - 예: 분석 로그 기록
- **단순 전달:** 위 내용이 없어도 D1에 따라 Repository 호출만 하는 UseCase를 만든다.
- **기기 기능 호출:** Domain 프로토콜로 표현한 기기 기능을 부른다.
  - 대상: DB 준비(`DatabasePreparing`), 발음 재생(`SpeechSynthesizing`), 앱 정보 조회(`AppEnvProvider`)

### UseCase에 들어가지 않는 것

- **화면 상태와 흐름:** Reducer로 간다.
- **네트워크·DB 기술과 DTO 매핑:** Repository 구현으로 간다.
- **객체 하나로 판단 가능한 규칙:** Entity로 간다.
- **Domain 프로토콜이 없는 시스템 호출:** Client의 클로저로 간다.
  - 예: 메일 전송 가능 여부, 화면 크기, 오류 보고

### Entity와 UseCase의 구분

- **Entity:** 객체 하나만 보고 판단할 수 있는 규칙
  - 예: `account.canTransfer(amount)`, `order.isRefundable`
- **UseCase:** 여러 객체나 여러 단계에 걸친 규칙, 이 앱만의 작업 절차
  - 예: "송금 가능 여부 확인 → 송금 → 영수증 저장"

---

## 표준 형태

- 예시 코드는 형태를 보여 주려고 간단히 쓴 것이다.
- 주입받는 프로토콜은 `any` 없이 이름만 쓴다. `any`를 피하려고 제네릭으로 바꾸지 않는다.

```swift
// Domain
enum DomainError: Error {
  case network(underlying: any Error)
  case storage(underlying: any Error)
}

protocol AccountRepository: Sendable {
  func fetchMine() async throws -> Account
}

protocol TransferMoneyUseCase: Sendable {
  func execute(to: Account.ID, amount: Money) async throws -> Receipt
}

struct DefaultTransferMoneyUseCase: TransferMoneyUseCase {
  let accountRepository: AccountRepository
  let transferRepository: TransferRepository

  func execute(to: Account.ID, amount: Money) async throws -> Receipt {
    let account = try await accountRepository.fetchMine()
    guard account.canTransfer(amount) else { throw TransferError.insufficientBalance }
    return try await transferRepository.send(to: to, amount: amount)
  }
}

// Data
struct DefaultAccountRepository: AccountRepository {
  let api: AccountAPI

  func fetchMine() async throws -> Account {
    do {
      return try await api.myAccount().toDomain()
    } catch {
      throw DomainError.network(underlying: error)
    }
  }
}

// DomainTesting
#if DEBUG
struct MockAccountRepository: AccountRepository {
  var fetchMineHandler: @Sendable () async throws -> Account = {
    reportIssue("AccountRepository.fetchMine is unimplemented")
    throw UnimplementedError()
  }
  func fetchMine() async throws -> Account { try await fetchMineHandler() }
}
#endif

// Feature
@DependencyClient
struct TransferClient {
  var transfer: @Sendable (Account.ID, Money) async throws -> Receipt
}

extension TransferClient: TestDependencyKey {
  static let testValue = Self()
}

extension TransferClient {
  static func live(transferMoneyUseCase: TransferMoneyUseCase) -> Self {
    Self(transfer: { try await transferMoneyUseCase.execute(to: $0, amount: $1) })
  }
}

extension DependencyValues {
  var transferClient: TransferClient {
    get { self[TransferClient.self] }
    set { self[TransferClient.self] = newValue }
  }
}

// App/DI (앱 시작 때 한 번)
values.transferClient = .live(
  transferMoneyUseCase: DefaultTransferMoneyUseCase(
    accountRepository: DefaultAccountRepository(api: api),
    transferRepository: DefaultTransferRepository()
  )
)
```

### Repository가 없는 순수 로직 UseCase

```swift
// Domain
protocol CalculateShippingFeeUseCase: Sendable {
  func execute(cart: Cart, membership: Membership) -> Money
}

struct DefaultCalculateShippingFeeUseCase: CalculateShippingFeeUseCase {
  func execute(cart: Cart, membership: Membership) -> Money {
    cart.isFreeShipping || membership.hasFreeShipping ? .zero : .standardFee
  }
}
```

### 테스트

- **UseCase를 테스트할 때:** Default 구현에 Mock Repository를 넣어 직접 조립한다. (D13)

```swift
let useCase = DefaultTransferMoneyUseCase(
  accountRepository: MockAccountRepository(fetchMineHandler: { .mock(balance: 10_000) }),
  transferRepository: MockTransferRepository(sendHandler: { _, _ in .mock })
)
```

- **Reducer를 테스트할 때:** Client의 클로저를 바꾼다. (D13)

```swift
$0.transferClient.transfer = { _, _ in .mock }
```

---

## 도구가 검사하는 규칙

| 규칙 | SwiftLint 규칙 이름 |
|---|---|
| 레이어 의존 방향을 지킨다 (P1, A1, A3) | 컴파일러(`Project.swift`), `data_types_outside_data`, `core_types_in_presentation`, `repository_outside_domain_data` |
| 앱 코드에 `@testable import`·`@_exported import`를 쓰지 않는다 (P1) | `testable_import_in_app` |
| 레이어마다 쓸 수 있는 프레임워크만 import한다 (P3, A4) | `domain_framework_import`, `ui_framework_in_domain_core`, `presentation_persistence_import`, `presentation_lib_below`, `uikit_in_presentation` |
| 저장·파일·네트워크 접근은 Data·Core에 둔다 (UA2) | `system_io_outside_data` |
| Domain 타입으로 바꾸는 메서드 이름은 `toDomain`이다 (P5) | `data_mapper_naming` |
| Domain 프로토콜은 `Sendable`을 상속한다 (P6) | `domain_protocol_sendable` |
| Client에 `liveValue`·`previewValue`를 두지 않는다 (P8) | `client_live_value` |
| 분석 이벤트는 UseCase가 보낸다 (P12) | `analytics_outside_domain` |
| `Common`·`Shared` 폴더를 쓰지 않는다 (A8) | `ambiguous_folder` |
| 테스트 더블에서 `fatalError`·`XCTFail`을 쓰지 않는다 (A11) | `test_double_crash` |
| 실제 구현의 이름은 `Default`로 시작한다 (D9) | `implementation_naming` |
| 테스트 더블은 `Danogotchi/DomainTesting/`의 `#if DEBUG` 안에 두고 Domain만 쓴다 (D10, D14) | `test_double_location`, `testing_debug_only`, `testing_import` |
| UseCase용 Mock과 `Unimplemented` 타입을 만들지 않는다 (D11, D13) | `redundant_test_double` |
| UseCase는 `execute` 하나만 공개하는 struct다 (U2, U5) | `usecase_single_execute`, `usecase_value_type` |
| Domain은 시각·UUID·난수를 직접 만들지 않는다 (U11) | `domain_uncontrolled_dependency` |
| 주입받는 프로토콜은 `any` 없이 이름만 쓴다 (표준 형태) | `injected_any` |

- 모두 error라 위반하면 빌드가 실패한다.
- 린트는 이름과 폴더로 찾는다. 계산이 맞는 계층에 있는지(P4, A6, U8), UseCase가 작업 하나만 맡는지(U1), 에러를 `DomainError`로 바꿨는지(U7)는 리뷰에서 확인한다.

---

## 결정 기록

### 원문에서 받지 않은 규칙

| 원문 | 결정 | 이유 |
|---|---|---|
| A7. UseCase 위에 Feature Client를 씌우지 않는다 | Client 방식을 유지한다 (P11, P12) | UseCase가 아닌 기능의 자리가 필요하고, 테스트가 클로저 단위 교체에 기댄다. |
| P6. `any XxxRepository`, `any XxxUseCase` 타입으로 등록한다 | 등록하지 않는다 | Reducer가 Client만 읽으므로 꺼내 쓰는 곳이 없다. |
| P8. `liveValue`에 Live 구현을, `previewValue`에 Mock을 넣는다 | 앱 시작 때 `App/DI`에서 설치한다 | `liveValue`는 인자를 받지 못해 공유 인스턴스를 넘길 수 없다. |
| D9. 실제 구현의 이름은 `Live`로 시작한다 | `Default`를 유지한다 | `Live`가 이미 실제 API를 부르는 테스트를 뜻한다. |
| D13. Reducer 테스트에서는 UseCase를 Mock으로 바꾼다 | Client의 클로저를 바꾼다 | Reducer의 바로 아래 의존성이 Client다. |
| UA8. UseCase 위에 Client를 한 겹 더 씌우는 것 | 삭제 | A7과 같다. |

### 원문을 고쳐서 받은 규칙

| 규칙 | 고친 내용 |
|---|---|
| P5 | "Repository 구현에서 매핑한다"를 "DTO가 있는 레이어 안에서 변환한다"로 바꿨다. |
| D1 | Repository가 없는 로직과 기기 기능에도 UseCase를 만든다는 내용을 더했다. |
| D3 | 범위를 나눴다. Domain 계약은 protocol, Client는 구조체다. |
| D8 | 예시의 `Live`를 `Default`로 바꿨다. |
| U7 | 혼합 방식의 세부를 더했다. |

### 새로 더한 규칙

- **P11.** Reducer는 Feature Client를 거쳐 UseCase를 부른다.
- **P12.** Client의 `live`는 전달만 한다.
- **U11.** 시각, UUID, 난수는 밖에서 받는다.

### Tuist를 적용하며 정한 것

| 보류했던 것 | 결정 | 이유 |
|---|---|---|
| 의존 방향을 Tuist 매니페스트로 강제한다 | 받는다 (P1) | 적지 않은 모듈을 import하면 빌드가 실패한다. |
| 레이어별 모듈과 Feature별 TMA 중 하나를 고른다 | 레이어별 모듈에 화면 묶음을 더한다 (D15) | TCA에서는 부모가 자식의 구체 타입을 알아야 해서 Interface로 숨길 수 있는 것이 적다. |
| Feature마다 Interface, Example 모듈과 `tuist scaffold` 템플릿을 둔다 | 받지 않는다 (D15) | 같은 이유로 모듈 수만 는다. |
| Mock을 `#if DEBUG` 대신 타깃이나 Preview 플래그로 가른다 | 받지 않는다 (D10) | `#if DEBUG`로 이미 걸러진다. 플래그는 배포할 때 값을 잘못 줄 위험이 있다. |
| DI 전용 모듈을 둔다 | 받지 않는다 (P8) | 조립은 `App/DI`에서 한다. |

---

## 남은 결정 사항

- TCA 2.0 정식 출시 후 전환 시점
- TCA 업데이트 주기

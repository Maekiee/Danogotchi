import XCTest

/// 캘린더 화면과 월 선택 시트, 단어 상세 카드
@MainActor
struct CalendarScreen {
    let app: XCUIApplication

    var navigationBar: XCUIElement { app.navigationBars["캘린더"] }
    var month: XCUIElement { app.element("calendar.month") }
    var stats: XCUIElement { app.buttons["calendar.stats"] }
    /// 캘린더와 학습 통계가 함께 쓰는 모달 닫기 버튼
    var close: XCUIElement { app.buttons["학습 통계 닫기"] }
    var previousMonth: XCUIElement { app.buttons["이전 달"] }
    var nextMonth: XCUIElement { app.buttons["다음 달"] }
    var today: XCUIElement { app.buttons["오늘"] }
    var retry: XCUIElement { app.buttons["다시 시도"] }
    var heatmap: XCUIElement { app.otherElements["최근 1년 학습 기록"] }
    var detailCard: XCUIElement { app.element("calendar.detailCard") }

    var monthSheetTitle: XCUIElement { app.staticTexts["월 선택"] }
    var monthWheel: XCUIElement { app.pickerWheels.element(boundBy: 0) }
    var yearWheel: XCUIElement { app.pickerWheels.element(boundBy: 1) }
    var monthSheetConfirm: XCUIElement { app.buttons["선택한 월 보기"] }
    var monthSheetCancel: XCUIElement { app.buttons["취소"] }

    func text(_ label: String) -> XCUIElement {
        app.staticTexts[label]
    }

    /// 연속 학습·총 학습일 요약
    func summary(_ label: String) -> XCUIElement {
        app.otherElements[label]
    }

    /// 라벨은 "10월 15일 목요일, 학습 단어 5개" 형태
    func day(_ label: String) -> XCUIElement {
        app.buttons[label]
    }

    func word(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}

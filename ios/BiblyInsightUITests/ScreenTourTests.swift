import XCTest

/// GitHub Actions 에서 시뮬레이터로 앱을 켜고 탭마다 화면 사진을 찍는다(Mac 없이 화면 확인용).
/// 사진은 SHOT_DIR(기본 /tmp/bibly-shots)에 PNG 로 저장되고, 작업 흐름이 ios-shots 가지에 올린다.
final class ScreenTourTests: XCTestCase {
    private var dir: URL!
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = true
        let path = ProcessInfo.processInfo.environment["SHOT_DIR"] ?? "/tmp/bibly-shots"
        dir = URL(fileURLWithPath: path, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if name.contains("Widget") { app.launchArguments += ["-shotWidget", "YES"] }
        if !name.contains("Popup") { app.launchArguments += ["-noPopup", "YES"] }   // 팝업이 다른 화면 사진을 가리지 않게
        app.launch()
    }

    func testWidgetPreview() {
        shot("15-widget", wait: 3)
    }

    /// 첫 화면 팝업(content/app-popup.json) — 기간이 지나 안 뜨면 그냥 넘어간다
    func testPopup() {
        let close = app.buttons["popupClose"]
        guard close.waitForExistence(timeout: 20) else { shot("16-popup-none"); return }
        shot("16-popup", wait: 2)
        app.buttons["아침마다 새로운 은혜"].tap()
        shot("17-popup-third", wait: 2)
        app.buttons["휴대폰 배경 저장"].tap()
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let alert = board.alerts.firstMatch
        if alert.waitForExistence(timeout: 8) {
            shot("18-popup-permission", wait: 1)
            alert.buttons.element(boundBy: alert.buttons.count - 1).tap()
        }
        // 시뮬레이터는 사진 보관함을 처음 만들 때 오래 걸린다 → 넉넉히 기다리고 걸린 시간을 남긴다
        let t0 = Date()
        let saved = app.staticTexts["휴대폰 배경을 사진 앱에 저장했습니다."].waitForExistence(timeout: 120)
        print("error: (정보) 첫 저장 \(Int(Date().timeIntervalSince(t0)))초 · \(saved)")
        shot("19-popup-saved", wait: 1)
        XCTAssertTrue(saved)
        app.buttons["말씀 카드 저장"].tap()
        let t1 = Date()
        let again = app.staticTexts["말씀 카드를 사진 앱에 저장했습니다."].waitForExistence(timeout: 60)
        print("error: (정보) 둘째 저장 \(Int(Date().timeIntervalSince(t1)))초 · \(again)")
        XCTAssertTrue(again)
        close.tap()
        shot("20-popup-closed", wait: 1)
        XCTAssertFalse(close.exists)
    }

    private func shot(_ name: String, wait: Double = 1.5) {
        Thread.sleep(forTimeInterval: wait)
        let png = XCUIScreen.main.screenshot().pngRepresentation
        try? png.write(to: dir.appendingPathComponent("\(name).png"))
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func tab(_ label: String) {
        let b = app.tabBars.buttons[label]
        if b.waitForExistence(timeout: 8) { b.tap() }
    }

    func testTour() {
        shot("01-home", wait: 4)
        app.swipeUp()
        shot("02-home-scrolled")

        tab("성경")
        shot("03-bible")
        let picker = app.buttons["biblePicker"]
        if picker.waitForExistence(timeout: 5) {
            picker.tap()
            shot("04-bible-picker")
            app.swipeDown(velocity: .fast)
        }
        // 절 하나를 눌러 밑줄 메뉴
        let verse = app.buttons.containing(NSPredicate(format: "label BEGINSWITH '16'")).firstMatch
        if verse.waitForExistence(timeout: 3) {
            verse.tap()
            shot("05-bible-verse-menu")
            let close = app.buttons["닫기"]
            if close.waitForExistence(timeout: 3) { close.tap() }
        }

        tab("강의")
        shot("06-lectures", wait: 3)
        let firstTrack = app.scrollViews.buttons.element(boundBy: 0)
        let cells = app.buttons.matching(NSPredicate(format: "label CONTAINS '강'"))
        if cells.count > 1 {
            cells.element(boundBy: 1).tap()
            shot("07-track")
            let lesson = app.cells.element(boundBy: 1)
            if lesson.waitForExistence(timeout: 5) {
                lesson.tap()
                shot("08-lesson", wait: 5)
                let note = app.buttons["요약 노트"]
                if note.waitForExistence(timeout: 3) { note.tap(); shot("09-lesson-note", wait: 3) }
                let quiz = app.buttons["확인 문제"]
                if quiz.waitForExistence(timeout: 3) { quiz.tap(); shot("10-lesson-quiz", wait: 2) }
            }
        } else if firstTrack.exists {
            firstTrack.tap()
        }

        tab("사전")
        shot("11-dictionary", wait: 3)
        let field = app.searchFields.firstMatch
        if field.waitForExistence(timeout: 5) {
            field.tap()
            field.typeText("휴거")
            shot("12-dictionary-search")
            let hit = app.cells.firstMatch
            if hit.waitForExistence(timeout: 5) {
                hit.tap()
                shot("13-dictionary-detail")
            }
        }

        tab("MY")
        shot("14-my")
    }
}

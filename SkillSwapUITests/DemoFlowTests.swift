import XCTest

final class DemoFlowTests: XCTestCase {
    func testDemoOnboardingOpensSeededAppAndEventDetails() {
        let app = XCUIApplication()
        app.launchArguments = ["--demo"]
        app.launch()

        XCTAssertTrue(app.navigationBars["Your profile"].waitForExistence(timeout: 15))
        app.buttons["Continue"].tap()
        let guitar = app.switches["learn-skill-1"]
        XCTAssertTrue(guitar.waitForExistence(timeout: 10))
        guitar.tap()
        XCTAssertTrue(app.buttons["Continue"].isEnabled)
        app.buttons["Continue"].tap()
        app.buttons["Continue"].tap()
        app.buttons["Continue"].tap()
        app.buttons["Finish setup"].tap()

        XCTAssertTrue(app.staticTexts["Events near you"].waitForExistence(timeout: 15))
        attachScreenshot(of: app, named: "Demo Home")

        let event = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Beginner Guitar Jam")).firstMatch
        XCTAssertTrue(event.exists)
        event.tap()
        XCTAssertTrue(app.buttons["Attend"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Meet in a public place and tell a friend."].exists)
        attachScreenshot(of: app, named: "Demo Event")
    }

    private func attachScreenshot(of app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

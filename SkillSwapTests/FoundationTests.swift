import XCTest
@testable import SkillSwap

final class FoundationTests: XCTestCase {
    func testDateLineUsesLocalTimeAndIST() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-12-05T12:30:00Z"))
        let zone = try XCTUnwrap(TimeZone(identifier: "Asia/Kolkata"))
        XCTAssertEqual(
            DateLine.format(date, locale: Locale(identifier: "en_US"), timeZone: zone),
            "SAT, DEC 5 · 6:00 PM IST"
        )
    }

    func testConfigRejectsPlaceholders() {
        XCTAssertNil(Config(url: nil, anonKey: nil))
        XCTAssertNil(Config(url: "https://project.supabase.co", anonKey: "YOUR_SUPABASE_ANON_KEY"))
        XCTAssertNil(Config(url: "https://project.supabase.co", anonKey: "sb_secret_example"))
        let privilegedClaims = Data(#"{"role":"service_role"}"#.utf8).base64EncodedString()
        let syntheticToken = "header.\(privilegedClaims).signature"
        XCTAssertNil(Config(url: "https://project.supabase.co", anonKey: syntheticToken))
    }

    @MainActor
    func testDemoLaunchAndLogoutWithoutSupabase() async {
        let app = AppState(config: nil)
        await app.start(arguments: ["--demo"])
        XCTAssertTrue(app.isDemo)
        XCTAssertEqual(app.profile?.credits, 3)
        XCTAssertFalse(app.events.isEmpty)
        XCTAssertFalse(app.groups.isEmpty)
        XCTAssertTrue(app.events.contains { $0.spotsLeft == 0 })
        await app.signOut()
        XCTAssertNil(app.profile)
        XCTAssertTrue(app.events.isEmpty)
    }
}

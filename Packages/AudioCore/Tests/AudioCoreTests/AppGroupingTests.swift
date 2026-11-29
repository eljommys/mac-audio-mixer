import XCTest
@testable import AudioCore

final class AppGroupingTests: XCTestCase {
    func testHelperInsideAppResolvesToOutermostBundle() {
        let path = "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Framework.framework/Versions/1/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper"
        XCTAssertEqual(AppGrouping.outermostAppBundle(inExecutablePath: path), "/Applications/Google Chrome.app")
    }

    func testMainExecutableResolvesToItsBundle() {
        XCTAssertEqual(
            AppGrouping.outermostAppBundle(inExecutablePath: "/System/Applications/Music.app/Contents/MacOS/Music"),
            "/System/Applications/Music.app"
        )
    }

    func testExecutableOutsideAnyBundleHasNoApp() {
        XCTAssertNil(AppGrouping.outermostAppBundle(inExecutablePath: "/usr/bin/afplay"))
        XCTAssertNil(AppGrouping.outermostAppBundle(
            inExecutablePath: "/System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.GPU.xpc/Contents/MacOS/com.apple.WebKit.GPU"
        ))
    }

    func testWebKitServiceIsMatchedToHostByName() {
        let apps = ["Safari", "zoom.us", "Mail", "Finder"]
        XCTAssertEqual(AppGrouping.hostName(forServiceNamed: "zoom.us Graphics and Media", among: apps), "zoom.us")
        XCTAssertEqual(AppGrouping.hostName(forServiceNamed: "Contenido gráfico y multimedia de Safari", among: apps), "Safari")
    }

    func testLongestHostNameWins() {
        let apps = ["Safari", "Safari Technology Preview"]
        XCTAssertEqual(
            AppGrouping.hostName(forServiceNamed: "Safari Technology Preview Graphics and Media", among: apps),
            "Safari Technology Preview"
        )
    }

    func testServiceWithoutKnownHostHasNoMatch() {
        XCTAssertNil(AppGrouping.hostName(forServiceNamed: "Graphics and Media", among: ["Safari", ""]))
        XCTAssertNil(AppGrouping.hostName(forServiceNamed: "Safari", among: ["Safari"]), "el propio nombre no cuenta como anfitrión")
    }

    func testSystemSoundsDetection() {
        XCTAssertTrue(AppGrouping.isSystemSoundsProcess(path: "/usr/sbin/systemsoundserverd", halBundleID: ""))
        XCTAssertFalse(AppGrouping.isSystemSoundsProcess(path: "/usr/bin/afplay", halBundleID: ""))
    }
}

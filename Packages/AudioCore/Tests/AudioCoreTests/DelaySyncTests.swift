import XCTest
@testable import AudioCore

final class DelaySyncTests: XCTestCase {
    func testUserExample() {
        // Cascos 2 ms, altavoces del Mac 0 ms, altavoces Bluetooth 50 ms.
        XCTAssertEqual(DelaySync.compensation(forLatencies: [2, 0, 50]), [48, 50, 0])
    }

    func testSingleDeviceGetsNoDelay() {
        XCTAssertEqual(DelaySync.compensation(forLatencies: [120]), [0])
        XCTAssertEqual(DelaySync.compensation(forLatencies: []), [])
    }

    func testEqualLatenciesNeedNoCompensation() {
        XCTAssertEqual(DelaySync.compensation(forLatencies: [30, 30]), [0, 0])
    }

    func testValuesAreClamped() {
        XCTAssertEqual(DelaySync.clamp(-5), 0)
        XCTAssertEqual(DelaySync.clamp(99_999), DelaySync.maximumMilliseconds)
        XCTAssertEqual(DelaySync.compensation(forLatencies: [-10, 10]), [10, 0])
    }
}

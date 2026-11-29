import XCTest
@testable import AudioCore

final class VolumeMathTests: XCTestCase {
    func testSliderCurveEndpoints() {
        XCTAssertEqual(VolumeMath.gain(forSlider: 0), 0)
        XCTAssertEqual(VolumeMath.gain(forSlider: 1), 1)
        XCTAssertEqual(VolumeMath.gain(forSlider: 0.5), 0.25, accuracy: 1e-6)
    }

    func testSliderCurveClampsOutOfRangeValues() {
        XCTAssertEqual(VolumeMath.gain(forSlider: -3), 0)
        XCTAssertEqual(VolumeMath.gain(forSlider: 7), 1)
    }

    func testUnityDetection() {
        XCTAssertTrue(VolumeMath.isUnity(1))
        XCTAssertTrue(VolumeMath.isUnity(0.9999))
        XCTAssertFalse(VolumeMath.isUnity(0.99))
    }

    func testPropagationKeepsOffsetsBetweenDevices() {
        let result = VolumeMath.propagate(delta: 0.0625, to: [0.5, 0.25])
        XCTAssertEqual(result[0], 0.5625, accuracy: 1e-6)
        XCTAssertEqual(result[1], 0.3125, accuracy: 1e-6)
    }

    func testPropagationClampsAtBothEnds() {
        XCTAssertEqual(VolumeMath.propagate(delta: 0.5, to: [0.8]), [1])
        XCTAssertEqual(VolumeMath.propagate(delta: -0.5, to: [0.2]), [0])
    }

    func testMasterIsLoudestDevice() {
        XCTAssertEqual(VolumeMath.master(of: [0.2, 0.7, 0.4]), 0.7)
        XCTAssertEqual(VolumeMath.master(of: []), 0)
    }
}

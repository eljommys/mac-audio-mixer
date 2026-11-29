import XCTest
import RTKernel
@testable import AudioCore

final class OutputLayoutTests: XCTestCase {
    func testStereoDeviceUsesBothChannelsOfItsBuffer() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [2])])
        XCTAssertEqual(maps.count, 1)
        XCTAssertEqual(maps[0].device, 0)
        XCTAssertEqual(maps[0].leftChannel, 0)
        XCTAssertEqual(maps[0].rightChannel, 1)
        XCTAssertEqual(maps[0].monoChannel, -1)
    }

    func testMonoDeviceGetsMixdown() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [1])])
        XCTAssertEqual(maps[0].monoChannel, 0)
        XCTAssertEqual(maps[0].leftChannel, -1)
        XCTAssertEqual(maps[0].rightChannel, -1)
    }

    func testMultichannelDeviceHonoursPreferredStereoPair() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [16], stereoLeft: 3, stereoRight: 4)])
        XCTAssertEqual(maps[0].leftChannel, 2)
        XCTAssertEqual(maps[0].rightChannel, 3)
    }

    func testStereoSplitAcrossTwoMonoBuffers() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [1, 1])])
        XCTAssertEqual(maps.count, 2)
        XCTAssertEqual(maps[0].leftChannel, 0)
        XCTAssertEqual(maps[0].rightChannel, -1)
        XCTAssertEqual(maps[1].leftChannel, -1)
        XCTAssertEqual(maps[1].rightChannel, 0)
    }

    func testSecondDeviceBuffersCarryItsIndex() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [2]), .init(channelsPerBuffer: [16])])
        XCTAssertEqual(maps.map(\.device), [0, 1])
        XCTAssertEqual(maps[1].leftChannel, 0)
        XCTAssertEqual(maps[1].rightChannel, 1)
    }

    func testInvalidPreferredChannelsFallBackToFirstPair() {
        let maps = OutputLayout.maps(for: [.init(channelsPerBuffer: [2], stereoLeft: 9, stereoRight: 9)])
        XCTAssertEqual(maps[0].leftChannel, 0)
        XCTAssertEqual(maps[0].rightChannel, 1)
    }
}

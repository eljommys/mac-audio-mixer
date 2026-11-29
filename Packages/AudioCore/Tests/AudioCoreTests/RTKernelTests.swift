import XCTest
import CoreAudio
import RTKernel

final class RTKernelTests: XCTestCase {
    /// Ejecuta el núcleo con una entrada estéreo entrelazada constante y devuelve la salida de cada búfer.
    private func render(
        state: OpaquePointer,
        frames: Int,
        left: Float,
        right: Float,
        outputChannels: [Int],
        extraInputBuffers: Int = 0
    ) -> [[Float]] {
        var input = [Float](repeating: 0, count: frames * 2)
        for f in 0..<frames { input[f * 2] = left; input[f * 2 + 1] = right }
        var decoy = [Float](repeating: 0.9, count: frames)
        var outputs = outputChannels.map { [Float](repeating: 7, count: frames * $0) }

        let inList = AudioBufferList.allocate(maximumBuffers: extraInputBuffers + 1)
        let outList = AudioBufferList.allocate(maximumBuffers: outputChannels.count)
        defer { free(inList.unsafeMutablePointer); free(outList.unsafeMutablePointer) }

        input.withUnsafeMutableBytes { inBytes in
            decoy.withUnsafeMutableBytes { decoyBytes in
                for i in 0..<extraInputBuffers {
                    inList[i] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(decoyBytes.count), mData: decoyBytes.baseAddress)
                }
                inList[extraInputBuffers] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(inBytes.count), mData: inBytes.baseAddress)
                var pointers: [UnsafeMutableRawPointer] = []
                for i in outputs.indices {
                    let p = UnsafeMutableRawPointer.allocate(byteCount: outputs[i].count * 4, alignment: 4)
                    p.initializeMemory(as: Float.self, repeating: 7, count: outputs[i].count)
                    pointers.append(p)
                    outList[i] = AudioBuffer(mNumberChannels: UInt32(outputChannels[i]), mDataByteSize: UInt32(outputs[i].count * 4), mData: p)
                }
                mx_render(state, inList.unsafePointer, outList.unsafeMutablePointer)
                for i in outputs.indices {
                    outputs[i] = Array(UnsafeBufferPointer(start: pointers[i].assumingMemoryBound(to: Float.self), count: outputs[i].count))
                    pointers[i].deallocate()
                }
            }
        }
        return outputs
    }

    func testUnityGainCopiesInputToMappedChannels() {
        let state = mx_create()!
        defer { mx_destroy(state) }
        let maps = [MXOutputMap(device: 0, leftChannel: 0, rightChannel: 1, monoChannel: -1)]
        mx_configure(state, 48000, 1, maps, 1)
        let out = render(state: state, frames: 64, left: 0.5, right: -0.25, outputChannels: [2])
        XCTAssertEqual(out[0][0], 0.5, accuracy: 1e-6)
        XCTAssertEqual(out[0][1], -0.25, accuracy: 1e-6)
        XCTAssertEqual(mx_input_peak(state), 0.5, accuracy: 1e-6)
        XCTAssertEqual(mx_frames_rendered(state), 64)
    }

    func testGainSetBeforeConfigureAppliesFromFirstSample() {
        let state = mx_create()!
        defer { mx_destroy(state) }
        mx_set_app_gain(state, 0.5)
        mx_set_device_gain(state, 0, 0.5)
        let maps = [MXOutputMap(device: 0, leftChannel: 0, rightChannel: 1, monoChannel: -1)]
        mx_configure(state, 48000, 1, maps, 1)
        let out = render(state: state, frames: 16, left: 1, right: 1, outputChannels: [2])
        XCTAssertEqual(out[0][0], 0.25, accuracy: 1e-6)
        XCTAssertEqual(mx_take_peak(state), 0.5, accuracy: 1e-6)
        XCTAssertEqual(mx_take_peak(state), 0, accuracy: 1e-6)
    }

    func testGainChangeRampsInsteadOfJumping() {
        let state = mx_create()!
        defer { mx_destroy(state) }
        let maps = [MXOutputMap(device: 0, leftChannel: 0, rightChannel: 1, monoChannel: -1)]
        mx_configure(state, 48000, 1, maps, 1)
        mx_set_app_gain(state, 0)
        let first = render(state: state, frames: 480, left: 1, right: 1, outputChannels: [2])
        XCTAssertGreaterThan(first[0][0], 0.9, "la primera muestra apenas debe cambiar")
        XCTAssertLessThan(first[0][958], first[0][0], "la ganancia debe ir bajando")
        var last = first
        for _ in 0..<40 { last = render(state: state, frames: 480, left: 1, right: 1, outputChannels: [2]) }
        XCTAssertEqual(last[0][958], 0, accuracy: 1e-4, "debe acabar en silencio")
    }

    func testTapIsReadFromLastInputBufferAndUnmappedOutputsAreSilenced() {
        let state = mx_create()!
        defer { mx_destroy(state) }
        let maps = [
            MXOutputMap(device: 0, leftChannel: 0, rightChannel: 1, monoChannel: -1),
            MXOutputMap(device: 1, leftChannel: -1, rightChannel: -1, monoChannel: 0),
        ]
        mx_configure(state, 48000, 1, maps, 2)
        mx_set_device_gain(state, 1, 1)
        let out = render(state: state, frames: 32, left: 0.4, right: 0.2, outputChannels: [2, 4, 2], extraInputBuffers: 2)
        XCTAssertEqual(out[0][0], 0.4, accuracy: 1e-6)
        XCTAssertEqual(out[1][0], 0.3, accuracy: 1e-6, "mezcla mono")
        XCTAssertEqual(out[1][1], 0, accuracy: 1e-6, "canales sin asignar en silencio")
        XCTAssertEqual(out[2][0], 0, accuracy: 1e-6, "búfer sin mapa en silencio")
    }

    func testMissingInputProducesSilence() {
        let state = mx_create()!
        defer { mx_destroy(state) }
        let maps = [MXOutputMap(device: 0, leftChannel: 0, rightChannel: 1, monoChannel: -1)]
        mx_configure(state, 48000, 1, maps, 1)
        let outList = AudioBufferList.allocate(maximumBuffers: 1)
        defer { free(outList.unsafeMutablePointer) }
        var data = [Float](repeating: 3, count: 8)
        data.withUnsafeMutableBytes {
            outList[0] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32($0.count), mData: $0.baseAddress)
            mx_render(state, nil, outList.unsafeMutablePointer)
        }
        XCTAssertEqual(data, [Float](repeating: 0, count: 8))
    }
}

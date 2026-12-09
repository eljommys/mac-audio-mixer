import XCTest
import CoreAudio
import RTKernel

final class RTKernelDelayTests: XCTestCase {
    private let rate = 48_000.0

    /// Ejecuta varios ciclos con un impulso en el primer fotograma y devuelve, por dispositivo,
    /// el canal izquierdo de todo lo que ha salido.
    private func run(delaysMs: [Float], cycles: Int, framesPerCycle: Int, changeAfter: (cycle: Int, device: Int32, ms: Float)? = nil) -> [[Float]] {
        let state = mx_create()!
        defer { mx_destroy(state) }
        let maps = delaysMs.indices.map { MXOutputMap(device: Int32($0), leftChannel: 0, rightChannel: 1, monoChannel: -1) }
        maps.withUnsafeBufferPointer { mx_configure(state, rate, 1, $0.baseAddress, Int32($0.count)) }
        for (index, ms) in delaysMs.enumerated() { mx_set_device_delay_ms(state, Int32(index), ms) }

        var collected = [[Float]](repeating: [], count: delaysMs.count)
        let inList = AudioBufferList.allocate(maximumBuffers: 1)
        let outList = AudioBufferList.allocate(maximumBuffers: delaysMs.count)
        defer { free(inList.unsafeMutablePointer); free(outList.unsafeMutablePointer) }

        for cycle in 0..<cycles {
            if let change = changeAfter, change.cycle == cycle { mx_set_device_delay_ms(state, change.device, change.ms) }
            var input = [Float](repeating: 0, count: framesPerCycle * 2)
            if cycle == 0 { input[0] = 1; input[1] = 1 }
            var outputs = delaysMs.map { _ in [Float](repeating: 0, count: framesPerCycle * 2) }
            input.withUnsafeMutableBytes { inBytes in
                inList[0] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(inBytes.count), mData: inBytes.baseAddress)
                let pointers = outputs.indices.map { _ in UnsafeMutablePointer<Float>.allocate(capacity: framesPerCycle * 2) }
                for (i, p) in pointers.enumerated() {
                    outList[i] = AudioBuffer(mNumberChannels: 2, mDataByteSize: UInt32(framesPerCycle * 2 * 4), mData: p)
                }
                mx_render(state, inList.unsafePointer, outList.unsafeMutablePointer)
                for (i, p) in pointers.enumerated() {
                    outputs[i] = Array(UnsafeBufferPointer(start: p, count: framesPerCycle * 2))
                    p.deallocate()
                }
            }
            for i in outputs.indices {
                collected[i] += stride(from: 0, to: outputs[i].count, by: 2).map { outputs[i][$0] }
            }
        }
        return collected
    }

    private func impulsePosition(_ samples: [Float]) -> Int? {
        samples.firstIndex { $0 > 0.5 }
    }

    func testEachDeviceIsDelayedByItsOwnAmount() {
        // 1 ms a 48 kHz son 48 fotogramas.
        let out = run(delaysMs: [0, 1, 2], cycles: 2, framesPerCycle: 256)
        XCTAssertEqual(impulsePosition(out[0]), 0)
        XCTAssertEqual(impulsePosition(out[1]), 48)
        XCTAssertEqual(impulsePosition(out[2]), 96)
    }

    func testDelayLongerThanOneCycle() {
        // 50 ms = 2400 fotogramas, en ciclos de 512: el impulso sale en el quinto ciclo.
        let out = run(delaysMs: [50, 0], cycles: 6, framesPerCycle: 512)
        XCTAssertEqual(impulsePosition(out[0]), 2400)
        XCTAssertEqual(impulsePosition(out[1]), 0)
        XCTAssertEqual(out[0].filter { $0 > 0.5 }.count, 1, "el impulso sale una sola vez")
    }

    func testUserExampleKeepsDevicesInSync() {
        // Cascos (2 ms) + 48, Mac (0 ms) + 50, Bluetooth (50 ms) + 0: todos llegan a los 50 ms.
        let out = run(delaysMs: [48, 50, 0], cycles: 6, framesPerCycle: 512)
        let heard = [2, 0, 50].enumerated().map { index, ownMs in impulsePosition(out[index])! + ownMs * 48 }
        XCTAssertEqual(Set(heard).count, 1, "los tres dispositivos suenan a la vez: \(heard)")
    }

    func testDelayIsClampedToMaximum() {
        let out = run(delaysMs: [100_000], cycles: 1, framesPerCycle: 64)
        XCTAssertNil(impulsePosition(out[0]), "un retardo enorme se limita, pero sigue retrasando")
    }

    func testDelayCanChangeWhilePlaying() {
        let out = run(delaysMs: [0, 0], cycles: 3, framesPerCycle: 256, changeAfter: (cycle: 1, device: 1, ms: 1))
        XCTAssertEqual(impulsePosition(out[0]), 0)
        XCTAssertEqual(impulsePosition(out[1]), 0, "el impulso ya había salido antes del cambio")
    }
}

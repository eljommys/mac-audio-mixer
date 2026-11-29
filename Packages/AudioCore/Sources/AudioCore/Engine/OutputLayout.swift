import Foundation
import RTKernel

/// Calcula a qué canales de cada búfer de salida va la señal estéreo.
/// Lógica pura, sin Core Audio, para poder probarla.
public enum OutputLayout {
    /// Forma de un dispositivo dentro del agregado.
    public struct DeviceShape: Equatable {
        /// Canales de cada búfer (flujo) de salida del dispositivo.
        public var channelsPerBuffer: [Int]
        /// Canales preferidos para estéreo, contando desde 1 sobre todo el dispositivo.
        public var stereoLeft: Int
        public var stereoRight: Int

        public init(channelsPerBuffer: [Int], stereoLeft: Int = 1, stereoRight: Int = 2) {
            self.channelsPerBuffer = channelsPerBuffer
            self.stereoLeft = stereoLeft
            self.stereoRight = stereoRight
        }
    }

    /// Un mapa por cada búfer de salida del agregado, en orden.
    public static func maps(for devices: [DeviceShape]) -> [MXOutputMap] {
        var result: [MXOutputMap] = []
        for (deviceIndex, shape) in devices.enumerated() {
            let total = shape.channelsPerBuffer.reduce(0, +)
            var left = shape.stereoLeft - 1
            var right = shape.stereoRight - 1
            if left < 0 || left >= total { left = 0 }
            if right < 0 || right >= total || right == left { right = left + 1 }
            let isMono = total < 2 || right >= total

            var offset = 0
            for channels in shape.channelsPerBuffer {
                var map = MXOutputMap(device: Int32(deviceIndex), leftChannel: -1, rightChannel: -1, monoChannel: -1)
                let range = offset..<(offset + channels)
                if isMono {
                    if range.contains(left) { map.monoChannel = Int32(left - offset) }
                } else {
                    if range.contains(left) { map.leftChannel = Int32(left - offset) }
                    if range.contains(right) { map.rightChannel = Int32(right - offset) }
                }
                result.append(map)
                offset += channels
            }
        }
        return result
    }
}

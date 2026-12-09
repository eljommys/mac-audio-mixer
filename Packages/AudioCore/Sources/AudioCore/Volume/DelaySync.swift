import Foundation

/// Sincronización de dispositivos con distinto retardo (Bluetooth, AirPlay…).
///
/// El usuario indica cuánto retrasa cada dispositivo por sí mismo. Para que todos suenen a la vez,
/// a cada uno se le añade la diferencia con el más lento: el más lento no se toca.
public enum DelaySync {
    /// Retardo máximo que se puede indicar o añadir, en milisegundos.
    public static let maximumMilliseconds = 2000

    public static func clamp(_ milliseconds: Int) -> Int {
        min(max(milliseconds, 0), maximumMilliseconds)
    }

    /// Retardo que hay que añadir a cada dispositivo, en el mismo orden.
    /// Con un solo dispositivo no se añade nada: no hay nada con lo que sincronizarlo.
    public static func compensation(forLatencies latencies: [Int]) -> [Int] {
        guard latencies.count > 1, let slowest = latencies.map(clamp).max() else {
            return latencies.map { _ in 0 }
        }
        return latencies.map { slowest - clamp($0) }
    }
}

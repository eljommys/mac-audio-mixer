import Foundation

/// Cuentas de volumen, sin estado, para poder probarlas.
public enum VolumeMath {
    /// Por debajo de esto dos volúmenes se consideran iguales.
    public static let epsilon: Float = 0.0005

    public static func clamp(_ value: Float) -> Float {
        min(max(value, 0), 1)
    }

    /// Convierte la posición de un deslizador (0…1) en ganancia de señal.
    /// Se usa una curva cuadrática: al oído, el 50 % suena aproximadamente a la mitad.
    public static func gain(forSlider value: Float) -> Float {
        let v = clamp(value)
        return v * v
    }

    /// `true` si la posición equivale a «sin cambios» (100 %).
    public static func isUnity(_ value: Float) -> Bool {
        value >= 1 - epsilon
    }

    /// Aplica a los demás dispositivos la misma variación que ha tenido el principal.
    public static func propagate(delta: Float, to volumes: [Float]) -> [Float] {
        volumes.map { clamp($0 + delta) }
    }

    /// Volumen que muestra el deslizador maestro: el del dispositivo que más alto está.
    public static func master(of volumes: [Float]) -> Float {
        volumes.max() ?? 0
    }
}

import SwiftUI

/// Deslizador de volumen con porcentaje y, si se le pasa, un medidor de nivel debajo.
struct VolumeSlider: View {
    let value: Float
    var symbol: String?
    var isDimmed = false
    var level: Float?
    let onChange: (Float) -> Void

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 8) {
                if let symbol {
                    Image(systemName: symbol)
                        .foregroundStyle(.secondary)
                        .frame(width: 20)
                }
                Slider(
                    value: Binding(
                        get: { Double(value) },
                        set: { onChange(Float($0)) }
                    ),
                    in: 0...1
                )
                .controlSize(.small)
                .opacity(isDimmed ? 0.5 : 1)
                .accessibilityValue(Text("\(Int((value * 100).rounded())) %"))

                Text("\(Int((value * 100).rounded())) %")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 38, alignment: .trailing)
            }
            if let level {
                LevelMeter(level: level)
                    .padding(.trailing, 46)
            }
        }
    }
}

/// Barra fina que muestra cuánto está sonando una app.
struct LevelMeter: View {
    let level: Float

    var body: some View {
        GeometryReader { proxy in
            // Raíz cuadrada: los niveles bajos se ven mejor.
            let fraction = CGFloat(min(max(level, 0), 1)).squareRoot()
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(Color.primary.opacity(0.6))
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 3)
        .accessibilityHidden(true)
    }
}

struct MuteButton: View {
    let isMuted: Bool
    let volume: Float
    let action: () -> Void

    private var symbol: String {
        if isMuted { return "speaker.slash.fill" }
        if volume < 0.01 { return "speaker.fill" }
        if volume < 0.34 { return "speaker.wave.1.fill" }
        if volume < 0.67 { return "speaker.wave.2.fill" }
        return "speaker.wave.3.fill"
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .frame(width: 22, height: 18)
                .foregroundStyle(isMuted ? Color.red : Color.secondary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(isMuted ? "Activar sonido" : "Silenciar")
        .accessibilityLabel(isMuted ? "Activar sonido" : "Silenciar")
    }
}

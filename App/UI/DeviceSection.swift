import AudioCore
import SwiftUI

/// Dispositivos de salida: cuáles están activos y el volumen general de cada uno.
struct DeviceSection: View {
    let model: MixerModel

    private var selectedCount: Int { model.devices.filter(\.isSelected).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if selectedCount > 1 {
                MasterRow(model: model)
            }
            ForEach(model.devices) { row in
                DeviceRowView(model: model, row: row, canDeselect: selectedCount > 1)
            }
            if model.devices.isEmpty {
                Text("No hay dispositivos de salida")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
            }
        }
    }
}

/// Mueve a la vez el volumen de todos los dispositivos activos.
private struct MasterRow: View {
    let model: MixerModel

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Volumen general")
                .font(.callout.weight(.medium))
            VolumeSlider(
                value: model.masterVolume,
                symbol: "speaker.wave.3.fill",
                onChange: { model.setMasterVolume($0) }
            )
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
    }
}

private struct DeviceRowView: View {
    let model: MixerModel
    let row: MixerModel.DeviceRow
    let canDeselect: Bool
    @State private var isHovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 8) {
                // La casilla añade o quita el dispositivo del conjunto; el nombre cambia a ese único dispositivo.
                Button {
                    model.toggleSelection(row.id)
                } label: {
                    Image(systemName: row.isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 16))
                        .foregroundStyle(row.isSelected ? Color.primary : Color.secondary)
                }
                .buttonStyle(.plain)
                // El último dispositivo activo no se puede quitar (el modelo lo impide); no se atenúa
                // para que no parezca roto.
                .help(row.isSelected ? "Quitar de la salida" : "Sonar también por este dispositivo")
                .accessibilityLabel(row.isSelected ? "Quitar de la salida" : "Sonar también por este dispositivo")

                Button {
                    model.selectOnly(row.id)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: row.device.symbolName)
                            .frame(width: 20)
                            .foregroundStyle(row.isSelected ? .primary : .secondary)
                        Text(row.device.name)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .foregroundStyle(row.isSelected ? .primary : .secondary)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Usar solo este dispositivo")

                if row.isSelected {
                    MuteButton(isMuted: row.isMuted, volume: row.volume) {
                        model.setDeviceMuted(row.id, !row.isMuted)
                    }
                }
            }

            if row.isSelected {
                VolumeSlider(
                    value: row.volume,
                    symbol: nil,
                    isDimmed: row.isMuted,
                    onChange: { model.setDeviceVolume(row.id, $0) }
                )
                .padding(.leading, 24)

                // Con varios dispositivos a la vez: cuánto tarda este en sonar, para ir todos a la par.
                if canDeselect {
                    DelayControl(model: model, row: row)
                        .padding(.leading, 24)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 5)
        .background(isHovering && !row.isSelected ? Color.primary.opacity(0.06) : .clear)
        .onHover { isHovering = $0 }
    }
}

/// Retardo propio de un dispositivo (Bluetooth, AirPlay…). La app retrasa los demás activos lo
/// necesario para que todos suenen a la vez.
private struct DelayControl: View {
    let model: MixerModel
    let row: MixerModel.DeviceRow

    private var latency: Binding<Int> {
        Binding(
            get: { row.latencyMs },
            set: { model.setDeviceLatency(row.id, milliseconds: $0) }
        )
    }

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "timer")
                .foregroundStyle(.secondary)
                .font(.caption)
            Text("Retardo")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("", value: latency, format: .number.grouping(.never))
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .font(.caption.monospacedDigit())
                .frame(width: 52)
                .accessibilityLabel("Retardo de este dispositivo en milisegundos")
            Text(verbatim: "ms")
                .font(.caption)
                .foregroundStyle(.secondary)
            Stepper("", value: latency, in: 0...DelaySync.maximumMilliseconds, step: 1)
                .labelsHidden()
                .accessibilityLabel("Ajustar el retardo")
            Spacer(minLength: 4)
            if row.addedDelayMs > 0 {
                Text(verbatim: "+\(row.addedDelayMs) ms")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .help("La app le añade \(row.addedDelayMs) ms para ir a la par con el más lento")
            }
        }
        .controlSize(.small)
        .help("Cuánto tarda este dispositivo en sonar. La app retrasa los demás para que todos vayan a la par.")
    }
}

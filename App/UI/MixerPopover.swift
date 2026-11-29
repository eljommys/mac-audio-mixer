import AppKit
import AudioCore
import ServiceManagement
import SwiftUI

/// La ventana del mezclador que se abre desde la barra de menús.
struct MixerPopover: View {
    let model: MixerModel
    @AppStorage(Preferences.hasSeenWelcome) private var hasSeenWelcome = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !hasSeenWelcome {
                WelcomeCard { hasSeenWelcome = true }
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
            }
            if model.audioAccess == .missing {
                AccessBanner(model: model)
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
            }

            SectionHeader("Salida")
            DeviceSection(model: model)

            Divider().padding(.vertical, 8)

            SectionHeader("Aplicaciones")
            AppSection(model: model)

            Divider().padding(.top, 8)
            Footer()
        }
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct SectionHeader: View {
    let title: LocalizedStringKey

    init(_ title: LocalizedStringKey) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 4)
    }
}

// MARK: Bienvenida y permiso

private struct WelcomeCard: View {
    let dismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Mixer vive aquí, en la barra de menús")
                .font(.headline)
            Text("Cada app que suene aparecerá sola en la lista. La primera vez que cambies el volumen de una, macOS te pedirá permiso para acceder al audio del sistema: hace falta para ajustarlo. El sonido no se graba ni sale de tu Mac.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Entendido", action: dismiss)
                .controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
    }
}

private struct AccessBanner: View {
    let model: MixerModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Mixer no está recibiendo audio", systemImage: "exclamationmark.triangle.fill")
                .font(.headline)
                .symbolRenderingMode(.multicolor)
            Text("Si hay alguna app sonando, falta el permiso «Grabación de audio del sistema». Actívalo para Mixer en Ajustes del Sistema y vuelve a abrir la app. Mientras tanto no se cambia el volumen de ninguna app.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Abrir Ajustes") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Button("Reintentar") { model.retryAudioAccess() }
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: Pie

private struct Footer: View {
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        HStack {
            Toggle("Abrir al iniciar sesión", isOn: Binding(
                get: { launchesAtLogin },
                set: { enabled in
                    do {
                        if enabled {
                            try SMAppService.mainApp.register()
                        } else {
                            try SMAppService.mainApp.unregister()
                        }
                    } catch {
                        NSLog("Mixer: no se pudo cambiar el inicio de sesión: \(error.localizedDescription)")
                    }
                    launchesAtLogin = SMAppService.mainApp.status == .enabled
                }
            ))
            .toggleStyle(.checkbox)
            .font(.callout)

            Spacer()

            Menu {
                Button("Ajustes de sonido del sistema…") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                Divider()
                Button("Salir de Mixer") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Más opciones")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

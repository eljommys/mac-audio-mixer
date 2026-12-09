#if DEBUG
import AppKit
import AudioCore
import CoreAudio
import SwiftUI

/// Genera las capturas para la Mac App Store con datos de ejemplo (2560×1600, en blanco y negro).
/// Uso: `Mixer --selftest screenshots -AppleLanguages "(es)"`
enum Screenshots {
    static let canvas = CGSize(width: 960, height: 600)   // puntos; se dibuja a 2560×1600 px

    private static var isSpanish: Bool {
        (Bundle.main.preferredLocalizations.first ?? "es").hasPrefix("es")
    }

    private static func text(_ es: String, _ en: String) -> String { isSpanish ? es : en }

    struct Shot {
        let file: String
        let dark: Bool
        let title: String
        let subtitle: String
        let bullets: [String]
        let configure: (MixerModel) -> Void
    }

    static func run() {
        let welcomeSeen = UserDefaults.standard.bool(forKey: Preferences.hasSeenWelcome)
        UserDefaults.standard.set(true, forKey: Preferences.hasSeenWelcome)

        let folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("screenshots")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let language = isSpanish ? "es" : "en"

        for (index, shot) in shots().enumerated() {
            let model = MixerModel(settings: SettingsStore(defaults: UserDefaults(suiteName: "com.rackslabs.mixer.screenshots")!))
            shot.configure(model)
            let view = ShotView(shot: shot, model: model)
            let url = folder.appendingPathComponent("\(language)-\(index + 1)-\(shot.file).png")
            render(view, dark: shot.dark, to: url)
            SelfTest.log("captura: \(url.path)")
        }
        UserDefaults.standard.set(welcomeSeen, forKey: Preferences.hasSeenWelcome)
        SelfTest.log("== FIN ==")
        exit(0)
    }

    private static func render<V: View>(_ view: V, dark: Bool, to url: URL) {
        let host = NSHostingView(rootView: view.frame(width: canvas.width, height: canvas.height))
        host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: canvas), styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.appearance = host.appearance
        window.contentView = host
        host.frame = NSRect(origin: .zero, size: canvas)
        host.layoutSubtreeIfNeeded()
        host.display()
        // Se dibuja directamente a 2560×1600 px: más píxeles por punto que la pantalla, así que todo sale nítido.
        let target = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 2560, pixelsHigh: 1600,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        target.size = canvas
        host.cacheDisplay(in: host.bounds, to: target)
        try? target.representation(using: .png, properties: [:])?.write(to: url)
    }

    // MARK: Datos de ejemplo

    private static func device(_ id: UInt32, _ uid: String, _ name: String, transport: UInt32) -> OutputDevice {
        OutputDevice(id: id, uid: uid, name: name, transport: transport, hasHardwareVolume: true, hasHardwareMute: true)
    }

    private static var speakers: OutputDevice {
        device(1, "speakers", text("Altavoces del MacBook Pro", "MacBook Pro Speakers"), transport: kAudioDeviceTransportTypeBuiltIn)
    }
    private static var airpods: OutputDevice {
        device(2, "airpods", "AirPods Pro", transport: kAudioDeviceTransportTypeBluetooth)
    }
    private static var display: OutputDevice {
        device(3, "display", "Studio Display", transport: kAudioDeviceTransportTypeDisplayPort)
    }
    private static var homepod: OutputDevice {
        device(4, "homepod", text("HomePod del salón", "Living Room HomePod"), transport: kAudioDeviceTransportTypeAirPlay)
    }

    private static func app(_ key: String, _ name: String, _ path: String, volume: Float, muted: Bool = false, active: Bool = true) -> MixerModel.AppRow {
        MixerModel.AppRow(
            identity: AppIdentity(key: key, name: name, bundleURL: URL(fileURLWithPath: path)),
            volume: volume, isMuted: muted, isActive: active, isIgnored: false
        )
    }

    private static func apps(_ volumes: [String: Float], muted: Set<String> = []) -> [MixerModel.AppRow] {
        let all = [
            app("facetime", "FaceTime", "/System/Applications/FaceTime.app", volume: 1),
            app("music", text("Música", "Music"), "/System/Applications/Music.app", volume: 0.35),
            app("podcasts", "Podcasts", "/System/Applications/Podcasts.app", volume: 0.8),
            app("safari", "Safari", "/Applications/Safari.app", volume: 0.6),
            app("tv", "TV", "/System/Applications/TV.app", volume: 0.7),
        ]
        return all.compactMap { row in
            guard let volume = volumes[row.id] else { return nil }
            var row = row
            row.volume = volume
            row.isMuted = muted.contains(row.id)
            return row
        }
    }

    private static let levels: [String: Float] = ["facetime": 0.55, "music": 0.12, "podcasts": 0.4, "safari": 0.3, "tv": 0.45]

    private static func devices(selected: [OutputDevice], volumes: [Float], others: [OutputDevice], latencies: [Int] = []) -> [MixerModel.DeviceRow] {
        let own = selected.indices.map { $0 < latencies.count ? latencies[$0] : 0 }
        let added = DelaySync.compensation(forLatencies: own)
        let active = selected.enumerated().map { index, device in
            MixerModel.DeviceRow(
                device: device, isSelected: true, isPrimary: index == 0, volume: volumes[index], isMuted: false,
                latencyMs: own[index], addedDelayMs: added[index]
            )
        }
        let rest = others.map {
            MixerModel.DeviceRow(device: $0, isSelected: false, isPrimary: false, volume: 0.5, isMuted: false)
        }
        return active + rest
    }

    private static func shots() -> [Shot] {
        [
            Shot(
                file: "volumen-por-app", dark: true,
                title: text("Cada app,\na su volumen.", "Every app,\nat its own volume."),
                subtitle: text(
                    "Baja la música sin tocar la videollamada. Las apps aparecen solas en cuanto suenan.",
                    "Turn the music down without touching your call. Apps show up on their own as soon as they play."
                ),
                bullets: [],
                configure: {
                    $0.showcase(
                        devices: devices(selected: [speakers], volumes: [0.62], others: [airpods, display]),
                        apps: apps(["facetime": 1, "music": 0.3, "safari": 0.55]),
                        levels: levels
                    )
                }
            ),
            Shot(
                file: "varios-dispositivos", dark: false,
                title: text("Suena en varios\nsitios a la vez.", "Play through several\ndevices at once."),
                subtitle: text(
                    "Marca los altavoces y auriculares que quieras: suenan sincronizados, cada uno con su volumen.",
                    "Tick the speakers and headphones you want: they play in sync, each at its own volume."
                ),
                bullets: [],
                configure: {
                    $0.showcase(
                        devices: devices(selected: [speakers, airpods], volumes: [0.7, 0.45], others: [display, homepod], latencies: [0, 50]),
                        apps: apps(["music": 0.8, "tv": 0.65]),
                        levels: levels
                    )
                }
            ),
            Shot(
                file: "teclas-de-volumen", dark: true,
                title: text("Tus teclas de volumen,\npara todo.", "Your volume keys,\nfor everything."),
                subtitle: text(
                    "Las teclas del teclado suben y bajan a la vez todos los dispositivos activos.",
                    "Your keyboard's volume keys move every active device at once."
                ),
                bullets: [],
                configure: {
                    $0.showcase(
                        devices: devices(selected: [airpods, speakers], volumes: [0.55, 0.4], others: [display]),
                        apps: apps(["podcasts": 0.8, "safari": 0.5]),
                        levels: levels
                    )
                }
            ),
            Shot(
                file: "silencio", dark: false,
                title: text("Silencia solo\nlo que molesta.", "Mute only\nwhat bothers you."),
                subtitle: text(
                    "Un clic y esa app calla. El resto sigue sonando igual, y cada app recuerda su volumen.",
                    "One click and that app goes quiet. Everything else keeps playing. Each app's volume is remembered."
                ),
                bullets: [],
                configure: {
                    $0.showcase(
                        devices: devices(selected: [speakers], volumes: [0.5], others: [airpods]),
                        apps: apps(["facetime": 1, "music": 0.4, "safari": 0.6, "tv": 0.7], muted: ["safari"]),
                        levels: levels.merging(["safari": 0]) { $1 }
                    )
                }
            ),
            Shot(
                file: "privado", dark: true,
                title: text("Ligero y privado.", "Light and private."),
                subtitle: text(
                    "Usa la tecnología de audio de macOS. Nada más que instalar.",
                    "Built on the audio technology inside macOS. Nothing else to install."
                ),
                bullets: [
                    text("Sin drivers ni extensiones del sistema", "No drivers or system extensions"),
                    text("El sonido no se graba ni sale de tu Mac", "Sound is never recorded and never leaves your Mac"),
                    text("No recoge ningún dato", "Collects no data"),
                    text("Ábrelo con un atajo aunque la cámara tape el icono", "Open it with a shortcut even if the notch hides its icon"),
                ],
                configure: {
                    $0.showcase(
                        devices: devices(selected: [speakers], volumes: [0.6], others: [airpods, display]),
                        apps: apps(["music": 0.45, "podcasts": 0.75]),
                        levels: levels
                    )
                }
            ),
        ]
    }
}

/// Composición de una captura: titular a la izquierda, barra de menús arriba y el mezclador debajo de su icono.
private struct ShotView: View {
    let shot: Screenshots.Shot
    let model: MixerModel

    private var ink: Color { shot.dark ? .white : .black }
    private var paper: Color { shot.dark ? .black : .white }

    var body: some View {
        ZStack(alignment: .topLeading) {
            paper

            // Un degradado muy suave para que el fondo no sea plano.
            RadialGradient(
                colors: [ink.opacity(shot.dark ? 0.10 : 0.06), .clear],
                center: UnitPoint(x: 0.75, y: 0.4), startRadius: 10, endRadius: 560
            )

            MenuBarStrip(dark: shot.dark)

            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 22) {
                    Text(shot.title)
                        .font(.system(size: 50, weight: .bold))
                        .tracking(-1)
                        .lineSpacing(-4)
                        .foregroundStyle(ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(shot.subtitle)
                        .font(.system(size: 19, weight: .regular))
                        .foregroundStyle(ink.opacity(0.62))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    if !shot.bullets.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(shot.bullets, id: \.self) { bullet in
                                HStack(alignment: .firstTextBaseline, spacing: 12) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                    Text(bullet)
                                        .font(.system(size: 16, weight: .medium))
                                }
                                .foregroundStyle(ink.opacity(0.85))
                            }
                        }
                        .padding(.top, 8)
                    }
                }
                .frame(width: 440, alignment: .leading)
                .padding(.leading, 64)

                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity)
            .padding(.top, 24)

            // El mezclador, colgando del icono de la barra de menús.
            MixerPopover(model: model, presentation: Presentation())
                .background(shot.dark ? Color(white: 0.13) : Color(white: 0.98))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(ink.opacity(shot.dark ? 0.16 : 0.10), lineWidth: 1)
                )
                .shadow(color: .black.opacity(shot.dark ? 0.6 : 0.18), radius: 40, y: 18)
                .offset(x: 960 - 340 - 56, y: 46)
        }
        .frame(width: Screenshots.canvas.width, height: Screenshots.canvas.height)
        .clipped()
    }
}

/// Una barra de menús simplificada, con el icono de la app resaltado.
private struct MenuBarStrip: View {
    let dark: Bool

    var body: some View {
        let ink: Color = dark ? .white : .black
        HStack(spacing: 22) {
            Image(systemName: "apple.logo")
                .font(.system(size: 16, weight: .semibold))
            Spacer()
            Group {
                Image(systemName: "wifi")
                Image(systemName: "battery.75percent")
                Image(systemName: "magnifyingglass")
                Image(systemName: "switch.2")
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(ink.opacity(0.75))

            Image(systemName: "slider.vertical.3")
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 34, height: 24)
                .background(ink.opacity(0.16), in: RoundedRectangle(cornerRadius: 6))
                // Alineado con el mezclador que cuelga debajo.
                // El mezclador mide 340 y está a 56 del borde: su centro queda a 226 del borde derecho.
                .padding(.trailing, 226 - 17 - 22 - 22 - 34 - 22)
            Text("9:41")
                .font(.system(size: 15, weight: .medium))
                .hidden()
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 22)
        .frame(height: 30)
        .background(ink.opacity(dark ? 0.08 : 0.04))
    }
}
#endif

import AppKit
import AudioCore
import Observation
import SwiftUI

@main
enum MixerMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

/// Dónde se está mostrando el mezclador, para que la interfaz pueda adaptar sus avisos.
@Observable
final class Presentation {
    /// El icono de la barra de menús está escondido detrás de la cámara (o fuera de la pantalla).
    var isIconHidden = false
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let model = MixerModel()
    private let presentation = Presentation()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var panel: MixerPanel?
    private var levelTimer: Timer?
    private var iconObservers: [NSObjectProtocol] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "--selftest") {
            let arguments = Array(CommandLine.arguments.dropFirst(index + 1))
            if arguments.first == "model" {
                SelfTest.runModel(arguments: Array(arguments.dropFirst()))
                return
            }
            if arguments.first == "statusitem" {
                setUpStatusItem()
                DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
                    let window = self?.statusItem?.button?.window
                    print("ventana:", window.map { "\($0.frame)" } ?? "ninguna",
                          "oculto:", StatusItemPlacement.isHidden(self?.statusItem?.button))
                    fflush(stdout)
                    exit(0)
                }
                return
            }
            if arguments.first == "latency" {
                SelfTest.runLatency(arguments: Array(arguments.dropFirst()))
                return
            }
            if arguments.first == "screenshots" {
                Screenshots.run()
                return
            }
            if arguments.first == "hotkey" {
                SelfTest.runHotKey()
                return
            }
            if arguments.first == "ui" {
                SelfTest.runInterface(arguments: Array(arguments.dropFirst()))
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                SelfTest.run(arguments: arguments)
                exit(0)
            }
            return
        }
        #endif

        // Una sola copia en marcha, registro técnico y vigilancia de macOS («siempre abierto»).
        let proceed = AppLifecycle.shared.startUp(
            onShow: { [weak self] in self?.showMixer() },
            onShutdown: { [weak self] in self?.model.shutdown() }
        )
        guard proceed else { exit(0) }
        model.start()
        setUpStatusItem()
        setUpPopover()
        HotKeySettings.shared.activate { [weak self] in self?.toggleMixer() }

        // Se mira la posición del icono cuando macOS ya ha colocado la barra de menús.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self else { return }
            self.updateIconVisibility()
            let firstTime = !UserDefaults.standard.bool(forKey: Preferences.hasSeenWelcome)
            let hiddenNoticeNotShown = self.presentation.isIconHidden
                && !UserDefaults.standard.bool(forKey: Preferences.hasSeenHiddenIconNotice)
            // Se abre sola la primera vez, y también la primera vez que el icono queda escondido,
            // para que se sepa cómo llegar a ella.
            if firstTime || hiddenNoticeNotShown {
                UserDefaults.standard.set(true, forKey: Preferences.hasSeenHiddenIconNotice)
                self.showMixer()
            }
        }
    }

    /// Abrir la app otra vez (Launchpad, Spotlight, Finder) muestra el mezclador.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMixer()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Al desmontar las cadenas, cada app vuelve a sonar por su vía normal.
        model.shutdown()
        // Solo «Salir del mezclador» (o apagar el Mac) termina con 0. Cualquier otro cierre termina
        // con 1, y macOS reabre la app si «siempre abierto» está activo.
        let code = AppLifecycle.shared.exitCodeForTermination()
        if code != 0 { exit(code) }
    }

    // MARK: Barra de menús

    private static let statusItemName = "com.rackslabs.mixer.statusitem"

    private func setUpStatusItem() {
        // macOS coloca los iconos nuevos a la izquierda del todo; con la barra llena, en un Mac con notch
        // eso es detrás de la cámara. La primera vez se coloca a la derecha, junto al Centro de Control,
        // que nunca queda tapado. Si el usuario lo mueve (⌘ + arrastrar), macOS guarda su posición.
        let positionKey = "NSStatusItem Preferred Position \(Self.statusItemName)"
        if UserDefaults.standard.object(forKey: positionKey) == nil {
            UserDefaults.standard.set(250.0, forKey: positionKey)
        }
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(
                systemSymbolName: "slider.vertical.3",
                accessibilityDescription: String(localized: "Mezclador de volumen")
            )
            image?.isTemplate = true
            button.image = image
            button.toolTip = String(localized: "Mezclador de volumen")
            button.target = self
            button.action = #selector(togglePopoverFromIcon)
        }
        item.behavior = []
        item.autosaveName = Self.statusItemName
        statusItem = item

        // La barra se recoloca al abrir o cerrar otras apps con icono, o al cambiar de pantalla.
        if let window = item.button?.window {
            let center = NotificationCenter.default
            iconObservers = [
                center.addObserver(forName: NSWindow.didMoveNotification, object: window, queue: .main) { [weak self] _ in
                    self?.updateIconVisibility()
                },
                center.addObserver(forName: NSWindow.didChangeScreenNotification, object: window, queue: .main) { [weak self] _ in
                    self?.updateIconVisibility()
                },
                center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
                    self?.updateIconVisibility()
                },
            ]
        }
    }

    private var lastLoggedIconState: String?

    private func updateIconVisibility() {
        let hidden = StatusItemPlacement.isHidden(statusItem?.button)
        if presentation.isIconHidden != hidden {
            presentation.isIconHidden = hidden
        }
        // Registro: ayuda a distinguir «la app se cerró» de «el icono está escondido tras la cámara».
        // Se anota cuando el estado lleva un segundo estable (al colocarse, macOS lo mueve varias veces).
        iconLogWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            let hidden = StatusItemPlacement.isHidden(self.statusItem?.button)
            let x = self.statusItem?.button?.window.map { Int($0.frame.midX) }
            let state = hidden
                ? "icono oculto (tras la cámara o fuera de pantalla), x=\(x.map(String.init) ?? "?")"
                : "icono visible, x=\(x.map(String.init) ?? "?")"
            if state != self.lastLoggedIconState {
                self.lastLoggedIconState = state
                Diagnostics.log(state)
            }
        }
        iconLogWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private var iconLogWork: DispatchWorkItem?

    private func setUpPopover() {
        popover.contentViewController = makeHostingController(inPanel: false)
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
    }

    private func makeHostingController(inPanel: Bool) -> NSViewController {
        let root = MixerPopover(model: model, presentation: presentation)
        guard inPanel else {
            let controller = NSHostingController(rootView: root)
            controller.sizingOptions = .preferredContentSize
            return controller
        }
        // El panel no tiene el fondo del globo del sistema: se le pone el mismo material.
        let controller = NSHostingController(rootView: root
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.separator, lineWidth: 0.5))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous)))
        controller.sizingOptions = .preferredContentSize
        return controller
    }

    // MARK: Mostrar y ocultar

    @objc private func togglePopoverFromIcon() {
        toggleMixer()
    }

    private var isMixerShown: Bool {
        popover.isShown || panel?.isVisible == true
    }

    private func toggleMixer() {
        if isMixerShown {
            hideMixer()
        } else {
            showMixer()
        }
    }

    private func hideMixer() {
        if popover.isShown { popover.performClose(nil) }
        panel?.close()
    }

    /// Junto al icono si se ve; si no, en un panel flotante arriba a la derecha.
    private func showMixer() {
        guard !isMixerShown else { return }
        updateIconVisibility()
        model.refreshNow()

        if !presentation.isIconHidden, let button = statusItem?.button {
            NSApp.activate(ignoringOtherApps: true)
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        } else {
            let panel = self.panel ?? {
                let panel = MixerPanel(contentViewController: makeHostingController(inPanel: true))
                panel.onClose = { [weak self] in self?.mixerDidClose() }
                self.panel = panel
                return panel
            }()
            panel.contentViewController?.view.layoutSubtreeIfNeeded()
            let size = panel.contentViewController?.view.fittingSize ?? panel.frame.size
            panel.setContentSize(size)
            // El panel no activa la app: se puede usar sin quitarle el foco a lo que estés haciendo.
            panel.show(anchoredAt: StatusItemPlacement.fallbackTopRight())
        }
        startLevelTimer()
    }

    func popoverDidClose(_ notification: Notification) {
        mixerDidClose()
    }

    private func mixerDidClose() {
        guard !isMixerShown else { return }
        levelTimer?.invalidate()
        levelTimer = nil
    }

    /// Los medidores solo se actualizan mientras el mezclador está a la vista.
    private func startLevelTimer() {
        guard levelTimer == nil else { return }
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.model.refreshLevels()
        }
        RunLoop.main.add(timer, forMode: .common)
        levelTimer = timer
    }
}

enum Preferences {
    static let hasSeenWelcome = "hasSeenWelcome"
    static let hasSeenHiddenIconNotice = "hasSeenHiddenIconNotice"
}

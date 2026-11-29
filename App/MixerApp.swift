import AppKit
import AudioCore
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

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private let model = MixerModel()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var levelTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        #if DEBUG
        if let index = CommandLine.arguments.firstIndex(of: "--selftest") {
            let arguments = Array(CommandLine.arguments.dropFirst(index + 1))
            if arguments.first == "model" {
                SelfTest.runModel(arguments: Array(arguments.dropFirst()))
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

        model.start()
        setUpStatusItem()
        setUpPopover()

        // La primera vez se abre sola para que se vea dónde vive la app.
        if !UserDefaults.standard.bool(forKey: Preferences.hasSeenWelcome) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                self?.showPopover()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Al desmontar las cadenas, cada app vuelve a sonar por su vía normal.
        model.shutdown()
    }

    // MARK: Barra de menús

    private func setUpStatusItem() {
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
            button.action = #selector(togglePopover)
        }
        item.behavior = []
        item.autosaveName = "com.rackslabs.mixer.statusitem"
        statusItem = item
    }

    private func setUpPopover() {
        let controller = NSHostingController(rootView: MixerPopover(model: model))
        controller.sizingOptions = .preferredContentSize
        popover.contentViewController = controller
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem?.button, !popover.isShown else { return }
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()

        // Los medidores solo se actualizan mientras la ventana está a la vista.
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.model.refreshLevels()
        }
        RunLoop.main.add(timer, forMode: .common)
        levelTimer = timer
    }

    func popoverDidClose(_ notification: Notification) {
        levelTimer?.invalidate()
        levelTimer = nil
    }
}

enum Preferences {
    static let hasSeenWelcome = "hasSeenWelcome"
}

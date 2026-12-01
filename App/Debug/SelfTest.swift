#if DEBUG
import AppKit
import Carbon.HIToolbox
import AudioCore
import CoreAudio
import Darwin
import SwiftUI

/// Diagnóstico de desarrollo: comprueba dentro del sandbox las piezas de las que depende la app.
/// Uso: `Mixer --selftest <pid> [texto del nombre de un segundo dispositivo]`
enum SelfTest {
    static func log(_ text: String) {
        print(text)
        fflush(stdout)
    }

    static func run(arguments: [String]) {
        if arguments.first == "autostart" {
            runAutoStart(arguments: Array(arguments.dropFirst()))
            return
        }
        if arguments.first == "update" {
            runProcessUpdate(arguments: Array(arguments.dropFirst()))
            return
        }
        log("== Mixer selftest ==")
        log("sandbox: \(ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] ?? "NO")")

        dumpDevices()
        dumpProcesses()

        guard let pidText = arguments.first, let pid = pid_t(pidText) else {
            log("sin PID: fin")
            return
        }
        guard let process = AudioProcesses.all().first(where: { $0.pid == pid }) else {
            log("ERROR: el PID \(pid) no está registrado en el sistema de audio")
            return
        }
        log("proceso objetivo: objeto \(process.id), sonando=\(process.isRunningOutput), dispositivos=\(AudioProcesses.outputDevices(process.id))")

        let devices = Devices.allOutputs()
        guard let defaultID = Devices.defaultOutputID(), let main = devices.first(where: { $0.id == defaultID }) else {
            log("ERROR: sin dispositivo por defecto")
            return
        }

        log("\n-- A: un dispositivo (\(main.name)) --")
        runPipeline(process: process, outputs: [main])

        if arguments.count > 1, let second = devices.first(where: { $0.name.localizedCaseInsensitiveContains(arguments[1]) && $0.id != main.id }) {
            log("\n-- B: dos dispositivos (\(main.name) + \(second.name)) --")
            runPipeline(process: process, outputs: [main, second])
        }

        log("\n-- C: volumen y dispositivo por defecto --")
        var notifications = 0
        let listeners = Devices.volumeListeners(main.id, queue: .global()) { notifications += 1 }
        log("listeners registrados: \(listeners.count)")
        if let volume = Devices.volume(main.id) {
            do {
                try Devices.setVolume(main.id, max(0, volume - 0.05))
                Thread.sleep(forTimeInterval: 0.3)
                log("volumen \(volume) -> \(Devices.volume(main.id) ?? -1)")
                try Devices.setVolume(main.id, volume)
                Thread.sleep(forTimeInterval: 0.3)
                log("restaurado a \(Devices.volume(main.id) ?? -1); avisos por cambio propio: \(notifications)")
            } catch {
                log("ERROR al cambiar volumen: \(error)")
            }
        } else {
            log("el dispositivo por defecto no tiene volumen")
        }
        do {
            try Devices.setDefaultOutput(main.id)
            log("fijar dispositivo por defecto: OK")
        } catch {
            log("ERROR al fijar dispositivo por defecto: \(error)")
        }

        notifications = 0
        log("ESPERANDO cambio externo de volumen (6 s)…")
        Thread.sleep(forTimeInterval: 6)
        log("avisos por cambio externo: \(notifications)")
        _ = listeners
        log("== FIN ==")
    }

    private static func runPipeline(process: AudioProcess, outputs: [OutputDevice]) {
        do {
            let started = Date()
            let pipeline = try AppTapPipeline(name: "selftest", processObjects: [process.id], outputs: outputs)
            pipeline.notes.forEach { log("  \($0)") }
            try pipeline.start()
            log("  montada y arrancada en \(Int(Date().timeIntervalSince(started) * 1000)) ms")
            for step in 0..<8 {
                Thread.sleep(forTimeInterval: 0.5)
                if step == 2 { pipeline.setAppGain(0.25); log("  ganancia -> 0.25") }
                if step == 5 { pipeline.setAppGain(1); log("  ganancia -> 1") }
                log("  t=\(Double(step + 1) / 2)s frames=\(pipeline.framesRendered) picoEntrada=\(pipeline.inputPeak) picoSalida=\(pipeline.takePeak())")
            }
            pipeline.stop()
            log("  parada")
        } catch {
            log("  ERROR: \(error)")
        }
    }

    /// Maneja el modelo real, sin interfaz, y va imprimiendo lo que pasa.
    /// Uso: `--selftest model <pid> [texto del nombre de un segundo dispositivo]`
    static func runModel(arguments: [String]) {
        guard let pidText = arguments.first, let pid = pid_t(pidText) else { exit(1) }
        let suite = "com.rackslabs.mixer.selftest"
        UserDefaults().removePersistentDomain(forName: suite)
        let settings = SettingsStore(defaults: UserDefaults(suiteName: suite)!)
        let model = MixerModel(settings: settings)
        model.start()

        func dump(_ title: String) {
            log("\n[\(title)]")
            for row in model.devices where row.isSelected || arguments.count > 1 && row.device.name.localizedCaseInsensitiveContains(arguments[1]) {
                log("  disp \(row.isPrimary ? "*" : row.isSelected ? "+" : " ") \(row.device.name) vol=\(row.volume) mute=\(row.isMuted)")
            }
            for row in model.apps {
                log("  app \(row.isActive ? "♪" : " ") \(row.identity.name) [\(row.id)] vol=\(row.volume) mute=\(row.isMuted) nivel=\(model.levels[row.id].map { String($0) } ?? "-")")
            }
            model.diagnostics().forEach { log("  \($0)") }
        }

        guard let process = AudioProcesses.all().first(where: { $0.pid == pid }),
              let identity = AppResolver().identity(for: process) else {
            log("ERROR: proceso \(pid) no encontrado")
            exit(1)
        }
        let key = identity.key
        let second = arguments.count > 1 ? model.devices.first { $0.device.name.localizedCaseInsensitiveContains(arguments[1]) && !$0.isSelected } : nil
        let secondVolume = second.map(\.volume)
        log("== modelo == app objetivo: \(identity.name) [\(key)]")

        var steps: [(Double, () -> Void)] = []
        var clock = 0.0
        func after(_ seconds: Double, _ work: @escaping () -> Void) { clock += seconds; steps.append((clock, work)) }

        after(1.0) { dump("inicio: sin tocar nada no debe haber cadenas") }
        after(0.2) { model.setAppVolume(key, 0.5); log("\n-> volumen de la app al 50 %") }
        after(1.0) { model.refreshLevels(); dump("1 s después") }
        after(1.5) { model.refreshLevels() }
        after(0.5) { model.refreshLevels(); dump("3 s después: cadena real con señal; nivel ~ entrada × 0,25") }
        after(0.2) { model.setAppMuted(key, true); log("\n-> app silenciada") }
        after(1.0) { model.refreshLevels(); model.refreshLevels(); dump("silenciada: nivel ~0") }
        after(0.2) { model.setAppMuted(key, false) }
        if let second {
            after(0.5) { model.toggleSelection(second.id); log("\n-> añadido segundo dispositivo: \(second.device.name)") }
            after(2.5) { model.refreshLevels(); dump("dos dispositivos") }
            after(0.2) { log("ESPERANDO cambio externo de volumen") }
            after(3.0) { dump("tras el cambio externo: el segundo dispositivo debe haber seguido al principal"); log("RESTAURA") }
            after(3.0) { dump("tras restaurar desde fuera") }
            after(0.2) { model.setMasterVolume(model.masterVolume - 0.1); log("\n-> volumen general −10") }
            after(0.8) { dump("tras bajar el general") }
            after(0.2) { model.setMasterVolume(model.masterVolume + 0.1) }
            after(0.8) { dump("tras restaurar el general") }
            after(0.2) { model.toggleSelection(second.id); log("\n-> quitado el segundo dispositivo") }
            after(1.5) { if let secondVolume { model.setDeviceVolume(second.id, secondVolume) } }
        }
        after(0.5) { model.setAppVolume(key, 1); log("\n-> app de vuelta al 100 %") }
        after(1.5) { dump("final: no debe quedar ninguna cadena") }
        after(0.2) {
            model.shutdown()
            UserDefaults().removePersistentDomain(forName: suite)
            log("== FIN ==")
            exit(0)
        }
        for (time, work) in steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + time, execute: work)
        }
    }

    /// Dibuja la ventana del mezclador fuera de pantalla y la saca por la salida estándar como PNG en base64.
    /// Uso: `--selftest ui <pid> [texto del nombre de un segundo dispositivo]`
    static func runInterface(arguments: [String]) {
        let suite = "com.rackslabs.mixer.selftest"
        UserDefaults().removePersistentDomain(forName: suite)
        let model = MixerModel(settings: SettingsStore(defaults: UserDefaults(suiteName: suite)!))
        model.start()
        let welcomeSeen = UserDefaults.standard.bool(forKey: Preferences.hasSeenWelcome)
        let presentation = Presentation()

        func snapshot(_ name: String, dark: Bool) {
            let view = NSHostingView(rootView: MixerPopover(model: model, presentation: presentation))
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 400), styleMask: [.borderless], backing: .buffered, defer: false)
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.backgroundColor = .windowBackgroundColor
            window.contentView = view
            view.layoutSubtreeIfNeeded()
            let size = view.fittingSize
            window.setContentSize(size)
            view.frame = NSRect(origin: .zero, size: size)
            view.layoutSubtreeIfNeeded()
            view.display()
            guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
            view.cacheDisplay(in: view.bounds, to: rep)
            if let png = rep.representation(using: .png, properties: [:]) {
                log("PNG \(name) \(png.base64EncodedString())")
            }
        }

        let pid = arguments.first.flatMap { pid_t($0) } ?? 0
        let key = AudioProcesses.all().first { $0.pid == pid }.flatMap { AppResolver().identity(for: $0)?.key }
        let second = arguments.count > 1 ? model.devices.first { $0.device.name.localizedCaseInsensitiveContains(arguments[1]) && !$0.isSelected } : nil

        var clock = 0.0
        func after(_ seconds: Double, _ work: @escaping () -> Void) {
            clock += seconds
            DispatchQueue.main.asyncAfter(deadline: .now() + clock, execute: work)
        }
        after(1.0) {
            UserDefaults.standard.set(false, forKey: Preferences.hasSeenWelcome)
            snapshot("bienvenida", dark: false)
            UserDefaults.standard.set(true, forKey: Preferences.hasSeenWelcome)
            presentation.isIconHidden = true
            snapshot("icono-oculto", dark: false)
            presentation.isIconHidden = false
        }
        after(0.3) {
            if let key { model.setAppVolume(key, 0.6) }
            if let second { model.toggleSelection(second.id) }
        }
        after(2.5) { model.refreshLevels(); snapshot("claro", dark: false); snapshot("oscuro", dark: true) }
        after(0.3) {
            if let second { model.toggleSelection(second.id) }
            if let key { model.setAppVolume(key, 1) }
        }
        after(1.0) {
            model.shutdown()
            UserDefaults.standard.set(welcomeSeen, forKey: Preferences.hasSeenWelcome)
            UserDefaults().removePersistentDomain(forName: suite)
            log("== FIN ==")
            exit(0)
        }
    }

    /// Cambia en caliente los procesos capturados por una cadena.
    /// Uso: `--selftest update <pid1> <pid2>`
    private static func runProcessUpdate(arguments: [String]) {
        let pids = arguments.compactMap { pid_t($0) }
        let processes = AudioProcesses.all()
        guard pids.count == 2,
              let first = processes.first(where: { $0.pid == pids[0] }),
              let second = processes.first(where: { $0.pid == pids[1] }),
              let defaultID = Devices.defaultOutputID(),
              let main = Devices.allOutputs().first(where: { $0.id == defaultID }) else {
            log("ERROR: faltan procesos o dispositivo")
            return
        }
        func measure(_ pipeline: AppTapPipeline, _ title: String) {
            Thread.sleep(forTimeInterval: 0.4)
            _ = pipeline.takePeak()
            Thread.sleep(forTimeInterval: 0.8)
            log("\(title): pico=\(pipeline.takePeak())")
        }
        do {
            let pipeline = try AppTapPipeline(name: "update", processObjects: [first.id], outputs: [main])
            try pipeline.start()
            measure(pipeline, "solo el primero")
            log("añadir el segundo -> \(pipeline.updateProcesses([first.id, second.id]))")
            measure(pipeline, "los dos")
            log("dejar solo el segundo -> \(pipeline.updateProcesses([second.id]))")
            measure(pipeline, "solo el segundo")
            pipeline.stop()
        } catch {
            log("ERROR: \(error)")
        }
        log("== FIN ==")
    }

    /// Comprueba nombres de teclas, registro, conflictos y persistencia del atajo.
    static func runHotKey() {
        log("== atajo ==")
        let samples: [(UInt32, UInt32)] = [
            (UInt32(kVK_ANSI_V), UInt32(controlKey | optionKey)),
            (UInt32(kVK_ANSI_M), UInt32(cmdKey | shiftKey)),
            (UInt32(kVK_ANSI_Semicolon), UInt32(controlKey)),   // en teclado español es la Ñ
            (UInt32(kVK_F5), 0),
            (UInt32(kVK_Space), UInt32(optionKey | cmdKey)),
        ]
        for (key, mods) in samples {
            log("  tecla \(key) mods \(mods) -> \(KeyCombo(keyCode: key, modifiers: mods).displayString)")
        }

        let combo = KeyCombo(keyCode: UInt32(kVK_ANSI_J), modifiers: UInt32(controlKey | optionKey | cmdKey))
        do {
            let first = try HotKey(combo) {}
            log("  registrar \(combo.displayString): OK")
            do {
                _ = try HotKey(combo) {}
                log("  registrar otra vez: OK (no detecta conflicto)")
            } catch let error as HotKey.RegistrationError {
                log("  registrar otra vez: ocupado=\(error.isTaken) status=\(error.status)")
            }
            _ = first
        } catch {
            log("  ERROR: \(error)")
        }

        let settings = HotKeySettings.shared
        let original = settings.combo
        log("  guardado al arrancar: \(settings.displayString ?? "ninguno")")
        settings.activate {}
        log("  activado: problema=\(settings.problem ?? "ninguno")")
        let blocker = try? HotKey(combo) {}
        settings.set(combo)
        log("  elegir uno ocupado: actual=\(settings.displayString ?? "ninguno") problema=\(settings.problem ?? "ninguno")")
        _ = blocker
        let free = KeyCombo(keyCode: UInt32(kVK_ANSI_K), modifiers: UInt32(controlKey | optionKey | cmdKey))
        settings.set(free)
        log("  elegir uno libre: actual=\(settings.displayString ?? "ninguno") problema=\(settings.problem ?? "ninguno")")
        settings.set(nil)
        log("  quitar: actual=\(settings.displayString ?? "ninguno")")
        settings.set(original)
        log("  restaurado: \(settings.displayString ?? "ninguno")")
        log("== FIN ==")
        exit(0)
    }

    /// Mide cuánto tarda una app en aparecer en la lista desde que empieza a sonar.
    /// Uso: `--selftest latency <pid>`: el proceso debe estar registrado y aún en silencio.
    static func runLatency(arguments: [String]) {
        guard let pid = arguments.first.flatMap({ pid_t($0) }) else { exit(1) }
        let suite = "com.rackslabs.mixer.selftest"
        UserDefaults().removePersistentDomain(forName: suite)
        let model = MixerModel(settings: SettingsStore(defaults: UserDefaults(suiteName: suite)!))
        model.start()
        let origin = Date()
        func t() -> String { String(format: "%6.3f", Date().timeIntervalSince(origin)) }

        // Avisos que manda macOS para el proceso, sin pasar por la app.
        var listeners: [HALListener] = []
        var object: AudioObjectID?
        for _ in 0..<100 where object == nil {
            object = AudioProcesses.all().first { $0.pid == pid }?.id
            if object == nil { Thread.sleep(forTimeInterval: 0.05) }
        }
        guard let object else { log("ERROR: el proceso no aparece"); exit(1) }
        for (name, selector) in [("piro", kAudioProcessPropertyIsRunningOutput), ("pir?", kAudioProcessPropertyIsRunning)] {
            if let l = HALListener(object, PropertyAddress(selector), queue: .main, handler: {
                log("\(t()) aviso \(name) -> \(AudioProcesses.isRunningOutput(object))")
            }) { listeners.append(l) }
        }

        let key = AudioProcesses.all().first { $0.pid == pid }.flatMap { AppResolver().identity(for: $0)?.key }
        log("clave en la lista: \(key ?? "ninguna")")
        var lastReal = false
        var lastListed = false
        let timer = Timer(timeInterval: 0.01, repeats: true) { _ in
            let real = AudioProcesses.isRunningOutput(object)
            if real != lastReal { log("\(t()) REAL sonando=\(real)"); lastReal = real }
            let listed = model.apps.contains { $0.id == key && $0.isActive }
            if listed != lastListed { log("\(t()) LISTA sonando=\(listed)"); lastListed = listed }
        }
        RunLoop.main.add(timer, forMode: .common)
        DispatchQueue.main.asyncAfter(deadline: .now() + 17) {
            _ = listeners
            timer.invalidate()
            model.shutdown()
            UserDefaults().removePersistentDomain(forName: suite)
            log("== FIN ==")
            exit(0)
        }
    }

    /// Mide cuándo empieza a correr la E/S de una app que aún no suena.
    /// Uso: `--selftest autostart <pid> <0|1>`
    private static func runAutoStart(arguments: [String]) {
        guard arguments.count >= 2, let pid = pid_t(arguments[0]) else { return }
        let waits = arguments[1] == "1"
        log("== autostart waitsForAudio=\(waits) ==")
        guard let process = AudioProcesses.all().first(where: { $0.pid == pid }),
              let defaultID = Devices.defaultOutputID(),
              let main = Devices.allOutputs().first(where: { $0.id == defaultID }) else {
            log("ERROR: proceso o dispositivo no encontrado")
            return
        }
        do {
            let pipeline = try AppTapPipeline(name: "autostart", processObjects: [process.id], outputs: [main], waitsForAudio: waits)
            let before = Date()
            try pipeline.start()
            log("start() volvió en \(Int(Date().timeIntervalSince(before) * 1000)) ms")
            let origin = Date()
            var sawOutput: Double?
            var sawFrames: Double?
            var sawSignal: Double?
            while Date().timeIntervalSince(origin) < 14 {
                let t = Date().timeIntervalSince(origin)
                if sawOutput == nil, AudioProcesses.isRunningOutput(process.id) { sawOutput = t; log(String(format: "t=%.3f la app empieza a sonar", t)) }
                if sawFrames == nil, pipeline.framesRendered > 0 { sawFrames = t; log(String(format: "t=%.3f primer ciclo de E/S", t)) }
                if sawSignal == nil, pipeline.inputPeak > 0 { sawSignal = t; log(String(format: "t=%.3f primera señal en el tap", t)) }
                Thread.sleep(forTimeInterval: 0.002)
            }
            log("frames totales=\(pipeline.framesRendered) pico=\(pipeline.inputPeak)")
            pipeline.stop()
        } catch {
            log("ERROR: \(error)")
        }
        log("== FIN ==")
    }

    private static func dumpDevices() {
        log("\n-- dispositivos de salida --")
        let defaultID = Devices.defaultOutputID()
        for device in Devices.allOutputs() {
            let channels = HAL.channelsPerBuffer(device.id, scope: kAudioObjectPropertyScopeOutput)
            let inputs = HAL.channelsPerBuffer(device.id, scope: kAudioObjectPropertyScopeInput)
            log("\(device.id == defaultID ? "*" : " ") [\(device.id)] \(device.name) | \(HAL.fourCharacterCode(device.transport)) | volHW=\(device.hasHardwareVolume) vol=\(Devices.volume(device.id).map { String($0) } ?? "-") mute=\(Devices.isMuted(device.id).map { String($0) } ?? "-") | salida=\(channels) entrada=\(inputs) | \(Devices.sampleRate(device.id)) Hz | estéreo=\(Devices.preferredStereoChannels(device.id))")
        }
    }

    private static func dumpProcesses() {
        log("\n-- procesos de audio --")
        for process in AudioProcesses.all() {
            let app = NSRunningApplication(processIdentifier: process.pid)
            var pathBuffer = [CChar](repeating: 0, count: 4096)
            let pathLength = proc_pidpath(process.pid, &pathBuffer, UInt32(pathBuffer.count))
            let path = pathLength > 0 ? String(cString: pathBuffer) : "(proc_pidpath denegado: \(errno))"
            log("\(process.isRunningOutput ? "♪" : " ") [\(process.id)] pid=\(process.pid) hal=\(process.bundleID) | app=\(app?.localizedName ?? "-") (\(app?.bundleIdentifier ?? "-")) | \(app?.bundleURL?.path ?? "-") | ruta=\(path) | padre=\(parentPID(of: process.pid))")
        }
    }

    private static func parentPID(of pid: pid_t) -> String {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, 4, &info, &size, nil, 0) == 0, size > 0 else { return "denegado(\(errno))" }
        return String(info.kp_eproc.e_ppid)
    }
}
#endif

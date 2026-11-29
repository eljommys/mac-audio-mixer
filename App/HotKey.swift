import AppKit
import Carbon.HIToolbox
import os

private let log = Logger(subsystem: "com.rackslabs.mixer", category: "hotkey")

/// Atajo de teclado global. Usa la API de Carbon, que funciona dentro del sandbox
/// sin pedir permisos de Accesibilidad ni de Monitorización de entrada.
final class HotKey {
    /// Texto del atajo tal y como se muestra al usuario.
    static let displayString = "⌃⌥V"

    private var reference: EventHotKeyRef?
    private var handler: EventHandlerRef?
    private let action: () -> Void

    /// ⌃⌥V: «V» de volumen. La tecla se identifica por su posición, así que funciona igual en cualquier distribución.
    init?(keyCode: UInt32 = UInt32(kVK_ANSI_V), modifiers: UInt32 = UInt32(controlKey | optionKey), action: @escaping () -> Void) {
        self.action = action

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let hotKey = Unmanaged<HotKey>.fromOpaque(context).takeUnretainedValue()
            log.notice("atajo pulsado")
            UserDefaults.standard.set(Date(), forKey: "diagnostic.lastHotKeyPress")
            DispatchQueue.main.async { hotKey.action() }
            return noErr
        }, 1, &eventType, context, &handler)
        guard installed == noErr else { return nil }

        let identifier = EventHotKeyID(signature: OSType(0x4D58_4D58), id: 1)   // 'MXMX'
        // Las pulsaciones globales llegan al «event dispatcher», no al objetivo de la aplicación.
        let registered = RegisterEventHotKey(keyCode, modifiers, identifier, GetEventDispatcherTarget(), 0, &reference)
        guard registered == noErr else {
            log.error("no se pudo registrar el atajo: \(registered)")
            UserDefaults.standard.set("error \(registered)", forKey: "diagnostic.hotKeyStatus")
            if let handler { RemoveEventHandler(handler) }
            return nil
        }
        log.notice("atajo registrado")
        UserDefaults.standard.set("registrado \(Date())", forKey: "diagnostic.hotKeyStatus")
    }

    deinit {
        if let reference { UnregisterEventHotKey(reference) }
        if let handler { RemoveEventHandler(handler) }
    }
}

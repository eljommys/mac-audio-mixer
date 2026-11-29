import AppKit
import Carbon.HIToolbox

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
            DispatchQueue.main.async { hotKey.action() }
            return noErr
        }, 1, &eventType, context, &handler)
        guard installed == noErr else { return nil }

        let identifier = EventHotKeyID(signature: OSType(0x4D58_4D58), id: 1)   // 'MXMX'
        let registered = RegisterEventHotKey(keyCode, modifiers, identifier, GetApplicationEventTarget(), 0, &reference)
        guard registered == noErr else {
            if let handler { RemoveEventHandler(handler) }
            return nil
        }
    }

    deinit {
        if let reference { UnregisterEventHotKey(reference) }
        if let handler { RemoveEventHandler(handler) }
    }
}

import Foundation

/// Lo que la app recuerda entre sesiones. Todo se guarda en las preferencias del usuario.
public final class SettingsStore {
    private let defaults: UserDefaults

    private enum Key {
        static let appVolumes = "appVolumes"
        static let mutedApps = "mutedApps"
        static let ignoredApps = "ignoredApps"
        static let selectedDevices = "selectedDevices"
        static let softwareVolumes = "softwareVolumes"
        static let softwareMutedDevices = "softwareMutedDevices"
        static let deviceLatencies = "deviceLatencies"
        static let audioAccessConfirmed = "audioAccessConfirmed"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: Aplicaciones

    /// Volumen por aplicación (clave de `AppIdentity`). Las que no aparecen están al 100 %.
    public var appVolumes: [String: Float] {
        get { floatDictionary(Key.appVolumes) }
        set { defaults.set(newValue.mapValues(Double.init), forKey: Key.appVolumes) }
    }

    public var mutedApps: Set<String> {
        get { stringSet(Key.mutedApps) }
        set { defaults.set(newValue.sorted(), forKey: Key.mutedApps) }
    }

    /// Aplicaciones que el usuario ha pedido no tocar nunca.
    public var ignoredApps: Set<String> {
        get { stringSet(Key.ignoredApps) }
        set { defaults.set(newValue.sorted(), forKey: Key.ignoredApps) }
    }

    // MARK: Dispositivos

    /// UID de los dispositivos de salida activos, en orden; el primero es el principal.
    public var selectedDevices: [String] {
        get { defaults.stringArray(forKey: Key.selectedDevices) ?? [] }
        set { defaults.set(newValue, forKey: Key.selectedDevices) }
    }

    /// Volumen por software de los dispositivos sin control propio (por UID).
    public var softwareVolumes: [String: Float] {
        get { floatDictionary(Key.softwareVolumes) }
        set { defaults.set(newValue.mapValues(Double.init), forKey: Key.softwareVolumes) }
    }

    public var softwareMutedDevices: Set<String> {
        get { stringSet(Key.softwareMutedDevices) }
        set { defaults.set(newValue.sorted(), forKey: Key.softwareMutedDevices) }
    }

    /// Retardo propio de cada dispositivo (por UID), en milisegundos, tal y como lo indica el usuario.
    public var deviceLatencies: [String: Int] {
        get {
            guard let raw = defaults.dictionary(forKey: Key.deviceLatencies) else { return [:] }
            return raw.compactMapValues { ($0 as? NSNumber)?.intValue }
        }
        set { defaults.set(newValue.filter { $0.value > 0 }, forKey: Key.deviceLatencies) }
    }

    // MARK: Permiso

    /// `true` cuando ya se ha comprobado que el sistema entrega audio a la app.
    public var audioAccessConfirmed: Bool {
        get { defaults.bool(forKey: Key.audioAccessConfirmed) }
        set { defaults.set(newValue, forKey: Key.audioAccessConfirmed) }
    }

    // MARK: Utilidades

    private func floatDictionary(_ key: String) -> [String: Float] {
        guard let raw = defaults.dictionary(forKey: key) else { return [:] }
        return raw.compactMapValues { ($0 as? NSNumber)?.floatValue }
    }

    private func stringSet(_ key: String) -> Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }
}

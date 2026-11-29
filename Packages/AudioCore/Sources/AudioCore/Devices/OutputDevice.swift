import CoreAudio
import Foundation

/// Un dispositivo de salida tal y como lo ve el sistema.
public struct OutputDevice: Identifiable, Equatable, Sendable {
    public let id: AudioObjectID
    public let uid: String
    public let name: String
    public let transport: UInt32
    /// `true` si el propio dispositivo tiene control de volumen (si no, se atenúa por software).
    public let hasHardwareVolume: Bool
    public let hasHardwareMute: Bool

    public init(
        id: AudioObjectID,
        uid: String,
        name: String,
        transport: UInt32,
        hasHardwareVolume: Bool,
        hasHardwareMute: Bool
    ) {
        self.id = id
        self.uid = uid
        self.name = name
        self.transport = transport
        self.hasHardwareVolume = hasHardwareVolume
        self.hasHardwareMute = hasHardwareMute
    }

    /// Símbolo de SF Symbols que representa el tipo de dispositivo.
    public var symbolName: String {
        let lowered = name.lowercased()
        switch transport {
        case kAudioDeviceTransportTypeBuiltIn:
            return lowered.contains("auricular") || lowered.contains("headphone") ? "headphones" : "laptopcomputer"
        case kAudioDeviceTransportTypeBluetooth, kAudioDeviceTransportTypeBluetoothLE:
            if lowered.contains("airpods max") { return "airpodsmax" }
            if lowered.contains("airpods pro") { return "airpodspro" }
            if lowered.contains("airpods") { return "airpods" }
            return "headphones"
        case kAudioDeviceTransportTypeHDMI, kAudioDeviceTransportTypeDisplayPort:
            return "display"
        case kAudioDeviceTransportTypeAirPlay:
            return "airplayaudio"
        case kAudioDeviceTransportTypeUSB, kAudioDeviceTransportTypeThunderbolt, kAudioDeviceTransportTypeFireWire:
            return "hifispeaker"
        case kAudioDeviceTransportTypeAggregate, kAudioDeviceTransportTypeVirtual:
            return "square.stack.3d.up"
        default:
            return "speaker.wave.2"
        }
    }
}

/// Consultas y cambios sobre los dispositivos de salida. Sin estado: todo va directo a Core Audio.
public enum Devices {
    /// Prefijo de los dispositivos agregados privados que crea la propia app.
    public static let privateAggregateUIDPrefix = "com.rackslabs.mixer.aggregate."

    private static let output = kAudioObjectPropertyScopeOutput
    /// 'vmvc': el volumen general tal y como lo muestra el sistema (misma curva que las teclas).
    private static let virtualMainVolume = AudioObjectPropertySelector(0x766D_7663)

    // MARK: Listado

    public static func allOutputs() -> [OutputDevice] {
        let ids = (try? HAL.getArray(HAL.system, PropertyAddress(kAudioHardwarePropertyDevices), of: AudioObjectID.self)) ?? []
        return ids.compactMap(describe)
    }

    public static func describe(_ id: AudioObjectID) -> OutputDevice? {
        guard !HAL.channelsPerBuffer(id, scope: output).isEmpty else { return nil }
        guard let uid = try? HAL.getString(id, PropertyAddress(kAudioDevicePropertyDeviceUID)) else { return nil }
        guard !uid.hasPrefix(privateAggregateUIDPrefix) else { return nil }

        let hidden = (try? HAL.get(id, PropertyAddress(kAudioDevicePropertyIsHidden), initial: UInt32(0))) ?? 0
        guard hidden == 0 else { return nil }
        let canBeDefault = (try? HAL.get(
            id, PropertyAddress(kAudioDevicePropertyDeviceCanBeDefaultDevice, output), initial: UInt32(1)
        )) ?? 1
        guard canBeDefault != 0 else { return nil }

        let name = (try? HAL.getString(id, PropertyAddress(kAudioObjectPropertyName))) ?? uid
        let transport = (try? HAL.get(id, PropertyAddress(kAudioDevicePropertyTransportType), initial: UInt32(0))) ?? 0
        return OutputDevice(
            id: id,
            uid: uid,
            name: name,
            transport: transport,
            hasHardwareVolume: hasVolumeControl(id),
            hasHardwareMute: HAL.isSettable(id, PropertyAddress(kAudioDevicePropertyMute, output))
        )
    }

    public static func deviceID(forUID uid: String) -> AudioObjectID? {
        allOutputs().first { $0.uid == uid }?.id
    }

    // MARK: Predeterminado

    public static func defaultOutputID() -> AudioObjectID? {
        let id = (try? HAL.get(
            HAL.system, PropertyAddress(kAudioHardwarePropertyDefaultOutputDevice), initial: AudioObjectID(kAudioObjectUnknown)
        )) ?? AudioObjectID(kAudioObjectUnknown)
        return id == kAudioObjectUnknown ? nil : id
    }

    public static func setDefaultOutput(_ id: AudioObjectID) throws {
        try HAL.set(HAL.system, PropertyAddress(kAudioHardwarePropertyDefaultOutputDevice), id)
    }

    // MARK: Volumen

    /// Dirección de la propiedad de volumen que admite este dispositivo, o `nil` si no tiene.
    static func volumeAddress(_ id: AudioObjectID) -> PropertyAddress? {
        let virtual = PropertyAddress(virtualMainVolume, output)
        if HAL.isSettable(id, virtual) { return virtual }
        let main = PropertyAddress(kAudioDevicePropertyVolumeScalar, output)
        if HAL.isSettable(id, main) { return main }
        return nil
    }

    /// Canales con volumen propio cuando el dispositivo no tiene uno general.
    static func volumeChannels(_ id: AudioObjectID) -> [UInt32] {
        let (left, right) = preferredStereoChannels(id)
        return [UInt32(left), UInt32(right)].filter {
            HAL.isSettable(id, PropertyAddress(kAudioDevicePropertyVolumeScalar, output, $0))
        }
    }

    public static func hasVolumeControl(_ id: AudioObjectID) -> Bool {
        volumeAddress(id) != nil || !volumeChannels(id).isEmpty
    }

    public static func volume(_ id: AudioObjectID) -> Float? {
        if let address = volumeAddress(id) {
            return try? HAL.get(id, address, initial: Float32(0))
        }
        let values = volumeChannels(id).compactMap {
            try? HAL.get(id, PropertyAddress(kAudioDevicePropertyVolumeScalar, output, $0), initial: Float32(0))
        }
        return values.isEmpty ? nil : values.reduce(0, +) / Float(values.count)
    }

    public static func setVolume(_ id: AudioObjectID, _ value: Float) throws {
        let clamped = Float32(min(max(value, 0), 1))
        if let address = volumeAddress(id) {
            try HAL.set(id, address, clamped)
            return
        }
        for channel in volumeChannels(id) {
            try HAL.set(id, PropertyAddress(kAudioDevicePropertyVolumeScalar, output, channel), clamped)
        }
    }

    public static func isMuted(_ id: AudioObjectID) -> Bool? {
        guard HAL.has(id, PropertyAddress(kAudioDevicePropertyMute, output)) else { return nil }
        return (try? HAL.get(id, PropertyAddress(kAudioDevicePropertyMute, output), initial: UInt32(0))).map { $0 != 0 }
    }

    public static func setMuted(_ id: AudioObjectID, _ muted: Bool) throws {
        try HAL.set(id, PropertyAddress(kAudioDevicePropertyMute, output), UInt32(muted ? 1 : 0))
    }

    /// Propiedades cuyo cambio significa «ha cambiado el volumen o el silencio de este dispositivo».
    static func volumeListenerAddresses(_ id: AudioObjectID) -> [PropertyAddress] {
        var addresses = [
            PropertyAddress(virtualMainVolume, output),
            PropertyAddress(kAudioDevicePropertyVolumeScalar, output),
            PropertyAddress(kAudioDevicePropertyMute, output),
        ]
        let (left, right) = preferredStereoChannels(id)
        addresses.append(PropertyAddress(kAudioDevicePropertyVolumeScalar, output, UInt32(left)))
        addresses.append(PropertyAddress(kAudioDevicePropertyVolumeScalar, output, UInt32(right)))
        return addresses.filter { HAL.has(id, $0) }
    }

    /// Avisa cuando cambia el volumen o el silencio del dispositivo. Los avisos duran lo que vivan los listeners.
    public static func volumeListeners(
        _ id: AudioObjectID,
        queue: DispatchQueue = .main,
        handler: @escaping () -> Void
    ) -> [HALListener] {
        volumeListenerAddresses(id).compactMap { HALListener(id, $0, queue: queue, handler: handler) }
    }

    // MARK: Formato

    /// Canales (contando desde 1) que el dispositivo usa para estéreo.
    public static func preferredStereoChannels(_ id: AudioObjectID) -> (left: Int, right: Int) {
        let channels = (try? HAL.getArray(
            id, PropertyAddress(kAudioDevicePropertyPreferredChannelsForStereo, output), of: UInt32.self
        )) ?? []
        guard channels.count >= 2, channels[0] >= 1, channels[1] >= 1 else { return (1, 2) }
        return (Int(channels[0]), Int(channels[1]))
    }

    public static func sampleRate(_ id: AudioObjectID) -> Double {
        (try? HAL.get(id, PropertyAddress(kAudioDevicePropertyNominalSampleRate), initial: Float64(0))) ?? 0
    }
}

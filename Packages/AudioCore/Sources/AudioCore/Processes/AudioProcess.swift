import CoreAudio
import Foundation

/// Un proceso registrado en el sistema de audio.
public struct AudioProcess: Identifiable, Equatable, Sendable {
    /// Identificador del objeto de proceso en Core Audio (no es el PID).
    public let id: AudioObjectID
    public let pid: pid_t
    /// Identificador de bundle que declara el sistema de audio; puede venir vacío.
    public let bundleID: String
    public let isRunningOutput: Bool

    public init(id: AudioObjectID, pid: pid_t, bundleID: String, isRunningOutput: Bool) {
        self.id = id
        self.pid = pid
        self.bundleID = bundleID
        self.isRunningOutput = isRunningOutput
    }
}

/// Consultas sobre los procesos que usan audio.
public enum AudioProcesses {
    public static func allObjectIDs() -> [AudioObjectID] {
        (try? HAL.getArray(
            HAL.system, PropertyAddress(kAudioHardwarePropertyProcessObjectList), of: AudioObjectID.self
        )) ?? []
    }

    public static func all() -> [AudioProcess] {
        allObjectIDs().compactMap(describe)
    }

    public static func describe(_ object: AudioObjectID) -> AudioProcess? {
        guard let pid = try? HAL.get(object, PropertyAddress(kAudioProcessPropertyPID), initial: pid_t(-1)),
              pid > 0 else { return nil }
        let bundleID = (try? HAL.getString(object, PropertyAddress(kAudioProcessPropertyBundleID))) ?? ""
        return AudioProcess(id: object, pid: pid, bundleID: bundleID, isRunningOutput: isRunningOutput(object))
    }

    public static func isRunningOutput(_ object: AudioObjectID) -> Bool {
        ((try? HAL.get(object, PropertyAddress(kAudioProcessPropertyIsRunningOutput), initial: UInt32(0))) ?? 0) != 0
    }

    /// Dispositivos por los que el proceso está sacando audio ahora mismo.
    public static func outputDevices(_ object: AudioObjectID) -> [AudioObjectID] {
        (try? HAL.getArray(
            object, PropertyAddress(kAudioProcessPropertyDevices, kAudioObjectPropertyScopeOutput), of: AudioObjectID.self
        )) ?? []
    }
}

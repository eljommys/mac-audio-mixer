import CoreAudio
import Foundation

/// Los procesos de audio de una misma aplicación.
public struct AppGroup: Identifiable, Equatable, Sendable {
    public let identity: AppIdentity
    /// Objetos de proceso de Core Audio, ordenados.
    public var processObjects: [AudioObjectID]
    /// `true` si alguno de sus procesos está sacando audio ahora mismo.
    public var isActive: Bool

    public var id: String { identity.key }

    public init(identity: AppIdentity, processObjects: [AudioObjectID], isActive: Bool) {
        self.identity = identity
        self.processObjects = processObjects
        self.isActive = isActive
    }
}

/// Vigila qué procesos usan audio y los agrupa por aplicación. Se usa desde el hilo principal.
public final class ProcessMonitor {
    public private(set) var groups: [AppGroup] = []
    public var onChange: (() -> Void)?

    private let resolver = AppResolver()
    private var listListener: HALListener?
    /// Por proceso: avisos de «empieza o deja de sonar». macOS solo manda de forma fiable el de
    /// actividad general (`IsRunning`), no el de salida, así que se escuchan los dos.
    private var outputListeners: [AudioObjectID: [HALListener]] = [:]
    private var identities: [AudioObjectID: AppIdentity?] = [:]
    private var refreshScheduled = false

    public init() {}

    public func start() {
        listListener = HALListener(HAL.system, PropertyAddress(kAudioHardwarePropertyProcessObjectList)) { [weak self] in
            self?.scheduleRefresh()
        }
        refresh()
    }

    public func stop() {
        listListener = nil
        outputListeners.removeAll()
    }

    /// Agrupa varios avisos seguidos en una sola actualización.
    private func scheduleRefresh() {
        guard !refreshScheduled else { return }
        refreshScheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self] in
            guard let self else { return }
            self.refreshScheduled = false
            self.refresh()
        }
    }

    public func refresh() {
        let processes = AudioProcesses.all()
        let alive = Set(processes.map(\.id))

        // Listeners: uno por proceso para saber cuándo empieza o deja de sonar.
        for object in outputListeners.keys where !alive.contains(object) {
            outputListeners[object] = nil
            identities[object] = nil
        }
        for process in processes where outputListeners[process.id] == nil {
            outputListeners[process.id] = [kAudioProcessPropertyIsRunning, kAudioProcessPropertyIsRunningOutput]
                .compactMap { selector in
                    HALListener(process.id, PropertyAddress(selector)) { [weak self] in
                        self?.scheduleRefresh()
                    }
                }
        }

        var byKey: [String: AppGroup] = [:]
        var order: [String] = []
        for process in processes {
            let identity: AppIdentity?
            if let cached = identities[process.id] {
                identity = cached
            } else {
                identity = resolver.identity(for: process)
                identities[process.id] = .some(identity)
            }
            guard let identity else { continue }
            if var group = byKey[identity.key] {
                group.processObjects.append(process.id)
                group.isActive = group.isActive || process.isRunningOutput
                byKey[identity.key] = group
            } else {
                byKey[identity.key] = AppGroup(
                    identity: identity, processObjects: [process.id], isActive: process.isRunningOutput
                )
                order.append(identity.key)
            }
        }

        let updated = order.compactMap { key -> AppGroup? in
            guard var group = byKey[key] else { return nil }
            group.processObjects.sort()
            return group
        }
        guard updated != groups else { return }
        groups = updated
        onChange?()
    }
}

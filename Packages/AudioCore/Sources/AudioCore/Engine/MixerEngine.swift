import CoreAudio
import Foundation

/// Lo que se quiere para una aplicación: de qué procesos capturar, a dónde reemitir y con qué ganancias.
public struct PipelineSpec: Equatable, Sendable {
    public var key: String
    public var name: String
    public var processObjects: [AudioObjectID]
    /// Dispositivos de destino; el primero marca el reloj.
    public var outputs: [OutputDevice]
    public var appGain: Float
    /// Ganancia por software de cada dispositivo de `outputs`.
    public var deviceGains: [Float]
    /// Retardo que se añade a cada dispositivo de `outputs`, en milisegundos.
    public var deviceDelaysMs: [Float]
    /// Solo escucha: no silencia la app ni reemite nada. Sirve para comprobar que llega audio.
    public var isProbe: Bool

    public init(
        key: String,
        name: String,
        processObjects: [AudioObjectID],
        outputs: [OutputDevice],
        appGain: Float,
        deviceGains: [Float],
        deviceDelaysMs: [Float] = [],
        isProbe: Bool = false
    ) {
        self.key = key
        self.name = name
        self.processObjects = processObjects
        self.outputs = outputs
        self.appGain = appGain
        self.deviceGains = deviceGains
        self.deviceDelaysMs = deviceDelaysMs
        self.isProbe = isProbe
    }

    /// Lo que obliga a reconstruir la cadena si cambia (las ganancias y los procesos no).
    fileprivate var structure: Structure { Structure(outputs: outputs.map(\.id), isProbe: isProbe) }
    fileprivate struct Structure: Equatable {
        let outputs: [AudioObjectID]
        let isProbe: Bool
    }
}

/// Estado de una cadena visto desde fuera.
public struct PipelineStatus: Sendable {
    public let isProbe: Bool
    public let framesRendered: UInt64
    public let inputPeak: Float
}

/// Mantiene una cadena de audio por aplicación y la ajusta a lo que se le pide.
///
/// El montaje y desmontaje ocurre en una cola propia (puede tardar, e incluso esperar al aviso de
/// permiso del sistema); las ganancias y los medidores responden al instante desde cualquier hilo.
public final class MixerEngine {
    /// Se llama en el hilo principal cuando una cadena no se puede montar.
    public var onError: ((_ key: String, _ message: String) -> Void)?
    /// Se llama en el hilo principal cada vez que termina de aplicarse un cambio de estructura.
    public var onApplied: (() -> Void)?

    private let queue = DispatchQueue(label: "com.rackslabs.mixer.engine", qos: .userInitiated)

    private struct Entry {
        let pipeline: AppTapPipeline
        var spec: PipelineSpec
        var framesAtArm: UInt64
    }

    // Solo en `queue`.
    private var entries: [String: Entry] = [:]
    private var failed: [String: PipelineSpec] = [:]

    // Protegidos por `lock`.
    private let lock = NSLock()
    private var pending: [PipelineSpec]?
    private var live: [String: (pipeline: AppTapPipeline, spec: PipelineSpec)] = [:]

    public init() {}

    // MARK: API

    /// Pide que existan exactamente estas cadenas. Las ganancias se aplican al momento;
    /// lo que exige montar o desmontar se hace en segundo plano.
    public func apply(_ specs: [PipelineSpec]) {
        lock.lock()
        for spec in specs {
            if let current = live[spec.key], current.spec.structure == spec.structure {
                Self.pushGains(spec, to: current.pipeline)
            }
        }
        let alreadyScheduled = pending != nil
        pending = specs
        lock.unlock()

        guard !alreadyScheduled else { return }
        queue.async { [weak self] in self?.processPending() }
    }

    /// Vuelve a dejar a la espera las cadenas de estas apps si su E/S sigue corriendo sin sonido.
    public func rearmIdle(keys: [String]) {
        guard !keys.isEmpty else { return }
        queue.async { [weak self] in
            guard let self else { return }
            for key in keys {
                guard var entry = self.entries[key] else { continue }
                let frames = entry.pipeline.framesRendered
                guard frames != entry.framesAtArm else { continue }
                do {
                    try entry.pipeline.rearm()
                    entry.framesAtArm = entry.pipeline.framesRendered
                    self.entries[key] = entry
                } catch {
                    self.report(key, error)
                }
            }
        }
    }

    /// Pico de cada cadena desde la última lectura.
    public func takePeaks() -> [String: Float] {
        lock.lock()
        defer { lock.unlock() }
        return live.mapValues { $0.pipeline.takePeak() }
    }

    public func statuses() -> [String: PipelineStatus] {
        lock.lock()
        defer { lock.unlock() }
        return live.mapValues {
            PipelineStatus(
                isProbe: $0.spec.isProbe,
                framesRendered: $0.pipeline.framesRendered,
                inputPeak: $0.pipeline.inputPeak
            )
        }
    }

    /// Desmonta todo y espera a que termine. Para el cierre de la app.
    public func shutdown() {
        lock.lock()
        pending = nil
        lock.unlock()
        queue.sync {
            entries.removeAll()
            failed.removeAll()
            publish()
        }
    }

    // MARK: Trabajo en la cola

    private func processPending() {
        lock.lock()
        let specs = pending
        pending = nil
        lock.unlock()
        guard let specs else { return }

        let wanted = Dictionary(specs.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })

        // Primero se retira lo que sobra o ha cambiado de estructura: libera las apps cuanto antes.
        for (key, entry) in entries {
            if let spec = wanted[key], spec.structure == entry.spec.structure { continue }
            entries[key] = nil
        }
        for key in failed.keys where wanted[key] == nil {
            failed[key] = nil
        }
        publish()

        for spec in specs {
            if var entry = entries[spec.key] {
                if entry.spec.processObjects != spec.processObjects,
                   !entry.pipeline.updateProcesses(spec.processObjects) {
                    // El sistema no admite cambiar los procesos en caliente: se reconstruye.
                    entries[spec.key] = nil
                    publish()
                    build(spec)
                    continue
                }
                Self.pushGains(spec, to: entry.pipeline)
                entry.spec = spec
                entries[spec.key] = entry
            } else {
                build(spec)
            }
        }
        publish()
        DispatchQueue.main.async { [weak self] in self?.onApplied?() }
    }

    private func build(_ spec: PipelineSpec) {
        if let previous = failed[spec.key],
           previous.structure == spec.structure, previous.processObjects == spec.processObjects {
            return   // Ya falló con esta misma configuración: no se insiste hasta que cambie algo.
        }
        do {
            let pipeline = try AppTapPipeline(
                name: spec.name,
                processObjects: spec.processObjects,
                outputs: spec.outputs,
                waitsForAudio: true,
                mutesOriginal: !spec.isProbe,
                appGain: spec.isProbe ? 0 : spec.appGain,
                deviceGains: spec.deviceGains,
                deviceDelaysMs: spec.deviceDelaysMs
            )
            try pipeline.start()
            entries[spec.key] = Entry(pipeline: pipeline, spec: spec, framesAtArm: 0)
            failed[spec.key] = nil
        } catch {
            failed[spec.key] = spec
            report(spec.key, error)
        }
    }

    private func publish() {
        let snapshot = entries.mapValues { (pipeline: $0.pipeline, spec: $0.spec) }
        lock.lock()
        live = snapshot
        lock.unlock()
    }

    private func report(_ key: String, _ error: Error) {
        let message = String(describing: error)
        DispatchQueue.main.async { [weak self] in self?.onError?(key, message) }
    }

    private static func pushGains(_ spec: PipelineSpec, to pipeline: AppTapPipeline) {
        // Una sonda no reemite nada: solo mide.
        pipeline.setAppGain(spec.isProbe ? 0 : spec.appGain)
        for (index, gain) in spec.deviceGains.enumerated() {
            pipeline.setDeviceGain(gain, at: index)
        }
        for index in spec.outputs.indices {
            let delay = index < spec.deviceDelaysMs.count ? spec.deviceDelaysMs[index] : 0
            pipeline.setDeviceDelay(milliseconds: delay, at: index)
        }
    }
}

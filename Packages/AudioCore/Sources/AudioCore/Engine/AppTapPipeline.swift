import CoreAudio
import Foundation
import RTKernel

public enum PipelineError: Error, CustomStringConvertible {
    case noOutputs
    case noProcesses
    case aggregateNotReady
    case layoutMismatch(expected: [Int], actual: [Int])
    case unsupportedFormat(String)

    public var description: String {
        switch self {
        case .noOutputs: return "no hay dispositivos de salida"
        case .noProcesses: return "no hay procesos que capturar"
        case .aggregateNotReady: return "el dispositivo agregado no llegó a estar listo"
        case let .layoutMismatch(expected, actual):
            return "la salida del agregado no coincide: esperado \(expected), real \(actual)"
        case let .unsupportedFormat(detail): return "formato no admitido: \(detail)"
        }
    }
}

/// Cadena de audio de una aplicación: captura su sonido, silencia la salida original
/// y lo reemite a uno o varios dispositivos con la ganancia que se le pida.
///
/// No es segura entre hilos salvo las ganancias y los medidores: créala, arráncala y
/// destrúyela siempre desde la misma cola.
public final class AppTapPipeline {
    public let name: String
    public let outputs: [OutputDevice]
    public private(set) var processObjects: [AudioObjectID]
    /// Notas de configuración, útiles para diagnóstico.
    public private(set) var notes: [String] = []

    private let tapDescription: CATapDescription
    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var aggregateID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    /// Estado del núcleo en tiempo real. Vive lo mismo que la cadena, así que las ganancias
    /// y los medidores se pueden usar desde cualquier hilo.
    private let state: OpaquePointer
    private var isRunning = false
    private let waitsForAudio: Bool

    /// - Parameters:
    ///   - outputs: dispositivos de salida; el primero marca el reloj del conjunto.
    ///   - waitsForAudio: si es `true`, la E/S no empieza a correr hasta que la app emite sonido.
    ///   - mutesOriginal: si es `false`, la app sigue sonando por su vía normal (solo se escucha el tap).
    ///   - appGain: ganancia inicial de la aplicación.
    ///   - deviceGains: ganancia inicial por software de cada dispositivo de `outputs`.
    ///   - deviceDelaysMs: retardo que se añade a cada dispositivo de `outputs`, para sincronizarlos.
    public init(
        name: String,
        processObjects: [AudioObjectID],
        outputs: [OutputDevice],
        waitsForAudio: Bool = false,
        mutesOriginal: Bool = true,
        appGain: Float = 1,
        deviceGains: [Float] = [],
        deviceDelaysMs: [Float] = []
    ) throws {
        guard !outputs.isEmpty else { throw PipelineError.noOutputs }
        guard let state = mx_create() else { throw PipelineError.aggregateNotReady }
        self.state = state
        // Las ganancias se fijan antes de montar nada: así el primer sonido ya sale al volumen pedido.
        mx_set_app_gain(state, appGain)
        for (index, gain) in deviceGains.prefix(Int(MX_MAX_DEVICES)).enumerated() {
            mx_set_device_gain(state, Int32(index), gain)
        }
        for (index, delay) in deviceDelaysMs.prefix(Int(MX_MAX_DEVICES)).enumerated() {
            mx_set_device_delay_ms(state, Int32(index), delay)
        }
        guard !processObjects.isEmpty else { throw PipelineError.noProcesses }
        self.name = name
        self.outputs = Array(outputs.prefix(Int(MX_MAX_DEVICES)))
        self.processObjects = processObjects
        self.waitsForAudio = waitsForAudio

        let description = CATapDescription(stereoMixdownOfProcesses: processObjects)
        description.uuid = UUID()
        description.name = "Mixer · \(name)"
        description.isPrivate = true
        description.muteBehavior = mutesOriginal ? .mutedWhenTapped : .unmuted
        self.tapDescription = description

        do {
            try build()
        } catch {
            teardown()
            throw error
        }
    }

    deinit {
        teardown()
        // El hilo de audio ya no llama al núcleo; se libera con margen por si quedaba un ciclo en curso.
        let state = self.state
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 1.0) {
            mx_destroy(state)
        }
    }

    // MARK: Control

    public func start() throws {
        guard !isRunning, let procID else { return }
        let status = AudioDeviceStart(aggregateID, procID)
        guard status == noErr else { throw HALError(status, "arrancar la E/S de \(name)") }
        isRunning = true
    }

    public func stop() {
        guard isRunning, let procID else { return }
        AudioDeviceStop(aggregateID, procID)
        isRunning = false
    }

    /// Para la E/S y la deja armada otra vez, a la espera del próximo sonido de la app.
    public func rearm() throws {
        stop()
        try start()
    }

    /// Ganancia de la aplicación (0 = silencio, 1 = sin cambios).
    public func setAppGain(_ gain: Float) {
        mx_set_app_gain(state, gain)
    }

    /// Ganancia por software del dispositivo que ocupa la posición `index` en `outputs`.
    public func setDeviceGain(_ gain: Float, at index: Int) {
        mx_set_device_gain(state, Int32(index), gain)
    }

    /// Retardo que se añade al dispositivo que ocupa la posición `index` en `outputs`, en milisegundos.
    public func setDeviceDelay(milliseconds: Float, at index: Int) {
        mx_set_device_delay_ms(state, Int32(index), milliseconds)
    }

    /// Pico de salida desde la última lectura.
    public func takePeak() -> Float { mx_take_peak(state) }
    /// Pico máximo de la entrada: si es 0 con audio sonando, el tap no está entregando señal.
    public var inputPeak: Float { mx_input_peak(state) }
    public var framesRendered: UInt64 { mx_frames_rendered(state) }

    /// Cambia los procesos capturados sin reconstruir la cadena. Devuelve `false` si el sistema lo rechaza.
    @discardableResult
    public func updateProcesses(_ objects: [AudioObjectID]) -> Bool {
        guard !objects.isEmpty, tapID != kAudioObjectUnknown else { return false }
        guard objects != processObjects else { return true }
        tapDescription.processes = objects
        var address = PropertyAddress(kAudioTapPropertyDescription)
        var reference = tapDescription
        let status = withUnsafePointer(to: &reference) {
            AudioObjectSetPropertyData(tapID, &address, 0, nil, UInt32(MemoryLayout<CATapDescription>.size), $0)
        }
        guard status == noErr else {
            tapDescription.processes = processObjects
            return false
        }
        processObjects = objects
        return true
    }

    // MARK: Montaje

    private func build() throws {
        // 1. El tap: mezcla estéreo de los procesos, silenciando su salida directa mientras se lee.
        var tap = AudioObjectID(kAudioObjectUnknown)
        var status = AudioHardwareCreateProcessTap(tapDescription, &tap)
        guard status == noErr, tap != kAudioObjectUnknown else {
            throw HALError(status, "crear el tap de \(name)")
        }
        tapID = tap

        let tapFormat = try HAL.get(tap, PropertyAddress(kAudioTapPropertyFormat), initial: AudioStreamBasicDescription())
        notes.append("tap: \(tapFormat.mSampleRate) Hz, \(tapFormat.mChannelsPerFrame) canales, flags \(tapFormat.mFormatFlags)")
        guard tapFormat.mFormatID == kAudioFormatLinearPCM,
              tapFormat.mFormatFlags & kAudioFormatFlagIsFloat != 0,
              tapFormat.mBitsPerChannel == 32 else {
            throw PipelineError.unsupportedFormat("el tap no entrega PCM de 32 bits en coma flotante")
        }
        let nonInterleaved = tapFormat.mFormatFlags & kAudioFormatFlagIsNonInterleaved != 0
        let tapBufferCount = nonInterleaved ? Int(tapFormat.mChannelsPerFrame) : 1

        // 2. El agregado privado: los dispositivos reales más el tap, con un único reloj.
        let subDevices: [[String: Any]] = outputs.enumerated().map { index, device in
            [
                kAudioSubDeviceUIDKey: device.uid,
                kAudioSubDeviceDriftCompensationKey: index == 0 ? 0 : 1,
            ]
        }
        let composition: [String: Any] = [
            kAudioAggregateDeviceNameKey: "Mixer · \(name)",
            kAudioAggregateDeviceUIDKey: Devices.privateAggregateUIDPrefix + UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputs[0].uid,
            kAudioAggregateDeviceIsPrivateKey: 1,
            kAudioAggregateDeviceIsStackedKey: 0,
            kAudioAggregateDeviceTapAutoStartKey: waitsForAudio ? 1 : 0,
            kAudioAggregateDeviceSubDeviceListKey: subDevices,
            kAudioAggregateDeviceTapListKey: [
                [
                    kAudioSubTapUIDKey: tapDescription.uuid.uuidString,
                    kAudioSubTapDriftCompensationKey: 1,
                ],
            ],
        ]
        var aggregate = AudioObjectID(kAudioObjectUnknown)
        status = AudioHardwareCreateAggregateDevice(composition as CFDictionary, &aggregate)
        guard status == noErr, aggregate != kAudioObjectUnknown else {
            throw HALError(status, "crear el dispositivo agregado de \(name)")
        }
        aggregateID = aggregate

        // 3. El agregado tarda un instante en publicar sus flujos; arrancar antes falla en silencio.
        let shapes = outputs.map { device -> OutputLayout.DeviceShape in
            let stereo = Devices.preferredStereoChannels(device.id)
            return OutputLayout.DeviceShape(
                channelsPerBuffer: HAL.channelsPerBuffer(device.id, scope: kAudioObjectPropertyScopeOutput),
                stereoLeft: stereo.left,
                stereoRight: stereo.right
            )
        }
        let expectedOutput = shapes.flatMap(\.channelsPerBuffer)
        var actualOutput: [Int] = []
        var actualInput: [Int] = []
        let deadline = Date().addingTimeInterval(2.0)
        repeat {
            actualOutput = HAL.channelsPerBuffer(aggregate, scope: kAudioObjectPropertyScopeOutput)
            actualInput = HAL.channelsPerBuffer(aggregate, scope: kAudioObjectPropertyScopeInput)
            if actualOutput.count == expectedOutput.count, actualInput.count >= tapBufferCount { break }
            Thread.sleep(forTimeInterval: 0.02)
        } while Date() < deadline

        notes.append("agregado: salida \(actualOutput), entrada \(actualInput), \(Devices.sampleRate(aggregate)) Hz")
        guard actualInput.count >= tapBufferCount, !actualOutput.isEmpty else {
            throw PipelineError.aggregateNotReady
        }
        guard actualOutput == expectedOutput else {
            throw PipelineError.layoutMismatch(expected: expectedOutput, actual: actualOutput)
        }

        // 4. El núcleo en tiempo real.
        let state = self.state
        let maps = OutputLayout.maps(for: shapes)
        let rate = Devices.sampleRate(aggregate)
        maps.withUnsafeBufferPointer {
            mx_configure(state, rate, Int32(tapBufferCount), $0.baseAddress, Int32($0.count))
        }

        // 5. El IOProc se ejecuta en el hilo de audio (cola nula): solo llama al núcleo en C.
        var newProcID: AudioDeviceIOProcID?
        status = AudioDeviceCreateIOProcIDWithBlock(&newProcID, aggregate, nil) { _, input, _, output, _ in
            mx_render(state, input, output)
        }
        guard status == noErr, let newProcID else {
            throw HALError(status, "crear el IOProc de \(name)")
        }
        procID = newProcID
    }

    private func teardown() {
        if let procID, aggregateID != kAudioObjectUnknown {
            if isRunning { AudioDeviceStop(aggregateID, procID) }
            AudioDeviceDestroyIOProcID(aggregateID, procID)
        }
        isRunning = false
        procID = nil
        if aggregateID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(aggregateID)
            aggregateID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
    }
}

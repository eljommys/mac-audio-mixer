import CoreAudio
import Foundation

/// Error devuelto por una llamada a Core Audio.
public struct HALError: Error, CustomStringConvertible {
    public let status: OSStatus
    public let operation: String

    public init(_ status: OSStatus, _ operation: String) {
        self.status = status
        self.operation = operation
    }

    public var description: String {
        "\(operation): error \(status) (\(HAL.fourCharacterCode(status)))"
    }
}

public typealias PropertyAddress = AudioObjectPropertyAddress

public extension AudioObjectPropertyAddress {
    init(
        _ selector: AudioObjectPropertySelector,
        _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        _ element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
    ) {
        self.init(mSelector: selector, mScope: scope, mElement: element)
    }
}

/// Acceso tipado a las propiedades de los objetos de Core Audio.
public enum HAL {
    public static let system = AudioObjectID(kAudioObjectSystemObject)

    public static func has(_ object: AudioObjectID, _ address: PropertyAddress) -> Bool {
        var address = address
        return AudioObjectHasProperty(object, &address)
    }

    public static func isSettable(_ object: AudioObjectID, _ address: PropertyAddress) -> Bool {
        var address = address
        var settable: DarwinBoolean = false
        guard AudioObjectHasProperty(object, &address) else { return false }
        return AudioObjectIsPropertySettable(object, &address, &settable) == noErr && settable.boolValue
    }

    /// Lee una propiedad de tamaño fijo. `initial` solo fija el tipo y el valor de partida.
    public static func get<T>(_ object: AudioObjectID, _ address: PropertyAddress, initial: T) throws -> T {
        var address = address
        var value = initial
        var size = UInt32(MemoryLayout<T>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, $0)
        }
        guard status == noErr else { throw HALError(status, "leer \(fourCharacterCode(address.mSelector))") }
        return value
    }

    public static func getArray<T>(_ object: AudioObjectID, _ address: PropertyAddress, of type: T.Type) throws -> [T] {
        var address = address
        var size: UInt32 = 0
        var status = AudioObjectGetPropertyDataSize(object, &address, 0, nil, &size)
        guard status == noErr else { throw HALError(status, "tamaño de \(fourCharacterCode(address.mSelector))") }
        let count = Int(size) / MemoryLayout<T>.stride
        guard count > 0 else { return [] }
        let buffer = UnsafeMutablePointer<T>.allocate(capacity: count)
        defer { buffer.deallocate() }
        status = AudioObjectGetPropertyData(object, &address, 0, nil, &size, buffer)
        guard status == noErr else { throw HALError(status, "leer \(fourCharacterCode(address.mSelector))") }
        return Array(UnsafeBufferPointer(start: buffer, count: Int(size) / MemoryLayout<T>.stride))
    }

    public static func getString(_ object: AudioObjectID, _ address: PropertyAddress) throws -> String {
        var address = address
        var value: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, $0)
        }
        guard status == noErr, let value else {
            throw HALError(status, "leer \(fourCharacterCode(address.mSelector))")
        }
        return value.takeRetainedValue() as String
    }

    public static func set<T>(_ object: AudioObjectID, _ address: PropertyAddress, _ value: T) throws {
        var address = address
        var value = value
        let status = withUnsafePointer(to: &value) {
            AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<T>.size), $0)
        }
        guard status == noErr else { throw HALError(status, "escribir \(fourCharacterCode(address.mSelector))") }
    }

    /// Canales de cada búfer de un dispositivo en el ámbito dado, tal y como llegarán al IOProc.
    public static func channelsPerBuffer(_ device: AudioObjectID, scope: AudioObjectPropertyScope) -> [Int] {
        var address = PropertyAddress(kAudioDevicePropertyStreamConfiguration, scope)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device, &address, 0, nil, &size) == noErr,
              size >= UInt32(MemoryLayout<UInt32>.size) else { return [] }
        let raw = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size),
            alignment: MemoryLayout<AudioBufferList>.alignment
        )
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, raw) == noErr else { return [] }
        let list = UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self))
        return list.map { Int($0.mNumberChannels) }
    }

    /// Convierte un código de cuatro caracteres en texto legible.
    public static func fourCharacterCode(_ value: UInt32) -> String {
        let bytes = [24, 16, 8, 0].map { UInt8((value >> $0) & 0xFF) }
        guard bytes.allSatisfy({ $0 >= 32 && $0 < 127 }) else { return String(value) }
        return String(bytes: bytes, encoding: .ascii) ?? String(value)
    }

    public static func fourCharacterCode(_ value: Int32) -> String {
        fourCharacterCode(UInt32(bitPattern: value))
    }
}

/// Escucha cambios de una propiedad mientras la instancia siga viva.
public final class HALListener {
    private let object: AudioObjectID
    private var address: PropertyAddress
    private let queue: DispatchQueue
    private let block: AudioObjectPropertyListenerBlock

    public init?(
        _ object: AudioObjectID,
        _ address: PropertyAddress,
        queue: DispatchQueue = .main,
        handler: @escaping () -> Void
    ) {
        self.object = object
        self.address = address
        self.queue = queue
        self.block = { _, _ in handler() }
        guard AudioObjectAddPropertyListenerBlock(object, &self.address, queue, block) == noErr else {
            return nil
        }
    }

    deinit {
        AudioObjectRemovePropertyListenerBlock(object, &address, queue, block)
    }
}

import AppKit
import Darwin
import Foundation

/// A qué aplicación pertenece un proceso de audio, de cara al usuario.
public struct AppIdentity: Hashable, Sendable {
    /// Clave estable entre sesiones: el bundle ID de la app, o la ruta del ejecutable si no tiene.
    public let key: String
    public let name: String
    /// Bundle de la app, para sacar su icono. `nil` en procesos sin bundle.
    public let bundleURL: URL?

    public init(key: String, name: String, bundleURL: URL?) {
        self.key = key
        self.name = name
        self.bundleURL = bundleURL
    }

    public static let systemSoundsKey = "system.sounds"
}

/// Reglas puras para agrupar procesos auxiliares bajo su aplicación.
public enum AppGrouping {
    /// Ruta del `.app` más externo que contiene al ejecutable, si lo hay.
    /// `/Applications/Chrome.app/Contents/Frameworks/…/Helper.app/Contents/MacOS/Helper` → `/Applications/Chrome.app`
    public static func outermostAppBundle(inExecutablePath path: String) -> String? {
        var current = ""
        for component in path.split(separator: "/", omittingEmptySubsequences: true) {
            current += "/" + component
            if component.lowercased().hasSuffix(".app") { return current }
        }
        return nil
    }

    /// Los servicios de WebKit se llaman «Safari Graphics and Media» o «Contenido multimedia de Safari»:
    /// devuelve la app cuyo nombre aparece dentro del nombre del servicio (la coincidencia más larga).
    public static func hostName(forServiceNamed service: String, among candidates: [String]) -> String? {
        candidates
            .filter { !$0.isEmpty && $0.count < service.count && service.localizedCaseInsensitiveContains($0) }
            .max { $0.count < $1.count }
    }

    /// Procesos del sistema que representan los sonidos de la interfaz.
    public static func isSystemSoundsProcess(path: String, halBundleID: String) -> Bool {
        let name = (path as NSString).lastPathComponent
        return name == "systemsoundserverd" || halBundleID == "systemsoundserverd"
    }
}

/// Resuelve la aplicación de cada proceso consultando el sistema. Usa solo API públicas compatibles con el sandbox.
public final class AppResolver {
    private let ownPID = getpid()
    private let ownUID = getuid()

    public init() {}

    /// `nil` si el proceso no debe mostrarse (es la propia app o pertenece a otra sesión de usuario).
    public func identity(for process: AudioProcess) -> AppIdentity? {
        guard process.pid != ownPID else { return nil }
        if let uid = Self.userID(of: process.pid), uid >= 500, uid != ownUID { return nil }
        return resolve(pid: process.pid, halBundleID: process.bundleID, depth: 0)
    }

    private func resolve(pid: pid_t, halBundleID: String, depth: Int) -> AppIdentity? {
        let path = Self.executablePath(of: pid) ?? ""

        if AppGrouping.isSystemSoundsProcess(path: path, halBundleID: halBundleID) {
            return AppIdentity(key: AppIdentity.systemSoundsKey, name: "System Sounds", bundleURL: nil)
        }

        // 1. El ejecutable vive dentro de una app: esa app es el grupo.
        if let bundlePath = AppGrouping.outermostAppBundle(inExecutablePath: path) {
            return Self.identity(forBundleAt: URL(fileURLWithPath: bundlePath))
        }

        // 2. Servicio XPC (WebKit): su nombre visible incluye el de la app que lo usa.
        let running = NSRunningApplication(processIdentifier: pid)
        if let serviceName = running?.localizedName {
            let regular = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
            let names = regular.compactMap(\.localizedName)
            if let hostName = AppGrouping.hostName(forServiceNamed: serviceName, among: names),
               let host = regular.first(where: { $0.localizedName == hostName }),
               let url = host.bundleURL {
                return Self.identity(forBundleAt: url, runningName: hostName)
            }
        }

        // 3. Herramienta lanzada por otra app (p. ej. desde un terminal): se agrupa con quien la lanzó.
        if depth < 6, let parent = Self.parentPID(of: pid), parent > 1,
           let identity = resolve(pid: parent, halBundleID: "", depth: depth + 1),
           identity.bundleURL != nil {
            return identity
        }

        // 4. Proceso suelto: se muestra con su propio nombre.
        guard depth == 0 else { return nil }
        let fallbackName = running?.localizedName
            ?? (path.isEmpty ? nil : (path as NSString).lastPathComponent)
            ?? (halBundleID.isEmpty ? "PID \(pid)" : halBundleID)
        let key = !halBundleID.isEmpty ? halBundleID : (path.isEmpty ? "pid.\(pid)" : path)
        return AppIdentity(key: key, name: fallbackName, bundleURL: nil)
    }

    private static func identity(forBundleAt url: URL, runningName: String? = nil) -> AppIdentity {
        let bundle = Bundle(url: url)
        let key = bundle?.bundleIdentifier ?? url.path
        var name = runningName
            ?? NSWorkspace.shared.runningApplications.first { $0.bundleURL == url }?.localizedName
            ?? FileManager.default.displayName(atPath: url.path)
        if name.lowercased().hasSuffix(".app") { name = String(name.dropLast(4)) }
        return AppIdentity(key: key, name: name, bundleURL: url)
    }

    // MARK: Información de procesos

    static func executablePath(of pid: pid_t) -> String? {
        var buffer = [CChar](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        return length > 0 ? String(cString: buffer) : nil
    }

    private static func processInfo(of pid: pid_t) -> kinfo_proc? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var mib: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&mib, UInt32(mib.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
        return info
    }

    static func parentPID(of pid: pid_t) -> pid_t? {
        processInfo(of: pid)?.kp_eproc.e_ppid
    }

    static func userID(of pid: pid_t) -> uid_t? {
        processInfo(of: pid)?.kp_eproc.e_ucred.cr_uid
    }
}

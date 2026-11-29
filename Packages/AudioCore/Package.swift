// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "AudioCore",
    platforms: [.macOS("14.2")],
    products: [
        .library(name: "AudioCore", targets: ["AudioCore"]),
    ],
    targets: [
        // Núcleo en C que se ejecuta en el hilo de audio en tiempo real.
        .target(name: "RTKernel"),
        .target(name: "AudioCore", dependencies: ["RTKernel"]),
        .testTarget(name: "AudioCoreTests", dependencies: ["AudioCore", "RTKernel"]),
    ]
)

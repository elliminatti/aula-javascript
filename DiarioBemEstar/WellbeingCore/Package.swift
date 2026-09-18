// swift-tools-version: 6.0
import PackageDescription

// Núcleo de domínio e estatística do Diário do Bem-Estar.
// Não depende de SwiftUI/SwiftData de propósito: assim pode ser testado
// isoladamente (inclusive fora do macOS) e reaproveitado pelo app iOS.
let package = Package(
    name: "WellbeingCore",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "WellbeingCore", targets: ["WellbeingCore"])
    ],
    targets: [
        .target(name: "WellbeingCore"),
        .testTarget(name: "WellbeingCoreTests", dependencies: ["WellbeingCore"])
    ]
)

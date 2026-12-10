import Foundation

/// Simulation knobs. Defaults are tuned so the full arc is visible in under a minute.
struct Config {
    var seed: UInt64
    var timeScale: Double        // million years per real second
    var maxStep: Double          // max million years per sub-step
    var initialMatter: Int
    var initialRadius: Double
    var maxAtoms: Int
    var carryingCapacity: Int
    var enableLife: Bool
    var initialStarCount: Int

    static let `default` = Config(
        seed: 2026,
        timeScale: 20,
        maxStep: 1.0,
        initialMatter: 256,
        initialRadius: 40,
        maxAtoms: 12000,
        carryingCapacity: 600,
        enableLife: true,
        initialStarCount: 16
    )
}

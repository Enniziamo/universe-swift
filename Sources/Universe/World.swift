import Foundation

struct Matter {
    var id: Int
    var mass: Double
    var position: Vec3
    var velocity: Vec3
    var alive: Bool
    var isStarSeed: Bool

    func radius() -> Double { 0.12 * cbrt(max(mass, 0.001)) }
}

struct Atom {
    var id: Int
    var element: String
    var position: Vec3
    var velocity: Vec3
    var alive: Bool
}

struct Molecule {
    var id: Int
    var formula: String
    var position: Vec3
    var velocity: Vec3
    var organic: Bool
    var alive: Bool
}

struct Star {
    var id: Int
    var name: String
    var kind: String
    var mass: Double
    var position: Vec3
    var velocity: Vec3
    var temperature: Double
    var luminosity: Double
    var alive: Bool
}

struct Planet {
    var id: Int
    var name: String
    var starID: Int
    var starName: String
    var orbitRadius: Double
    var orbitPeriod: Double
    var orbitPhase: Double
    var mass: Double
    var temperature: Double
    var water: Double
    var oxygen: Double
    var atmosphere: Double
    var hasLife: Bool
    var position: Vec3

    func habitability() -> Double {
        let temp = max(0.0, 1.0 - abs(temperature - 288.0) / 160.0)
        let w = clamp01(water)
        let atmo = clamp01(atmosphere)
        let oxy = clamp01(oxygen)
        return clamp01(temp * (0.35 + 0.65 * w) * (0.25 + 0.75 * atmo) * (0.6 + 0.4 * oxy))
    }

    func isHabitable() -> Bool { habitability() >= 0.35 }
}

struct Cell {
    var id: Int
    var planetID: Int
    var position: Vec3
    var energy: Double
    var age: Double
    var alive: Bool
    var isProducer: Bool
    var generation: Int
    var genome: [Double] // 8 genes

    func gene(_ i: Int) -> Double {
        guard i >= 0 && i < genome.count else { return 0.5 }
        return min(1.0, max(0.0, genome[i]))
    }
}

struct BlackHole {
    var id: Int
    var mass: Double
    var radius: Double
    var position: Vec3
    var velocity: Vec3
}

/// The full simulation state.
final class WorldState {
    var age: Double = 0            // million years
    var tick: Int64 = 0
    var temperature: Double = 0
    var epoch: String = "Inflation"

    var matter: [Matter] = []
    var atoms: [Atom] = []
    var molecules: [Molecule] = []
    var stars: [Star] = []
    var planets: [Planet] = []
    var cells: [Cell] = []
    var blackHoles: [BlackHole] = []

    var nextID: Int = 0

    // Milestone flags.
    var firstAtoms = false
    var firstMolecules = false
    var firstOrganic = false
    var firstLife = false
    var lifeStarted = false

    func newID() -> Int {
        nextID += 1
        return nextID
    }

    func livingMatterCount() -> Int { matter.filter { $0.alive }.count }
    func livingAtomCount() -> Int { atoms.filter { $0.alive }.count }
    func livingMoleculeCount() -> Int { molecules.filter { $0.alive }.count }
    func organicMoleculeCount() -> Int { molecules.filter { $0.alive && $0.organic }.count }
    func livingCellCount() -> Int { cells.filter { $0.alive }.count }
    func habitablePlanetCount() -> Int { planets.filter { $0.isHabitable() }.count }
}

func clamp01(_ v: Double) -> Double { min(1.0, max(0.0, v)) }

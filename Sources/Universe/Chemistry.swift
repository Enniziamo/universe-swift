import Foundation

/// Simple chemistry: matter -> atoms -> molecules (some organic).
enum Chemistry {
    static func step(world: WorldState, rng: inout RNG, config: Config, dt: Double) {
        // Too hot for stable atoms.
        if world.temperature > 1.0e6 { return }
        condenseMatter(world: world, rng: &rng, config: config)

        // Too hot for stable molecules.
        if world.temperature > 5000 { return }
        synthesize(world: world, rng: &rng, dt: dt)
    }

    private static func condenseMatter(world: WorldState, rng: inout RNG, config: Config) {
        if world.atoms.count >= config.maxAtoms { return }

        var kept: [Matter] = []
        kept.reserveCapacity(world.matter.count)

        for m in world.matter {
            if !m.alive { continue }
            // Dense star seeds stay as gravity anchors.
            if m.isStarSeed {
                kept.append(m)
                continue
            }
            if world.atoms.count >= config.maxAtoms || !rng.chance(0.35) {
                kept.append(m)
                continue
            }

            let count = rng.nextInt(10, 21)
            var n = 0
            while n < count && world.atoms.count < config.maxAtoms {
                world.atoms.append(Atom(
                    id: world.newID(),
                    element: pickElement(rng: &rng),
                    position: m.position.add(Vec3(
                        x: rng.gaussian() * 0.3,
                        y: rng.gaussian() * 0.3,
                        z: rng.gaussian() * 0.3
                    )),
                    velocity: m.velocity,
                    alive: true
                ))
                n += 1
            }
            // Consumed.
        }

        world.matter = kept
    }

    private static func pickElement(rng: inout RNG) -> String {
        let roll = rng.nextDouble()
        switch roll {
        case ..<0.62: return "H"
        case ..<0.80: return "He"
        case ..<0.88: return "C"
        case ..<0.94: return "N"
        case ..<0.99: return "O"
        default:      return "Fe"
        }
    }

    private struct Recipe {
        let need: [String: Int]
        let formula: String
        let organic: Bool
    }

    private static let recipes: [Recipe] = [
        Recipe(need: ["H": 2], formula: "H2", organic: false),
        Recipe(need: ["H": 2, "O": 1], formula: "H2O", organic: false),
        Recipe(need: ["C": 1, "O": 2], formula: "CO2", organic: false),
        Recipe(need: ["N": 1, "H": 3], formula: "NH3", organic: false),
        Recipe(need: ["C": 1, "H": 4], formula: "CH4", organic: true),
        Recipe(need: ["C": 2, "H": 6, "O": 1], formula: "C2H6O", organic: true),
    ]

    private static func synthesize(world: WorldState, rng: inout RNG, dt: Double) {
        var buckets: [String: Int] = [:]
        for atom in world.atoms where atom.alive {
            buckets[atom.element, default: 0] += 1
        }

        var attempts = Int(3.0 * dt)
        if world.temperature > 350 { attempts = Int(1.0 * dt) }
        if attempts < 1 { attempts = 1 }

        for _ in 0..<attempts {
            let candidates = recipes.filter { r in
                if r.organic && world.temperature > 500 { return false }
                return hasAtoms(buckets: buckets, need: r.need)
            }
            if candidates.isEmpty { continue }
            let r = candidates[rng.nextInt(0, candidates.count)]
            if !consumeAtoms(world: world, need: r.need) { continue }
            for (el, n) in r.need { buckets[el, default: 0] -= n }

            world.molecules.append(Molecule(
                id: world.newID(),
                formula: r.formula,
                position: .zero,
                velocity: .zero,
                organic: r.organic,
                alive: true
            ))
        }

        world.atoms.removeAll { !$0.alive }
    }

    private static func hasAtoms(buckets: [String: Int], need: [String: Int]) -> Bool {
        for (el, n) in need {
            if (buckets[el] ?? 0) < n { return false }
        }
        return true
    }

    private static func consumeAtoms(world: WorldState, need: [String: Int]) -> Bool {
        var buckets: [String: Int] = [:]
        for atom in world.atoms where atom.alive {
            buckets[atom.element, default: 0] += 1
        }
        if !hasAtoms(buckets: buckets, need: need) { return false }

        var remaining = need
        for i in 0..<world.atoms.count {
            if !world.atoms[i].alive { continue }
            let el = world.atoms[i].element
            if let left = remaining[el], left > 0 {
                world.atoms[i].alive = false
                remaining[el] = left - 1
            }
        }
        return true
    }
}

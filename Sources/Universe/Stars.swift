import Foundation

/// Star/planet creation and simple orbital updates.
enum Stars {
    static func createSystems(world: WorldState, rng: inout RNG, config: Config) {
        var starCount = config.initialStarCount
        if starCount < 6 { starCount = 6 }
        if starCount > 40 { starCount = 40 }

        for i in 0..<starCount {
            let kind = pickStarKind(rng: &rng)
            var star = Star(
                id: world.newID(),
                name: "Star-\(i + 1)",
                kind: kind,
                mass: rng.range(0.4, 12.0),
                position: randomPointInSphere(rng: &rng, radius: config.initialRadius * 0.8),
                velocity: Vec3(x: rng.gaussian() * 0.01, y: rng.gaussian() * 0.01, z: rng.gaussian() * 0.01),
                temperature: rng.range(2800, 9000),
                luminosity: rng.range(0.2, 8.0),
                alive: true
            )
            if kind == "NeutronStar" {
                star.temperature = rng.range(600000, 1000000)
                star.luminosity = rng.range(0.2, 0.7)
                star.mass = rng.range(1.4, 2.2)
            }
            world.stars.append(star)

            let planetCount = rng.nextInt(2, 7)
            for p in 0..<planetCount {
                world.planets.append(makePlanet(world: world, rng: &rng, star: star, index: p))
            }
        }
    }

    static func updatePlanets(world: WorldState) {
        var starByID: [Int: Star] = [:]
        for s in world.stars where s.alive {
            starByID[s.id] = s
        }
        for i in 0..<world.planets.count {
            let starID = world.planets[i].starID
            guard let star = starByID[starID] else { continue }
            let period = max(1.0, world.planets[i].orbitPeriod)
            let angle = world.planets[i].orbitPhase + (world.age / period) * 2.0 * Double.pi
            world.planets[i].position = star.position.add(Vec3(
                x: cos(angle) * world.planets[i].orbitRadius,
                y: 0,
                z: sin(angle) * world.planets[i].orbitRadius
            ))
        }
    }

    private static func pickStarKind(rng: inout RNG) -> String {
        let roll = rng.nextDouble()
        switch roll {
        case ..<0.10: return "Protostar"
        case ..<0.70: return "MainSequence"
        case ..<0.85: return "RedGiant"
        case ..<0.95: return "WhiteDwarf"
        default:      return "NeutronStar"
        }
    }

    private static func makePlanet(world: WorldState, rng: inout RNG, star: Star, index: Int) -> Planet {
        let orbit = 4.0 + Double(index) * (2.8 + rng.nextDouble() * 1.8)
        var baseTemp = star.temperature / sqrt(orbit / 4.5)
        baseTemp = min(900, max(40, baseTemp))

        var water = rng.range(0.05, 0.9)
        var atmo = rng.range(0.1, 1.0)
        let mass = rng.range(0.3, 3.0)
        var temp = baseTemp

        // Bias one planet per system toward habitability.
        if index == 2 {
            temp = 260 + rng.nextDouble() * 60
            water = 0.45 + rng.nextDouble() * 0.35
            atmo = 0.6 + rng.nextDouble() * 0.3
        }

        let p = Planet(
            id: world.newID(),
            name: "\(star.name)-P\(index + 1)",
            starID: star.id,
            starName: star.name,
            orbitRadius: orbit,
            orbitPeriod: 20 + orbit * (6 + rng.nextDouble() * 4),
            orbitPhase: rng.range(0, 2 * Double.pi),
            mass: mass,
            temperature: temp,
            water: clamp01(water),
            oxygen: 0,
            atmosphere: clamp01(atmo),
            hasLife: false,
            position: star.position.add(Vec3(x: orbit, y: 0, z: 0))
        )
        return p
    }

    static func randomPointInSphere(rng: inout RNG, radius: Double) -> Vec3 {
        let r = radius * cbrt(rng.nextDouble())
        let theta = rng.range(0, 2 * Double.pi)
        let phi = acos(rng.range(-1, 1))
        let sinPhi = sin(phi)
        return Vec3(
            x: r * sinPhi * cos(theta),
            y: r * sinPhi * sin(theta),
            z: r * cos(phi)
        )
    }
}

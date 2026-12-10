import Foundation

/// Minimal life simulation: abiogenesis, metabolism, predation, reproduction, selection.
enum Life {
    private static let geneSize = 0
    private static let geneMetabolism = 1
    private static let geneReproduction = 2
    private static let geneAggression = 3
    private static let geneResilience = 4
    private static let geneLifespan = 5
    // 6: efficiency, 7: social (reserved / lightly used)

    static func step(world: WorldState, rng: inout RNG, config: Config, dt: Double) {
        updatePlanetEnvironment(world: world, dt: dt)

        if !world.lifeStarted {
            tryStartLife(world: world, rng: &rng, config: config)
            if !world.lifeStarted { return }
        }

        // Metabolism and predation.
        for i in 0..<world.cells.count {
            if !world.cells[i].alive { continue }
            let planet = findPlanet(world: world, id: world.cells[i].planetID)
            metabolize(cell: &world.cells[i], world: world, planet: planet, dt: dt)
            if !world.cells[i].alive { continue }
            tryPredation(world: world, rng: &rng, predatorIndex: i, dt: dt)
        }

        // Reproduction.
        var newborns: [Cell] = []
        for i in 0..<world.cells.count {
            if !world.cells[i].alive { continue }
            if let child = tryReproduce(world: world, rng: &rng, parent: world.cells[i], config: config, dt: dt) {
                world.cells[i].energy -= (55.0 + world.cells[i].gene(geneSize) * 45.0) * 0.75
                newborns.append(child)
            }
        }
        if !newborns.isEmpty {
            world.cells.append(contentsOf: newborns)
        }

        // Cleanup / death.
        world.cells.removeAll { cell in
            if !cell.alive { return true }
            if cell.age > lifespan(cell) { return true }
            if cell.energy <= 0 { return true }
            return false
        }
        for i in 0..<world.cells.count {
            if world.cells[i].energy > 250 { world.cells[i].energy = 250 }
        }

        enforceCarryingCapacity(world: world, config: config)
    }

    private static func updatePlanetEnvironment(world: WorldState, dt: Double) {
        var producersByPlanet: [Int: Int] = [:]
        for c in world.cells where c.alive && c.isProducer {
            producersByPlanet[c.planetID, default: 0] += 1
        }
        for i in 0..<world.planets.count {
            let n = producersByPlanet[world.planets[i].id, default: 0]
            if n > 0 {
                world.planets[i].oxygen = clamp01(world.planets[i].oxygen + Double(n) * 0.0005 * dt)
                world.planets[i].water = clamp01(world.planets[i].water + Double(n) * 0.00002 * dt)
                world.planets[i].hasLife = true
            }
        }
    }

    private static func tryStartLife(world: WorldState, rng: inout RNG, config: Config) {
        guard config.enableLife else { return }
        guard world.temperature <= 350 else { return }
        guard world.organicMoleculeCount() >= 20 else { return }

        let candidates = world.planets.enumerated()
            .filter { $0.element.isHabitable() }
            .sorted { $0.element.habitability() > $1.element.habitability() }
            .prefix(3)

        guard !candidates.isEmpty else { return }

        for entry in candidates {
            let planet = entry.element
            let count = 18 + rng.nextInt(0, 14)
            for i in 0..<count {
                world.cells.append(newCell(world: world, rng: &rng, planetID: planet.id, center: planet.position, producer: i < count / 2, generation: 0))
            }
            if let idx = world.planets.firstIndex(where: { $0.id == planet.id }) {
                world.planets[idx].hasLife = true
            }
        }

        world.lifeStarted = true
        world.firstLife = true
    }

    private static func newCell(world: WorldState, rng: inout RNG, planetID: Int, center: Vec3, producer: Bool, generation: Int) -> Cell {
        var genome = Array(repeating: 0.0, count: 8)
        for i in 0..<8 { genome[i] = rng.nextDouble() }
        return Cell(
            id: world.newID(),
            planetID: planetID,
            position: center.add(Vec3(x: rng.gaussian() * 1.2, y: rng.gaussian() * 1.2, z: rng.gaussian() * 1.2)),
            energy: 90,
            age: 0,
            alive: true,
            isProducer: producer,
            generation: generation,
            genome: genome
        )
    }

    private static func metabolize(cell: inout Cell, world: WorldState, planet: Planet?, dt: Double) {
        let metabolism = 0.4 + cell.gene(geneMetabolism)
        let size = 0.5 + cell.gene(geneSize)
        let resilience = cell.gene(geneResilience)

        let temp = planet?.temperature ?? world.temperature
        let water = planet?.water ?? 0.5
        let oxygen = planet?.oxygen ?? 0.0

        if cell.isProducer {
            var light = 0.4 + 0.6 * clamp01(water)
            let tempFactor = 1.0 - min(1.0, abs(temp - 295.0) / 220.0)
            light *= 0.4 + 0.6 * max(0.0, tempFactor)
            cell.energy += (1.5 + 5.0 * metabolism) * light * dt
        } else {
            let available = Double(world.organicMoleculeCount()) * 0.02 + 0.5
            let demand = (0.8 + 1.2 * metabolism) * size * dt
            cell.energy += min(available, demand)
        }

        var maintenance = (0.7 + 0.9 * size) * dt
        let optimum = 295.0
        let tolerance = 50.0 + 170.0 * resilience
        let distance = abs(temp - optimum)
        if distance > tolerance {
            maintenance += ((distance - tolerance) / max(60.0, optimum)) * (1.0 - resilience) * size * 2.0 * dt
        }
        if !cell.isProducer {
            maintenance += (1.0 - clamp01(oxygen)) * 0.15 * dt
        }
        maintenance += (1.0 - clamp01(water)) * 0.4 * dt

        cell.energy -= maintenance
        cell.age += dt
        if cell.energy <= 0 {
            cell.energy = 0
            cell.alive = false
        }
    }

    private static func tryPredation(world: WorldState, rng: inout RNG, predatorIndex: Int, dt: Double) {
        guard world.cells[predatorIndex].alive else { return }
        guard !world.cells[predatorIndex].isProducer else { return }
        let aggression = world.cells[predatorIndex].gene(geneAggression)
        guard aggression >= 0.35 else { return }

        let predator = world.cells[predatorIndex]
        var bestIndex: Int? = nil
        var bestDist = 2.5

        for j in 0..<world.cells.count {
            if j == predatorIndex { continue }
            let prey = world.cells[j]
            if !prey.alive || prey.planetID != predator.planetID { continue }

            let carnivore = aggression > 0.55
            let canEat = (carnivore && !prey.isProducer) || (!carnivore && prey.isProducer)
            if !canEat { continue }

            let preySize = 0.5 + prey.gene(geneSize)
            let predSize = 0.5 + predator.gene(geneSize)
            if preySize > predSize * 1.4 { continue }

            let d = Vec3.distance(predator.position, prey.position)
            if d < bestDist {
                bestDist = d
                bestIndex = j
            }
        }

        guard let j = bestIndex else { return }
        guard rng.chance(aggression * 0.5 * dt) else { return }

        let prey = world.cells[j]
        let gain = (0.5 + prey.gene(geneSize)) * 8.0 + prey.energy * 0.4
        world.cells[predatorIndex].energy += gain
        world.cells[j].alive = false
        world.cells[j].energy = 0
    }

    private static func tryReproduce(world: WorldState, rng: inout RNG, parent: Cell, config: Config, dt: Double) -> Cell? {
        guard parent.alive else { return nil }
        guard parent.age >= 12.0 else { return nil }
        guard world.livingCellCount() < config.carryingCapacity else { return nil }
        let threshold = 55.0 + parent.gene(geneSize) * 45.0
        guard parent.energy >= threshold else { return nil }

        let chance = 0.03 + 0.20 * parent.gene(geneReproduction)
        guard rng.chance(chance * dt) else { return nil }

        let cost = threshold * 0.75
        // Energy is deducted by caller to avoid mutating through a copy.
        var child = Cell(
            id: world.newID(),
            planetID: parent.planetID,
            position: parent.position.add(Vec3(x: rng.gaussian() * 0.5, y: rng.gaussian() * 0.5, z: rng.gaussian() * 0.5)),
            energy: max(20.0, cost * 0.6),
            age: 0,
            alive: true,
            isProducer: parent.isProducer,
            generation: parent.generation + 1,
            genome: mutateGenome(parent.genome, rng: &rng)
        )
        if rng.chance(0.01) { child.isProducer = !child.isProducer }
        return child
    }

    private static func mutateGenome(_ parent: [Double], rng: inout RNG) -> [Double] {
        var child = parent
        let rate = 0.02 + 0.08 * (1.0 - clamp01(parent[geneResilience]))
        for i in 0..<child.count {
            if rng.chance(rate) {
                child[i] += rng.gaussian() * 0.12
                child[i] = clamp01(child[i])
            }
        }
        return child
    }

    private static func lifespan(_ c: Cell) -> Double {
        return 80.0 + c.gene(geneLifespan) * 600.0
    }

    private static func enforceCarryingCapacity(world: WorldState, config: Config) {
        if world.cells.count <= config.carryingCapacity { return }
        // Keep highest-energy cells.
        world.cells.sort { $0.energy > $1.energy }
        if world.cells.count > config.carryingCapacity {
            world.cells.removeSubrange(config.carryingCapacity..<world.cells.count)
        }
    }

    private static func findPlanet(world: WorldState, id: Int) -> Planet? {
        return world.planets.first { $0.id == id }
    }
}

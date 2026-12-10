import Foundation

extension WorldState {
    /// Create the initial universe state.
    static func bigBang(config: Config) -> WorldState {
        var rng = RNG(seed: config.seed)
        let world = WorldState()
        world.age = 0
        world.tick = 0
        world.temperature = Physics.temperatureAt(ageMyr: 0)
        world.epoch = Physics.epochName(temp: world.temperature)

        // Initial matter cloud.
        for _ in 0..<config.initialMatter {
            world.matter.append(Matter(
                id: world.newID(),
                mass: rng.range(0.6, 1.8),
                position: Stars.randomPointInSphere(rng: &rng, radius: config.initialRadius),
                velocity: Vec3(x: rng.gaussian() * 0.04, y: rng.gaussian() * 0.04, z: rng.gaussian() * 0.04),
                alive: true,
                isStarSeed: false
            ))
        }

        // Dense seeds to make gravity interesting early.
        for _ in 0..<10 {
            world.matter.append(Matter(
                id: world.newID(),
                mass: rng.range(4.0, 9.0),
                position: Stars.randomPointInSphere(rng: &rng, radius: config.initialRadius * 0.5),
                velocity: Vec3(x: rng.gaussian() * 0.02, y: rng.gaussian() * 0.02, z: rng.gaussian() * 0.02),
                alive: true,
                isStarSeed: true
            ))
        }

        // Pre-create star systems (simplified formation model).
        Stars.createSystems(world: world, rng: &rng, config: config)

        return world
    }
}

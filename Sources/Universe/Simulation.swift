import Foundation

/// Advances the world state and prints milestones/status.
final class Simulation {
    let config: Config
    let world: WorldState
    var rng: RNG

    init(config: Config, world: WorldState) {
        self.config = config
        self.world = world
        self.rng = RNG(seed: config.seed)
    }

    func step(dt: Double) {
        world.tick += 1
        world.age += dt
        world.temperature = Physics.temperatureAt(ageMyr: world.age)

        let epoch = Physics.epochName(temp: world.temperature)
        if epoch != world.epoch {
            world.epoch = epoch
            print(String(format: "[epoch] %-16@  age=%.1f Myr  T=%.2e K", epoch as NSString, world.age, world.temperature))
        }

        Physics.stepGravity(world: world, dt: dt)
        Stars.updatePlanets(world: world)
        Chemistry.step(world: world, rng: &rng, config: config, dt: dt)
        Life.step(world: world, rng: &rng, config: config, dt: dt)

        logMilestones()
    }

    private func logMilestones() {
        if !world.firstAtoms && world.livingAtomCount() > 0 {
            world.firstAtoms = true
            print("[milestone] first atoms formed: \(world.livingAtomCount()) atoms")
        }
        if !world.firstMolecules && world.livingMoleculeCount() > 0 {
            world.firstMolecules = true
            print("[milestone] first molecules formed: \(world.livingMoleculeCount()) molecules")
        }
        if !world.firstOrganic && world.organicMoleculeCount() > 0 {
            world.firstOrganic = true
            print("[milestone] first organic molecules: \(world.organicMoleculeCount())")
        }
        if !world.firstLife && world.livingCellCount() > 0 {
            world.firstLife = true
            print("[milestone] first life emerged: \(world.livingCellCount()) cells on \(world.habitablePlanetCount()) habitable planets")
        }
    }

    func printStatus() {
        let line = String(
            format: "Tick %6d | age %8.1f Myr | T %8.2e K | %-14@ | matter %4d | atoms %5d | molecules %4d (organic %3d) | stars %2d | planets %2d | cells %4d | black holes %d",
            world.tick,
            world.age,
            world.temperature,
            world.epoch as NSString,
            world.livingMatterCount(),
            world.livingAtomCount(),
            world.livingMoleculeCount(),
            world.organicMoleculeCount(),
            world.stars.count,
            world.planets.count,
            world.livingCellCount(),
            world.blackHoles.count
        )
        print(line)
    }
}

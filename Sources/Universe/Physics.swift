import Foundation

enum Physics {
    static let gravityG: Double = 1.0
    static let softening: Double = 0.5
    static let mergeDistance: Double = 1.2
    static let blackHoleMassLimit: Double = 15.0
    static let maxSpeed: Double = 50.0

    static func temperatureAt(ageMyr: Double) -> Double {
        let age = max(ageMyr, 0)
        return 1.0e10 / (1.0 + age * 1.0e5) + 2.725
    }

    static func epochName(temp: Double) -> String {
        switch temp {
        case let t where t > 1.0e9: return "Inflation"
        case let t where t > 1.0e6: return "Nucleosynthesis"
        case let t where t > 5000:  return "Recombination"
        case let t where t > 500:   return "First Stars"
        case let t where t > 350:   return "Chemistry"
        case let t where t > 200:   return "Life"
        default:                    return "Evolution"
        }
    }

    static func stepGravity(world: WorldState, dt: Double) {
        let indices = world.matter.indices.filter { world.matter[$0].alive }
        if indices.isEmpty && world.blackHoles.isEmpty { return }

        var acc = Array(repeating: Vec3.zero, count: indices.count)
        var bhAcc = Array(repeating: Vec3.zero, count: world.blackHoles.count)

        // Matter-matter gravity.
        for a in 0..<indices.count {
            let ia = indices[a]
            if a + 1 < indices.count {
                for b in (a + 1)..<indices.count {
                    let ib = indices[b]
                    let delta = world.matter[ib].position.sub(world.matter[ia].position)
                    let dist2 = delta.lengthSquared() + softening * softening
                    let invDist = 1.0 / sqrt(dist2)
                    let invCube = invDist * invDist * invDist
                    let dir = delta.scale(invCube)
                    acc[a] = acc[a].add(dir.scale(gravityG * world.matter[ib].mass))
                    acc[b] = acc[b].sub(dir.scale(gravityG * world.matter[ia].mass))
                }
            }
        }

        // Matter <-> black holes.
        for bi in 0..<world.blackHoles.count {
            let bh = world.blackHoles[bi]
            let soft = max(bh.radius, softening)
            for a in 0..<indices.count {
                let mi = indices[a]
                let delta = bh.position.sub(world.matter[mi].position)
                let dist2 = delta.lengthSquared() + soft * soft
                let invDist = 1.0 / sqrt(dist2)
                let invCube = invDist * invDist * invDist
                let pull = delta.scale(gravityG * bh.mass * invCube)
                acc[a] = acc[a].add(pull)
                if bh.mass > 0 {
                    bhAcc[bi] = bhAcc[bi].sub(pull.scale(world.matter[mi].mass / bh.mass))
                }
            }
        }

        // Black hole - black hole gravity.
        if world.blackHoles.count > 1 {
            for i in 0..<world.blackHoles.count {
                for j in (i + 1)..<world.blackHoles.count {
                    let a = world.blackHoles[i]
                    let b = world.blackHoles[j]
                    let delta = b.position.sub(a.position)
                    let soft = max(a.radius + b.radius, softening)
                    let dist2 = delta.lengthSquared() + soft * soft
                    let invDist = 1.0 / sqrt(dist2)
                    let invCube = invDist * invDist * invDist
                    let pull = delta.scale(gravityG * b.mass * invCube)
                    bhAcc[i] = bhAcc[i].add(pull)
                    if b.mass > 0 {
                        bhAcc[j] = bhAcc[j].sub(pull.scale(a.mass / b.mass))
                    }
                }
            }
        }

        // Integrate matter.
        for a in 0..<indices.count {
            let mi = indices[a]
            if !world.matter[mi].alive { continue }
            world.matter[mi].velocity = clampSpeed(world.matter[mi].velocity.add(acc[a].scale(dt)))
            world.matter[mi].position = world.matter[mi].position.add(world.matter[mi].velocity.scale(dt))
        }

        // Integrate black holes.
        for i in 0..<world.blackHoles.count {
            world.blackHoles[i].velocity = clampSpeed(world.blackHoles[i].velocity.add(bhAcc[i].scale(dt)))
            world.blackHoles[i].position = world.blackHoles[i].position.add(world.blackHoles[i].velocity.scale(dt))
        }

        captureByBlackHoles(world: world)
        mergeMatterCollisions(world: world)
        mergeBlackHoles(world: world)
        world.matter.removeAll { !$0.alive }
    }

    private static func clampSpeed(_ v: Vec3) -> Vec3 {
        let speed = v.length()
        if speed > maxSpeed { return v.scale(maxSpeed / speed) }
        return v
    }

    private static func captureByBlackHoles(world: WorldState) {
        guard !world.blackHoles.isEmpty else { return }
        for mi in 0..<world.matter.count {
            if !world.matter[mi].alive { continue }
            for bi in 0..<world.blackHoles.count {
                let d = Vec3.distance(world.matter[mi].position, world.blackHoles[bi].position)
                if d <= world.blackHoles[bi].radius + 0.5 {
                    world.blackHoles[bi].mass += world.matter[mi].mass
                    world.blackHoles[bi].radius = 0.4 * cbrt(max(world.blackHoles[bi].mass, 0.1))
                    world.matter[mi].alive = false
                    break
                }
            }
        }
    }

    private static func mergeMatterCollisions(world: WorldState) {
        var i = 0
        while i < world.matter.count {
            if !world.matter[i].alive { i += 1; continue }
            var j = i + 1
            while j < world.matter.count {
                if !world.matter[j].alive { j += 1; continue }
                let d = Vec3.distance(world.matter[i].position, world.matter[j].position)
                if d <= mergeDistance {
                    let total = world.matter[i].mass + world.matter[j].mass
                    if total > 0 {
                        world.matter[i].position = world.matter[i].position.scale(world.matter[i].mass)
                            .add(world.matter[j].position.scale(world.matter[j].mass))
                            .scale(1.0 / total)
                        world.matter[i].velocity = world.matter[i].velocity.scale(world.matter[i].mass)
                            .add(world.matter[j].velocity.scale(world.matter[j].mass))
                            .scale(1.0 / total)
                        world.matter[i].mass = total
                        world.matter[i].isStarSeed = world.matter[i].isStarSeed || world.matter[j].isStarSeed
                    }
                    world.matter[j].alive = false

                    if world.matter[i].mass >= blackHoleMassLimit {
                        promoteToBlackHole(world: world, index: i)
                        break
                    }
                }
                j += 1
            }
            i += 1
        }
    }

    private static func promoteToBlackHole(world: WorldState, index: Int) {
        let m = world.matter[index]
        world.blackHoles.append(BlackHole(
            id: world.newID(),
            mass: m.mass,
            radius: 0.4 * cbrt(max(m.mass, 0.1)),
            position: m.position,
            velocity: m.velocity
        ))
        world.matter[index].alive = false
    }

    private static func mergeBlackHoles(world: WorldState) {
        guard world.blackHoles.count >= 2 else { return }
        var merged: [BlackHole] = []
        var used = Array(repeating: false, count: world.blackHoles.count)
        for i in 0..<world.blackHoles.count {
            if used[i] { continue }
            var a = world.blackHoles[i]
            for j in (i + 1)..<world.blackHoles.count {
                if used[j] { continue }
                let b = world.blackHoles[j]
                if Vec3.distance(a.position, b.position) <= a.radius + b.radius + 0.5 {
                    let total = a.mass + b.mass
                    if total > 0 {
                        a.position = a.position.scale(a.mass).add(b.position.scale(b.mass)).scale(1.0 / total)
                        a.velocity = a.velocity.scale(a.mass).add(b.velocity.scale(b.mass)).scale(1.0 / total)
                        a.mass = total
                        a.radius = 0.4 * cbrt(max(a.mass, 0.1))
                    }
                    used[j] = true
                }
            }
            merged.append(a)
        }
        world.blackHoles = merged
    }
}

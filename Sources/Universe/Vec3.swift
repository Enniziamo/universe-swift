import Foundation

/// Small 3D vector used for positions and velocities.
struct Vec3 {
    var x: Double
    var y: Double
    var z: Double

    static let zero = Vec3(x: 0, y: 0, z: 0)

    func add(_ o: Vec3) -> Vec3 { Vec3(x: x + o.x, y: y + o.y, z: z + o.z) }
    func sub(_ o: Vec3) -> Vec3 { Vec3(x: x - o.x, y: y - o.y, z: z - o.z) }
    func scale(_ s: Double) -> Vec3 { Vec3(x: x * s, y: y * s, z: z * s) }

    func lengthSquared() -> Double { x * x + y * y + z * z }
    func length() -> Double { sqrt(lengthSquared()) }

    func normalized() -> Vec3 {
        let l = length()
        if l < 1e-12 { return .zero }
        return scale(1.0 / l)
    }

    static func distance(_ a: Vec3, _ b: Vec3) -> Double {
        return a.sub(b).length()
    }
}

import Foundation

/// Small deterministic xorshift64* RNG.
/// Using our own RNG keeps the simulation reproducible and easy to port.
struct RNG {
    var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 1 : seed
    }

    mutating func nextUInt64() -> UInt64 {
        var x = state
        x ^= x >> 12
        x ^= x << 25
        x ^= x >> 27
        state = x
        return x &* 2685821657736338717
    }

    mutating func nextDouble() -> Double {
        // Top 53 bits -> [0, 1)
        let v = nextUInt64() >> 11
        return Double(v) * (1.0 / 9007199254740992.0)
    }

    mutating func nextInt(_ min: Int, _ max: Int) -> Int {
        if max <= min { return min }
        return min + Int(nextUInt64() % UInt64(max - min))
    }

    mutating func range(_ min: Double, _ max: Double) -> Double {
        return min + nextDouble() * (max - min)
    }

    mutating func chance(_ p: Double) -> Bool {
        return nextDouble() < p
    }

    mutating func gaussian() -> Double {
        // Box-Muller transform.
        var u1 = nextDouble()
        if u1 < 1e-12 { u1 = 1e-12 }
        let u2 = nextDouble()
        return sqrt(-2.0 * log(u1)) * cos(2.0 * Double.pi * u2)
    }
}

import Foundation
import Dispatch

// Entry point: run a deterministic universe simulation in real time.
// Press Ctrl+C to stop.
let config = Config.default
let world = WorldState.bigBang(config: config)
let sim = Simulation(config: config, world: world)

print("BLACKHOLE UNIVERSE (Swift)")
print("==========================")
print("A small deterministic universe simulation.")
print("Press Ctrl+C to stop.")
print()

let signalSource = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
signal(SIGINT, SIG_IGN)
signalSource.setEventHandler {
    print()
    print("Shutting down...")
    sim.printStatus()
    Foundation.exit(0)
}
signalSource.resume()

var last = Date()
var lastStatus = Date()

while true {
    let now = Date()
    let elapsed = now.timeIntervalSince(last)
    last = now

    var remaining = elapsed * config.timeScale
    while remaining > 0 {
        let step = min(remaining, config.maxStep)
        sim.step(dt: step)
        remaining -= step
    }

    if now.timeIntervalSince(lastStatus) >= 2.0 {
        sim.printStatus()
        lastStatus = now
    }

    Thread.sleep(forTimeInterval: 0.1)
}

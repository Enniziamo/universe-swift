# Universe (Swift)

A small, deterministic universe simulation written in Swift. It follows the same arc as the C# version in `/c#/universe`: a hot beginning, cooling, structure formation, chemistry, and eventually simple life on habitable planets.

## Run

```bash
cd swift/universe
swift run
```

Press `Ctrl+C` to stop.

## What it simulates

- **Cooling & epochs**: temperature drops over time and the epoch name changes (Inflation -> ... -> Evolution).
- **Gravity**: matter particles attract, merge, and can collapse into black holes.
- **Chemistry**: once cool enough, matter condenses into atoms and simple molecules (including a few organic ones).
- **Stars & planets**: star systems are created at startup; planets orbit and have temperature/water/oxygen/atmosphere.
- **Life**: when conditions are right, simple cells appear on habitable planets, metabolize, reproduce, mutate, and compete.

## Project layout

```
Package.swift
Sources/Universe/
  main.swift       - entry point and real-time loop
  Config.swift     - simulation knobs (seed, time scale, limits)
  RNG.swift        - deterministic random number generator
  Vec3.swift       - small 3D vector type
  World.swift      - world state and entity types
  Physics.swift    - temperature/epochs, gravity, collisions, black holes
  Chemistry.swift  - atoms and molecule synthesis
  Stars.swift      - star/planet creation and orbits
  Life.swift       - abiogenesis, metabolism, predation, reproduction
  Simulation.swift - step pipeline and status/milestone output
  BigBang.swift    - initial world creation
```

## Notes

This is a toy model, not a scientific simulation. The goal is a readable codebase that shows the full "universe story" end-to-end.

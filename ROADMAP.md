# Roadmap

Where Starship Showdown is going. Every version is built in small steps, one change per commit, and the `CHANGELOG.md` is updated when a version is closed.

## Design principles
- The whole arena always fits on the player's screen: it is drawn at 1920x1080 game units and scaled.
- No walls. Ships fly freely between checkpoints and can take shortcuts: obstacles and slow areas make some paths better than others.
- Space has areas with more resistance and areas with less resistance, besides the normal one.
- Circuits are inspired by real ones, simplified, never copies.
- Ships and drivers are described by data, and balance is measured with a simulation tool, not guessed.

## Status
| Version | Theme | Status |
| --- | --- | --- |
| 0.1.0 - 0.3.0 | First prototype, AI rival, refactoring | Done |
| 0.4.0 | Title screen, rivals, tracks, obstacles, new HUD and menu | Done |
| 0.5.0 | Foundations | Done |
| 0.6.0 | Energy | Next |
| 0.7.0 | Circuits | Planned |
| 0.8.0 | Driving styles and AI | Planned |
| 0.9.0 | Polish | Planned |
| 1.0.0 | To be defined | Under evaluation |

## 0.5.0 - Foundations
Make the project ready to grow without turning into a tangle.
- [x] Scenes: title, race setup and race, managed by a scene manager instead of the logic in `main.lua` (the results screen follows later).
- [x] Data-driven content: `constants.lua` split by topic, and ships and drivers described in data files, like the tracks.
- [x] Simulation separated from drawing, so the race can run without graphics.
- [x] One driver interface for the player and the AI: the situation comes in, ship commands come out.
- [x] A simulation tool inside the game to measure lap times and balance without playing.
- [x] Project conventions: naming, folder layout and automatic tests (`love . --test`), with the architecture rules checked by the tests.

## 0.6.0 - Energy
- [x] **Fuel tank**: consumption depends on how much you accelerate. With an empty tank the thrust drops a lot, but you can still reach the pits.
- [x] Fuel gauge in the HUD.
- [ ] **Boost**: a leap forward, 1 or 2 charges per lap, refilled at the end of the lap, with a fuel cost.
- [ ] Boost charges in the HUD.
- [ ] **Pit stop**: a zone where you stop for some time to refill the tank.
- [ ] The AI uses the boost and the pits with simple rules, and doesn't run dry on longer races.
- [ ] Race setup with the number of laps, because the pit stop only makes sense on longer races.
- To evaluate: whether the resistance zones also change the consumption.

## 0.7.0 - Circuits
- Road with width: leaving it slows the ship down and reduces its grip.
- Resistance zones anywhere on the arena: more resistance and less resistance, with their effect on grip.
- Obstacles: rotated rectangles and circles (asteroids) besides rectangles.
- Gates instead of checkpoint circles: wide, crossed in order. Shortcuts between gates are allowed, skipping a gate is not. A track can offer an alternative route.
- Pit lane on the tracks.
- New circuits inspired by Monza and the Red Bull Ring, simplified to fit the arena.
- Track preview in the race setup.

## 0.8.0 - Driving styles and AI
- **Ships with different stats**: acceleration, top speed, grip, turning, braking, tank and efficiency, with no ship better everywhere. For example one that accelerates a lot but turns badly, one that is agile but has less thrust, one that is frugal.
- **Drivers with personality**: braking courage, preferred line (inside, wide, late apex), consistency and small mistakes, when to use the boost, when to pit, how much to risk on a shortcut.
- **Better paths**: the AI plans on a cost map (how long it takes to cross each area) and computes an ideal line and a speed profile for its own ship.
- Ship selection for the player.

## 0.9.0 - Polish
- Sound effects.
- Gamepad support.
- Saved records for each track.
- Collisions between ships and slipstream.
- Windowed mode.

## 1.0.0 - To be defined
Championship (several races with points) and qualifying to decide the starting grid. Ideas to evaluate before deciding:
- Local multiplayer on the same screen.
- Game modes besides the race: time trial with a ghost, elimination.
- Difficulty levels.
- Tire or grip wear, linked to the pit stop.
- Upgrades or a garage between races.
- A tool to design and check tracks.
- Replay of the last race.
# Roadmap

Where Starship Showdown is going. Every version is built in small steps, one change per commit, and the `CHANGELOG.md` is updated when a version is closed.

## Design principles
- The whole arena always fits on the player's screen: it is drawn at 1920x1080 game units and scaled.
- No walls. Ships fly freely between checkpoints and can take shortcuts: obstacles and slow areas make some paths better than others.
- Space has areas with more resistance and areas with less resistance, besides the normal one.
- Circuits are inspired by real ones, simplified, never copies.
- Ships, rockets and drivers are described by data, and balance is measured with the simulation tool, not guessed.
- Fuel is burnt by how much you accelerate, never by how fast the ship goes.
- The official race has 2 or 3 pit stops and the strategy decides how many. Different strategies must all be viable.

## Status
| Version | Theme | Status |
| --- | --- | --- |
| 0.1.0 - 0.5.0 | Prototype, AI rival, refactoring, new game flow, foundations | Done |
| 0.6.0 | Energy, rockets and pit strategy | In progress |
| 0.7.0 | Circuits | Planned |
| 0.8.0 | Driving styles and AI | Planned |
| 0.9.0 | Polish and 2D models | Planned |
| 1.0.0 | To be defined | Under evaluation |

## 0.5.0 - Foundations (done)
- [x] Scenes managed by a scene manager.
- [x] Data-driven content: configuration split by topic, ships, drivers and tracks as data files.
- [x] Simulation separated from drawing.
- [x] One driver interface for the player and the AI.
- [x] Simulation tool (`F9` on the title screen or `love . --simulate`).
- [x] Project conventions and automatic tests (`love . --test`).

## 0.6.0 - Energy, rockets and pit strategy
Goal: an official race with 2 or 3 pit stops, where several strategies can win.

- [x] **Fuel tank**: consumption depends on how much you accelerate. With an empty tank the thrust drops a lot, but you can still reach the pits.
- [x] Fuel gauge in the HUD.
- [x] **Boost**: a leap forward, 1 or 2 charges per lap, refilled at the end of the lap, with a fuel cost.
- [x] Boost charges in the HUD.
- [x] **Rockets**: three types as data (Sprint, Balanced, Cruiser) with different thrust and fuel use. Every type is easy to recognize: a different flame (color, shape, size), a different nozzle on the ship, and a flame that grows and flickers with the throttle. The type in use is shown in the HUD and the one to start the race with is chosen in the race setup.
- [x] Changing the rocket at the pits.
- [x] **Pit stop**: a pit zone on every track (a simple rectangle: the real pit lane comes with the circuits of 0.7.0). You stop in it and the ship is held still while the tank fills up over time (the more fuel you take, the longer you stay). If you want, you also change the rocket, which costs extra time. The player chooses the plan with `F` (how much to fill up to) and `E` (rocket to fit); the AI does not stop yet.
- [x] **Official race**: the race setup has the number of laps (official, 3, 5, 8, 10, 15 or 20) and the official race has the laps chosen for every track so that a race needs 2 or 3 stops: 15 on Classic, 9 on Orbit and 7 on Zigzag (provisional). With the AI they last from about 2:35 to 3:20.
- [ ] **Strategy simulation**: the simulation tool can run a race with a given strategy (number of stops, fuel taken at each stop, rockets, boost use) and compare the total times.
- [ ] **Balance**: tank, fuel use, pit times and rocket types tuned so that the best 2-stop and 3-stop strategies finish within about 2% of each other.
- [x] The AI goes to the pits when the fuel is not enough to finish the race and it is close to them (or about to run out), fills up what it needs and doesn't run dry.
- [ ] The AI uses the boost.

### Strategy model (proposal, to validate)
- **Fuel**: burnt every second in proportion to the throttle, plus a fixed amount for every boost. The speed doesn't matter.
- **Rockets** (done, numbers provisional): Sprint (thrust x1.2, fuel x1.4), Balanced (x1, x1) and Cruiser (thrust x0.85, fuel x0.7). Sprint gets out of the corners much faster but is thirsty, Cruiser is frugal but slow to pick up speed and a little slower at the top.
- **Boost** (done, numbers provisional): 2 per lap, 6 fuel each, a leap of 160 px/s. On a good straight it saves about 0.3 s.
- **The AI** does not take the rockets into account yet: it drives as if it always had the thrust of the balanced one (with Sprint it hits the obstacles more), so the lap times of the drivers cannot be used to balance the rockets until 0.8.0.
- **Pit time** (done, numbers provisional): 2 s to stop and leave, plus 1 s every 20 units of fuel taken (a full tank takes 5 s), plus 3 s to change the rocket. You decide how much fuel to take (fill up to 100%, 75%, 50% or 25%) and the rocket.
- **Why more stops can pay off**: fuel has weight, so a ship with a full tank accelerates less and a lighter one is faster, but every stop costs time. Rockets trade thrust against consumption in the same way.
- **Numbers**: the values of the first step (a full tank lasts about 55 seconds at full throttle) are provisional. Official races need a smaller tank or longer races, and the values will be set with the strategy simulation.
- To evaluate: whether the resistance zones of 0.7.0 also change the consumption, and a speed limit in the pit lane.

## 0.7.0 - Circuits
- Road with width: leaving it slows the ship down and reduces its grip.
- Resistance zones anywhere on the arena: more resistance and less resistance, with their effect on grip.
- Obstacles: rotated rectangles and circles (asteroids) besides rectangles.
- Gates instead of checkpoint circles: wide, crossed in order. Shortcuts between gates are allowed, skipping a gate is not. A track can offer an alternative route.
- The pit zone becomes a real pit lane, and every circuit has the laps of its official race.
- New circuits inspired by Monza and the Red Bull Ring, simplified to fit the arena.
- Track preview in the race setup.

## 0.8.0 - Driving styles and AI
- **Ships with different stats**: acceleration, top speed, grip, turning, braking, tank and efficiency, with no ship better everywhere. For example one that accelerates a lot but turns badly, one that is agile but has less thrust, one that is frugal.
- **Drivers with personality**: braking courage, preferred line (inside, wide, late apex), consistency and small mistakes, when to use the boost, how much to risk on a shortcut.
- **Strategy as part of the driver**: how many stops, how much fuel at each stop, which rocket to fit.
- **Better paths**: the AI plans on a cost map (how long it takes to cross each area) and computes an ideal line and a speed profile for its own ship.
- Ship selection for the player.
- **Reference times** (played by the author, throttle always pressed), with the best AI of 0.6.0 in brackets: Classic 3 laps 23.2 s (30.5 s), Orbit 3 laps 34.5 s (54.2 s), Zigzag 2 laps 29.6 s (35.5 s). The goal is that the best drivers get close to a skilled human.

## 0.9.0 - Polish and 2D models
- **2D models**: a proper model for every ship instead of the triangle, drawn with vector shapes described in the ship's data, so it stays sharp at any screen size. The rocket is drawn at the back with its own animation, which depends on the type of rocket and on how hard the ship is pushing.
- Sound effects, with the engine sound following the throttle and the type of rocket.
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
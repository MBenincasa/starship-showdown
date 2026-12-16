# Roadmap

Where Starship Showdown is going. Every version is built in small steps, one change per commit, and the `CHANGELOG.md` is updated when a version is closed.

## Design principles
- The whole arena always fits on the player's screen: it is drawn at 1920x1080 game units and scaled.
- No walls. Ships fly freely between checkpoints and can take shortcuts: obstacles and slow areas make some paths better than others.
- Space has areas with more resistance and areas with less resistance, besides the normal one.
- Circuits are inspired by real ones, simplified, never copies.
- Ships, rockets and drivers are described by data, and balance is measured with the simulation tool, not guessed.
- Fuel and heat depend on how hard the throttle is pressed, never on how fast the ship goes.
- The official race is 10 laps and can be won with 1, 2 or 3 stops. The 2-stop and 3-stop strategies are the standard ones, the 1-stop is a bold gamble.
- The game is competitive, against the AI or against other players: skill and strategy both matter.
- The simulation is deterministic: the same commands always give the same race, and the tests check it. This also prepares replays, ghosts and online play.
- From 0.8.0 on, everything the player reads goes through the translation system (English and Italian).

## Status
| Version | Theme | Status |
| --- | --- | --- |
| 0.1.0 - 0.5.0 | Prototype, AI rival, refactoring, new game flow, foundations | Done |
| 0.6.0 | Energy and pit stops | In progress |
| 0.7.0 | Strategy and balance | Planned |
| 0.8.0 | Menus, languages and settings | Planned |
| 0.9.0 | Circuits | Planned |
| 0.10.0 | Contact and competition | Planned |
| 0.11.0 | Driving styles and AI | Planned |
| 0.12.0 | Polish, input and replays | Planned |
| 1.0.0 | Championship and qualifying | Planned |
| 1.1.0 | Online multiplayer | See the assessment at the end |

## 0.5.0 - Foundations (done)
Scenes, data-driven content, simulation separated from drawing, one driver interface, the simulation tool (`F9` or `love . --simulate`) and the automatic tests (`love . --test`).

## 0.6.0 - Energy and pit stops
Goal: the systems that make a stint a mix of fuel, boost and engine heat, and a pit stop the player runs.

First versions already done (some will be replaced):
- [x] **Fuel tank**: consumption depends on how much you accelerate. With an empty tank the thrust drops a lot, but you can still reach the pits.
- [x] Fuel gauge in the HUD.
- [x] **Boost**, first version: 2 charges per lap, with a fixed fuel cost. It is replaced by the boost bar.
- [x] **Rockets**: three types (Sprint, Balanced, Cruiser) with different thrust and fuel use, easy to recognize (nozzles and flame), shown in the HUD and chosen in the race setup.
- [x] **Pit stop**, first version: a pit zone on every track where a stopped ship is serviced automatically. It is replaced by the interactive stop.
- [x] Laps in the race setup and a first official race (15, 9 and 7 laps), with the AI refuelling at the pits. The race becomes 10 laps in 0.7.0.

To do:
- [ ] **Version number in the game**: shown on the title screen (and later in the options and the pause menu) and written in the simulation report. There is a single place where it is defined (`src/version.lua`) and a test checks that it matches `config.lua`.
- [ ] **Throttle from 0 to 100**: the throttle becomes a number from 0 to 100 (today it is 0 to 1). Fuel, heat and the HUD use it. With the keyboard it is 0 or 100; with a gamepad (0.12.0) it follows the pressure of the trigger or of the stick.
- [ ] **Boost as a bar**, replacing the charges: holding the boost key drains an energy bar and makes the fuel burn faster, instead of a fixed cost. The bar recharges by itself while the boost is not used, and a lot during a pit stop.
- [ ] Boost bar in the HUD.
- [ ] **Engine heat**, see the design below. Heat gauge in the HUD.
- [ ] **Weight of the fuel**: the more fuel in the tank, the less the ship accelerates and the lower its top speed.
- [ ] **Interactive pit stop**, see the design below: a key starts and stops it, it is not only for refuelling, and it cools the engine.
- [ ] **Longer pit areas**, and a review of the three circuits and of their checkpoints so that the pit is on a natural path.
- [ ] Close the version: README and CHANGELOG.

### Design of the energy systems (decided)
- **Fuel**: burnt in proportion to the throttle. The boost burns it faster while it is on.
- **Weight of the fuel**: a full tank slows the ship down, an almost empty one makes it lighter and faster. It is the reason why a lighter tank can be worth a stop.
- **Boost**: an energy bar. While the key is held it adds thrust and raises the speed limit, and it multiplies the fuel use. When it is not used the bar fills up slowly, and the pit stop fills it a lot.
- **Engine heat**: it works like the wear of the tyres in Formula 1. It builds up constantly as you accelerate, in proportion to the throttle (more than proportionally when it is close to 100), and the boost heats much more. The hotter the engine, the less thrust it gives. On the track it goes down only a little when you lift off. In the pits it goes down in a very short time. Every rocket has its own way of heating up and cooling down.
- **Changing the engine** (the rocket): it brings the heat to zero and fits an engine with other stats. It costs a longer, fixed stop that cannot be interrupted, so it is a choice to weigh and never an automatic one.
- **Pit stop**: the player enters the pit area and slows down under a limit that is low but not zero (provisionally 60 px/s, about a fifth of the top speed), and presses the pit key to start. While the stop lasts the ship is held still: the heat goes down very quickly, the boost bar fills up, and the tank fills up for as long as the player stays. The same key ends the stop. Refuelling is not compulsory: a stop can be only for cooling. If an engine change was planned (with `E`) the ship simply waits until it is done and cannot leave before that; the other services go on in the meantime.
- **Rockets**: three types with different stats on every parameter (thrust, top speed, fuel use, how fast they heat up and how much heat they stand, weight, boost). The balance is done in 0.7.0.

## 0.7.0 - Strategy and balance
Goal: a race of 10 laps where several strategies can win.
- [ ] **One official race for everybody**: 10 laps on every circuit. Every circuit has a fuel factor so that 10 laps at a normal pace need 2 or 3 stops, and a 1-stop strategy is possible as a gamble.
- [ ] **Strategy simulation**: the simulation tool runs a race with a given strategy (number of stops, what is done in each, rockets, boost use, how hard the engine is pushed) and compares the total times.
- [ ] **Balance of the three rockets on all their parameters**, and of the boost, the heat, the weight of the fuel and the pit times, with the strategy simulation: the best 2-stop and 3-stop strategies finish within about 2% of each other, the 1-stop is a real gamble that can win or lose, and every rocket suits a different circuit and a different strategy.
- [ ] The **AI** uses the boost, manages the heat and the fuel and follows a strategy, and doesn't run dry or overheat.
- [ ] Close the version: README and CHANGELOG.

## 0.8.0 - Menus, languages and settings
The whole interface, redone with a clear structure, like a real game.
- [ ] **UI building blocks** in `src/ui/`: lists of options, selectors, sliders, panels and confirmation boxes, usable with the keyboard (and the mouse), with the same look everywhere.
- [ ] **Main menu**, where the player chooses what to do:
  - **Play**, which asks what to play: Continue a race in progress, Quick race, Official race, Practice (free driving without rivals) and Multiplayer (local on the same screen, and online with Find a game and Create a game when they exist).
  - **Records**, **Settings**, **Credits** and **Quit**.
- [ ] **Race setup** as a clear flow with grouped choices: circuit with a preview, kind of race, rivals, rocket and the strategy briefing.
- [ ] **Pause menu**: Resume, Restart, Settings, Save and quit (to continue the race later) and Quit to the main menu, with a confirmation.
- [ ] **Results screen** as a scene of its own: positions, times, best lap, stops and strategy, with Rematch, Change setup and Main menu.
- [ ] **Settings**, separated by topic:
  - Audio: music and effects volume.
  - Language.
  - Graphics: fullscreen or windowed, scaling, vertical sync, and the visual effects (flames, trails) on or off.
  - Controls: the keys, with remapping.
- [ ] **Languages**: all the texts go through a translation system, with English and Italian as data files. The tests check that the two languages have the same texts and the same placeholders.
- [ ] **Saved settings**: language, volumes, keys and the last race setup are remembered between runs.
- [ ] **Continue**: a race in progress is saved from the pause menu and resumed later.
- [ ] A short **How to play** with the controls and the pit strategy.

## 0.9.0 - Circuits
- [ ] Road with width: leaving it slows the ship down and reduces its grip.
- [ ] Resistance zones anywhere on the arena: more resistance and less resistance, with their effect on grip (and maybe on the fuel and the heat).
- [ ] Obstacles: rotated rectangles and circles (asteroids) besides rectangles.
- [ ] Gates instead of checkpoint circles: wide, crossed in order. Shortcuts between gates are allowed, skipping a gate is not. A track can offer an alternative route.
- [ ] The pit area becomes a real pit lane, with an entry, an exit and a speed limit.
- [ ] New circuits inspired by Monza and the Red Bull Ring, simplified to fit the arena. The 10-lap official race and the fuel factor are tuned for each one.
- [ ] Track preview in the race setup.

## 0.10.0 - Contact and competition
Racing against others changes with contact between ships.
- [ ] **Collisions between ships**: they bump and push each other, with an effect on speed.
- [ ] **Slipstream**: following another ship closely gives a bonus, which makes overtaking a tactical choice.
- [ ] **Rules**: a penalty for skipping a gate or speeding in the pit lane.
- [ ] The simulation tool also measures races with several drivers, because with contact the lap times of a driver alone are no longer enough.

## 0.11.0 - Driving styles and AI
- [ ] **Ships with different stats**: acceleration, top speed, grip, turning, braking, tank, efficiency and cooling, with no ship better everywhere.
- [ ] **Drivers with personality**: braking courage, preferred line, consistency and small mistakes, how they use the boost and the heat, how much they risk.
- [ ] **Strategy as part of the driver**: how many stops, what to do in each, which rocket to fit. There are cautious drivers and bold ones.
- [ ] **Better paths**: the AI plans on a cost map (how long it takes to cross each area, including the resistance zones) and computes an ideal line and a speed profile for its own ship and rocket.
- [ ] **Traffic**: the AI overtakes, defends and avoids contact.
- [ ] **Difficulty levels** and ship selection for the player.
- [ ] **Reference times** (played by the author, throttle always pressed), with the best AI of 0.6.0 in brackets: Classic 3 laps 23.2 s (30.5 s), Orbit 3 laps 34.5 s (48.1 s), Zigzag 2 laps 29.6 s (35.5 s). The goal is that the best drivers get close to a skilled human.

## 0.12.0 - Polish, input and replays
- [ ] **2D models**: a proper model for every ship instead of the triangle, drawn with vector shapes described in the ship's data. The rocket is drawn at the back with an animation that depends on its type and on how hard the ship is pushing.
- [ ] Sound effects, with the engine sound following the throttle and the type of rocket.
- [ ] **Gamepad** with the throttle that follows the pressure of the trigger or of the stick, and **local multiplayer** on the same screen.
- [ ] **Records and ghosts**: the best times for every circuit and the ghost of your best lap.
- [ ] **Replays**: a race is recorded as the commands of the racers, which the deterministic simulation can play back. They are also useful to report bugs.
- [ ] Colors and shapes of the gauges that don't depend on the colors alone.
- [ ] **Network spike**: a small experiment with two instances of the game, to check that online play is feasible (see the assessment).

## 1.0.0 - Championship and qualifying
- [ ] **Championship**: several races with points and the result of one race deciding the next one.
- [ ] **Qualifying** to decide the starting grid.
- [ ] A last balance pass on everything, with the simulation tool.

## 1.1.0 - Online multiplayer
Assessment of an online mode with peer-to-peer connection:
- **Verdict**: feasible, but not simple. I recommend it after 1.0.0, because it depends on a stable simulation (collisions, rules) and on the menus of 0.8.0 (the lobby, Find a game and Create a game).
- **What LÖVE offers**: the `enet` and `socket` modules are included in LÖVE, so there is no need for an external library to send data.
- **What fits already**: the drivers (the player, the AI) are just sources of commands, so a "remote driver" that receives the commands from the network is natural. The simulation runs at a fixed step, without graphics, and is deterministic: the same report was produced by two different interpreters and systems, to the last digit.
- **Recommended model**: one player hosts the race and runs the simulation, the others send their commands and receive the state of the race about 20-30 times a second, drawing it smoothly. A lockstep model, where everybody runs the same simulation and exchanges only commands, is more elegant but risky: tiny differences between systems (the sine and cosine of different machines, for example) would make the races drift apart.
- **The hard part**: the connection over the Internet. Two players behind a home router cannot connect directly without help. The options are a direct connection with the address and the port (works on a local network or with a virtual network such as ZeroTier or Tailscale), or a very small rendezvous or relay server (hole punching needs one). Direct connection comes first, the server only if people want to play with strangers.
- **The rest of the work**: lobby and menus, latency, a ship that is bumped by another one, pit decisions, a player who leaves the race, compatibility between versions, and tests with simulated delays.
- **Plan**: keep the commands interface and the determinism, a network spike in 0.12.0 to confirm the idea, and the real mode in 1.1.0, starting from direct connection.

## Things to evaluate
What is not certain yet:
- **Engine modes on the keyboard** (for example Eco, Normal and Push), to get a partial throttle without a gamepad.
- **How much the heat goes down on its own** when the throttle is lifted: almost nothing, like the wear of a tyre, or a little.
- **Other ways to keep the engine change a real choice**, for example a limited number of engines in a race, if the longer stop is not enough.
- **Music**: several tracks, composed by me. I cannot record audio, but I can write them as notes in the Atari style, that the game plays by itself, or generate audio files here. To evaluate how good they sound and how to ship them.
- **A new look for the checkpoints and for the colors of the game**, together with the gates of 0.9.0 and the work on accessibility.
- **How to save a race in progress** (for "Continue"): the state of the ships and of the pits is simple, the memory of the AI drivers needs some care.
- Upgrades or a garage between races.
- Events during the race (a zone that changes, a sudden obstacle).
- A tool to design and check tracks.
- Spectator mode and a rating for online players.
# Roadmap

Where Starship Showdown is going. Every version is built in small steps, one change per commit, and the `CHANGELOG.md` is updated when a version is closed.

## Design principles
- The whole arena always fits on the player's screen: it is drawn at 1920x1080 game units and scaled.
- No walls. Ships fly freely between checkpoints and can take shortcuts: obstacles and slow areas make some paths better than others.
- Space has areas with more resistance and areas with less resistance, besides the normal one. They change the friction, so a ship reaches its top speed with less acceleration where there is less friction.
- Circuits are inspired by real ones, simplified, never copies.
- All the ships are the same, with the same tank. What makes the difference is the rocket and the skill of the pilot.
- On one lap the rockets are ranked (decided by the author): the Sprint is the fastest, then the Balanced, then the Cruiser. Over a race none is the best one: the choice is purely a matter of strategy, because of the laps to be done.
- Ships, rockets and drivers are described by data, and balance is measured with the simulation tool, not guessed.
- Fuel and heat depend on how hard the throttle is pressed, never on how fast the ship goes.
- With the keyboard the throttle is 0 or 100, and the analog input comes with the gamepad.
- The official race lasts about 150 seconds and can be won with 1, 2 or 3 stops, and there is no limit to the stops or to the changes of rocket. The number of stops is a choice of the player, not a property of the rocket.
- There are no time penalties in the game, except the 3 seconds of the respawn. What the player loses comes from the physics and from the position.
- The game is competitive, against the AI or against other players: skill and strategy both matter.
- Everything on the screen must be easy to understand at a glance, also for a player who is competing hard.
- The simulation is deterministic: the same commands always give the same race, and the tests check it. This also prepares saved races, replays, ghosts and online play.
- From 0.9.0 on, everything the player reads goes through the translation system (English and Italian).

## Status
| Version | Theme | Status |
| --- | --- | --- |
| 0.1.0 - 0.5.0 | Prototype, AI rival, refactoring, new game flow, foundations | Done |
| 0.6.0 | Energy and pit stops | Done |
| 0.7.0 | Handling and rockets | Done |
| 0.8.0 | Strategy and balance | In progress |
| 0.9.0 | Menus, languages and settings | Planned |
| 0.10.0 | Circuits | Planned |
| 0.11.0 | Contact and competition | Planned |
| 0.12.0 | Driving styles and AI | Planned |
| 0.13.0 | Visual design and accessibility | Planned |
| 0.14.0 | Sound, input and replays | Planned |
| 1.0.0 | Championship and qualifying | Planned |
| 1.1.0 | Online multiplayer | See the assessment at the end |

## 0.5.0 - Foundations (done)
Scenes, data-driven content, simulation separated from drawing, one driver interface, the simulation tool (`F9` or `love . --simulate`) and the automatic tests (`love . --test`).

## 0.6.0 - Energy and pit stops (done)
Goal: the systems that make a stint a mix of fuel, boost, engine heat and change of engine, and a pit stop the player runs.

First versions already done (some will be replaced):
- [x] **Fuel tank**: consumption depends on how much you accelerate. With an empty tank the thrust drops a lot, but you can still reach the pits.
- [x] Fuel gauge in the HUD.
- [x] **Boost**, first version: 2 charges per lap, with a fixed fuel cost. It was replaced by the boost bar.
- [x] **Rockets**: three types (Sprint, Balanced, Cruiser) with different thrust and fuel use, easy to recognize (nozzles and flame), shown in the HUD and chosen in the race setup. They get all their stats in 0.7.0.
- [x] **Pit stop**, first version: a pit zone on every track where a stopped ship is serviced automatically. It is replaced by the interactive stop.
- [x] Laps in the race setup and a first official race (15, 9 and 7 laps), with the AI refuelling at the pits. The race becomes 10 laps in 0.8.0.
- [x] **Version number in the game**: `src/version.lua`, shown on the title screen and under the pause menu.
- [x] **Throttle from 0 to 100**: fuel, heat and the HUD use it.

Then:
- [x] **Respawn at the last checkpoint**: the ship comes back at the last checkpoint it reached, stopped and facing the next one (at the start before the first one), with a penalty of 3 seconds, which is the only time penalty of the game.
- [x] **Boost as a bar**, replacing the charges: holding the boost key drains an energy bar and makes the fuel burn faster, instead of a fixed cost. The bar recharges by itself while the boost is not used, and a lot during a pit stop. Boost bar in the HUD.
- [x] **Engine heat**, see the design below. Heat gauge in the HUD, and the cooling in the pit stop (cooling or change of rocket, and refuelling, at the same time).
- [x] **Weight of the fuel**: the more fuel in the tank, the less the ship accelerates and the lower its top speed.
- [x] **Speed bar and acceleration bar** in the HUD: the speed against the top speed, and the acceleration the ship gives now against the one it could give, which falls when the engine is hot or the tank is full.
- [x] **Interactive pit stop**, see the design below: a key starts and stops it, it is not only for refuelling, and it cools the engine.
- [x] **Longer pit areas**, and a review of the three circuits and of their checkpoints so that the pit is on a natural path.
- [x] Close the version: README and CHANGELOG.

### Design of the energy systems (decided)
- **Fuel**: burnt in proportion to the throttle. The boost burns it faster while it is on. The tank is the same for all the ships.
- **Weight of the fuel** (done, numbers provisional): a full tank slows the ship down, an almost empty one makes it lighter and faster. A full tank weighs 15% of the ship, so it takes about 13% of the acceleration away. Since 0.7.0 the top speed comes from the thrust, so it loses the same 13% (it was 5%). It is the reason why a lighter tank can be worth a stop, and why refuelling more than needed costs something.
- **Boost**: an energy bar. It starts with a small leap, given again only after 2 s without boost (the leap burns no fuel and makes no heat, so tapping the key beat holding it), and while the key is held the engine runs at full throttle with more thrust, the speed limit is higher and the fuel burns twice as fast (the values are provisional). When the bar goes empty the boost stays locked until it has recharged a little. When it is not used the bar fills up slowly, and the pit stop fills it a lot. How much boost is available depends on the rocket.
- **Engine heat** (done, numbers provisional): it works like the wear of the tyres in Formula 1. It goes from 0 to 100. It rises when the throttle is above a threshold (50 for the balanced rocket) and falls when it is below it. The curve is not linear: it rises faster the closer to 100 the throttle is, and falls faster the closer to 0. The boost heats much more. The thrust lost grows along a curve (decided by the author): little and gradual up to half heat, more up to three quarters, a plunge after that. Every rocket has its own: at the maximum the Sprint loses 65%, the Balanced 60%, the Cruiser 55% (numbers provisional). The mark on the gauge is where 10% is lost. In the pits it goes down in a short time. Every rocket has its own way of heating up and cooling down, its own threshold and its own loss curve.
- **Respawn**: the ship comes back at the last checkpoint it reached, stopped and facing the next one. The penalty is 3 seconds, enough to keep it from being a way to gain time (the ship is also back at a standstill) but not enough to punish a real mistake hard.
- **Pit area**: it is only an area where ships can stop. There is no lane, no entry or exit and no speed limit. A ship can stop with any orientation and in any point of the area, as long as there is space (ships that are already stopped take space, which matters once ships collide).
- **Pit stop**: the player enters the pit area and slows down under a limit that is low but not zero (provisionally 60 px/s, about a fifth of the top speed), and presses the pit key (`Q`) to start (done). The services go on **at the same time**, and the stop lasts as long as the longest of them:
  - **Engine**: it is either cooled or replaced. Cooling takes a short time that depends on the heat. The **change of engine** (planned with `E`) takes longer than a usual stop but stays attractive (provisionally 3.7 s with the fixed time: about 1 s more than filling 60% of the tank; it was 6.5 s, and 8.5 s up to 0.7.0, which made it not worth it), and the old engine is **not cooled** first: the new one is fitted cold, so the change never waits for the cooling. The stop starts by itself, so the change can also be asked (or given up) while it is already going on. The cooling can be interrupted by leaving, the change of engine cannot, so a change of engine has a real cost in time, to be weighed against what the other rocket gives. The times can differ from one rocket to another.
  - **Refuelling**, at the same time, to the level the player asked for. The boost bar fills up too. The same pit key ends the stop earlier (done), keeping the fuel and the cooling reached so far; with a change of engine the ship has to wait until it is done.
  Refuelling is not compulsory: a stop can be only for cooling or for the engine. The change of engine brings the heat to zero and fits a rocket with other stats.

## 0.7.0 - Handling and rockets (done)
Goal: ships that move like spaceships, and rockets that really differ from each other.

### Design of the handling (decided)
- **A ship that glides**: in free space, without modifier zones, the ship slides more than it does today. When the throttle is released it keeps most of its speed, and what it was pushing toward keeps pushing it.
- **Different ways to drive**: a player can stop thrusting forward and thrust sideways, or turn the ship ahead of a corner while its speed still carries it toward the checkpoint, as if it slid inside. Braking early, sliding and thrusting against the slide become different styles.
- **A mix of space and friction**: it is space, but not frictionless. There is a little drag, so the ship does not drift forever.
- **Top speed**: it comes from the balance between thrust and friction. With less friction a ship reaches its top speed with less acceleration. The zones of 0.10.0 raise and lower the friction.
- **Engine and space** (decided): thrust and grip belong to the engine, the drag is the same for every ship (the zones will change it). Every engine has two thrust values, at a standstill and at 300 px/s. The Sprint is the fast one and the hardest to handle: more thrust and top speed, worse turning and grip (less so since 0.8.0), more fuel and heat. The Cruiser is the opposite, the Balanced is in between. The numbers are in `src/data/rockets.lua`. The differences are meant to give three driving styles for different stints.
- **Boost with no fixed top speed**: while boosting the ship can go 70 px/s faster than the top speed of its engine.
- **Values**: found by trying, with the simulation tool and by playing, not decided on paper.
- **Time to the top speed**: reviewed for every rocket, because with the lower drag it changes a lot.

To do:
- [x] **New handling** (lower drag and grip), tuned with the simulation tool and by playing. The AI and the circuits are adjusted to it.
  - [x] Thrust curve and grip for every engine, common drag, top speed from the balance of the two.
  - [x] Turning speed for every engine, and a lower drag so that the ship glides more.
  - [x] AI adjusted (it steers against the slide, brakes earlier, no longer goes back and forth between two detour points), fuel use lowered to 1.55 per second to keep 2-3 stops in the official races, pit zone of Classic moved to the new racing line.
  - [x] Tune by playing: the glide and the feel of the three engines are approved for now.
- [x] **Rockets with all their stats**: top speed, acceleration power, how fast they heat up and cool down according to the acceleration, fuel use, turning speed, how much heat they stand and how much boost is available (boost bar: Sprint 75, Balanced 100, Cruiser 125; numbers provisional).
- [x] Close the version: README and CHANGELOG.

The review of the rocket stats, of the time needed to reach the top speed and of the balance between the rockets was moved to 0.8.0, to be done together with the AI and the strategies.

## 0.8.0 - Strategy and balance
Goal: a race of about 150 seconds where several strategies can win, and where it is the way of playing and the stint that make the difference, not the rocket.
- [x] **One official race for everybody** (changed by the author): it lasts about 150 seconds, so its laps depend on the track (from a reference lap time: 15 on Classic, 10 on Orbit, 8 on Zigzag). Every circuit has its own fuel factor (0.6, 0.58, 0.66; provisional).
- [x] **The player is free to choose** (decided by the author): the number of stops is part of the strategy, not of the rocket. With the AI driver, on every circuit 1, 2 and 3 stops can be raced.
- [ ] **Review of the rocket stats** (moved from 0.7.0), together with the way the AI drives them: thrust, handling, boost, heat. Now (Sprint, Balanced, Cruiser: thrust at a standstill 400 / 350 / 318, at speed 260 / 211 / 178, grip 3.5 / 3.95 / 4.1, fuel use 1.35 / 1 / 0.8, heat rate 1.5 / 1.15 / 0.61, boost bar 70 / 108 / 123); to be confirmed by playing.
- [ ] **The AI drives every rocket well** and follows strategies that include a change of rocket. The cornering was improved after the first race reports (the player was 15 s ahead of the best rival on Zigzag): it chooses the side of an obstacle also from where it is already sliding, starts turning to the next checkpoint earlier and cuts the detour points short. A ship with much grip turns to the next checkpoint later, because it slides less: without it the rivals missed checkpoints with the new rockets. Then, the author still winning easily, the AI was given a braking value for every rocket (it braked far too early, and `skill` above 0.92 changed nothing): in the official race the best rival went from 2:24 to 2:19 on Classic, from 2:21 to 2:17 on Orbit and from 2:33 to 2:29 on Zigzag. The racing line of Zigzag was then searched again with the new braking and rockets: the best rival went from 2:30 to 2:27.5, but the author is still ahead (2:19.7, clean laps about 1.5 s faster than the rivals'), so a better line is not enough there and the way the AI drives needs work. Classic and Orbit still have the old lines. The rivals also ease off a hot engine less than before: up to 1.3 s a race on Classic and Orbit, next to nothing on Zigzag (Nova 2:19.6, 2:17.9, 2:27.5). Easing off even less gains more, but then they stop boosting on long stints, and much less makes them miss the pits.
  - [x] A racing line for the AI, per track (`racingLine`): where to aim at every checkpoint, when to turn to the next one and at what speed, found by racing many drivers and rockets. It brings forward part of the driving styles of 0.12.0. It was needed because the player was still 12 s ahead on Orbit; the rivals are now 7-14 s faster there, and the official race has 10 laps instead of 9.
  - [x] The racing line of Classic and of Zigzag: the rivals are 6-10 s faster there too, and the official race of Zigzag has 8 laps instead of 7.
  - [x] The start: leaving the grid the rivals lost 2-3 s on the first lap. Classic and Orbit have a `startLine` (a via point and another way through the first checkpoint), which wins back about 1 s; on Zigzag nothing better was found. They still lose about 1 s more than the player there.
- [x] **The change of rocket is worth considering** (decided by the author): it must be attractive. It now takes 3.7 s (1.1 s more than filling 60% of the tank, less than filling an empty one). In the simulation, for the best rival, the best strategy with a change is 0.2-0.8 s behind the best one with a single rocket.
- [ ] **Strategy simulation**: the simulation tool runs a race with a given strategy (number of stops, what is done in each, rockets, boost use, how hard the engine is pushed) and compares the total times.
  - [x] The AI can follow a strategy fixed in advance (lap, fuel and rocket of every stop), and a simulation run can use one.
  - [x] The simulation tool compares a set of strategies (`src/data/strategies.lua`) on every track and writes them in the report.
  - [x] Boost use as part of a strategy, and every combination tried (`love . --combinations`): rocket of every stint, 1 to 3 stops, boost or not, how much to fill.
  - [x] A report of every race played, to judge the balance with the player's own times: everybody's laps and stops, with rocket, fuel, heat and boost.
  - [ ] How hard the engine is pushed as part of a strategy.
- [ ] **Balance of the three rockets on all their parameters**, and of the boost, the heat, the weight of the fuel and the pit times. **On a qualifying lap** (cold engine, full boost) the Sprint is faster than the Balanced, which is faster than the Cruiser, on every circuit and at every skill tried (one exception in 42: the top skill on Zigzag, by 0.1 s); a test checks it. **Over the official race** with a single rocket the three are within 2.4 s for a strong driver (0.92): the Sprint pays for its speed with the heat, and its consumption turned out to hardly matter. **For weaker rivals the Cruiser is still slow** (up to 13 s on Orbit at 0.72). Filling less is almost always better: it is all the weight of the fuel, while the time in the pits does not change, because the work on the engine lasts longer than the refuelling. To judge the risk the HUD tells the player how many laps the fuel lasts. To be confirmed by playing.
- [ ] The **rival AI** follows a strategy (done: in the official race every track has a plan for each rival, with different rockets, 1 to 3 stops and changes of rocket, chosen by trying every plan with the simulation, so that nobody runs dry and the order of skill holds, which a test now checks; in the other races they decide from the fuel), uses the boost (done: without a strategy it boosts when the engine can take the heat until the fuel runs out; no rival runs dry or stops more often for it; they gain up to 8 s in a short race; in the official one most gain up to 9 s but a few lose up to 1.4 s; a weaker rival finishes at most 2 s ahead of a stronger one). A boosting AI minds the heat: it boosts only if the engine is not expected to get too hot before the next stop, which resets it, manages the heat and the fuel and follows a strategy, and doesn't run dry or overheat. The heat is managed: it eases off the throttle when the engine is hot. Known since the longer pit areas of 0.6.0: on Classic the AI sometimes adds a third stop for a splash of fuel, because it fills with too little margin. It chooses the way around the obstacles by the whole length of each and by how much it will have to turn after the target, so it no longer goes round in circles, nor flips between two sides of an obstacle from one lap to the next. It goes to the pits when they are just ahead, so it no longer turns back and loses most of a lap, and it eases off a hot engine more than before. It still flips between two ways around an obstacle when the weight of the ship changes a little (Cygnus on Orbit: 18.4 or 20.6 s a lap). The plans were chosen again for the new rockets: they have to be chosen again if the rockets change.
- [x] **Redesign of the whole HUD**, brought forward from 0.13.0 (decided by the author: without reading fuel and heat while racing, the strategies cannot be used). The data grouped by category, with icons and colors, inspired by racing games; templates first, then the chosen one, drawn in `docs/hud-design.png` (its numbers are examples).
  - [x] Choose a template (chosen by the author): standings top left, lap times top right, position, lap and delta at the top center, a round instrument for the ship bottom left, the boost bar bottom center (moved out of the instrument by the author, to be seen while driving), the pit plan bottom right (the template had a minimap too, removed later: see below).
  - [x] The round instrument: speed, acceleration, rocket, fuel and heat; the boost has its own bar at the bottom center. A panel with a ship under it turns see-through (the grid of Zigzag is under this one).
  - [x] The pit plan (fill, rocket and seconds of the stop), which shows the stop while it goes on, so nothing covers the track.
  - [x] The top bar: position, lap and time of the lap (the delta has its place, still empty).
  - [x] Notifications and alerts (decided by the author): messages under the top bar, side by side when more than one applies, when `F` or `E` change the plan, in the pit zone, when the fuel is low and when the engine is too hot. They replace the three bars under the ship, which were removed.
  - [x] The standings as a tower at the top left (position, color, short name, rocket, who is in the pits or has finished) and the lap times at the top right (the best one purple). The column of the gaps is still empty.
  - [x] The minimap removed (decided by the author: the whole arena is on screen, so it said nothing new); the pit plan took its place.
  - [x] Gaps from the leader in the standings, measured at every checkpoint (laps when more than a lap behind). The time of every checkpoint passed is now recorded.
  - [x] Delta of the player in the top bar, against its best lap, at every checkpoint (green faster, red slower). To be judged by playing.
- [ ] Technical documentation in `docs/`: how the game is built, the rules of fuel, heat and pit stops, how to balance.
- [ ] Close the version: README and CHANGELOG.

## 0.9.0 - Menus, languages and settings
The whole interface, redone with a clear structure, like a real game.
- [ ] **Player guide** in `docs/`: controls, HUD, strategies and circuits, written once the menus are final.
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
- [ ] **Saved files**: settings, records and the saved race are text files in the save folder of the game, written with a small JSON module of our own (`src/util/json.lua`, with tests). Language, volumes, keys and the last race setup are remembered between runs.
- [ ] **Continue**: there is a single saved race. "Save and quit" writes the setup of the race, the version of the game and the commands of the player so far; "Continue" runs the race again from the start without drawing, which gives back the AI drivers with their memory too, and it goes on from there. The file is small. If the game has been updated in the meantime the saved race is thrown away with a message, because the new rules would give another race.
- [ ] A short **How to play** with the controls and the pit strategy.

## 0.10.0 - Circuits
- [ ] Road with width: leaving it slows the ship down and reduces its grip.
- [ ] Resistance zones anywhere on the arena: more friction and less friction, with their effect on the top speed and on the grip (and maybe on the fuel and the heat).
- [ ] **Zones that change**, like crossing a nebula, and **obstacles that move**, like asteroids.
- [ ] Obstacles: rotated rectangles and circles (asteroids) besides rectangles.
- [ ] Gates instead of checkpoint circles: wide, crossed in order. Shortcuts between gates are allowed, skipping a gate is not. A track can offer an alternative route.
- [ ] The pit area is placed and sized for every circuit, with enough space for several ships.
- [ ] New circuits inspired by Monza and the Red Bull Ring, simplified to fit the arena. The 10-lap official race and the fuel factor are tuned for each one.
- [ ] Track preview in the race setup.

## 0.11.0 - Contact and competition
Racing against others changes with contact between ships.
- [ ] **Collisions between ships**: they bump and push each other, with an effect on speed. A ship that is stopped in the pit area takes space.
- [ ] **Slipstream**: following another ship closely gives a bonus, which makes overtaking a tactical choice.
- [ ] The simulation tool also measures races with several drivers, because with contact the lap times of a driver alone are no longer enough.
- No rules based on time penalties: gates cannot be skipped, and the pit area has no speed limit. The respawn is the only penalty.

## 0.12.0 - Driving styles and AI
- [ ] **Drivers with personality**: braking courage, preferred line, how they use the sliding, consistency and small mistakes, how they use the boost and the heat, how much they risk.
- [ ] **Strategy as part of the driver**: how many stops, what to do in each, which rocket to fit. There are cautious drivers and bold ones.
- [ ] **Better paths**: the AI plans on a cost map (how long it takes to cross each area, including the resistance zones) and computes an ideal line and a speed profile for its own rocket.
- [ ] **Traffic**: the AI overtakes, defends and avoids contact.
- [ ] **Difficulty levels**.
- [ ] **Reference times** (played by the author, throttle always pressed), with the best AI of 0.6.0 in brackets: Classic 3 laps 23.2 s (30.5 s), Orbit 3 laps 34.5 s (48.1 s), Zigzag 2 laps 29.6 s (35.5 s). The goal is that the best drivers get close to a skilled human. They will have to be measured again with the new handling of 0.7.0.

## 0.13.0 - Visual design and accessibility
A total redesign of what is on the screen, so that everything the player does is easy to understand, also in the heat of a race.
- [ ] **The map**: the checkpoints or gates, the road, the zones, the obstacles and the background, redesigned together with a clear visual language and with sprites.
- [ ] **The ships**: a proper 2D model, drawn with vector shapes described in the data, with a color for every racer. The rocket is drawn at the back with an animation that depends on its type and on how hard the ship is pushing.
- [ ] **Colors and contrast** chosen for readability, and gauges with shapes and not only colors.
- [ ] **The HUD**: redesigned in 0.8.0; here only its polish together with the new visual language.
- [ ] Accessibility options in the settings.

## 0.14.0 - Sound, input and replays
- [ ] **Music** in the style of the arcade cabinets of the 70s, 80s and 90s: long tracks that can be looped without becoming repetitive, at least one for the menus and one for the races, alternating. The track of today stays until they are ready.
- [ ] Sound effects, with the engine sound following the throttle and the type of rocket.
- [ ] **Gamepad** with the throttle that follows the pressure of the trigger or of the stick, and **local multiplayer** on the same screen.
- [ ] **Records and ghosts**: the best times for every circuit and the ghost of your best lap.
- [ ] **Replays**: a race is recorded as the commands of the racers, which the deterministic simulation can play back (the same recording is used by the saved race of 0.9.0). They are also useful to report bugs.
- [ ] **Network spike**: a small experiment with two instances of the game, to check that online play is feasible (see the assessment).

## 1.0.0 - Championship and qualifying
- [ ] **Championship**: several races with points and the result of one race deciding the next one.
- [ ] **Qualifying** to decide the starting grid.
- [ ] A last balance pass on everything, with the simulation tool.

## 1.1.0 - Online multiplayer
Assessment of an online mode with peer-to-peer connection:
- **Verdict**: feasible, but not simple. I recommend it after 1.0.0, because it depends on a stable simulation (collisions) and on the menus of 0.9.0 (the lobby, Find a game and Create a game).
- **What it is**: only a challenge between players who connect to each other. There are no spectators, so if a race is full nobody else can join, and no rating of the players.
- **What LÖVE offers**: the `enet` and `socket` modules are included in LÖVE, so there is no need for an external library to send data.
- **What fits already**: the drivers (the player, the AI) are just sources of commands, so a "remote driver" that receives the commands from the network is natural. The simulation runs at a fixed step, without graphics, and is deterministic: the same report was produced by two different interpreters and systems, to the last digit.
- **Recommended model**: one player hosts the race and runs the simulation, the others send their commands and receive the state of the race about 20-30 times a second, drawing it smoothly. A lockstep model, where everybody runs the same simulation and exchanges only commands, is more elegant but risky: tiny differences between systems (the sine and cosine of different machines, for example) would make the races drift apart.
- **The hard part**: the connection over the Internet. Two players behind a home router cannot connect directly without help. The options are a direct connection with the address and the port (works on a local network or with a virtual network such as ZeroTier or Tailscale), or a very small rendezvous or relay server (hole punching needs one). Direct connection comes first, the server only if people want to play with strangers.
- **The rest of the work**: lobby and menus, latency, a ship that is bumped by another one, pit decisions, a player who leaves the race, compatibility between versions, and tests with simulated delays.
- **Plan**: keep the commands interface and the determinism, a network spike in 0.14.0 to confirm the idea, and the real mode in 1.1.0, starting from direct connection.

## Things to evaluate
What is not certain yet:
- **A handling assist** for new players, if after trying the new glide of 0.7.0 it turns out to be too hard to control.
- **How to make the music**: written as notes that the game plays by itself (small and easy to change, in the Atari style), or generated as audio files here. I cannot listen to the result, so the quality will be judged by the author and improved from the feedback.
- **Mods**: tracks, and maybe a tool to design and check them, as mods rather than as part of the game.
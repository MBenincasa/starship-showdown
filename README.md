# Starship Showdown Game
Welcome to Starship Showdown, a thrilling racing game that puts you in the pilot's seat of a futuristic spaceship. Get ready for high-speed action, precision navigation, and intense competition as you navigate your ship through challenging checkpoints to complete laps and emerge as the ultimate space racer.

## Getting Started
1. Go to the [Releases](https://github.com/MBenincasa/starship-showdown/releases) section of this repository.
2. Download the latest release.
3. Extract the contents of the downloaded zip file.
4. Run the `starship-showdown.exe` file.

## Installation
1. Clone the repository or download the ZIP file.
2. Make sure you have [LÖVE](https://love2d.org/) (a 2D game framework) installed on your computer.
3. Run the game using the LÖVE executable: `love path/to/starship-showdown`

## Features
- **Fast-Paced Gameplay:** Experience heart-pounding races as you navigate your spaceship through a series of checkpoints to complete laps.
- **Spaceship Handling:** Your ship glides when you lift off and slides through the turns, so you can turn early and thrust against the drift. It shows an engine flame and an exhaust trail while you thrust.
- **Multiple Tracks:** Choose between Classic, Orbit and Zigzag, each with its own checkpoints and obstacles.
- **Obstacles to Avoid:** There are no walls: fly to the checkpoints along the path you prefer, but watch out for the obstacles in the way.
- **Up to 7 AI Rivals:** Race against rivals with different names, colors and skill levels, or go for a solo time trial with none. In the official race each of them follows its own plan of rockets and pit stops for the circuit.
- **Clear Race Flow:** Set up the race on the title screen, start with a "3-2-1-GO!" countdown, follow the live standings and see everyone's times at the end.
- **Energy Management:** Fuel burns with the throttle and weighs the ship down, the engine heats up when you push, and a boost bar gives you a burst when you need it.
- **Three Rockets:** the fast and demanding Sprint, the Balanced and the docile, thrifty Cruiser. Each has its own thrust, top speed, handling, fuel use, heat and boost.
- **Pit Stops:** Refuel, cool the engine or change rocket, in the official race of about two and a half minutes, long enough to need a strategy. Every track burns fuel at its own rate.
- **Informative HUD:** Standings with everybody's gap from the leader and rocket at the top left, position, lap, lap time and delta against the best lap at the top, last, best and total time at the top right, a round instrument with speed, acceleration, rocket, fuel (in laps) and heat, the boost bar at the bottom center, and the plan for the next pit stop. Messages under the top bar confirm your choices for the pits and warn about low fuel and a hot engine. The next two checkpoints are highlighted on the track.
- **Any Screen:** The whole arena always fits on your screen.
- **Interactive Settings Menu:** Pause the game, toggle the background music, restart or go back to the main menu.
- **Race report:** after every race you finish, a text file with the results, everybody's lap times and, lap by lap, rocket, fuel, engine heat, boost and pit stops. It is saved in the `reports` folder of the game's save directory (on Windows `%APPDATA%\LOVE\starship-showdown\reports`).
- **Development Tools:** A simulation tool to measure lap times and balance without playing, and automatic tests.

## How to Play
Cross the numbered checkpoints in order and finish all the laps of the track before your rivals. The checkpoint to reach now is the blue one; the yellow one, joined by an arrow, is the one after it, so you can prepare the next turn. Hitting an obstacle makes you bounce and lose speed, and so does hitting the edges of the screen. If you get stuck, respawn at the last checkpoint you reached for a 3-second penalty.

### Flying
There is little friction in space: the ship keeps going after you lift off, and it keeps sliding for a while after you turn. Brake early, or turn the nose before the corner and let the thrust bend your path. The top speed is where the thrust of your rocket balances the drag, so a lighter tank and a cool engine are faster.

### Energy and pit stops
- **Fuel** burns according to the throttle. A full tank makes the ship heavier; an empty one leaves a quarter of the thrust.
- **Heat** rises at high throttle and falls when you lift off. A hot engine loses thrust: hardly any while it is warm, more and more as it heats up, and a lot near the top. The mark on its gauge shows where it starts to matter.
- **Boost** raises thrust and top speed, but burns twice the fuel and heats the engine. Its bar recharges by itself, and its size depends on the rocket.
- **Pit stop:** enter the PIT area, slow down below 60 and press "Q". Refuelling and cooling go on at the same time, and "Q" lets you leave whenever you want. A change of rocket takes longer and you have to wait for it, but the new engine is cold.

## Controls
**Title screen and race setup**
- Press "Up" / "Down" to select an option and "Enter" or "Space" to confirm. "Esc" quits on the title screen and goes back on the other screens.
- In the race setup, press "Left" / "Right" to change the track, the laps, the number of rivals or the rocket.

**During the race**
- Press the "Up" arrow or "W" to accelerate the ship.
- Press the "Down" arrow or "S" to brake the ship.
- Press the "Left" / "Right" arrows or "A" / "D" to rotate the ship.
- Hold "Space" to use the boost.
- Press "Q" to start a pit stop, and again to leave it.
- Press "F" to choose how much fuel to take at the pits and "E" to choose the rocket to fit: the HUD says how many laps that fill would last (an estimate from your last laps).
- Press the "R" key to respawn at the last checkpoint reached. Each respawn adds 3 seconds to your time.
- Press the "Esc" key to open or close the settings menu.
- When you finish, press "Enter" to race again.

**Settings menu**
- Press "Up" / "Down" to move and "Enter" to select.
- Shortcuts: "1" toggles the music, "2" restarts the race, "3" goes back to the main menu and "4" exits the game. "Esc" resumes.

## Project Structure
```
starship-showdown/
├── main.lua                  # LÖVE entry point: window, audio, scenes and command line options
├── config.lua                # Packaging configuration (title, version, release directory)
├── resources/                # Assets (background music)
├── tests/                    # Automatic tests
└── src/
    ├── app.lua               # Wiring: scenes, settings, simulation tool and tests inside LÖVE
    ├── version.lua           # Version of the game, the same as in config.lua
    ├── config/               # Values to tune: arena, race rules, pit stops, AI, visual effects
    ├── data/                 # Content: ships, rockets, drivers, race strategies and tracks
    │   └── tracks/
    ├── sim/                  # The race itself: game, racers, ships, checkpoints, progress, pit stops, standings
    ├── controllers/          # Who drives a ship: the player's keyboard and the AI
    ├── views/                # Drawing only: race, ships, checkpoints, obstacles, HUD
    ├── scenes/               # Screens: title, race setup, race, simulation and the scene manager
    ├── tools/                # Development tools (simulator)
    ├── util/                 # Small helpers
    ├── fonts.lua             # Font cache
    ├── screen.lua            # Virtual screen: scales the arena to fit the window
    └── settings.lua          # Settings menu and global settings
```

## Development
- **Tests**: run them with `love . --test` (on Windows use `lovec.exe` to see the output) or, with a plain Lua interpreter, `lua tests/run.lua` from the project root. The second way also runs a "smoke test" that plays through the whole game with a fake LÖVE.
- **Simulation tool**: press "F9" on the title screen, or run `love . --simulate`. Every driver races alone on every track and the report shows lap times and hits, so the balance of ships, drivers and tracks can be measured without playing. `love . --combinations` tries every strategy (rockets, stops, boost, fuel) on every track.
- **Conventions**:
  - One module per file; file names are lowercase with underscores, modules are tables in PascalCase, variables and functions are camelCase, constants in `src/config/` are UPPER_SNAKE_CASE and the fields of the data files are camelCase.
  - Every file starts with a comment that says what it is for, and comments are in English.
  - `src/sim`, `src/config`, `src/data`, `src/tools` and `src/util` don't use the graphics, window or audio of LÖVE, and the simulation doesn't depend on views, scenes or the user interface. Only drawing code (`src/views`, `src/scenes`) draws. Only the player's controller reads the keyboard. The tests check these rules.
  - A driver is a table with `decide(situation)` that returns the commands for its ship, and a scene is a table with the functions `enter`, `leave`, `update`, `draw` and `keypressed` (all optional).
  - Commits follow the Conventional Commits style (`feat:`, `fix:`, `refactor:`, `docs:`...), one small change at a time.

## Customizing
- **Gameplay values**: the countdown, the respawn penalty, the starting grid, the pit stops, the arena and the AI behaviour are in `src/config/`. The stats of the ships are in `src/data/ships.lua`, the ones of the rockets in `src/data/rockets.lua` and the roster of the rivals, with their skill, is in `src/data/drivers.lua`.
- **New tracks**: create a file in `src/data/tracks/` with a `name`, the number of `laps` of a short race, a `fuelFactor` (how much fuel it burns, so that the official race needs pit stops), the `lapSeconds` of a lap of the official race (it gives the number of laps), a `start` (`x`, `y`, `rotation`), the `checkpoints`, the `pit` area (`x`, `y`, `width`, `height`, on the racing line) and, optionally, the `obstacles` (`x`, `y`, `width`, `height`), then add it to `src/data/tracks/init.lua`. Coordinates refer to the 1920x1080 arena; keep obstacles away from checkpoints and from the starting grid so rivals can always find a way around, and give it `rivalPlans` (the rockets of every stint of each rival in the official race, see `src/sim/plan.lua`). Then run the simulation tool to check that every driver can complete the track.

## Credits
- Game developed by Mirko Benincasa
- Background music: Battle Arcade by Panda Beats - No Copyright Music

## License
This project is licensed under the [GPL 3.0 License](https://www.gnu.org/licenses/gpl-3.0.html).

## Feedback and Issues
Have fun playing Starship Showdown! If you encounter any issues or have suggestions, feel free to [open an issue](https://github.com/MBenincasa/starship-showdown/issues).

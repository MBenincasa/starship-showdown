# Changelog

## Version 0.5.0

### Features
- The title screen is now a simple menu (Play, Quit) and the race setup, with the track and the number of rivals, has its own screen: "Esc" goes back one screen.
- Added a simulation tool that races every driver alone on every track and reports the best lap, all the lap times and the hits against obstacles. Press "F9" on the title screen, or run `love . --simulate` from a terminal. The report is also saved in `simulation.txt`.
- Added automatic tests for the race logic, the ships, the AI, the simulation tool and the main flow of the game, plus checks on the architecture of the code. Run them with `love . --test` or `lua tests/run.lua`.

### Improvements
- Screens (title, race setup, race, simulation) are handled by a scene manager instead of the logic in `main.lua`.
- Configuration is split by topic in `src/config/`, and ships, drivers and tracks are data files in `src/data/`. Ships and drivers have the same set of stats, so adding new ones doesn't require touching the code.
- The player and the AI drive their ships through the same interface: a driver receives the situation of the race and returns the commands for its ship.
- The race simulation (`src/sim/`) is separated from drawing (`src/views/`) and no longer uses the graphics API of LÖVE, so a race can run without a window. The tests check this rule.
- Ships keep their own clock for the visual effects: flame, trail and hit flash now freeze when the game is paused.
- The fastest lap of the simulation report ignores the first lap, which starts from the grid.



## Version 0.4.0

### Features
- Added a title screen where you choose the track and the number of rivals (0 to 7, where 0 is a time trial). It also explains the goal and the controls.
- Added a "3-2-1-GO!" countdown: ships stay still and timers and AI only start at the start signal.
- Added up to 7 AI rivals, each with its own name, color and skill, lined up with the player on a starting grid.
- Added live standings and a results panel with the time of every racer.
- Added three tracks: Classic, Orbit and Zigzag. Tracks are data files in `src/tracks/`, so adding one doesn't require touching the game code.
- Added rectangular obstacles: ships bounce off them and the AI goes around them.
- The next checkpoint is now highlighted too, with an arrow from the current one, so you can plan the maneuver in advance.
- Redesigned HUD: live lap and total time, last and best lap, standings with your row highlighted, speed bar and a minimap with every racer.
- Redesigned settings menu: a centered panel with selectable entries (Resume, Music, Restart Game, Main Menu, Exit Game), usable with the arrow keys and Enter.
- Added engine flame and exhaust trail to the ships, and a flash when a ship hits an obstacle.

### Gameplay changes
- New ship handling: sideways sliding fades quickly (grip), turning has some inertia and is slower at high speed, braking removes speed without reversing the ship, and acceleration is stronger. Every value can be tuned in `src/constants.lua`.
- The game is drawn on a fixed 1920x1080 arena scaled to fit any screen, and ships bounce off its edges, so they never leave the screen.
- Settings menu shortcuts: "1" toggles the music, "2" restarts, "3" goes back to the main menu and "4" exits the game (previously "3" exited). "Esc" resumes.
- A restart now goes through the countdown again, and respawning puts each ship back at its own place on the starting grid.
- Race Finished text replaced by the results panel; the per-checkpoint split times of each lap were replaced by last and best lap.
- The Classic track keeps its original shape but is now centered in the arena and has three obstacles.

### Improvements
- Refactored the codebase:
  - Race participants unified in `src/objects/racer.lua`, driven by `src/controllers/player.lua` or `src/controllers/ai.lua`.
  - Standings in `src/standings.lua`, virtual screen in `src/screen.lua` and font cache in `src/fonts.lua`.
  - Rival AI moved to `src/controllers/ai.lua`; `src/objects/rival.lua` was removed.
- The AI steers proportionally and plans its braking from the distance to the checkpoint, so it keeps its pace with different physics and tracks.
- The AI behaves the same at any frame rate.



## Version 0.3.0

### Gameplay changes
- The respawn penalty is now a fixed 5 seconds added to the current split time, applied once per key press. Previously it depended on the frame rate and piled up while holding the "R" key.
- Restarting the race from the settings menu no longer restarts the background music.

### Improvements
- Refactored the codebase for a clearer architecture:
  - Game constants (spawn point, laps, checkpoints, ship physics, rival AI tuning) moved to `src/constants.lua`.
  - Race state (checkpoints, laps, times) shared by the player and the rival through `src/progress.lua`, removing duplicated logic from `Game`.
  - Keyboard input separated from `Ship` into `src/controllers/player.lua`.
  - Lap times and lap counter drawing extracted into `src/hud.lua`.
  - Rival AI simplified, with named thresholds and no duplicated steering code.
- Restarting from the settings menu no longer reloads the window, the font and the audio source.
- The settings menu font is created once instead of on every frame.
- Ship friction no longer depends on the frame rate, and very long frames are capped so ships cannot skip checkpoints.



## Version 0.2.0

### Features
- Added an AI-controlled Ship Rival that competes against the player, following checkpoints and providing challenging races.
- Introduced ship respawn functionality with a time penalty.

### Improvements
- Improved window size creation by dynamically adapting to monitor information, enhancing the gaming experience.



## Version 0.1.0

### Features
- Added basic spaceship controls for navigation.
- Implemented checkpoints for completing laps.
- Added lap counting and timer functionality.
- Included a debug mode for ship information display.
- Created a settings menu for toggling music, restarting the game, and exiting.
- Released both the .love file and standalone .exe for easy access.
- Added a README with instructions on how to play and download the game.

This marks the initial release of Starship Showdown, offering players a simple yet enjoyable racing experience.
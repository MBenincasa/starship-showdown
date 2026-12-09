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
- **Responsive Handling:** Your ship grips the turns, has a bit of turning inertia and shows an engine flame and an exhaust trail while you thrust.
- **Multiple Tracks:** Choose between Classic, Orbit and Zigzag, each with its own checkpoints and obstacles.
- **Obstacles to Avoid:** There are no walls: fly to the checkpoints along the path you prefer, but watch out for the obstacles in the way.
- **Up to 7 AI Rivals:** Race against rivals with different names, colors and skill levels, or go for a solo time trial with none.
- **Clear Race Flow:** Set up the race on the title screen, start with a "3-2-1-GO!" countdown, follow the live standings and see everyone's times at the end.
- **Informative HUD:** Live lap and total time, last and best lap, standings, speed bar and a minimap. The next two checkpoints are highlighted on the track.
- **Any Screen:** The whole arena always fits on your screen.
- **Interactive Settings Menu:** Pause the game, toggle the background music, restart or go back to the main menu.

## How to Play
Cross the numbered checkpoints in order and finish all the laps of the track before your rivals. The checkpoint to reach now is the blue one; the yellow one, joined by an arrow, is the one after it, so you can prepare the next turn. Hitting an obstacle makes you bounce and lose speed, and so does hitting the edges of the screen. If you get stuck, respawn at your place on the starting grid for a fixed 5-second penalty.

## Controls
**Title screen**
- Press "Up" / "Down" to select an option and "Left" / "Right" to change it (track or number of rivals).
- Press "Enter" or "Space" to start the race, "Esc" to quit.

**During the race**
- Press the "Up" arrow or "W" to accelerate the ship.
- Press the "Down" arrow or "S" to brake the ship.
- Press the "Left" / "Right" arrows or "A" / "D" to rotate the ship.
- Press the "R" key to respawn at your starting point. Each respawn adds a fixed 5-second penalty to your current split time.
- Press the "Esc" key to open or close the settings menu.
- When you finish, press "Enter" to race again.

**Settings menu**
- Press "Up" / "Down" to move and "Enter" to select.
- Shortcuts: "1" toggles the music, "2" restarts the race, "3" goes back to the main menu and "4" exits the game. "Esc" resumes.

## Project Structure
```
starship-showdown/
├── main.lua                # LÖVE entry point: window, audio, title screen and game loop callbacks
├── config.lua              # Packaging configuration (title, version, release directory)
├── resources/              # Assets (background music)
└── src/
    ├── constants.lua       # Shared tunable values: arena, race rules, grid, rivals, ship handling, AI tuning
    ├── game.lua            # Race orchestration: racers, phases (countdown, racing, finished), update and draw
    ├── progress.lua        # Checkpoints, laps and times of a racer
    ├── standings.lua       # Orders the racers by race position
    ├── hud.lua             # Timers, standings, speed, minimap, countdown and results
    ├── title.lua           # Title screen and race setup
    ├── settings.lua        # Settings menu and global settings
    ├── screen.lua          # Virtual screen: scales the arena to fit the window
    ├── fonts.lua           # Font cache
    ├── controllers/
    │   ├── player.lua      # Keyboard input translated into ship commands
    │   └── ai.lua          # AI driver: follows the checkpoints and goes around obstacles
    ├── objects/
    │   ├── ship.lua        # Ship handling, collisions and drawing
    │   ├── racer.lua       # A ship, its driver and its progress in the race
    │   ├── checkpoint.lua  # Checkpoint data and drawing
    │   └── obstacle.lua    # Obstacle drawing
    └── tracks/
        ├── init.lua        # List of the available tracks
        ├── classic.lua
        ├── orbit.lua
        └── zigzag.lua
```

## Customizing
- **Gameplay values**: the ship handling (grip, turn inertia, speed, braking), the rivals' roster and skill levels, the countdown and the respawn penalty can be tuned in `src/constants.lua`.
- **New tracks**: create a file in `src/tracks/` with a `name`, the number of `laps`, a `start` (`x`, `y`, `rotation`), the `checkpoints` and, optionally, the `obstacles` (`x`, `y`, `width`, `height`), then add it to `src/tracks/init.lua`. Coordinates refer to the 1920x1080 arena; keep obstacles away from checkpoints and from the starting grid so rivals can always find a way around.

## Credits
- Game developed by Mirko Benincasa
- Background music: Battle Arcade by Panda Beats - No Copyright Music

## License
This project is licensed under the [GPL 3.0 License](https://www.gnu.org/licenses/gpl-3.0.html).

## Feedback and Issues
Have fun playing Starship Showdown! If you encounter any issues or have suggestions, feel free to [open an issue](https://github.com/MBenincasa/starship-showdown/issues).
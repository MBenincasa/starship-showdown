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
- **Precision Controls:** Master the controls of your spaceship with responsive handling, using arrow keys to steer, accelerate, brake, and rotate.
- **Strategic Decision-Making:** Choose the best racing lines and execute precise maneuvers to outwit your opponents and secure victory.
- **Dynamic Environments:** Race across a variety of dynamic and visually stunning space environments, each with its own challenges and obstacles.
- **Competitive Racing:** Test your racing skills against AI opponents, aiming to set the fastest lap times and claim the winner's podium.
- **Interactive Settings Menu:** Access an intuitive settings menu to toggle background music, pause the game, and more.
- **AI Opponent:** Compete against advanced AI opponent that provides challenging and engaging races.

## Controls
- Press the "Up" arrow or "W" to accelerate the ship.
- Press the "Down" arrow or "S" to brake the ship.
- Press the "Left" / "Right" arrows or "A" / "D" to rotate the ship.
- Press the "R" key to respawn at the starting point. Each respawn adds a fixed 5-second penalty to your current split time.
- Press the "Esc" key to open or close the settings menu, then press "1" to toggle the music, "2" to restart the race or "3" to exit.

## Project Structure
```
starship-showdown/
├── main.lua              # LÖVE entry point: window, audio and game loop callbacks
├── config.lua            # Packaging configuration (title, version, release directory)
├── resources/            # Assets (background music)
└── src/
    ├── constants.lua     # Shared tunable values: spawn point, laps, checkpoints, ship physics, rival AI
    ├── game.lua          # Race orchestration: update and draw
    ├── progress.lua      # Checkpoints, laps and times of a racer (used by player and rival)
    ├── hud.lua           # Lap times and lap counter
    ├── settings.lua      # Settings menu
    ├── controllers/
    │   └── player.lua    # Keyboard input translated into ship commands
    └── objects/
        ├── ship.lua      # Ship physics and drawing
        ├── rival.lua     # AI-controlled opponent
        └── checkpoint.lua # Checkpoint data and drawing
```

Gameplay values such as the number of laps, the checkpoint positions, the ship physics and the rival's behavior can be tuned in `src/constants.lua`.

## Credits
- Game developed by Mirko Benincasa
- Background music: Battle Arcade by Panda Beats - No Copyright Music

## License
This project is licensed under the [GPL 3.0 License](https://www.gnu.org/licenses/gpl-3.0.html).

## Feedback and Issues
Have fun playing Starship Showdown! If you encounter any issues or have suggestions, feel free to [open an issue](https://github.com/MBenincasa/starship-showdown/issues).
# Changelog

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
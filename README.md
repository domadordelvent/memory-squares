# Memory Squares

**v1.0.0 · Godot 4.7.2 · GDScript · MIT**

Watch the illuminated squares and reproduce their order. The board distinguishes observation from recall and tracks the current sequence length.

| Start screen | Exercise |
| --- | --- |
| ![Memory Squares start screen](screenshots/cover.png) | ![Memory Squares exercise](screenshots/exercise.png) |

This exercise is part of a modular cognitive training platform. It runs independently and integrates with [Cognitive Games for Odoo 18](https://github.com/domadordelvent/odoo-cognitive-games). It is not a clinical diagnostic instrument. No claim of clinical efficacy is made.

## Quick start

Import `project.godot` in Godot 4.7.2 and press **F5**. For a fresh checkout from a terminal, run the following commands in the repository root.

```sh
godot --headless --editor --import
godot --path .
```

## Odoo integration

Open **Cognitive Games → Play** in [18.0.8.0.0](https://github.com/domadordelvent/odoo-cognitive-games/releases/tag/18.0.8.0.0). The bundled Web export queues completed sessions for the signed-in user. **Results** retains the original JSON and **Statistics** supports longitudinal review. Retries reuse the session ID to prevent duplicates.

![Memory Squares running in Odoo](screenshots/odoo.png)

Desktop sessions are written to `user://cognitive-results/memory-squares/`. Set `COGNITIVE_RESULTS_DIR` to change the parent directory.

## Features

- Four colored squares in a clean 2×2 layout, designed for a 640×640 window.
- Unlimited rounds with automatic countdowns between sequences.
- Progressive sequence lengths and a visible score, round counter, and sequence length.
- Smooth square lighting, subtle green/red result flashes, and clear feedback messages.
- Distinct square tones and short success/error sounds generated in code, with a Mute/Unmute control.
- A persistent local Top 3 leaderboard with player names.

## Requirements

- **Godot 4.7 or newer**, standard edition. The project has been tested with Godot 4.7.2.
- A system capable of running Godot's Forward Plus renderer.

The project uses GDScript. No .NET SDK, third-party plugins, or external audio files are required.

## Run the game

1. Clone or download this repository.
2. Open the Godot Project Manager and choose **Import**.
3. Select `project.godot` in the repository root, then open the project.
4. Let Godot finish importing the SVG assets.
5. Press **F6** to run the open game scene, or **F5** to run the project.

You can also run it from a terminal, with the Godot executable available as `godot`:

```sh
cd memory-squares
godot --editor --path .
```

After the first asset import, launch the game directly with:

```sh
godot --path .
```

If your executable is named `godot4`, substitute that name in the commands.

## Resizing the window

The game starts at 640×640 and supports larger and smaller windows. Canvas-item stretching with fractional scaling keeps the board, text, icons, and feedback proportional; the centered interface accommodates wider and taller windows. There is no project-specific maximum window size. Native limits still depend on the operating system and display backend.

When running inside Godot's embedded Game view, open the Game bar's window-size menu and select **Stretch to Fit**. The default **Fixed Size** preview keeps the embedded game at its configured 640×640 even when its surrounding editor window grows. This is an editor preview setting, separate from the game's native window. Alternatively, disable **Embed Game on Next Play**, or run `godot --path .`, to test the standalone window.

The embedded preview preference is stored locally under `.godot/` and is not shared through Git. If the editor was already open when this setting was changed externally, reopen it or select **Stretch to Fit** in the current Game view.

## How to play

1. Click **Start Round** to begin a new game.
2. Watch the squares flash and listen to their tones.
3. Click the squares in the same order.
4. After each round, the game displays the result, counts down **3–2–1–Go!**, and starts the next sequence automatically.

Each game starts with a sequence length of **2**. Every correct sequence earns **10 points**. After **three consecutive successful rounds**, the sequence length increases by one and the streak resets. A mistake resets only the streak; your score and sequence length stay the same.

**Restart Game** ends the current game and resets the score, round counter, streak, and sequence length. The new game waits for **Start Round**. **Mute/Unmute** toggles all game sounds.

## High scores

The leaderboard stores the three highest completed-game scores with player names. When you restart or close the game, a qualifying score opens a name-entry dialog. Choose **Save Score** to record it or **Skip** to continue without saving. A blank name is saved as `Player`.

A positive score qualifies if there are fewer than three entries, or if it exceeds the current third-place score. Ties do not replace third place when the leaderboard is full. Each game can be submitted only once.

Scores are stored locally in Godot's `user://high_scores.cfg`, outside the source repository, and persist between launches. To locate the data directory, use **Project → Open User Data Folder** in the Godot editor. Existing score-only entries from earlier versions are displayed as `Player`.

## Configuration

Select the root **MemoryGame** node in `memory_game.tscn` and adjust **Countdown Seconds** in the Inspector. The default is `3`; the supported range is `0–30`. A value of `0` skips the numbers while retaining the brief result and “Go!” messages.

## Project validation

Import and check the project without opening a graphical editor:

```sh
godot --headless --path . --editor --quit
```

For a quick runtime smoke check after import:

```sh
godot --headless --path . --quit-after 120
```

These commands check import and startup errors; they do not replace playing through sequences, sound controls, and leaderboard dialogs.

To test resizing and interface bounds across small, large, wide, and tall windows:

```sh
godot --path . --script tests/window_resize.gd
```

The test opens a temporary game window, checks scaling and layout, and exits. It does not submit scores or modify the leaderboard.

## License

The game is released under the [MIT License](LICENSE). DejaVu Sans retains its [font license](presentation/LICENSE.txt). See the [Godot license and third-party notices](https://godotengine.org/license/).

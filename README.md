# <img src="docs/icon.png" width="40" align="top"> VIctory Controls

Keyboard and mouse layout editor for games running on VIctory with
keyboard/mouse input turned on (`VICTORY_KBM=1`).

![screenshot](docs/screenshot.png)

## Usage

1. Download the zip (Code → Download ZIP) and extract it.
2. Double-click `Run.bat`.
3. Pick a preset, or click a key and press the one you want instead.
4. Hit **Save & apply** and start the game.

In game, Caps Lock switches between the on-foot and driving keys.

Presets: the default layout, plus GTA III, Vice City, GTA IV and GTA V
style. Profiles let you keep a layout per game. **Print sheet** prints an A4
overview of every key, its controller button and what it does.

The Cheats tab puts GTA VI cheat codes on a single key (phone, LB+RB, d-pad
code). They only work once the game has unlocked them, after the story.

**G** hotwires a car: hold it and both sticks roll up from the bottom, like
the in-game prompt. Speed and how far they turn are under the tuning settings
(`spin_ms`, `spin_deg`). Needs a VIctory build that knows `SPIN`.

## Notes

- Needs a VIctory build that reads `keybinds.txt` (`VICTORY_KBM=1`). On its own
  this tool does nothing.
- Layouts are saved to `%LOCALAPPDATA%\victory\keybinds.txt`. The previous
  file is kept as `keybinds.txt.bak`.
- The game only sees a controller, so every key is mapped to a pad button.
- Mouse wheel and numpad keys aren't supported yet.
- Windows 10/11 only. It uses the built-in PowerShell, so there's nothing to
  install.

MIT license. Not affiliated with Rockstar Games or Microsoft; game names are
trademarks of their owners.

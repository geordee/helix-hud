# HUD — helix-up display

A tiny macOS menubar app that shows a translucent cheat-sheet overlay at the
bottom of the screen. Built for remembering helix editor keybindings, but the
content is entirely yours via `~/.config/hud/settings.json`.

- **⌘⇧8** (configurable via the `hotkey` setting) — toggle the HUD from
  anywhere (no Accessibility permission needed; uses the Carbon hotkey API)
- The panel never steals focus — your editor keeps receiving keystrokes
- **Escape**, clicking anywhere, or pressing the hotkey again dismisses it
  (Escape is only intercepted while the HUD is on screen)
- Settings are re-read every time the HUD is shown, so edits apply instantly

## Build & run

```sh
make run        # build release, bundle HUD.app, launch it
make install    # copy HUD.app to /Applications and launch
```

To launch at login: System Settings → General → Login Items → add HUD.app.
See [deploy.md](deploy.md) for packaging, signing, and distribution details.

## Configuration — `~/.config/hud/settings.json`

Created with helix defaults on first launch. All fields optional:

```json
{
  "title": "helix",
  "hotkey": "cmd+shift+8",
  "columns": 3,
  "fontSize": 13,
  "maxWidthFraction": 0.72,
  "autoHideSeconds": 0,
  "shortcuts": {
    "gl": "Goto end of line",
    "t + Enter": "Select till end of line"
  }
}
```

- `hotkey` — global toggle shortcut, e.g. `"cmd+shift+8"`, `"cmd+`"`,
  `"ctrl+alt+h"`. Modifiers: `cmd`, `shift`, `alt`/`option`, `ctrl` (at least
  one required); keys: a–z, 0–9, punctuation, `space`, `tab`, `return`,
  `f1`–`f12`. Applied at launch (restart the app after changing it);
  falls back to ⌘⇧8 if invalid
- `columns` — number of columns; entries fill top-to-bottom, then left-to-right
- `maxWidthFraction` — cap on panel width as a fraction of the screen (default 72%)
- `autoHideSeconds` — auto-dismiss after N seconds; `0` keeps it up until toggled
- `shortcuts` — shown in the order written; keys render in orange semibold,
  descriptions in regular monospace

`shortcuts` also accepts an array form if you prefer:

```json
"shortcuts": [
  { "key": "gl", "description": "Goto end of line" }
]
```

## Layout

Borderless non-activating `NSPanel`, `NSVisualEffectView` (`.hudWindow`
material), rounded corners, bottom-center with a 48 pt margin, sized to fit
content up to the width cap. Visible on all Spaces and over full-screen apps.

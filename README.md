# typefolio_autorotate.koplugin

A lightweight KOReader plugin for reMarkable 2 that automatically switches screen rotation between portrait and landscape when a **Type Folio** (`rM_Keyboard`) is attached or detached.

## How It Works

- Checks `/sys/class/input/input*/name` for `rM_Keyboard` on startup, resume, and every 2 seconds.
- Switches to landscape (`270° CCW` by default, configurable to `90° CW` in **Screen → Type Folio Auto-Rotate**) when `rM_Keyboard` is present, and back to portrait (`0°`) when removed.
- Allows configuring separate **Portrait DPI** and **Landscape DPI** (or `Auto`) under **Screen → Type Folio Auto-Rotate**.

## Installation

1. Copy `_meta.lua` and `main.lua` into `<koreader>/plugins/typefolio_autorotate.koplugin/`.
2. Restart KOReader.
3. (Optional for AppLoad) Add `"aspectRatio": "original"` and `"supportsRotation": true` to KOReader's `external.manifest.json`.

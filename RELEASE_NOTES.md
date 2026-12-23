# VellumGlass — Release Notes (Round 5: Dock V2 PWA, Layout & Sizing Update)

**Target Platform:** Windows 11 · Rainmeter 5.x (x64)

## Summary
- **No custom blur plugin required:** Removed `[MeasureGlassBackdrop]` and legacy WCA DLL usage across the theme. No DLL build or install step is needed. `@Resources\GlassBackdrop.inc` remains as the pure-Rainmeter frosted-wallpaper bridge for `ClockV2.ini`, `DockV2.ini`, and `PrayerTimes.ini`.
- **Two background modes only:**
  - **`Wallpaper` (Frosted — default):** Crops `@Resources\Wallpaper\blurred.png` inside `@Resources\GlassCard.inc` / `@Resources\GlassBackdrop.inc` (`MeterGlassMask` + `MeterGlassBlur` + `MeterBackground`), with **Blur Strength** (`0–100%`) and **Update Wallpaper**.
  - **`Color` (Color only):** Hides the blurred image (`GlassWallpaperHidden=1`) and hides **Blur Strength** / **Update Wallpaper** controls (showing a short hint instead), leaving **Glass Opacity** (`0–100%`), **Border Width**, **Radius**, colors, and presets.
- **Automatic legacy migration:** In `SettingsHelper.lua`, `Initialize()` and preset loaders automatically map legacy `Blur`, `Acrylic`, `Mica`, `MicaAlt`, `SystemAcrylic` → `Wallpaper` and `None` → `Color` so an old `Variables.inc` or saved custom preset never leaves the UI without an active button.
- **Settings panel (`460x1020`):** Added a top-right **Close (`✕`)** button, **Prayer Times**, **Docks** (`Edit Folders`, `Toggle Dock V1`, `Toggle Dock V2`), **Animation Widget** switcher (`Waves V1` / `Bars V2`), and **Load Default Layout (1920x1080)**.
- **Standardized Widget Sizes:**
  - Weather & Music: `424x160`
  - Clock V1 & Clock V2: `724x300`
  - Calendar & System States: `424x400`
  - Prayer Times: `724x100`
  - Dock V1: `724x135`
  - Dock V2: `1622x100` (19 slots, fixed all app launch actions, updated Opera Air, added **RTL Vector Forge** with `rtlfrog.png`, and configured Chrome PWA App IDs for **أُنْس · Ouns** & **RTL Vector Forge**)
  - Animation Widget V1 (`AnimationWidget.ini`, smooth 3-layer waves) & V2 (`AnimationWidgetV2.ini`, 32 mirrored glass bars): strictly `1920x270` (`Update=16` / ~60 fps, tuned FFT attack/decay + `AverageSize=2`, positioned at `0,810`)
  - **Taskbar Hybrid Status Strip** (`TaskbarStrip\TaskbarStrip.ini`): topmost (`AlwaysOnTop=2`), transparent (no background/border) auto-collapsing Windows 11 taskbar strip at `12,1036` (`H=40`) containing Weather icon + temp, Next Prayer live countdown (last 15 minutes before prayer only), compact CPU / RAM, and Mini Media Controls (active media player only)
  - **Compact Tabbed Settings (`460x640`):** Redesigned into 4 tabs (**Appearance**, **Colors & Font**, **Widgets**, **Dock V2**) so it fits comfortably above the taskbar on 1080p. The **Dock V2** tab lets you show/hide individual app slots with live dock width and separator collapse (`@Resources\DockV2Vars.inc` + `DockV2\DockV2Layout.lua`).
  - **Polish & Consistency:** Switched `FontUI` and `CustomPresetFontUI` to `Readex Pro`, converted all `.ini`/`.inc` files to **UTF-16LE with BOM (CRLF)** for reliable Arabic tooltips/strings, fixed `Calendar.ini` `[DaysHeaderStyle]`, matched `PhotoFrame\Photo.ini` with a concentric rounded glass mask + click-for-next, upgraded `Recycle Bin\RecycleBin.ini` (V1, `110x110` glass card), and added minimal transparent `Recycle Bin\RecycleBinV2.ini` (using `bin-empty.png` / `bin-full.png`).
- **Direct 1920x1080 Loading Layout:**
  - Load `Layout\LoadLayout.ini` (or click **Load Default Layout** in `Settings.ini`) to automatically activate and position every widget to the exact layout coordinates.
  - A standard Rainmeter layout file is also included at `Layouts\VellumGlass\Rainmeter.ini` (copy to `%APPDATA%\Rainmeter\Layouts\VellumGlass\`).

## Known Trade-Offs (Wallpaper Mode)
- Blurs the desktop wallpaper only (not other skins behind a card such as `AnimationWidget`).
- Must regenerate `@Resources\Wallpaper\blurred.png` when the desktop wallpaper changes (click **Update Wallpaper** in `Settings.ini` or run `Settings\MakeBlurredWallpaper.ps1`).

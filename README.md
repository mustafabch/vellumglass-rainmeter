# VellumGlass

A frosted-glass Rainmeter 5.x (x64) desktop theme for Windows 11 with **no custom blur DLL required**.

## Background Modes
Switch modes anytime in `Settings\Settings.ini`:
- **`Wallpaper` (Frosted — default):** Renders a pre-blurred copy of your desktop wallpaper (`@Resources\Wallpaper\blurred.png`) cropped under each card and masked by its rounded `Meter=Shape` container (`@Resources\GlassCard.inc`), with tint fill (`BgAlpha`) and stroke (`StrokeWidth`) layered on top. Works cleanly at any corner radius (`0`, `16`, `32`, etc.) with zero Windows 11 DWM halos.
- **`Color` (Color only):** Renders only the card fill color (`BgAlpha` `0–100%`) and stroke (`StrokeWidth`), hiding the blurred wallpaper image and blur controls.

### Known Trade-Offs (Wallpaper Mode)
- Blurs the **desktop wallpaper only**, not other Rainmeter skins behind a card (such as `AnimationWidget`).
- Regenerate `@Resources\Wallpaper\blurred.png` whenever you change your desktop wallpaper using the **Update Wallpaper** button in `Settings.ini` or by running `Settings\MakeBlurredWallpaper.ps1`.

## No Custom Plugin Required
Legacy WCA blur (`GlassBackdrop.dll` / `FrostedGlass.dll`) has been removed from the theme. Only standard built-in Rainmeter plugins are used (`InputText`, `AudioLevel`, `RecycleManager`, `QuotePlugin`, and `WebNowPlaying` where applicable).

## Weather API Key
Set `APIKey` in `@Resources\Variables.inc` to your own OpenWeatherMap API key to enable weather data. Keep the key private and do not commit it.

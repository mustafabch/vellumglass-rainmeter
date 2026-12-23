# Local Fonts

The fonts under `@Resources\Fonts\` are bundled with VellumGlass. Internal family names were inspected from Windows GDI metadata; filenames were not used as invented family names.

| Local file(s) | Internal family / weight | Variables.inc key | Affected skins |
|---|---|---|---|
| `Tall-Regular.ttf` | `Tall`, Regular | `FontTall`, `FontTallFile` | Clock V2 |
| `ReadexPro-*.ttf` | `Readex Pro`, weight/style variants | `FontReadex`, `FontReadexFile`, `FontReadexBoldFile` | all skins using `FontUI`, `FontArabic`, or `FontArabicBold` |
| `IBM Plex Sans Arabic *.ttf` | `IBM Plex Sans Arabic`, weight/style variants | `FontIBM`, `FontIBMFile`, `FontIBMBoldFile` | Settings and widgets using Arabic text |
| `thmanyahserifdisplay-*.otf` | `thmanyah serif display`; `thmanyah serif display Bold` | `FontThmanyah`, `FontThmanyahBold`, matching file keys | widgets using a Thmanyah preset |
| `ShoutEase.ttf`, `ShoutEase.otf` | `ShoutEase` | `FontShoutEase`, `FontShoutEaseFile` | Calendar via `FontScript` |

Use the family-name variables in Rainmeter meters, for example `FontFace=#FontTall#`. Weight-specific entries such as `FontArabicBold` remain `Readex Pro` or `IBM Plex Sans Arabic`; use Rainmeter `FontWeight` where needed instead of appending weight words to the family name.

Bundled fonts still may require a local font-loading mechanism depending on Rainmeter version. If a font does not appear, verify that Rainmeter can enumerate it under `Rainmeter -> About`, refresh the skin group, and check `Rainmeter -> About -> Log`. Installing the fonts for the Windows session is an allowed fallback. Do not rely on an external plugin unless `FontFace` and family-name fallback both fail.

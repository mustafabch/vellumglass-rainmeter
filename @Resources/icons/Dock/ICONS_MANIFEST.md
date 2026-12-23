# DockV2 Icon Manifest & Download Checklist

Place all 18 macOS-style PNG icons in this folder (`@Resources\Icons\Dock\`).
Recommended format: **PNG with transparent background**, **256×256** or **512×512** (macOS squircle style).

## Checklist (Ordered by DockV2 Group)

### Group 1 — Browsers
| # | Filename | App | Recommended Source | Target Executable in `DockV2.ini` |
|---|---|---|---|---|
| 0 | `chrome.png` | Google Chrome | https://macosicons.com (search `Chrome`) | `%ProgramFiles%\Google\Chrome\Application\chrome.exe` |
| 1 | `opera-one.png` | Opera Air | https://macosicons.com (search `Opera`) | `%LocalAppData%\Programs\Opera Air\opera.exe` |
| 2 | `firefox-dev.png` | Firefox Developer Edition | https://macosicons.com (search `Firefox Developer`) | `%ProgramFiles%\Firefox Developer Edition\firefox.exe` |
| 3 | `yandex.png` | Yandex Browser | https://macosicons.com (search `Yandex`) | `%LocalAppData%\Yandex\YandexBrowser\Application\browser.exe` |

### Group 2 — Design & Video
| # | Filename | App | Recommended Source | Target Executable in `DockV2.ini` |
|---|---|---|---|---|
| 4 | `affinity.png` | Affinity (V3) | https://macosicons.com (search `Affinity`) | `DockV2\LaunchAffinity.ps1` (auto-detects MSIX `Canva.Affinity_*` or `Affinity.exe`) |
| 5 | `photoshop.png` | Adobe Photoshop | https://macosicons.com (search `Photoshop`) | `%ProgramFiles%\Adobe\Adobe Photoshop 2026\Photoshop.exe` |
| 6 | `illustrator.png` | Adobe Illustrator | https://macosicons.com (search `Illustrator`) | `%ProgramFiles%\Adobe\Adobe Illustrator 2026\Illustrator.exe` |
| 7 | `indesign.png` | Adobe InDesign | https://macosicons.com (search `InDesign`) | `%ProgramFiles%\Adobe\Adobe InDesign 2026\InDesign.exe` |
| 8 | `premiere.png` | Adobe Premiere Pro | https://macosicons.com (search `Premiere Pro`) | `%ProgramFiles%\Adobe\Adobe Premiere Pro 2026\Adobe Premiere Pro.exe` |
| 9 | `aftereffects.png` | Adobe After Effects | https://macosicons.com (search `After Effects`) | `%ProgramFiles%\Adobe\Adobe After Effects 2026\Support Files\AfterFX.exe` |

### Group 3 — Office
| # | Filename | App | Recommended Source | Target Executable in `DockV2.ini` |
|---|---|---|---|---|
| 10 | `word.png` | Microsoft Word | https://macosicons.com (search `Microsoft Word`) | `%ProgramFiles%\Microsoft Office\root\Office16\WINWORD.EXE` |
| 11 | `powerpoint.png` | Microsoft PowerPoint | https://macosicons.com (search `PowerPoint`) | `%ProgramFiles%\Microsoft Office\root\Office16\POWERPNT.EXE` |
| 12 | `excel.png` | Microsoft Excel | https://macosicons.com (search `Microsoft Excel`) | `%ProgramFiles%\Microsoft Office\root\Office16\EXCEL.EXE` |

### Group 4 — Code & Notes
| # | Filename | App | Recommended Source | Target Executable in `DockV2.ini` |
|---|---|---|---|---|
| 13 | `vscode.png` | Visual Studio Code | https://macosicons.com (search `Visual Studio Code`) | `%LocalAppData%\Programs\Microsoft VS Code\Code.exe` |
| 14 | `vscode-insiders.png` | VS Code Insiders | https://macosicons.com (search `Visual Studio Code Insiders`) | `%LocalAppData%\Programs\Microsoft VS Code Insiders\Code - Insiders.exe` |
| 15 | `obsidian.png` | Obsidian | https://macosicons.com (search `Obsidian`) | `%LocalAppData%\Programs\obsidian\Obsidian.exe` |
| 16 | `notepad.png` | Notepad | https://macosicons.com (search `Notes` or `Notepad`) | `notepad.exe` |
| 17 | `ounsapp.png` | أُنْس · Ouns — القرآن الكريم (Chrome PWA) | Custom / Ouns icon | `chrome.exe --profile-directory=Default --app-id=mffbdbbcdioedoodiaoiojmgdcmlpien` |
| 18 | `rtlfrog.png` | RTL Vector Forge (Chrome PWA) | Custom / RTL Vector Forge icon | `chrome.exe --profile-directory=Default --app-id=pgfjpmpbnocmgeddkoapohiciegoecfh` |

## Notes
- After adding or replacing PNG files, right-click `DockV2` and select **Refresh skin** (or trigger `[!RefreshGroup ThemeGroup]`).
- Both **أُنْس · Ouns** (`mffbdbbcdioedoodiaoiojmgdcmlpien`) and **RTL Vector Forge** (`pgfjpmpbnocmgeddkoapohiciegoecfh`) launch directly as Chrome PWA apps via `--profile-directory=Default --app-id=...`.

[Variables]
; ═══════════════════════════════════════════════════════════════
; VellumGlass — Global Theme Variables (@Resources\Variables.inc)
; Edit via Settings.ini for automatic RGBA & contrast derivation.
; ═══════════════════════════════════════════════════════════════

; ═══════════════════════════════════════════════════════════════
; Theme Group & Mode
; ═══════════════════════════════════════════════════════════════
ThemeGroup=VellumGlassGroup
ThemeMode=Dark
ActivePreset=FrostDark
TargetColorKey=ColorAccentRGB
CurrentTargetRGB=56,189,248

; ═══════════════════════════════════════════════════════════════
; Custom Preset Slot (Saved via Settings Panel)
; ═══════════════════════════════════════════════════════════════
CustomPresetSaved=0
CustomPresetThemeMode=Dark
CustomPresetBlurType=Wallpaper
CustomPresetBlurCorner=Round
CustomPresetCornerRadius=32
CustomPresetStrokeWidth=1
CustomPresetBgAlpha=120
CustomPresetBlurStrength=50
CustomPresetStrokeAlpha=70
CustomPresetColorBgRGB=16,22,34
CustomPresetColorSurfaceRGB=24,33,50
CustomPresetColorStrokeRGB=148,175,214
CustomPresetColorTextRGB=236,242,255
CustomPresetColorSubTextRGB=174,190,218
CustomPresetColorAccentRGB=56,189,248
CustomPresetFontUI=Readex Pro
CustomPresetFontArabic=Readex Pro
CustomPresetFontArabicBold=Readex Pro
CustomPresetFontSizeBase=12

; ═══════════════════════════════════════════════════════════════
; Base RGB & Alpha Tokens (Decoupled for Clear Contrast)
; ═══════════════════════════════════════════════════════════════
ColorBgRGB=16,22,34
ColorSurfaceRGB=24,33,50
ColorStrokeRGB=148,175,214
ColorTextRGB=236,242,255
ColorSubTextRGB=174,190,218
ColorAccentRGB=56,189,248
ColorHoverRGB=255,255,255
ColorRingBackRGB=255,255,255
ColorInputBgRGB=22,26,36
ColorInputTextRGB=240,244,255
ColorUrgentRGB=251,191,36

BgAlpha=120
BlurStrength=50
StrokeAlpha=70
SubTextAlpha=195
RingBackAlpha=36
WaveBackAlpha=26
WaveFrontAlpha=46

; ═══════════════════════════════════════════════════════════════
; Composed RGBA Theme Colors (Fully Resolved)
; ═══════════════════════════════════════════════════════════════
GlassFill=16,22,34,120
GlassStroke=148,175,214,70
ColorBg=16,22,34,120
ColorSurface=24,33,50,120
ColorStroke=148,175,214,70

ColorPrimary=236,242,255,255
ColorSecondary=174,190,218,195
ColorText=236,242,255,255
ColorLabel=174,190,218,195
ColorTextMuted=174,190,218,165

ColorAccent=56,189,248,255
ColorIconPin=56,189,248,255
ColorHover=255,255,255,255
ColorRingBack=255,255,255,36

WaveColorBack=56,189,248,26
WaveColorFront=56,189,248,46
InputBgColor=24,28,40,185
InputBgColorStrong=16,20,30,235
ColorInputText=240,244,255,255
ColorUrgent=235,87,87,255
DockTileFill=255,255,255,14
DockTileHoverFill=255,255,255,28
DockTileEditFill=255,255,255,20
DockBtnHoverFill=255,255,255,24
DockDividerColor=255,255,255,80

; ═══════════════════════════════════════════════════════════════
; Font Settings (Latin & Arabic)
; ═══════════════════════════════════════════════════════════════
FontName=Google Sans Flex
FontBold=Google Sans Flex Black
FontScript=ShoutEase
FontSerif=thmanyah serif display Bold
; Local font bundled at @Resources\Fonts\Tall-Regular.ttf (GDI family: Tall)
FontTall=Tall
FontTallFile=#@#Fonts\Tall-Regular.ttf
; Bundled font families (verified from font metadata)
FontReadex=Readex Pro
FontReadexFile=#@#Fonts\ReadexPro-Regular.ttf
FontReadexBoldFile=#@#Fonts\ReadexPro-Bold.ttf
FontIBM=IBM Plex Sans Arabic
FontIBMFile=#@#Fonts\IBM Plex Sans Arabic Regular.ttf
FontIBMBoldFile=#@#Fonts\IBM Plex Sans Arabic Bold.ttf
FontThmanyah=thmanyah serif display
FontThmanyahFile=#@#Fonts\thmanyahserifdisplay-Regular.otf
FontThmanyahBold=thmanyah serif display Bold
FontThmanyahBoldFile=#@#Fonts\thmanyahserifdisplay-Bold.otf
FontShoutEase=ShoutEase
FontShoutEaseFile=#@#Fonts\ShoutEase.otf
FontUI=#FontReadex#
FontArabic=#FontReadex#
FontArabicBold=#FontReadex#
FontSizeBase=12

; ═══════════════════════════════════════════════════════════════
; Shape & Background Mode Settings
; ═══════════════════════════════════════════════════════════════
CornerRadius=32
StrokeWidth=1
; BlurCorner: Round | RoundSmall | NotRound (preset helper for CornerRadius)
BlurCorner=Round

; BlurType: Wallpaper (frosted blurred wallpaper) | Color (plain fill color only)
BlurType=Wallpaper
; GlassWallpaperHidden: 0 when BlurType=Wallpaper, 1 when BlurType=Color
GlassWallpaperHidden=0
; Screen origin offset for multi-monitor crop alignment (primary monitor = 0,0)
MonitorOriginX=0
MonitorOriginY=0
; UpdateDivider for [MeterGlassBlur] crop refresh (MusicPlayer overrides to 15)
GlassCropDivider=1

; ═══════════════════════════════════════════════════════════════
; Weather API, Location & Offline Prayer Calibration
; ═══════════════════════════════════════════════════════════════
APIKey=
; Auto-managed by SettingsHelper.lua: 1 skips OpenWeatherMap when APIKey is blank (Open-Meteo default fallback)
WeatherOwmDisabled=1
Location=Oued Athmania,DZ
LocationEncoded=Oued%20Athmania,DZ
PrayerCity=Oued Athmania,DZ
PrayerLat=36.2496
PrayerLon=6.2871
PrayerMethod=19
; Prayer times are calculated offline by PrayerTimes.lua & TaskbarStrip.lua
; Per-prayer minute offsets (-30..+30), isolated from theme/glass presets
PrayerOffsetFajr=0
PrayerOffsetDhuhr=0
PrayerOffsetAsr=0
PrayerOffsetMaghrib=0
PrayerOffsetIsha=0
Units=metric
URL=https://api.openweathermap.org/data/2.5/weather?q=#LocationEncoded#&units=#Units#&appid=#APIKey#

; ═══════════════════════════════════════════════════════════════
; Weather Widget Layout & Dimensions
; ═══════════════════════════════════════════════════════════════
Width=424
Height=160
WeatherIconPath=#@#WeatherIcons\

IconX=20
IconY=0
IconWidth=140
IconHeight=140

PinX=24
PinY=128
PinWidth=18
PinHeight=18

TempX=390
TempY=0

LocationX=50
LocationY=128

HighLowX=390
HighLowY=128

FontSizeMain=72
FontSizeSecondary=12
FontSizeSmall=10

UpdateInterval=600
TempSymbol=[\x00B0]
HighLowFormat="LOW: %1[\x00B0]  -  HIGH: %2[\x00B0]"

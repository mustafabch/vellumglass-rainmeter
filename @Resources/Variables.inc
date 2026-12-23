; ═══════════════════════════════════════════════════════════════
; VellumGlass - Centralized Variables Configuration
; ═══════════════════════════════════════════════════════════════

[Variables]

; ═══════════════════════════════════════════════════════════════
; 🧩 Theme Group & Mode
; ═══════════════════════════════════════════════════════════════
ThemeGroup=VellumGlassGroup
ThemeMode=Dark
ActivePreset=None
TargetColorKey=ColorAccentRGB
CurrentTargetRGB=64,0,64

; ═══════════════════════════════════════════════════════════════
; 💾 Custom Preset Slot (Saved via Settings Panel)
; ═══════════════════════════════════════════════════════════════
CustomPresetSaved=0
CustomPresetThemeMode=Dark
CustomPresetBlurType=Wallpaper
CustomPresetBlurCorner=Round
CustomPresetCornerRadius=32
CustomPresetStrokeWidth=1
CustomPresetBgAlpha=26
CustomPresetBlurStrength=50
CustomPresetStrokeAlpha=60
CustomPresetColorAccentRGB=72,209,204
CustomPresetFontUI=Readex Pro
CustomPresetFontArabic=Readex Pro
CustomPresetFontArabicBold=Readex Pro
CustomPresetFontSizeBase=12

; ═══════════════════════════════════════════════════════════════
; 🎨 Base RGB & Alpha Tokens (For Opacity Slider & Dark/Light Mode)
; ═══════════════════════════════════════════════════════════════
ColorBgRGB=204,222,255
ColorSurfaceRGB=204,222,255
ColorStrokeRGB=204,222,255
ColorTextRGB=204,222,255
ColorSubTextRGB=204,222,255
ColorAccentRGB=64,0,64
ColorHoverRGB=255,255,255
ColorRingBackRGB=255,255,255
ColorInputBgRGB=22,26,36
ColorInputTextRGB=255,255,255
ColorUrgentRGB=251,191,36

BgAlpha=26
BlurStrength=50
StrokeAlpha=60
SubTextAlpha=180
RingBackAlpha=30
WaveBackAlpha=20
WaveFrontAlpha=35

; ═══════════════════════════════════════════════════════════════
; 🖌️ Composed RGBA Theme Colors
; ═══════════════════════════════════════════════════════════════
GlassFill=204,222,255,26
GlassStroke=204,222,255,60
ColorBg=204,222,255,26
ColorStroke=204,222,255,60

ColorPrimary=204,222,255,255
ColorSecondary=204,222,255,180
ColorText=204,222,255,255
ColorLabel=204,222,255,180
ColorTextMuted=204,222,255,160

ColorAccent=64,0,64,255
ColorIconPin=64,0,64,255
ColorHover=255,255,255,255
ColorRingBack=255,255,255,30

WaveColorBack=204,222,255,20
WaveColorFront=204,222,255,35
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
; 🔤 Font Settings (Latin & Arabic)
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
; 📐 Shape & Background Mode Settings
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
; 🌐 Weather API & Location Settings
; ═══════════════════════════════════════════════════════════════
APIKey=
Location=Oued Athmania,DZ
PrayerCity=Oued Athmania,DZ
PrayerLat=36.2496
PrayerLon=6.2871
PrayerMethod=19
PrayerURL=https://api.aladhan.com/v1/timings?latitude=#PrayerLat#&longitude=#PrayerLon#&method=#PrayerMethod#
Units=metric
URL=https://api.openweathermap.org/data/2.5/weather?q=#Location#&units=#Units#&appid=#APIKey#

; ═══════════════════════════════════════════════════════════════
; 🌦️ Weather Widget Layout & Dimensions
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

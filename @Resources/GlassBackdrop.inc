; ═══════════════════════════════════════════════════════════════
; Shared VellumGlass V2 Backdrop Module (@Resources\GlassBackdrop.inc)
; Pure-Rainmeter bridge for ClockV2.ini, DockV2.ini, and PrayerTimes.ini.
; Maps Variables.inc theme tokens and renders the frosted-wallpaper
; layer when BlurType=Wallpaper (GlassWallpaperHidden=0).
;
; Requires in host skin [Variables]:
;   Width, Height, BackdropRadius
;   (plus Variables.inc included before this file)
; ═══════════════════════════════════════════════════════════════

[Variables]
BgColor=#ColorBgRGB#
SurfaceColor=#ColorSurfaceRGB#
BorderColor=#ColorStrokeRGB#
BorderAlpha=#StrokeAlpha#
TextColor=#ColorTextRGB#
SubTextColor=#ColorSubTextRGB#
UIStartFont=#FontBold#
ArabicFont=#FontArabic#

[MeterGlassMask]
Meter=Shape
Shape=Rectangle (#StrokeWidth#/2),(#StrokeWidth#/2),(#Width#-#StrokeWidth#),(#Height#-#StrokeWidth#),#BackdropRadius# | Fill Color 255,255,255,255 | StrokeWidth 0
DynamicVariables=1

[MeterGlassBlur]
Meter=Image
ImageName=#@#Wallpaper\blurred.png
X=0
Y=0
W=#Width#
H=#Height#
ImageCrop=(#CURRENTCONFIGX# - #MonitorOriginX#),(#CURRENTCONFIGY# - #MonitorOriginY#),#Width#,#Height#,1
Container=MeterGlassMask
Hidden=#GlassWallpaperHidden#
PreserveAspectRatio=0
DynamicVariables=1
UpdateDivider=#GlassCropDivider#

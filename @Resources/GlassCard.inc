; ═══════════════════════════════════════════════════════════════
; Shared Frosted-Wallpaper Card Module (GlassCard.inc)
; Included inside each glass card skin in place of [MeterBackground].
; Requires: Width, Height, CornerRadius, StrokeWidth, GlassFill,
;           GlassStroke, GlassWallpaperHidden, MonitorOriginX,
;           MonitorOriginY, GlassCropDivider
; ═══════════════════════════════════════════════════════════════

[MeterGlassMask]
Meter=Shape
Shape=Rectangle (#StrokeWidth#/2),(#StrokeWidth#/2),(#Width#-#StrokeWidth#),(#Height#-#StrokeWidth#),#CornerRadius# | Fill Color 255,255,255,255 | StrokeWidth 0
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

[MeterBackground]
Meter=Shape
Shape=Rectangle (#StrokeWidth#/2),(#StrokeWidth#/2),(#Width#-#StrokeWidth#),(#Height#-#StrokeWidth#),#CornerRadius# | Fill Color #GlassFill# | StrokeWidth #StrokeWidth# | Stroke Color #GlassStroke#
Shape2=Rectangle 0,0,#Width#,#Height#,#CornerRadius# | Fill Color 0,0,0,1 | StrokeWidth 0
DynamicVariables=1

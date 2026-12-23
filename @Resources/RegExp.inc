[Variables]
; ═══════════════════════════════════════════════════════════════
; Weather Widget - RegExp Configuration File
; ملف التعبيرات النمطية (RegExp) المحدث لـ Weather Widget
; ═══════════════════════════════════════════════════════════════

; 1. التعبير النمطي للطقس الحالي من OpenWeatherMap (يجلب الإحداثيات والبيانات الحالية)
; الفهرس (StringIndex):
; 1: خط الطول (Longitude)
; 2: خط العرض (Latitude)
; 3: وصف الطقس (Condition/Description)
; 4: درجة الحرارة الحالية كأرقام صحيحة (Current Temp)
; 5: الضغط الجوي (Pressure)
; 6: الرطوبة (Humidity)
; 7: سرعة الرياح كأرقام صحيحة (Wind Speed)
CurrentObservations=(?si)"lon"\s*:\s*(-?\d+(?:\.\d+)?).*?"lat"\s*:\s*(-?\d+(?:\.\d+)?).*?"description"\s*:\s*"([^"]+)".*?"temp"\s*:\s*(-?\d+)(?:\.\d+)?.*?"pressure"\s*:\s*(\d+).*?"humidity"\s*:\s*(\d+).*?"speed"\s*:\s*(-?\d+)(?:\.\d+)?

; 2. التعبير النمطي للتوقعات اليومية من Open-Meteo (يجلب النهاية الصغرى والعظمى لطقس اليوم الفعلي)
; الفهرس (StringIndex):
; 1: درجة الحرارة العظمى لليوم كأرقام صحيحة (Max/High Temp)
; 2: درجة الحرارة الصغرى لليوم كأرقام صحيحة (Min/Low Temp)
ForecastObservations=(?si)"temperature_2m_max"\s*:\s*\[\s*(-?\d+)(?:\.\d+)?\s*\].*?"temperature_2m_min"\s*:\s*\[\s*(-?\d+)(?:\.\d+)?\s*\]
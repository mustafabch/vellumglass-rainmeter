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

; 2. التعبير النمطي الموحّد لـ Open-Meteo (البيانات الحالية + توقعات اليوم بدون مفتاح API)
; الفهرس (StringIndex):
; 1: درجة الحرارة الحالية (temperature_2m)
; 2: الرطوبة الحالية (relative_humidity_2m)
; 3: نهار/ليل (is_day: 1=day, 0=night)
; 4: رمز حالة الطقس WMO (weather_code)
; 5: سرعة الرياح m/s (wind_speed_10m)
; 6: درجة الحرارة العظمى لليوم (temperature_2m_max)
; 7: درجة الحرارة الصغرى لليوم (temperature_2m_min)
ForecastObservations=(?si)"current"\s*:\s*\{[^}]*?"temperature_2m"\s*:\s*(-?\d+)(?:\.\d+)?[^}]*?"relative_humidity_2m"\s*:\s*(\d+)[^}]*?"is_day"\s*:\s*(\d)[^}]*?"weather_code"\s*:\s*(\d+)[^}]*?"wind_speed_10m"\s*:\s*(-?\d+)(?:\.\d+)?.*?"temperature_2m_max"\s*:\s*\[\s*(-?\d+)(?:\.\d+)?\s*\].*?"temperature_2m_min"\s*:\s*\[\s*(-?\d+)(?:\.\d+)?\s*\]
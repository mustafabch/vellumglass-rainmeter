; ═══════════════════════════════════════════════════════════════
; Weather Widget - Measures Configuration File
; ملف إعدادات القياسات المحدث لـ Weather Widget (النظام الهجين)
; ═══════════════════════════════════════════════════════════════

; ───────────────────────────────────────────────────────────────
; [1] المقياس الرئيسي للطقس الحالي (يجلب البيانات الحالية والإحداثيات الجغرافية)
; ───────────────────────────────────────────────────────────────
[MeasureWeatherParent]
Measure=WebParser
URL=https://api.openweathermap.org/data/2.5/weather?q=#LocationEncoded#&units=#Units#&appid=#APIKey#
RegExp=#CurrentObservations#
UpdateRate=#UpdateInterval#
UpdateDivider=1
Disabled=#WeatherOwmDisabled#
DynamicVariables=1
DecimalSeparator=.

; ───────────────────────────────────────────────────────────────
; مقاييس سحب الإحداثيات الجغرافية (تُستخدم لتحديد الموقع بدقة لتوقعات الطقس)
; ───────────────────────────────────────────────────────────────
[MeasureLon]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=1

[MeasureLat]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=2

; ───────────────────────────────────────────────────────────────
; المقاييس الحالية المشتقة من المقياس الرئيسي (OpenWeatherMap)
; ───────────────────────────────────────────────────────────────

; وصف الطقس الحالي (Condition)
[MeasureCondition]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=3

; درجة الحرارة الحالية (Current Temp) - عدد صحيح
[MeasureTemp]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=4

; الضغط الجوي (Pressure)
[MeasurePressure]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=5

; الرطوبة (Humidity)
[MeasureHumidity]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=6

; سرعة الرياح (Wind Speed) - عدد صحيح
[MeasureWindSpeed]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=7

; ───────────────────────────────────────────────────────────────
; [2] المقياس الرئيسي لتوقعات الطقس (يجلب توقعات اليوم الفعلي لدرجات الحرارة العظمى والصغرى)
; يعتمد ديناميكياً على إحداثيات خط الطول والعرض المستخرجة من المقياس الأول
; ───────────────────────────────────────────────────────────────
[MeasureForecastParent]
Measure=WebParser
URL=https://api.open-meteo.com/v1/forecast?latitude=#PrayerLat#&longitude=#PrayerLon#&current=temperature_2m,relative_humidity_2m,is_day,weather_code,wind_speed_10m&daily=temperature_2m_max,temperature_2m_min&wind_speed_unit=ms&timezone=auto&forecast_days=1
RegExp=#ForecastObservations#
UpdateRate=#UpdateInterval#
UpdateDivider=1
DynamicVariables=1
DecimalSeparator=.

; ───────────────────────────────────────────────────────────────
; مقاييس Open-Meteo الحالية والتوقعات اليومية (بديل مجاني بدون API Key)
; ───────────────────────────────────────────────────────────────

[MeasureOmTemp]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=1

[MeasureOmHumidity]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=2

[MeasureOmIsDay]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=3

[MeasureOmCode]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=4

[MeasureOmWind]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=5

; درجة الحرارة العظمى لليوم (Max Temp) - عدد صحيح
[MeasureHighTemp]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=6

; درجة الحرارة الصغرى لليوم (Min Temp) - عدد صحيح
[MeasureLowTemp]
Measure=WebParser
URL=[MeasureForecastParent]
StringIndex=7

; ───────────────────────────────────────────────────────────────
; [3] قياس أيقونة الطقس (يتحكم في تحديد الأيقونات بناءً على حالة الطقس)
; ───────────────────────────────────────────────────────────────
[MeasureIcon]
Measure=WebParser
URL=[MeasureWeatherParent]
StringIndex=3
Substitute="Clear sky":"clear-day","clear sky":"clear-day","few clouds":"partly-cloudy-day","scattered clouds":"cloudy","overcast clouds":"overcast-day","broken clouds":"overcast-day","light rain":"overcast-day-drizzle","moderate rain":"rain","heavy rain":"rain","very heavy rain":"rain","extreme rain":"extreme-day-rain","freezing rain":"overcast-day-sleet","light snow":"snow","moderate snow":"snow","heavy snow":"snow","sleet":"overcast-day-sleet","rain and snow":"overcast-day-sleet","mist":"fog-day","smoke":"smoke","haze":"haze-day","dust":"dust-day","fog":"fog-day","sand":"dust-day","volcanic ash":"smoke","squalls":"dust-wind","tornado":"tornado","drizzle":"drizzle","light drizzle":"drizzle","heavy drizzle":"drizzle","light intensity drizzle rain":"drizzle","drizzle rain":"drizzle","heavy intensity drizzle rain":"drizzle","shower rain and drizzle":"drizzle","heavy shower rain and drizzle":"drizzle","shower drizzle":"drizzle"," ":"not-available"
-- ═══════════════════════════════════════════════════════════════
-- VellumGlass - Dual-Source Weather & Offline Cache Controller (Lua)
-- Provider priority:
--   1. OpenWeatherMap (only when APIKey is non-empty and live value valid)
--   2. Open-Meteo (keyless default fallback: current + daily high/low)
--   3. WeatherCache.inc (read/display fallback; never mutates parser URL)
-- ═══════════════════════════════════════════════════════════════

local lastSavedKey = nil

-- Verified WMO weather code -> { dayIcon, nightIcon, condition }
-- Every icon name is verified to exist in @Resources/WeatherIcons/<name>.png
local WMO_MAP = {
    [0]  = { 'clear-day',               'clear-night',               'Clear sky' },
    [1]  = { 'partly-cloudy-day',       'partly-cloudy-night',       'Mainly clear' },
    [2]  = { 'partly-cloudy-day',       'partly-cloudy-night',       'Partly cloudy' },
    [3]  = { 'overcast-day',            'overcast-night',            'Overcast' },
    [45] = { 'fog-day',                 'fog-night',                 'Fog' },
    [48] = { 'fog-day',                 'fog-night',                 'Rime fog' },
    [51] = { 'drizzle',                 'drizzle',                   'Light drizzle' },
    [53] = { 'drizzle',                 'drizzle',                   'Drizzle' },
    [55] = { 'drizzle',                 'drizzle',                   'Dense drizzle' },
    [56] = { 'overcast-day-sleet',      'overcast-night-sleet',      'Freezing drizzle' },
    [57] = { 'overcast-day-sleet',      'overcast-night-sleet',      'Heavy freezing drizzle' },
    [61] = { 'rain',                    'rain',                      'Light rain' },
    [63] = { 'rain',                    'rain',                      'Rain' },
    [65] = { 'extreme-day-rain',        'extreme-night-rain',        'Heavy rain' },
    [66] = { 'overcast-day-sleet',      'overcast-night-sleet',      'Freezing rain' },
    [67] = { 'overcast-day-sleet',      'overcast-night-sleet',      'Heavy freezing rain' },
    [71] = { 'snow',                    'snow',                      'Light snow' },
    [73] = { 'snow',                    'snow',                      'Snow' },
    [75] = { 'snow',                    'snow',                      'Heavy snow' },
    [77] = { 'snow',                    'snow',                      'Snow grains' },
    [80] = { 'partly-cloudy-day-rain',  'partly-cloudy-night-rain',  'Light rain showers' },
    [81] = { 'rain',                    'rain',                      'Rain showers' },
    [82] = { 'extreme-day-rain',        'extreme-night-rain',        'Heavy rain showers' },
    [85] = { 'partly-cloudy-day-snow',  'partly-cloudy-night-snow',  'Light snow showers' },
    [86] = { 'snow',                    'snow',                      'Heavy snow showers' },
    [95] = { 'thunderstorms-day',       'thunderstorms-night',       'Thunderstorm' },
    [96] = { 'thunderstorms-day-rain',  'thunderstorms-night-rain',  'Thunderstorm with hail' },
    [99] = { 'thunderstorms-day-rain',  'thunderstorms-night-rain',  'Severe thunderstorm' }
}

local function cacheFilePath()
    return SKIN:ReplaceVariables('#CURRENTPATH#WeatherCache.inc')
end

local function trim(s)
    if not s then return '' end
    return string.gsub(tostring(s), '^%s*(.-)%s*$', '%1')
end

local function isValidNumber(s)
    return s ~= '' and string.match(s, '^-?%d+%.?%d*$') ~= nil
end

local function resolveWmo(codeStr, isDayStr)
    local code = tonumber(codeStr)
    local entry = code and WMO_MAP[code] or nil
    if not entry then
        return 'not-available', ''
    end
    local isDay = (trim(isDayStr) ~= '0')
    return isDay and entry[1] or entry[2], entry[3]
end

local function resolveIconDir()
    local iconPath = trim(SKIN:ReplaceVariables('#WeatherIconPath#'))
    if iconPath == '' or string.find(iconPath, '#WeatherIconPath#', 1, true) then
        iconPath = SKIN:ReplaceVariables('#@#WeatherIcons\\')
    end
    if iconPath ~= '' and string.sub(iconPath, -1) ~= '\\' and string.sub(iconPath, -1) ~= '/' then
        iconPath = iconPath .. '\\'
    end
    return iconPath
end

local function resolveIconFile(iconName)
    local iconPath = resolveIconDir()
    local name = trim(iconName)
    if name == '' then name = 'not-available' end
    local iconFile = iconPath .. name .. '.png'
    local f = io.open(iconFile, 'rb')
    if f then
        f:close()
        return iconFile
    end
    return iconPath .. 'not-available.png'
end

local function getTempSymbol()
    local sym = SKIN:ReplaceVariables('#TempSymbol#')
    if sym == '' or string.find(sym, '#TempSymbol#', 1, true) then
        return '°'
    end
    return sym
end

local function readCache()
    local cTemp   = trim(SKIN:GetVariable('CachedTemp', '--'))
    local cHigh   = trim(SKIN:GetVariable('CachedHigh', '--'))
    local cLow    = trim(SKIN:GetVariable('CachedLow', '--'))
    local cIcon   = trim(SKIN:GetVariable('CachedIcon', 'not-available'))
    local cCond   = trim(SKIN:GetVariable('CachedCondition', ''))
    local cHum    = trim(SKIN:GetVariable('CachedHumidity', '--'))
    local cWind   = trim(SKIN:GetVariable('CachedWind', '--'))
    local cSource = trim(SKIN:GetVariable('CachedSource', 'cache'))
    if cTemp == '' then cTemp = '--' end
    if cHigh == '' then cHigh = '--' end
    if cLow == '' then cLow = '--' end
    if cIcon == '' then cIcon = 'not-available' end
    if cHum == '' then cHum = '--' end
    if cWind == '' then cWind = '--' end
    if cSource == '' then cSource = 'cache' end
    return cTemp, cHigh, cLow, cIcon, cCond, cHum, cWind, cSource
end

local function applyDisplay(temp, high, low, icon, condition, humidity, wind, source)
    local iconFile = resolveIconFile(icon)
    local tempSym = getTempSymbol()
    local srcLabel = (source == 'owm') and 'OpenWeatherMap' or ((source == 'open-meteo') and 'Open-Meteo' or 'Offline Cache')
    local hiLoLine = string.format('LOW: %s%s  ·  HIGH: %s%s', low, tempSym, high, tempSym)
    local metaLine = string.format('HUMIDITY: %s%%  |  WIND: %s m/s', humidity, wind)
    local tipCond = (condition ~= '') and (condition .. '\n') or ''
    local tip = string.format('%s%s\n%s\nSource: %s', tipCond, hiLoLine, metaLine, srcLabel)

    SKIN:Bang('!SetOption', 'MeterTempBig', 'Text', temp .. tempSym)
    SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'ImageName', iconFile)
    SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'ToolTipText', tip)
    SKIN:Bang('!SetOption', 'MeterHighLowLabel', 'Text', hiLoLine)
    SKIN:Bang('!SetOption', 'MeterWeatherMeta', 'Text', metaLine)
    SKIN:Bang('!SetOption', 'MeterConditionText', 'Text', condition)
    SKIN:Bang('!SetOption', 'MeterHumidityText', 'Text', 'Humidity: ' .. humidity .. '%')
    SKIN:Bang('!UpdateMeter', 'MeterTempBig')
    SKIN:Bang('!UpdateMeter', 'MeterWeatherIcon')
    SKIN:Bang('!UpdateMeter', 'MeterHighLowLabel')
    SKIN:Bang('!UpdateMeter', 'MeterWeatherMeta')
    SKIN:Bang('!UpdateMeter', 'MeterConditionText')
    SKIN:Bang('!UpdateMeter', 'MeterHumidityText')
    SKIN:Bang('!Redraw')
end

local function writeCache(temp, high, low, icon, condition, humidity, wind, source)
    local key = string.format('%s|%s|%s|%s|%s|%s|%s|%s', temp, high, low, icon, condition, humidity, wind, source)
    if key == lastSavedKey then return end
    lastSavedKey = key
    local cf = cacheFilePath()
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedTemp', temp, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedHigh', high, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedLow', low, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedIcon', icon, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedCondition', condition, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedHumidity', humidity, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedWind', wind, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedSource', source, cf)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'CachedUpdated', os.date('%Y-%m-%d %H:%M'), cf)
end

local function readMeasure(name)
    local m = SKIN:GetMeasure(name)
    return trim(m and m:GetStringValue() or '')
end

function Initialize()
    lastSavedKey = nil
    local cTemp, cHigh, cLow, cIcon, cCond, cHum, cWind, cSource = readCache()
    applyDisplay(cTemp, cHigh, cLow, cIcon, cCond, cHum, cWind, cSource)
end

function Update()
    local apiKey = trim(SKIN:GetVariable('APIKey', ''))
    local _, cHigh, cLow = readCache()

    -- Read daily high/low from keyless Open-Meteo parser (shared by both modes)
    local omHigh = readMeasure('MeasureHighTemp')
    local omLow  = readMeasure('MeasureLowTemp')
    local bestHigh = isValidNumber(omHigh) and omHigh or cHigh
    local bestLow  = isValidNumber(omLow) and omLow or cLow

    -- 1. OpenWeatherMap (only when APIKey is configured and returns valid data)
    if apiKey ~= '' then
        local owmTemp = readMeasure('MeasureTemp')
        if isValidNumber(owmTemp) then
            local owmIcon = readMeasure('MeasureIcon')
            if owmIcon == '' then owmIcon = 'not-available' end
            local owmCond = readMeasure('MeasureCondition')
            local owmHum  = readMeasure('MeasureHumidity')
            local owmWind = readMeasure('MeasureWindSpeed')
            if not isValidNumber(owmHum) then owmHum = '--' end
            if not isValidNumber(owmWind) then owmWind = '--' end
            writeCache(owmTemp, bestHigh, bestLow, owmIcon, owmCond, owmHum, owmWind, 'owm')
            applyDisplay(owmTemp, bestHigh, bestLow, owmIcon, owmCond, owmHum, owmWind, 'owm')
            return 'owm'
        end
    end

    -- 2. Open-Meteo keyless default fallback (current + daily high/low)
    local omTemp = readMeasure('MeasureOmTemp')
    if isValidNumber(omTemp) then
        local omHum   = readMeasure('MeasureOmHumidity')
        local omIsDay = readMeasure('MeasureOmIsDay')
        local omCode  = readMeasure('MeasureOmCode')
        local omWind  = readMeasure('MeasureOmWind')
        local omIcon, omCond = resolveWmo(omCode, omIsDay)
        if not isValidNumber(omHum) then omHum = '--' end
        if not isValidNumber(omWind) then omWind = '--' end
        writeCache(omTemp, bestHigh, bestLow, omIcon, omCond, omHum, omWind, 'open-meteo')
        applyDisplay(omTemp, bestHigh, bestLow, omIcon, omCond, omHum, omWind, 'open-meteo')
        return 'open-meteo'
    end

    -- 3. Offline / unreachable: serve last-known-good cache without mutating URLs
    local cTemp, cachedHi, cachedLo, cIcon, cCond, cHum, cWind = readCache()
    applyDisplay(cTemp, cachedHi, cachedLo, cIcon, cCond, cHum, cWind, 'cache')
    return 'cache'
end

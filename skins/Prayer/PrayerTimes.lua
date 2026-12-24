-- ═══════════════════════════════════════════════════════════════
-- PrayerTimes.lua
-- Offline astronomical Islamic prayer-time calculator for Rainmeter
-- Algorithm: PrayTimes.org / NOAA solar position equations
-- Supports methods: 19 (Algeria), 3 (MWL), 4 (Makkah), 5 (Egypt)
-- Zero network requests, instant on load, near-0% CPU.
-- ═══════════════════════════════════════════════════════════════

local lastDateKey = nil
local lastNextKey = nil

-- Method parameters: { fajrAngle, ishaAngle, ishaMinAfterMaghrib }
local METHODS = {
    [19] = { 18.0, 17.0, nil },   -- Ministry of Religious Affairs & Wakfs, Algeria
    [3]  = { 18.0, 17.0, nil },   -- Muslim World League (MWL)
    [4]  = { 18.5, nil,  90  },   -- Umm al-Qura University, Makkah
    [5]  = { 19.5, 17.5, nil }    -- Egyptian General Authority of Survey
}

local function dtr(deg) return deg * math.pi / 180.0 end
local function rtd(rad) return rad * 180.0 / math.pi end

local function fixAngle(a)
    return a - 360.0 * math.floor(a / 360.0)
end

local function fixHour(a)
    return a - 24.0 * math.floor(a / 24.0)
end

local function julianDate(year, month, day)
    local y, m = year, month
    if m <= 2 then
        y = y - 1
        m = m + 12
    end
    local A = math.floor(y / 100)
    local B = 2 - A + math.floor(A / 4)
    return math.floor(365.25 * (y + 4716)) + math.floor(30.6001 * (m + 1)) + day + B - 1524.5
end

local function sunPosition(jd)
    local D = jd - 2451545.0
    local g = fixAngle(357.529 + 0.98560028 * D)
    local q = fixAngle(280.459 + 0.98564736 * D)
    local L = fixAngle(q + 1.915 * math.sin(dtr(g)) + 0.020 * math.sin(dtr(2 * g)))
    local e = 23.439 - 0.00000036 * D
    local RA = rtd(math.atan2(math.cos(dtr(e)) * math.sin(dtr(L)), math.cos(dtr(L)))) / 15.0
    local eqt = q / 15.0 - fixHour(RA)
    local decl = rtd(math.asin(math.sin(dtr(e)) * math.sin(dtr(L))))
    return decl, eqt
end

local function midDay(jd, t)
    local _, eqt = sunPosition(jd + t)
    return fixHour(12.0 - eqt)
end

local function sunAngleTime(jd, lat, angle, t, ccw)
    local decl = sunPosition(jd + t)
    local noon = midDay(jd, t)
    local num = -math.sin(dtr(angle)) - math.sin(dtr(decl)) * math.sin(dtr(lat))
    local den = math.cos(dtr(decl)) * math.cos(dtr(lat))
    local val = num / den
    if val < -1 then val = -1 elseif val > 1 then val = 1 end
    local x = rtd(math.acos(val)) / 15.0
    if ccw then return noon - x else return noon + x end
end

local function asrTime(jd, lat, factor, t)
    local decl = sunPosition(jd + t)
    local angle = -rtd(math.atan(1.0 / (factor + math.tan(dtr(math.abs(lat - decl))))))
    return sunAngleTime(jd, lat, angle, t, false)
end

local function localTimezoneOffsetHours()
    local now = os.time()
    local utc = os.date('!*t', now)
    local loc = os.date('*t', now)
    utc.isdst = false
    local diff = os.difftime(os.time(loc), os.time(utc))
    if loc.isdst then
        diff = diff + 3600
    end
    return diff / 3600.0
end

local function toMinutes(h)
    local hf = fixHour(h + 0.5 / 60.0)
    local hh = math.floor(hf)
    local mm = math.floor((hf - hh) * 60.0)
    return hh * 60 + mm
end

local function formatMinutes(totalMin)
    local m = totalMin % 1440
    return string.format('%02d:%02d', math.floor(m / 60), m % 60)
end

local function computePrayerMinutes(year, month, day, lat, lon, tz, methodId)
    local params = METHODS[methodId] or METHODS[19]
    local fajrAngle, ishaAngle, ishaMin = params[1], params[2], params[3]

    local jd = julianDate(year, month, day) - lon / (15.0 * 24.0)
    local off = tz - lon / 15.0

    local fajr    = sunAngleTime(jd, lat, fajrAngle, 5.0 / 24.0, true) + off
    local dhuhr   = midDay(jd, 12.0 / 24.0) + off
    local asr     = asrTime(jd, lat, 1.0, 13.0 / 24.0) + off
    local maghrib = sunAngleTime(jd, lat, 0.833, 18.0 / 24.0, false) + off
    local isha
    if ishaMin then
        isha = maghrib + ishaMin / 60.0
    else
        isha = sunAngleTime(jd, lat, ishaAngle, 18.0 / 24.0, false) + off
    end

    return {
        Fajr    = toMinutes(fajr),
        Dhuhr   = toMinutes(dhuhr),
        Asr     = toMinutes(asr),
        Maghrib = toMinutes(maghrib),
        Isha    = toMinutes(isha)
    }
end

local ORDER = { 'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha' }
local cachedTimes = nil

local function clampOffset(v)
    local n = math.floor((tonumber(v) or 0) + 0.5)
    if n < -30 then return -30 end
    if n > 30 then return 30 end
    return n
end

local function readOffsets()
    return {
        Fajr    = clampOffset(SKIN:GetVariable('PrayerOffsetFajr', '0')),
        Dhuhr   = clampOffset(SKIN:GetVariable('PrayerOffsetDhuhr', '0')),
        Asr     = clampOffset(SKIN:GetVariable('PrayerOffsetAsr', '0')),
        Maghrib = clampOffset(SKIN:GetVariable('PrayerOffsetMaghrib', '0')),
        Isha    = clampOffset(SKIN:GetVariable('PrayerOffsetIsha', '0'))
    }
end

function Initialize()
    lastDateKey = nil
    lastNextKey = nil
    cachedTimes = nil
end

function Update()
    local now = os.date('*t')
    local lat = tonumber(SKIN:GetVariable('PrayerLat', '36.2496')) or 36.2496
    local lon = tonumber(SKIN:GetVariable('PrayerLon', '6.2871')) or 6.2871
    local methodId = tonumber(SKIN:GetVariable('PrayerMethod', '19')) or 19
    local offsets = readOffsets()
    local dateKey = string.format(
        '%04d-%02d-%02d|%.4f|%.4f|%d|%d,%d,%d,%d,%d',
        now.year, now.month, now.day, lat, lon, methodId,
        offsets.Fajr, offsets.Dhuhr, offsets.Asr, offsets.Maghrib, offsets.Isha
    )

    local changed = false

    if dateKey ~= lastDateKey or not cachedTimes then
        lastDateKey = dateKey
        local tz = localTimezoneOffsetHours()
        cachedTimes = computePrayerMinutes(now.year, now.month, now.day, lat, lon, tz, methodId)
        for _, name in ipairs(ORDER) do
            cachedTimes[name] = (cachedTimes[name] + offsets[name]) % 1440
        end

        for _, name in ipairs(ORDER) do
            SKIN:Bang('!SetOption', 'Meter' .. name .. 'Time', 'Text', formatMinutes(cachedTimes[name]))
            SKIN:Bang('!UpdateMeter', 'Meter' .. name .. 'Time')
        end
        changed = true
    end

    -- Highlight the next upcoming prayer in #ColorAccent#
    local nowMin = now.hour * 60 + now.min
    local nextName = 'Fajr'
    for _, name in ipairs(ORDER) do
        if cachedTimes[name] > nowMin then
            nextName = name
            break
        end
    end

    if nextName ~= lastNextKey or changed then
        lastNextKey = nextName
        local accentColor = SKIN:ReplaceVariables('#ColorAccent#')
        local primaryColor = SKIN:ReplaceVariables('#ColorPrimary#')
        local secondaryColor = SKIN:ReplaceVariables('#ColorSecondary#')
        for _, name in ipairs(ORDER) do
            local isNext = (name == nextName)
            SKIN:Bang('!SetOption', 'Meter' .. name .. 'Time', 'FontColor', isNext and accentColor or primaryColor)
            SKIN:Bang('!SetOption', 'Meter' .. name .. 'Label', 'FontColor', isNext and accentColor or secondaryColor)
            SKIN:Bang('!UpdateMeter', 'Meter' .. name .. 'Time')
            SKIN:Bang('!UpdateMeter', 'Meter' .. name .. 'Label')
        end
        changed = true
    end

    if changed then
        SKIN:Bang('!Redraw')
    end
    return nextName
end

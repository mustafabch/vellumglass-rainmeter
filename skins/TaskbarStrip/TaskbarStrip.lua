-- ═══════════════════════════════════════════════════════════════
-- TaskbarStrip.lua
-- Dynamic layout, topmost guard, offline prayer countdown (last 15m),
-- and active media player detection for TaskbarStrip.ini.
-- Prayer math matches Prayer/PrayerTimes.lua (NOAA / PrayTimes.org).
-- ═══════════════════════════════════════════════════════════════

-- Method parameters: { fajrAngle, ishaAngle, ishaMinAfterMaghrib }
local METHODS = {
    [19] = { 18.0, 17.0, nil },   -- Ministry of Religious Affairs & Wakfs, Algeria
    [3]  = { 18.0, 17.0, nil },   -- Muslim World League (MWL)
    [4]  = { 18.5, nil,  90  },   -- Umm al-Qura University, Makkah
    [5]  = { 19.5, 17.5, nil }    -- Egyptian General Authority of Survey
}

local ORDER = { 'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha' }

-- Approximate pixel width for static UTF-16LE Arabic meters at FontSize=9.5 (Readex Pro bold style)
local ARABIC_WIDTHS = {
    Fajr    = 98,
    Dhuhr   = 96,
    Asr     = 98,
    Maghrib = 106,
    Isha    = 102
}

-- Layout geometry (Height = 40px, centered inside 48px Windows 11 taskbar)
local PAD_X = 12
local DIV_GAP = 9          -- gap on each side of the 1px vertical divider
local WEATHER_ICON_W = 24
local WEATHER_GAP = 5
local SYS_ICON_W = 14
local SYS_ICON_GAP = 4
local CPU_TEXT_W = 32
local RAM_TEXT_W = 30
local SYS_MID_GAP = 6
local PREV_W = 16
local PLAY_W = 18
local NEXT_W = 16
local MEDIA_GAP = 8
local DOT_W = 6
local PRAYER_GAP = 4
local COUNTDOWN_W = 50

-- Cached state to minimize redraws
local cachedDateKey = nil
local cachedToday = nil
local cachedTomorrowFajr = nil
local lastLayoutKey = nil
local lastPrayerText = nil
local lastPrayerUrgent = nil
local lastMediaPlaying = nil
local lastTempEmpty = nil
local probeTick = 0
local isMediaPlaying = false

-- ───────────────────────────────────────────────────────────────
-- Astronomical Prayer Time Math (exact match with PrayerTimes.lua)
-- ───────────────────────────────────────────────────────────────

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

local function getNextPrayerCountdown(now)
    local lat = tonumber(SKIN:GetVariable('PrayerLat', '36.2496')) or 36.2496
    local lon = tonumber(SKIN:GetVariable('PrayerLon', '6.2871')) or 6.2871
    local methodId = tonumber(SKIN:GetVariable('PrayerMethod', '19')) or 19
    local dateKey = string.format('%04d-%02d-%02d|%.4f|%.4f|%d', now.year, now.month, now.day, lat, lon, methodId)

    if dateKey ~= cachedDateKey or not cachedToday then
        cachedDateKey = dateKey
        local tz = localTimezoneOffsetHours()
        cachedToday = computePrayerMinutes(now.year, now.month, now.day, lat, lon, tz, methodId)
        local tmr = os.date('*t', os.time({ year = now.year, month = now.month, day = now.day, hour = 12 }) + 86400)
        cachedTomorrowFajr = computePrayerMinutes(tmr.year, tmr.month, tmr.day, lat, lon, tz, methodId).Fajr
    end

    local nowSec = now.hour * 3600 + now.min * 60 + now.sec
    local nextName = nil
    local diffSec = nil

    for _, name in ipairs(ORDER) do
        local pSec = cachedToday[name] * 60
        if pSec > nowSec then
            nextName = name
            diffSec = pSec - nowSec
            break
        end
    end

    if not nextName then
        nextName = 'Fajr'
        diffSec = (1440 + cachedTomorrowFajr) * 60 - nowSec
    end

    return nextName, diffSec
end

-- ───────────────────────────────────────────────────────────────
-- Media Player Detection (auto-locks onto active player)
-- ───────────────────────────────────────────────────────────────

local function switchMediaPlayer(id)
    SKIN:Bang('!SetVariable', 'PlayerId', tostring(id))
    SKIN:Bang('!UpdateMeasure', 'MeasureMediaState')
    SKIN:Bang('!UpdateMeasure', 'MeasureMediaTitle')
    SKIN:Bang('!UpdateMeasure', 'MeasureMediaArtist')
end

local function checkMediaState()
    local mediaMeasure = SKIN:GetMeasure('MeasureMediaState')
    local currentId = SKIN:GetVariable('PlayerId', '0')
    local rawList = SKIN:ReplaceVariables('[&MeasureMediaState:GetPlayerIds()]')

    local ids = {}
    local currentIndex = nil
    if rawList and not string.find(rawList, 'GetPlayerIds', 1, true) then
        for line in string.gmatch(rawList, '[^\r\n]+') do
            local id = string.match(line, '(%d+)')
            if id then
                table.insert(ids, id)
                if id == currentId then
                    currentIndex = #ids
                end
            end
        end
    end

    if #ids == 0 then
        if currentId ~= '0' then
            switchMediaPlayer('0')
        end
        return false, false, ''
    end

    if not currentIndex then
        switchMediaPlayer(ids[1])
        currentId = ids[1]
        currentIndex = 1
    end

    local state = mediaMeasure and mediaMeasure:GetValue() or 0

    -- If current player is idle (0) and other players exist, cycle once every 2s to find an active one
    if state == 0 and #ids > 1 then
        probeTick = probeTick + 1
        if probeTick >= 2 then
            probeTick = 0
            local nextIdx = (currentIndex % #ids) + 1
            switchMediaPlayer(ids[nextIdx])
            state = mediaMeasure and mediaMeasure:GetValue() or 0
        end
    else
        probeTick = 0
    end

    local active = (state == 1 or state == 2)
    local playing = (state == 1)
    return active, playing
end

-- ───────────────────────────────────────────────────────────────
-- Meter Positioning & Redraw Helpers
-- ───────────────────────────────────────────────────────────────

local function setVisible(meterName, visible)
    SKIN:Bang(visible and '!ShowMeter' or '!HideMeter', meterName)
end

local function estimateTempWidth()
    local tempM = SKIN:GetMeasure('MeasureTemp')
    local val = tempM and tempM:GetStringValue() or '--'
    local len = string.len(val)
    if len < 1 then len = 2 end
    -- Rounded compact width: 1 digit -> 20, 2 digits -> 27, 3 chars (-12) -> 35
    return math.max(20, math.min(42, len * 7 + 13))
end

local function applyLayout(showPrayer, prayerName, showMedia, tempW)
    local x = PAD_X

    -- Segment 1: Weather (always visible)
    SKIN:Bang('!SetOption', 'MeterWeatherIcon', 'X', x)
    x = x + WEATHER_ICON_W + WEATHER_GAP
    SKIN:Bang('!SetOption', 'MeterTemp', 'X', x)
    x = x + tempW

    -- Segment 2: Prayer Countdown (only last 15 minutes before next prayer)
    if showPrayer then
        x = x + DIV_GAP
        SKIN:Bang('!SetOption', 'MeterDivPrayer', 'X', x)
        x = x + 1 + DIV_GAP
        setVisible('MeterDivPrayer', true)

        SKIN:Bang('!SetOption', 'MeterPrayerDot', 'X', x)
        x = x + DOT_W + PRAYER_GAP
        setVisible('MeterPrayerDot', true)

        local nameW = ARABIC_WIDTHS[prayerName] or 44
        for _, key in ipairs(ORDER) do
            local mName = 'MeterPrayer' .. key
            if key == prayerName then
                SKIN:Bang('!SetOption', mName, 'X', x)
                setVisible(mName, true)
            else
                setVisible(mName, false)
            end
        end
        x = x + nameW + PRAYER_GAP

        SKIN:Bang('!SetOption', 'MeterPrayerCountdown', 'X', x)
        x = x + COUNTDOWN_W
        setVisible('MeterPrayerCountdown', true)
    else
        setVisible('MeterDivPrayer', false)
        setVisible('MeterPrayerDot', false)
        for _, key in ipairs(ORDER) do
            setVisible('MeterPrayer' .. key, false)
        end
        setVisible('MeterPrayerCountdown', false)
    end

    -- Segment 3: Compact CPU / RAM (always visible)
    x = x + DIV_GAP
    SKIN:Bang('!SetOption', 'MeterDivSys', 'X', x)
    x = x + 1 + DIV_GAP

    SKIN:Bang('!SetOption', 'MeterCPUIcon', 'X', x)
    x = x + SYS_ICON_W + SYS_ICON_GAP
    SKIN:Bang('!SetOption', 'MeterCPU', 'X', x)
    x = x + CPU_TEXT_W + SYS_MID_GAP

    SKIN:Bang('!SetOption', 'MeterRAMIcon', 'X', x)
    x = x + SYS_ICON_W + SYS_ICON_GAP
    SKIN:Bang('!SetOption', 'MeterRAM', 'X', x)
    x = x + RAM_TEXT_W

    -- Segment 4: Mini Media Controls (only when active media player exists)
    if showMedia then
        x = x + DIV_GAP
        SKIN:Bang('!SetOption', 'MeterDivMedia', 'X', x)
        x = x + 1 + DIV_GAP
        setVisible('MeterDivMedia', true)

        SKIN:Bang('!SetOption', 'MeterPrev', 'X', x)
        x = x + PREV_W + MEDIA_GAP
        setVisible('MeterPrev', true)

        SKIN:Bang('!SetOption', 'MeterPlay', 'X', x)
        x = x + PLAY_W + MEDIA_GAP
        setVisible('MeterPlay', true)

        SKIN:Bang('!SetOption', 'MeterNext', 'X', x)
        x = x + NEXT_W
        setVisible('MeterNext', true)
    else
        setVisible('MeterDivMedia', false)
        setVisible('MeterPrev', false)
        setVisible('MeterPlay', false)
        setVisible('MeterNext', false)
    end

    local totalW = x + PAD_X
    local height = tonumber(SKIN:GetVariable('Height', '40')) or 40

    SKIN:Bang('!SetVariable', 'BarW', tostring(totalW))
    SKIN:Bang('!SetOption', 'MeterBG', 'Shape',
        string.format('Rectangle 0,0,%d,%d,0 | Fill Color 0,0,0,0 | StrokeWidth 0',
            totalW, height))

    SKIN:Bang('!UpdateMeter', '*')
end

function RefreshPlayTint()
    local tint = isMediaPlaying and '#ColorAccent#' or '#ColorText#'
    SKIN:Bang('!SetOption', 'MeterPlay', 'ImageTint', tint)
    SKIN:Bang('!UpdateMeter', 'MeterPlay')
    SKIN:Bang('!Redraw')
end

-- ───────────────────────────────────────────────────────────────
-- Rainmeter Lifecycle
-- ───────────────────────────────────────────────────────────────

function Initialize()
    cachedDateKey = nil
    cachedToday = nil
    cachedTomorrowFajr = nil
    lastLayoutKey = nil
    lastPrayerText = nil
    lastPrayerUrgent = nil
    lastMediaPlaying = nil
    lastTempEmpty = nil
    probeTick = 0
    SKIN:Bang('!KeepOnScreen', '0')
    SKIN:Bang('!ZPos', '2')
end

function Update()
    local dirty = false
    local now = os.date('*t')

    -- 1. Prayer countdown (visible ONLY during last 15 minutes = 900 seconds)
    local nextName, diffSec = getNextPrayerCountdown(now)
    local testMode = (SKIN:GetVariable('PrayerTestMode', '0') == '1')
    local showPrayer = (diffSec > 0 and diffSec <= 900)
    if testMode and not showPrayer then
        showPrayer = true
        diffSec = 900 - (os.time() % 900)
    end

    -- 2. Media controls (visible ONLY when a media player is active: playing or paused)
    local showMedia, mediaPlaying = checkMediaState()
    isMediaPlaying = mediaPlaying

    -- 3. Weather temp slot width & placeholder while loading
    local tempM = SKIN:GetMeasure('MeasureTemp')
    local tempVal = tempM and tempM:GetStringValue() or ''
    local tempEmpty = (tempVal == '')
    if tempEmpty ~= lastTempEmpty then
        lastTempEmpty = tempEmpty
        SKIN:Bang('!SetOption', 'MeterTemp', 'Text', tempEmpty and '--#TempSymbol#' or '%1#TempSymbol#')
        SKIN:Bang('!UpdateMeter', 'MeterTemp')
        dirty = true
    end
    local tempW = estimateTempWidth()

    -- 4. Update dynamic layout if visibility, prayer name, or temp width changed
    local layoutKey = string.format('%s|%s|%s|%d',
        tostring(showPrayer), showPrayer and nextName or '-', tostring(showMedia), tempW)
    if layoutKey ~= lastLayoutKey then
        lastLayoutKey = layoutKey
        applyLayout(showPrayer, nextName, showMedia, tempW)
        dirty = true
    end

    -- 5. Update prayer text & color
    if showPrayer then
        local countdownText = string.format(': %02d:%02d', math.floor(diffSec / 60), diffSec % 60)
        local urgent = (diffSec <= 300)
        local activeMeter = 'MeterPrayer' .. nextName
        if countdownText ~= lastPrayerText or dirty then
            lastPrayerText = countdownText
            SKIN:Bang('!SetOption', 'MeterPrayerCountdown', 'Text', countdownText)
            SKIN:Bang('!UpdateMeter', 'MeterPrayerCountdown')
            dirty = true
        end
        if urgent ~= lastPrayerUrgent or dirty then
            lastPrayerUrgent = urgent
            local pColor = SKIN:ReplaceVariables(urgent and '#ColorUrgent#' or '#ColorAccent#')
            SKIN:Bang('!SetOption', 'MeterPrayerDot', 'Shape', 'Ellipse 3,3,3,3 | Fill Color ' .. pColor .. ' | StrokeWidth 0')
            SKIN:Bang('!SetOption', activeMeter, 'FontColor', pColor)
            SKIN:Bang('!SetOption', 'MeterPrayerCountdown', 'FontColor', pColor)
            SKIN:Bang('!UpdateMeter', 'MeterPrayerDot')
            SKIN:Bang('!UpdateMeter', activeMeter)
            SKIN:Bang('!UpdateMeter', 'MeterPrayerCountdown')
            dirty = true
        end
    else
        lastPrayerText = nil
        lastPrayerUrgent = nil
    end

    -- 6. Update media Play/Pause icon
    if showMedia then
        if mediaPlaying ~= lastMediaPlaying or dirty then
            lastMediaPlaying = mediaPlaying
            local iconFile = mediaPlaying and '#IconPath#pause.png' or '#IconPath#play.png'
            local tint = mediaPlaying and '#ColorAccent#' or '#ColorText#'
            SKIN:Bang('!SetOption', 'MeterPlay', 'ImageName', iconFile)
            SKIN:Bang('!SetOption', 'MeterPlay', 'ImageTint', tint)
            SKIN:Bang('!UpdateMeter', 'MeterPlay')
            dirty = true
        end
    else
        lastMediaPlaying = nil
    end

    if dirty then
        SKIN:Bang('!Redraw')
    end
    return layoutKey
end

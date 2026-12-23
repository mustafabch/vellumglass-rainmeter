-- ═══════════════════════════════════════════════════════════════
-- ClockV2Days.lua
-- Updates the native SVG image meter with the current weekday and accent.
-- Computes Hijri day/month/year and passes numeric indices to Rainmeter
-- variables (avoiding Lua CP_ACP Arabic mojibake).
-- ═══════════════════════════════════════════════════════════════

local lastDayNum = nil
local lastDateKey = nil
local lastAccentColor = nil

-- Map os.date('*t').wday (1=Sun..7=Sat) -> day1=Sat..day7=Fri
local WDAY_TO_FILE = {
    [1] = 2, -- Sunday    -> day2.svg
    [2] = 3, -- Monday    -> day3.svg
    [3] = 4, -- Tuesday   -> day4.svg
    [4] = 5, -- Wednesday -> day5.svg
    [5] = 6, -- Thursday  -> day6.svg
    [6] = 7, -- Friday    -> day7.svg
    [7] = 1  -- Saturday  -> day1.svg
}

-- Kuwaiti / Umm al-Qura tabular Hijri conversion from Gregorian (y, m, d)
local function gregorianToHijri(year, month, day)
    local m = month
    local y = year
    if m < 3 then
        y = y - 1
        m = m + 12
    end
    local a = math.floor(y / 100)
    local b = 2 - a + math.floor(a / 4)
    if y < 1583 then b = 0 end
    if y == 1582 then
        if m > 10 then b = -10 end
        if m == 10 then
            b = 0
            if day > 4 then b = -10 end
        end
    end

    local jd = math.floor(365.25 * (y + 4716)) + math.floor(30.6001 * (m + 1)) + day + b - 1524
    local iyear = 10631.0 / 30.0
    local epochastro = 1948084
    local shift1 = 8.01 / 60.0

    local z = jd - epochastro
    local cyc = math.floor(z / 10631.0)
    z = z - 10631 * cyc
    local j = math.floor((z - shift1) / iyear)
    local iy = 30 * cyc + j
    z = z - math.floor(j * iyear + shift1)
    local im = math.floor((z + 28.5001) / 29.5)
    if im == 13 then im = 12 end
    local id = z - math.floor(29.5001 * im - 29)
    return math.floor(id), im, math.floor(iy)
end

local function normalizeRgb(color)
    if not color or color == '' then
        return '255,255,255'
    end
    local clean = tostring(color):gsub('%s+', '')
    local r, g, b = clean:match('^(%d+),(%d+),(%d+),%d+$')
    if not r then
        r, g, b = clean:match('^(%d+),(%d+),(%d+)$')
    end
    if r and g and b then
        return string.format(
            '%d,%d,%d',
            math.max(0, math.min(255, tonumber(r))),
            math.max(0, math.min(255, tonumber(g))),
            math.max(0, math.min(255, tonumber(b)))
        )
    end
    local hex = clean:gsub('^#', '')
    if #hex == 8 then hex = hex:sub(1, 6) end
    if #hex == 3 then
        hex = hex:sub(1, 1):rep(2) .. hex:sub(2, 2):rep(2) .. hex:sub(3, 3):rep(2)
    end
    if #hex == 6 and hex:match('^%x+$') then
        return string.format(
            '%d,%d,%d',
            tonumber(hex:sub(1, 2), 16),
            tonumber(hex:sub(3, 4), 16),
            tonumber(hex:sub(5, 6), 16)
        )
    end
    return '255,255,255'
end

local function loadDaySvg(dayNum, accentColor)
    local svgPath = SKIN:ReplaceVariables('#@#Days\\day' .. tostring(dayNum) .. '.svg')
    local r, g, b = accentColor:match('^(%d+),(%d+),(%d+)$')
    local svgColor = string.format('rgb(%d,%d,%d)', tonumber(r), tonumber(g), tonumber(b))
    SKIN:Bang('!SetOption', 'MeterDaySVG', 'SVGImage', svgPath)
    SKIN:Bang('!SetOption', 'MeterDaySVG', 'Attribute', 'dayGlyph | fill | ' .. svgColor)
    SKIN:Bang('!UpdateMeter', 'MeterDaySVG')
    SKIN:Bang('!Redraw')
end

function ApplyDaySvg(force)
    local now = os.date('*t')
    local dayNum = WDAY_TO_FILE[now.wday] or 1
    local rawAccent = SKIN:ReplaceVariables('#ColorAccent#')
    local accentColor = normalizeRgb(rawAccent)

    if force or dayNum ~= lastDayNum or accentColor ~= lastAccentColor then
        lastDayNum = dayNum
        lastAccentColor = accentColor
        loadDaySvg(dayNum, accentColor)
    end

    return dayNum
end

function Initialize()
    lastDayNum = nil
    lastDateKey = nil
    lastAccentColor = nil
end

function Update()
    local now = os.date('*t')
    local dayNum = ApplyDaySvg(false)

    local dateKey = string.format('%04d-%02d-%02d', now.year, now.month, now.day)
    if dateKey ~= lastDateKey then
        lastDateKey = dateKey
        local hd, hm, hy = gregorianToHijri(now.year, now.month, now.day)
        SKIN:Bang('!SetVariable', 'HijriDay', tostring(hd))
        SKIN:Bang('!SetVariable', 'HijriMonthNum', tostring(hm))
        SKIN:Bang('!SetVariable', 'HijriYear', tostring(hy))
        SKIN:Bang('!UpdateMeasure', 'MeasureHijriMonth')
        SKIN:Bang('!UpdateMeter', 'MeterHijriDate')
        SKIN:Bang('!Redraw')
    end
    return dayNum
end

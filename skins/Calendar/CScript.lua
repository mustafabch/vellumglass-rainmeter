-- ═══════════════════════════════════════════════════════════════
-- VellumGlass - Calendar Grid Script (Lua)
-- Populates Day1..Day42, blanks Today slot to prevent double-render
-- behind MeterTodayText / MeterTodayTextOverlay, and refreshes on
-- midnight rollover.
-- ═══════════════════════════════════════════════════════════════

local lastDateKey = nil

function Initialize()
    lastDateKey = nil
end

local function buildCalendar(force)
    local y = tonumber(os.date('%Y'))
    local m = tonumber(os.date('%m'))
    local today = tonumber(os.date('%d'))
    local dateKey = string.format('%04d-%02d-%02d', y, m, today)

    if not force and dateKey == lastDateKey then
        return dateKey
    end
    lastDateKey = dateKey

    local daysInMonth = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
    if (y % 4 == 0 and y % 100 ~= 0) or (y % 400 == 0) then
        daysInMonth[2] = 29
    end

    local firstDayTimestamp = os.time({ year = y, month = m, day = 1 })
    local firstDayInfo = os.date('*t', firstDayTimestamp)
    local startOffset = firstDayInfo.wday - 1

    for i = 1, 42 do
        SKIN:Bang('!SetVariable', 'Day' .. i, '')
    end

    for d = 1, daysInMonth[m] do
        local slot = d + startOffset
        if d == today then
            -- Leave today slot empty in grid; dedicated overlay draws it in #ColorAccent#
            SKIN:Bang('!SetVariable', 'Day' .. slot, '')
            SKIN:Bang('!SetVariable', 'TodayIndex', tostring(slot))
        else
            SKIN:Bang('!SetVariable', 'Day' .. slot, tostring(d))
        end
    end

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
    return dateKey
end

function ForceUpdate()
    return buildCalendar(true)
end

function Update()
    return buildCalendar(false)
end

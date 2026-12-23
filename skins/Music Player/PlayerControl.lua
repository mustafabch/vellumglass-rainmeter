-- ═══════════════════════════════════════════════════════════════
-- VellumGlass - Music Player Controller (Lua)
-- Handles smart multi-player switching & cached cover art fallback
-- ═══════════════════════════════════════════════════════════════

local PLAYER_MEASURES = {
    'MeasureStatus',
    'MeasurePlayerName',
    'MeasureTitle',
    'MeasureArtist',
    'MeasureCoverURL',
    'MeasureCover',
    'MeasureProgress'
}

-- Cached cover state so Update() never hits disk or redraws unnecessarily
local lastCoverPath = nil
local lastCoverUrl = nil
local lastPlayerName = nil
local lastUseImage = nil

local function refreshAllMeasures()
    for _, name in ipairs(PLAYER_MEASURES) do
        SKIN:Bang('!UpdateMeasure', name)
    end
end

local function isBrowserPlayer(playerName)
    if not playerName then return false end
    local lower = string.lower(tostring(playerName))
    return string.find(lower, 'chrome', 1, true)
        or string.find(lower, 'edge', 1, true)
        or string.find(lower, 'opera', 1, true)
        or string.find(lower, 'firefox', 1, true)
        or string.find(lower, 'yandex', 1, true)
        or string.find(lower, 'brave', 1, true)
        or string.find(lower, 'vivaldi', 1, true)
        or string.find(lower, 'browser', 1, true)
end

local function getFileSize(path)
    if not path or path == '' then return 0 end
    local f = io.open(path, 'rb')
    if not f then return 0 end
    local size = f:seek('end') or 0
    f:close()
    return size
end

function Initialize()
    lastCoverPath = nil
    lastCoverUrl = nil
    lastPlayerName = nil
    lastUseImage = nil
end

-- Validates the resolved cover path to avoid broken images or tiny
-- SMTC browser fallback icons (e.g. Chrome's app icon when no artwork exists).
function OnCoverChange(force)
    local defaultImg = SKIN:GetVariable('DefaultImage', '')
    local coverMeasure = SKIN:GetMeasure('MeasureCover')
    local urlMeasure = SKIN:GetMeasure('MeasureCoverURL')
    local playerMeasure = SKIN:GetMeasure('MeasurePlayerName')

    local coverPath = coverMeasure and coverMeasure:GetStringValue() or ''
    local coverUrl = urlMeasure and urlMeasure:GetStringValue() or ''
    local playerName = playerMeasure and playerMeasure:GetStringValue() or ''

    local inputsUnchanged = not force
        and coverPath == lastCoverPath
        and coverUrl == lastCoverUrl
        and playerName == lastPlayerName

    local useImage = defaultImg
    if coverPath ~= '' and coverPath ~= defaultImg then
        local size = getFileSize(coverPath)
        if size >= 512 then
            -- When a browser has no CoverWebAddress (SMTC icon fallback),
            -- reject tiny icon-sized files (<12 KB) and use the theme fallback instead.
            if isBrowserPlayer(playerName) and coverUrl == '' and size < 12288 then
                useImage = defaultImg
            else
                useImage = coverPath
            end
        end
    end

    if inputsUnchanged and useImage == lastUseImage then
        return
    end

    lastCoverPath = coverPath
    lastCoverUrl = coverUrl
    lastPlayerName = playerName

    if force or useImage ~= lastUseImage then
        lastUseImage = useImage
        SKIN:Bang('!SetOption', 'MeterCover', 'ImageName', useImage)
        SKIN:Bang('!UpdateMeter', 'MeterCover')
        SKIN:Bang('!Redraw')
    end
end

local function switchToPlayer(id)
    lastCoverPath = nil
    lastCoverUrl = nil
    lastPlayerName = nil
    lastUseImage = nil
    SKIN:Bang('!SetVariable', 'PlayerId', tostring(id))
    refreshAllMeasures()
    OnCoverChange(true)
    SKIN:Bang('!UpdateMeter', 'MeterTitle')
    SKIN:Bang('!UpdateMeter', 'MeterArtist')
    SKIN:Bang('!UpdateMeter', 'MeterTimeline')
    SKIN:Bang('!Redraw')
end

function Update()
    local currentId = SKIN:GetVariable('PlayerId', '0')
    local rawList = SKIN:ReplaceVariables('[&MeasureStatus:GetPlayerIds()]')
    local firstFound = nil
    local currentStillExists = false

    for line in string.gmatch(rawList, '[^\n]+') do
        local id = string.match(line, '(%d+)')
        if id then
            if not firstFound then
                firstFound = id
            end
            if id == currentId then
                currentStillExists = true
            end
        end
    end

    if not currentStillExists and firstFound then
        switchToPlayer(firstFound)
    elseif firstFound == nil then
        if currentId ~= '0' then
            switchToPlayer('0')
        else
            OnCoverChange(false)
        end
    else
        OnCoverChange(false)
    end
end

function TogglePlayer()
    local currentId = tonumber(SKIN:GetVariable('PlayerId', '0'))
    local rawList = SKIN:ReplaceVariables('[&MeasureStatus:GetPlayerIds()]')
    local nextId = nil
    local firstId = nil
    local foundCurrent = false

    for line in string.gmatch(rawList, '[^\n]+') do
        local id = tonumber(string.match(line, '(%d+)'))
        if id then
            if not firstId then firstId = id end
            if foundCurrent then
                nextId = id
                break
            end
            if id == currentId then
                foundCurrent = true
            end
        end
    end

    local target = nextId or firstId
    if target then
        switchToPlayer(target)
    end
end

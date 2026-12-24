-- ═══════════════════════════════════════════════════════════════
-- VellumGlass - Music Player Controller (Lua)
-- Multi-player switching, 3-state UX (Stopped/Playing/Paused),
-- separated idle/missing fallbacks, hardened browser-icon filter,
-- rounded-pill Shape timeline rendering, and guarded click-to-seek
-- ═══════════════════════════════════════════════════════════════

local PLAYER_MEASURES = {
    'MeasureStatus',
    'MeasurePlayerName',
    'MeasureTitle',
    'MeasureArtist',
    'MeasureCoverURL',
    'MeasureCover',
    'MeasureProgress',
    'MeasureDuration'
}

local BROWSER_PATTERNS = {
    'chrome', 'chromium', 'google chrome',
    'firefox', 'mozilla', 'librewolf', 'floorp', 'waterfox',
    'edge', 'msedge',
    'opera', 'opera gx', 'opera air', 'opera neon',
    'yandex', 'brave', 'vivaldi', 'arc', 'zen', 'comet', 'safari',
    'browser', 'navigateur', 'navegador', 'براوزر', 'متصفح',
    'браузер', '浏览器', 'ブラウザ'
}

local CHANNEL_PATTERNS = {
    'beta', 'dev', 'canary', 'nightly', 'insiders', 'esr'
}

local GENERIC_URL_PATTERNS = {
    'favicon', '/icons/', '/icon.', 'chrome://', 'edge://',
    'chrome-extension://', 'moz-extension://', 'about:',
    'data:image/svg', 'app-icon', 'logo.'
}

-- Known SMTC icon / idle fallback sizes (astronaut.png / libwnp-cover-0.png = 26584 bytes)
local MIN_VALID_IMAGE_BYTES = 512
local MIN_BROWSER_EMPTY_URL_BYTES = 6144  -- Rejects tiny favicons/placeholders when CoverWebAddress is blank
local MIN_BROWSER_GENERIC_URL_BYTES = 40960 -- Strict threshold only when CoverWebAddress explicitly matches generic icon/logo URLs
local MIN_NATIVE_GENERIC_URL_BYTES = 2048
local RETRY_DELAY_TICKS = 3 -- ~720ms at Update=16, UpdateDivider=15 (single-shot retry, covers Yandex mid-write lock)

-- Cached state including file fingerprint to catch in-place overwrites
local lastCoverPath = nil
local lastCoverUrl = nil
local lastPlayerName = nil
local lastFingerprint = nil
local lastUseImage = nil
local lastActive = nil
local lastStatusVal = nil
local lastProgressPct = nil
local lastFallbackFp = nil
local lastMissingFp = nil
local lastLogKey = nil
local playerPollTick = 0
local isCoverHovered = false

-- Single-shot delayed retry state (prevents retry loops)
local retryPending = false
local retryTicks = 0
local retryIdentity = nil
local retryAttemptedFor = nil

local function resetRetry(newIdentity)
    retryPending = false
    retryTicks = 0
    retryIdentity = newIdentity
    retryAttemptedFor = nil
end

local function logCoverDiag(key, msg)
    if key == lastLogKey then return end
    lastLogKey = key
    SKIN:Bang('!Log', '[MusicPlayer Cover] ' .. msg, 'Notice')
end

local function refreshAllMeasures()
    for _, name in ipairs(PLAYER_MEASURES) do
        SKIN:Bang('!UpdateMeasure', name)
    end
end

local function normalizePath(p)
    if not p then return '' end
    return string.lower(string.gsub(tostring(p), '/', '\\'))
end

local function fileExists(path)
    if not path or path == '' then return false end
    local f = io.open(path, 'rb')
    if not f then return false end
    f:close()
    return true
end

local function clamp(val, lo, hi)
    if val < lo then return lo end
    if val > hi then return hi end
    return val
end

local function getTrackWidth()
    local width = tonumber(SKIN:GetVariable('Width', '424')) or 424
    local radius = tonumber(SKIN:GetVariable('CornerRadius', '32')) or 32
    local inset = math.max(radius, 16)
    return math.max(40, width - (2 * inset))
end

-- Parses WebNowPlaying duration string ("3:45", "1:02:10", or seconds) to seconds
local function parseDurationSeconds(raw)
    if not raw or raw == '' then return 0 end
    local s = tostring(raw)
    local h, m, sec = string.match(s, '^(%d+):(%d+):(%d+)$')
    if h then
        return tonumber(h) * 3600 + tonumber(m) * 60 + tonumber(sec)
    end
    m, sec = string.match(s, '^(%d+):(%d+)$')
    if m then
        return tonumber(m) * 60 + tonumber(sec)
    end
    local n = tonumber(s)
    return (n and n > 0) and n or 0
end

local function renderTimeline(pct)
    local p = clamp(tonumber(pct) or 0, 0, 100)
    local trackW = getTrackWidth()
    local fillW = math.floor((trackW * p / 100) + 0.5)
    if p > 0 and fillW < 4 then fillW = 4 end
    local thumbX = clamp(fillW, 3, trackW - 3)
    local thumbR = (p > 0) and 3 or 0

    SKIN:Bang('!SetOption', 'MeterTimelinePill', 'Shape',
        string.format('Rectangle 0,5,%d,4,2 | Fill Color #ColorRingBack# | StrokeWidth 0', trackW))
    SKIN:Bang('!SetOption', 'MeterTimelinePill', 'Shape2',
        string.format('Rectangle 0,5,%d,4,2 | Fill Color #ColorAccent# | StrokeWidth 0', fillW))
    SKIN:Bang('!SetOption', 'MeterTimelinePill', 'Shape3',
        string.format('Ellipse %d,7,%d,%d | Fill Color #ColorAccent# | StrokeWidth 0', thumbX, thumbR, thumbR))
    SKIN:Bang('!SetOption', 'MeterTimelinePill', 'Shape4',
        string.format('Rectangle 0,0,%d,14,0 | Fill Color 0,0,0,1 | StrokeWidth 0', trackW))
    SKIN:Bang('!UpdateMeter', 'MeterTimelinePill')
end

-- Renders MeterCoverRim strictly from shared Cover variables with StrokeWidth/2 compensation.
-- Only the stroke color changes on hover so all 4 corners stay locked to MeterCoverMask.
local function renderCoverRim(hovered)
    local cx = tonumber(SKIN:GetVariable('CoverX', '25')) or 25
    local cy = tonumber(SKIN:GetVariable('CoverY', '20')) or 20
    local cs = tonumber(SKIN:GetVariable('CoverSize', '120')) or 120
    local cr = tonumber(SKIN:GetVariable('CoverRadius', '18')) or 18
    local sw = tonumber(SKIN:GetVariable('CoverRimStroke', '1')) or 1
    local half = sw / 2
    local insetX = cx + half
    local insetY = cy + half
    local insetSize = math.max(1, cs - sw)
    local insetRadius = math.max(0, cr - half)
    local strokeColor = hovered and '#ColorAccentRGB#,150' or '#GlassStroke#'

    SKIN:Bang('!SetOption', 'MeterCoverRim', 'Shape',
        string.format('Rectangle %.2f,%.2f,%.2f,%.2f,%.2f | Fill Color 0,0,0,0 | StrokeWidth %.2f | Stroke Color %s',
            insetX, insetY, insetSize, insetSize, insetRadius, sw, strokeColor))
    SKIN:Bang('!UpdateMeter', 'MeterCoverRim')
end

function SetCoverHover(hovered)
    local nextHover = (hovered == true or hovered == 1 or hovered == 'true' or hovered == '1')
    if nextHover == isCoverHovered then return end
    isCoverHovered = nextHover
    renderCoverRim(isCoverHovered)
    SKIN:Bang('!Redraw')
end

-- Returns fileSize and a fast content fingerprint (size + head + tail bytes)
local function inspectFile(path)
    if not path or path == '' then return 0, 'missing' end
    local f = io.open(path, 'rb')
    if not f then return 0, 'missing' end
    local size = f:seek('end') or 0
    if size <= 0 then
        f:close()
        return 0, 'empty'
    end
    f:seek('set', 0)
    local head = f:read(math.min(128, size)) or ''
    local tail = ''
    if size > 128 then
        f:seek('set', math.max(0, size - 128))
        tail = f:read(128) or ''
    end
    f:close()
    local hash = 5381
    for i = 1, #head do
        hash = ((hash * 33) + string.byte(head, i)) % 4294967296
    end
    for i = 1, #tail do
        hash = ((hash * 33) + string.byte(tail, i)) % 4294967296
    end
    return size, string.format('%d:%x', size, hash)
end

-- Non-blocking pre-bind check: confirms file opens cleanly and size/fingerprint haven't shifted mid-write
local function isReadableAndStable(path, expectedSize, expectedFp)
    if not path or path == '' then return false, 'unreadable' end
    local f = io.open(path, 'rb')
    if not f then return false, 'locked-or-missing' end
    f:close()
    local curSize, curFp = inspectFile(path)
    if curSize <= 0 or curFp == 'missing' or curFp == 'empty' then
        return false, 'empty-or-locked'
    end
    if expectedSize and curSize ~= expectedSize then
        return false, 'size-settling'
    end
    if expectedFp and curFp ~= expectedFp then
        return false, 'fp-settling'
    end
    return true, 'ready'
end

local function isBrowserPlayer(playerName)
    if not playerName or playerName == '' then return false end
    local lower = string.lower(tostring(playerName))
    for _, pat in ipairs(BROWSER_PATTERNS) do
        if string.find(lower, pat, 1, true) then
            return true
        end
    end
    for _, ch in ipairs(CHANNEL_PATTERNS) do
        if string.find(lower, ' ' .. ch, 1, true) or string.find(lower, '-' .. ch, 1, true) then
            if string.find(lower, 'web', 1, true) or string.find(lower, 'browser', 1, true)
                or string.find(lower, 'air', 1, true) or string.find(lower, 'neon', 1, true) then
                return true
            end
        end
    end
    return false
end

local function isEmptyUrl(url)
    if not url then return true end
    return string.gsub(tostring(url), '^%s*(.-)%s*$', '%1') == ''
end

-- Returns true ONLY when the URL explicitly points to a favicon/extension/logo/SVG icon
local function isExplicitGenericCoverUrl(url)
    if isEmptyUrl(url) then return false end
    local lower = string.lower(string.gsub(tostring(url), '^%s*(.-)%s*$', '%1'))
    for _, pat in ipairs(GENERIC_URL_PATTERNS) do
        if string.find(lower, pat, 1, true) then
            return true
        end
    end
    return false
end

local function resolveFallback(isActive)
    local idleImg = SKIN:GetVariable('IdleImage', '')
    local missingImg = SKIN:GetVariable('MissingCoverImage', '')
    local defaultImg = SKIN:GetVariable('DefaultImage', idleImg)
    if isActive then
        if fileExists(missingImg) then return missingImg end
        if fileExists(idleImg) then return idleImg end
    else
        if fileExists(idleImg) then return idleImg end
        if fileExists(missingImg) then return missingImg end
    end
    return defaultImg
end

function Initialize()
    lastCoverPath = nil
    lastCoverUrl = nil
    lastPlayerName = nil
    lastFingerprint = nil
    lastUseImage = nil
    lastActive = nil
    lastStatusVal = nil
    lastProgressPct = nil
    lastLogKey = nil
    playerPollTick = 0
    isCoverHovered = false
    resetRetry(nil)
    local idleImg = SKIN:GetVariable('IdleImage', '')
    local missingImg = SKIN:GetVariable('MissingCoverImage', '')
    local _, idleFp = inspectFile(idleImg)
    local _, missFp = inspectFile(missingImg)
    lastFallbackFp = idleFp
    lastMissingFp = missFp
    renderCoverRim(false)
end

-- Applies 3-state visibility: 0=Stopped (idle), 1=Playing (waves+track), 2=Paused (track only, waves hidden)
function SyncPlaybackState(force)
    local statusMeasure = SKIN:GetMeasure('MeasureStatus')
    local statusVal = statusMeasure and tonumber(statusMeasure:GetValue()) or 0
    local progressMeasure = SKIN:GetMeasure('MeasureProgress')
    local progressPct = clamp(progressMeasure and tonumber(progressMeasure:GetValue()) or 0, 0, 100)
    local roundedPct = math.floor(progressPct * 2 + 0.5) / 2 -- 0.5% precision avoids redundant repaints

    local stateChanged = force or (statusVal ~= lastStatusVal)
    local progressChanged = force or (roundedPct ~= lastProgressPct)

    if stateChanged then
        lastStatusVal = statusVal
        local iconPath = SKIN:GetVariable('IconPath', '')
        if statusVal == 1 then
            SKIN:Bang('!ShowMeterGroup', 'TrackObjects')
            SKIN:Bang('!ShowMeterGroup', 'WaveObjects')
            SKIN:Bang('!SetOption', 'MeterPlay', 'ImageName', iconPath .. 'pause.png')
        elseif statusVal == 2 then
            SKIN:Bang('!ShowMeterGroup', 'TrackObjects')
            SKIN:Bang('!HideMeterGroup', 'WaveObjects')
            SKIN:Bang('!SetOption', 'MeterPlay', 'ImageName', iconPath .. 'play.png')
        else
            SKIN:Bang('!HideMeterGroup', 'TrackObjects')
            SKIN:Bang('!HideMeterGroup', 'WaveObjects')
            SKIN:Bang('!SetOption', 'MeterPlay', 'ImageName', iconPath .. 'play.png')
        end
        SKIN:Bang('!UpdateMeterGroup', 'TrackObjects')
        SKIN:Bang('!UpdateMeterGroup', 'WaveObjects')
        SKIN:Bang('!UpdateMeter', 'MeterPlay')
        OnCoverChange(false)
    end

    if (statusVal == 1 or statusVal == 2) and progressChanged then
        lastProgressPct = roundedPct
        renderTimeline(roundedPct)
        SKIN:Bang('!Redraw')
    elseif stateChanged then
        lastProgressPct = roundedPct
        if statusVal == 0 then renderTimeline(0) end
        SKIN:Bang('!Redraw')
    end
end

-- Guarded click-to-seek: only dispatches SetPosition when playing/paused and duration > 0
function SeekAt(mouseX)
    local statusMeasure = SKIN:GetMeasure('MeasureStatus')
    local statusVal = statusMeasure and tonumber(statusMeasure:GetValue()) or 0
    if statusVal ~= 1 and statusVal ~= 2 then
        return
    end

    local durMeasure = SKIN:GetMeasure('MeasureDuration')
    local durSec = durMeasure and parseDurationSeconds(durMeasure:GetStringValue()) or 0
    if durSec <= 0 then
        return
    end

    local x = tonumber(mouseX)
    if not x then return end
    local trackW = getTrackWidth()
    if trackW <= 0 then return end
    local pct = math.floor(clamp((x / trackW) * 100, 0, 100) + 0.5)
    SKIN:Bang('!CommandMeasure', 'MeasureStatus', 'SetPosition ' .. tostring(pct))
    lastProgressPct = pct
    renderTimeline(pct)
    SKIN:Bang('!Redraw')
end

function OnRefresh()
    Initialize()
    refreshAllMeasures()
    SyncPlaybackState(true)
    Update()
    OnCoverChange(true)
end

-- Resolves active track artwork vs idle astronaut vs missing-artwork fallback.
function OnCoverChange(force)
    if force then
        SKIN:Bang('!UpdateMeasure', 'MeasurePlayerName')
        SKIN:Bang('!UpdateMeasure', 'MeasureCoverURL')
        SKIN:Bang('!UpdateMeasure', 'MeasureStatus')
    end

    local statusMeasure = SKIN:GetMeasure('MeasureStatus')
    local coverMeasure = SKIN:GetMeasure('MeasureCover')
    local urlMeasure = SKIN:GetMeasure('MeasureCoverURL')
    local playerMeasure = SKIN:GetMeasure('MeasurePlayerName')

    local statusVal = statusMeasure and tonumber(statusMeasure:GetValue()) or 0
    local coverPath = coverMeasure and coverMeasure:GetStringValue() or ''
    local coverUrl = urlMeasure and urlMeasure:GetStringValue() or ''
    local playerName = playerMeasure and playerMeasure:GetStringValue() or ''

    local isActive = (statusVal == 1 or statusVal == 2)
    local idleImg = SKIN:GetVariable('IdleImage', '')
    local missingImg = SKIN:GetVariable('MissingCoverImage', '')
    local normCover = normalizePath(coverPath)
    local isFallbackPath = (normCover == '')
        or (normCover == normalizePath(idleImg))
        or (normCover == normalizePath(missingImg))

    local titleMeasure = SKIN:GetMeasure('MeasureTitle')
    local titleVal = titleMeasure and titleMeasure:GetStringValue() or ''
    local trackIdentity = string.format('%d|%s|%s|%s|%s', statusVal, playerName, coverUrl, coverPath, titleVal)
    if trackIdentity ~= retryIdentity then
        resetRetry(trackIdentity)
    end

    local size, fp = 0, 'none'
    local exists = false
    if not isFallbackPath then
        exists = fileExists(coverPath)
        if exists then
            size, fp = inspectFile(coverPath)
        end
    end

    local prevFp = lastFingerprint
    local unchanged = not force
        and coverPath == lastCoverPath
        and coverUrl == lastCoverUrl
        and playerName == lastPlayerName
        and fp == prevFp
        and isActive == lastActive

    local fallbackImg = resolveFallback(isActive)
    local useImage = fallbackImg
    local browser = isBrowserPlayer(playerName)
    local emptyUrl = isEmptyUrl(coverUrl)
    local explicitGeneric = isExplicitGenericCoverUrl(coverUrl)
    local reason = 'fallback-idle'

    if not isActive then
        useImage = resolveFallback(false)
        reason = 'idle-stopped'
    elseif isFallbackPath then
        useImage = resolveFallback(true)
        reason = (normCover == '') and 'missing-empty-path' or 'missing-fallback-path'
    elseif not exists then
        useImage = resolveFallback(true)
        reason = 'missing-file-not-found'
    elseif size < MIN_VALID_IMAGE_BYTES then
        useImage = resolveFallback(true)
        reason = 'reject-too-small'
    elseif fp == lastFallbackFp or fp == lastMissingFp then
        useImage = resolveFallback(true)
        reason = 'reject-matches-fallback-fp'
    elseif browser and explicitGeneric and size < MIN_BROWSER_GENERIC_URL_BYTES then
        useImage = resolveFallback(true)
        reason = 'reject-browser-generic-url'
    elseif browser and emptyUrl and size < MIN_BROWSER_EMPTY_URL_BYTES then
        useImage = resolveFallback(true)
        reason = 'reject-browser-empty-url-small'
    elseif not browser and explicitGeneric and size < MIN_NATIVE_GENERIC_URL_BYTES then
        useImage = resolveFallback(true)
        reason = 'reject-native-generic-url'
    else
        useImage = coverPath
        reason = browser and (emptyUrl and 'accept-browser-local-file' or 'accept-browser-url') or 'accept-native'
    end

    -- Schedule at most ONE delayed retry (~720ms) on transient first-load/lock races
    local fpSettling = isActive and (not isFallbackPath) and exists and (fp ~= prevFp) and (useImage ~= coverPath)
    local needsRetry = isActive and (
        reason == 'missing-file-not-found'
        or reason == 'reject-too-small'
        or fpSettling
    )
    local retryNote = ''
    if useImage == coverPath then
        retryPending = false
        retryTicks = 0
    elseif needsRetry and retryAttemptedFor ~= trackIdentity and not retryPending then
        retryPending = true
        retryTicks = RETRY_DELAY_TICKS
        retryAttemptedFor = trackIdentity
        retryNote = ' retry=scheduled'
    elseif not isActive then
        retryPending = false
        retryTicks = 0
    end

    -- Reload & flush MeterCover cached image when an in-place overwrite changed fp for the same path
    local overwrittenInPlace = (not isFallbackPath) and (fp ~= prevFp) and (useImage == coverPath)
    local shouldUpdateMeter = force or (useImage ~= lastUseImage) or overwrittenInPlace

    -- Pre-bind readability & stability guard before flushing/binding real cover paths (prevents Unable to open on Yandex)
    if shouldUpdateMeter and isActive and (not isFallbackPath) and (useImage == coverPath) then
        local ready, readyState = isReadableAndStable(coverPath, size, fp)
        if not ready then
            local deferNote = ''
            if retryAttemptedFor ~= trackIdentity and not retryPending then
                retryPending = true
                retryTicks = RETRY_DELAY_TICKS
                retryAttemptedFor = trackIdentity
                deferNote = ' retry=scheduled'
            end
            local deferKey = string.format('%d|%s|%s|%s|%s|defer-%s|%s', statusVal, playerName, coverUrl, coverPath, fp, readyState, deferNote)
            logCoverDiag(deferKey, string.format(
                'status=%d player="%s" browser=%s url="%s" path="%s" exists=%s bytes=%d fp=%s decision=defer-%s%s',
                statusVal, playerName, tostring(browser), emptyUrl and '' or coverUrl,
                coverPath, tostring(exists), size, fp, readyState, deferNote
            ))
            -- Keep previous valid cover visible (do NOT flush ImageName or overwrite ErrorImage)
            return
        end
    end

    local logKey = string.format('%d|%s|%s|%s|%s|%s|%s|%s', statusVal, playerName, coverUrl, coverPath, fp, reason, useImage, retryNote)
    logCoverDiag(logKey, string.format(
        'status=%d player="%s" browser=%s url="%s" path="%s" exists=%s bytes=%d fp=%s decision=%s%s',
        statusVal, playerName, tostring(browser), emptyUrl and '' or coverUrl,
        coverPath, tostring(exists), size, fp, reason, retryNote
    ))

    if unchanged and useImage == lastUseImage then
        return
    end

    lastCoverPath = coverPath
    lastCoverUrl = coverUrl
    lastPlayerName = playerName
    lastFingerprint = fp
    lastActive = isActive

    if shouldUpdateMeter then
        lastUseImage = useImage
        local safeErr = resolveFallback(isActive)
        if overwrittenInPlace then
            -- Flush Rainmeter's bitmap cache before re-binding the overwritten fixed path
            SKIN:Bang('!SetOption', 'MeterCover', 'ImageName', '')
            SKIN:Bang('!UpdateMeter', 'MeterCover')
        end
        SKIN:Bang('!SetOption', 'MeterCover', 'ImageName', useImage)
        if safeErr ~= '' and fileExists(safeErr) then
            SKIN:Bang('!SetOption', 'MeterCover', 'ErrorImage', safeErr)
        end
        SKIN:Bang('!UpdateMeter', 'MeterCover')
        SKIN:Bang('!Redraw')
    end
end

local function switchToPlayer(id)
    lastCoverPath = nil
    lastCoverUrl = nil
    lastPlayerName = nil
    lastFingerprint = nil
    lastUseImage = nil
    lastActive = nil
    lastStatusVal = nil
    lastProgressPct = nil
    resetRetry(nil)
    SKIN:Bang('!SetVariable', 'PlayerId', tostring(id))
    refreshAllMeasures()
    SyncPlaybackState(true)
    OnCoverChange(true)
    SKIN:Bang('!UpdateMeter', 'MeterTitle')
    SKIN:Bang('!UpdateMeter', 'MeterArtist')
    SKIN:Bang('!Redraw')
end

function Update()
    SyncPlaybackState(false)

    -- Process pending single-shot delayed cover retry (~720ms after transient miss/lock race)
    if retryPending then
        retryTicks = retryTicks - 1
        if retryTicks <= 0 then
            retryPending = false
            retryTicks = 0
            SKIN:Bang('!Log', '[MusicPlayer Cover] retry=fired', 'Notice')
            OnCoverChange(true)
        end
    end

    -- Poll available player IDs every ~4 script ticks (~1s at Update=16, UpdateDivider=15)
    playerPollTick = playerPollTick + 1
    if playerPollTick < 4 then
        return
    end
    playerPollTick = 0

    local currentId = SKIN:GetVariable('PlayerId', '0')
    local rawList = SKIN:ReplaceVariables('[&MeasureStatus:GetPlayerIds()]')
    local firstFound = nil
    local currentStillExists = false

    for line in string.gmatch(rawList, '[^\r\n]+') do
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

    for line in string.gmatch(rawList, '[^\r\n]+') do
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

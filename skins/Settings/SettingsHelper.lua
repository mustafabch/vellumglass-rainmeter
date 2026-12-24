-- ═══════════════════════════════════════════════════════════════
-- VellumGlass - Settings Helper (Lua)
-- Manages two background modes: Wallpaper (frosted) & Color (plain)
-- ═══════════════════════════════════════════════════════════════

local function getVarFile()
    return SKIN:ReplaceVariables('#@#Variables.inc')
end

local function getThemeGroup()
    return SKIN:GetVariable('ThemeGroup', 'VellumGlassGroup')
end

local function writeVar(key, value)
    SKIN:Bang('!WriteKeyValue', 'Variables', key, tostring(value), getVarFile())
end

local function refreshTheme()
    SKIN:Bang('!RefreshGroup', getThemeGroup())
end

local function clamp(val, minVal, maxVal)
    if val < minVal then return minVal end
    if val > maxVal then return maxVal end
    return val
end

local function normalizeRgb(val)
    local value = tostring(val or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local r, g, b = value:match("^(%d+)%s*,%s*(%d+)%s*,%s*(%d+)$")
    if not r then return nil end
    r = clamp(math.floor(tonumber(r) + 0.5), 0, 255)
    g = clamp(math.floor(tonumber(g) + 0.5), 0, 255)
    b = clamp(math.floor(tonumber(b) + 0.5), 0, 255)
    return string.format("%d,%d,%d", r, g, b)
end

local function computeInputDerived(bgRgb, mode)
    local clean = normalizeRgb(bgRgb) or "16,22,34"
    local r, g, b = clean:match("^(%d+),(%d+),(%d+)$")
    r, g, b = tonumber(r), tonumber(g), tonumber(b)
    local luminance = 0.299 * r + 0.587 * g + 0.114 * b
    if mode == "Light" or luminance > 145 then
        return "255,255,255,215", "255,255,255,240", "18,24,38,255"
    end
    return "24,28,40,185", "16,20,30,235", "240,244,255,255"
end

local VALID_COLOR_KEYS = {
    ColorAccentRGB = true,
    ColorBgRGB = true,
    ColorSurfaceRGB = true,
    ColorStrokeRGB = true,
    ColorTextRGB = true,
    ColorSubTextRGB = true
}

-- Writes FULLY RESOLVED R,G,B,A values (never #Var# references!) to Variables.inc.
-- Passing #Var# through !WriteKeyValue causes Rainmeter to expand OLD in-memory values
-- and freeze stale literals (e.g. ColorAccent=72,209,204,255) into Variables.inc.
local function getEff(ov, key, fallback)
    if ov and ov[key] ~= nil then return tostring(ov[key]) end
    local v = SKIN:GetVariable(key, fallback)
    if not v or v == '' then return tostring(fallback) end
    return tostring(v)
end

local function getResolvedDerived(ov)
    local mode       = getEff(ov, 'ThemeMode',        'Dark')
    local bgRGB      = normalizeRgb(getEff(ov, 'ColorBgRGB',      '16,22,34')) or '16,22,34'
    local surfaceRGB = normalizeRgb(getEff(ov, 'ColorSurfaceRGB', '24,33,50')) or '24,33,50'
    local strokeRGB  = normalizeRgb(getEff(ov, 'ColorStrokeRGB',  '148,175,214')) or '148,175,214'
    local textRGB    = normalizeRgb(getEff(ov, 'ColorTextRGB',    '236,242,255')) or '236,242,255'
    local subRGB     = normalizeRgb(getEff(ov, 'ColorSubTextRGB', '174,190,218')) or '174,190,218'
    local accentRGB  = normalizeRgb(getEff(ov, 'ColorAccentRGB',  '56,189,248')) or '56,189,248'
    local hoverRGB   = normalizeRgb(getEff(ov, 'ColorHoverRGB',   '255,255,255')) or '255,255,255'
    local ringRGB    = normalizeRgb(getEff(ov, 'ColorRingBackRGB','255,255,255')) or '255,255,255'

    local bgA        = getEff(ov, 'BgAlpha',        '120')
    local strokeA    = getEff(ov, 'StrokeAlpha',    '70')
    local subA       = getEff(ov, 'SubTextAlpha',   '195')
    local ringA      = getEff(ov, 'RingBackAlpha',  '36')
    local wBackA     = getEff(ov, 'WaveBackAlpha',  '26')
    local wFrontA    = getEff(ov, 'WaveFrontAlpha', '46')

    local targetKey = (ov and ov.TargetColorKey) or SKIN:GetVariable('TargetColorKey', 'ColorAccentRGB')
    if not VALID_COLOR_KEYS[targetKey] then targetKey = 'ColorAccentRGB' end
    local targetRGB = normalizeRgb((ov and ov[targetKey]) or SKIN:GetVariable(targetKey, accentRGB)) or accentRGB
    local inputBg, inputBgStrong, inputText = computeInputDerived(bgRGB, mode)

    local derived = {
        { 'GlassFill',         bgRGB .. ',' .. bgA },
        { 'ColorBg',           bgRGB .. ',' .. bgA },
        { 'ColorSurface',      surfaceRGB .. ',' .. bgA },
        { 'GlassStroke',       strokeRGB .. ',' .. strokeA },
        { 'ColorStroke',       strokeRGB .. ',' .. strokeA },
        { 'ColorPrimary',      textRGB .. ',255' },
        { 'ColorText',         textRGB .. ',255' },
        { 'ColorSecondary',    subRGB .. ',' .. subA },
        { 'ColorLabel',        subRGB .. ',' .. subA },
        { 'ColorTextMuted',    subRGB .. ',165' },
        { 'ColorAccent',       accentRGB .. ',255' },
        { 'ColorIconPin',      accentRGB .. ',255' },
        { 'ColorHover',        hoverRGB .. ',255' },
        { 'ColorRingBack',     ringRGB .. ',' .. ringA },
        { 'WaveColorBack',     accentRGB .. ',' .. wBackA },
        { 'WaveColorFront',    accentRGB .. ',' .. wFrontA },
        { 'DockTileFill',      hoverRGB .. ',14' },
        { 'DockTileHoverFill', hoverRGB .. ',28' },
        { 'DockTileEditFill',  hoverRGB .. ',20' },
        { 'DockBtnHoverFill',  hoverRGB .. ',24' },
        { 'DockDividerColor',  hoverRGB .. ',80' },
        { 'InputBgColor',      inputBg },
        { 'InputBgColorStrong', inputBgStrong },
        { 'ColorInputText',    inputText },
        { 'ColorUrgent',       '235,87,87,255' }
    }
    return targetRGB, derived
end

local function writeResolvedDerived(ov)
    local targetRGB, derived = getResolvedDerived(ov)
    SKIN:Bang('!SetVariable', 'CurrentTargetRGB', targetRGB)
    writeVar('CurrentTargetRGB', targetRGB)
    for _, pair in ipairs(derived) do
        SKIN:Bang('!SetVariable', pair[1], pair[2])
        writeVar(pair[1], pair[2])
    end
end

local function resolvedDerivedMatches()
    local targetRGB, derived = getResolvedDerived()
    if normalizeRgb(SKIN:GetVariable('CurrentTargetRGB', '')) ~= targetRGB then
        return false
    end
    for _, pair in ipairs(derived) do
        if SKIN:GetVariable(pair[1], '') ~= pair[2] then
            return false
        end
    end
    return true
end

-- ---------------------------------------------------------------
-- Background Mode Migration & Sync (strictly 'Wallpaper' or 'Color')
--   Legacy Blur/Acrylic/Mica/MicaAlt/SystemAcrylic -> 'Wallpaper'
--   Legacy None                                    -> 'Color'
-- ---------------------------------------------------------------
local function normalizeBackgroundMode(raw)
    if not raw or raw == '' then
        return 'Wallpaper'
    end
    local lower = string.lower(tostring(raw))
    if lower == 'color' or lower == 'none' or lower == 'off' or lower == 'disabled' then
        return 'Color'
    end
    return 'Wallpaper'
end

local function syncBackgroundMode(mode)
    local normalized = normalizeBackgroundMode(mode)
    writeVar('BlurType', normalized)
    writeVar('GlassWallpaperHidden', (normalized == 'Wallpaper') and '0' or '1')
    return normalized
end

local VALID_TABS = {
    Appearance = true,
    Style = true,
    Widgets = true,
    DockV2 = true
}

local TAB_META = {
    { id = 'Appearance', btn = 'TabBtnAppearance', txt = 'TabTxtAppearance', grp = 'TabAppearance', x = 24 },
    { id = 'Style',      btn = 'TabBtnStyle',      txt = 'TabTxtStyle',      grp = 'TabStyle',      x = 128 },
    { id = 'Widgets',    btn = 'TabBtnWidgets',    txt = 'TabTxtWidgets',    grp = 'TabWidgets',    x = 232 },
    { id = 'DockV2',     btn = 'TabBtnDockV2',     txt = 'TabTxtDockV2',     grp = 'TabDockV2',     x = 336 }
}

local DOCK_SLOT_META = {
    { idx = 0,  w = 98  }, { idx = 1,  w = 98  }, { idx = 2,  w = 98  }, { idx = 3,  w = 98  },
    { idx = 4,  w = 132 }, { idx = 5,  w = 132 }, { idx = 6,  w = 132 },
    { idx = 7,  w = 132 }, { idx = 8,  w = 132 }, { idx = 9,  w = 132 },
    { idx = 10, w = 132 }, { idx = 11, w = 132 }, { idx = 12, w = 132 },
    { idx = 13, w = 132 }, { idx = 14, w = 132 }, { idx = 15, w = 132 },
    { idx = 16, w = 132 }, { idx = 17, w = 132 }, { idx = 18, w = 132 }
}

local function getStateFile()
    return SKIN:ReplaceVariables('#CURRENTPATH#SettingsState.inc')
end

local function getDockV2VarFile()
    return SKIN:ReplaceVariables('#@#DockV2Vars.inc')
end

local function getActiveTab()
    local tab = SKIN:GetVariable('SettingsTab', 'Appearance')
    if not VALID_TABS[tab] then return 'Appearance' end
    return tab
end

local function updateBlurSubgroupVisibility(tab)
    if tab ~= 'Appearance' then
        SKIN:Bang('!HideMeterGroup', 'WallpaperControls')
        SKIN:Bang('!HideMeterGroup', 'ColorOnlyControls')
        return
    end
    local mode = normalizeBackgroundMode(SKIN:GetVariable('BlurType', 'Wallpaper'))
    if mode == 'Wallpaper' then
        SKIN:Bang('!ShowMeterGroup', 'WallpaperControls')
        SKIN:Bang('!HideMeterGroup', 'ColorOnlyControls')
    else
        SKIN:Bang('!HideMeterGroup', 'WallpaperControls')
        SKIN:Bang('!ShowMeterGroup', 'ColorOnlyControls')
    end
end

local function applySingleDockSlotVisual(idx, w, isOn)
    local btn = 'BtnDockSlot' .. idx
    local txt = 'TxtDockSlot' .. idx
    if isOn then
        SKIN:Bang('!SetOption', btn, 'Shape', string.format('Rectangle 0,0,%d,26,8 | #ActiveFill# | #ActiveStroke#', w))
        SKIN:Bang('!SetOption', txt, 'FontColor', '#ColorAccent#')
    else
        SKIN:Bang('!SetOption', btn, 'Shape', string.format('Rectangle 0,0,%d,26,8 | #PillFill# | #PillStroke#', w))
        SKIN:Bang('!SetOption', txt, 'FontColor', '#ColorTextMuted#')
    end
    SKIN:Bang('!UpdateMeter', btn)
    SKIN:Bang('!UpdateMeter', txt)
end

function ApplyDockSlotStates()
    for _, slot in ipairs(DOCK_SLOT_META) do
        local on = (SKIN:GetVariable('DockSlot' .. slot.idx, '1') ~= '0')
        applySingleDockSlotVisual(slot.idx, slot.w, on)
    end
end

function ApplyActiveTab()
    local tab = getActiveTab()
    for _, t in ipairs(TAB_META) do
        local active = (t.id == tab)
        if active then
            SKIN:Bang('!ShowMeterGroup', t.grp)
            SKIN:Bang('!SetOption', t.btn, 'Shape', 'Rectangle 0,0,100,28,9 | #ActiveFill# | #ActiveStroke#')
            SKIN:Bang('!SetOption', t.txt, 'FontColor', '#ColorAccent#')
        else
            SKIN:Bang('!HideMeterGroup', t.grp)
            SKIN:Bang('!SetOption', t.btn, 'Shape', 'Rectangle 0,0,100,28,9 | #PillFill# | #PillStroke#')
            SKIN:Bang('!SetOption', t.txt, 'FontColor', '#ColorSecondary#')
        end
        SKIN:Bang('!UpdateMeter', t.btn)
        SKIN:Bang('!UpdateMeter', t.txt)
    end
    updateBlurSubgroupVisibility(tab)
    if tab == 'Style' then
        SyncTargetColorUI()
        SyncFontUI()
    elseif tab == 'Widgets' then
        SyncPrayerOffsetsUI()
        SyncWeatherApiUI()
    elseif tab == 'DockV2' then
        ApplyDockSlotStates()
    end
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function SetTab(tabName)
    if not VALID_TABS[tabName] then return end
    SKIN:Bang('!SetVariable', 'SettingsTab', tabName)
    SKIN:Bang('!WriteKeyValue', 'Variables', 'SettingsTab', tabName, getStateFile())
    ApplyActiveTab()
end

function RefreshBlurVisibility()
    updateBlurSubgroupVisibility(getActiveTab())
end

function ToggleDockSlot(slotIdx)
    local idx = tonumber(slotIdx)
    if not idx or not DOCK_SLOT_META[idx + 1] then return end
    local meta = DOCK_SLOT_META[idx + 1]
    local key = 'DockSlot' .. idx
    local curOn = (SKIN:GetVariable(key, '1') ~= '0')
    local nextVal = curOn and '0' or '1'
    local nextOn = (nextVal == '1')
    SKIN:Bang('!SetVariable', key, nextVal)
    SKIN:Bang('!WriteKeyValue', 'Variables', key, nextVal, getDockV2VarFile())
    applySingleDockSlotVisual(idx, meta.w, nextOn)
    SKIN:Bang('!Redraw')
    SKIN:Bang('!Refresh', SKIN:ReplaceVariables('#ROOTCONFIG#\\skins\\DockV2'))
end

function ShowAllDockSlots()
    local vf = getDockV2VarFile()
    for _, meta in ipairs(DOCK_SLOT_META) do
        local key = 'DockSlot' .. meta.idx
        SKIN:Bang('!SetVariable', key, '1')
        SKIN:Bang('!WriteKeyValue', 'Variables', key, '1', vf)
        applySingleDockSlotVisual(meta.idx, meta.w, true)
    end
    SKIN:Bang('!Redraw')
    SKIN:Bang('!Refresh', SKIN:ReplaceVariables('#ROOTCONFIG#\\skins\\DockV2'))
end

-- Runs on Settings skin load to migrate any legacy saved mode automatically
function Initialize()
    local raw = SKIN:GetVariable('BlurType', 'Wallpaper')
    local normalized = normalizeBackgroundMode(raw)
    local expectedHidden = (normalized == 'Wallpaper') and '0' or '1'
    local curHidden = SKIN:GetVariable('GlassWallpaperHidden', '')
    local tKey = SKIN:GetVariable('TargetColorKey', 'ColorAccentRGB')
    if not VALID_COLOR_KEYS[tKey] then
        tKey = 'ColorAccentRGB'
        SKIN:Bang('!SetVariable', 'TargetColorKey', tKey)
        writeVar('TargetColorKey', tKey)
    end
    local tRgb = normalizeRgb(SKIN:GetVariable(tKey, '72,209,204')) or '72,209,204'
    local derivedMatches = resolvedDerivedMatches()
    SKIN:Bang('!SetVariable', 'CurrentTargetRGB', tRgb)
    local needHeal = not derivedMatches
    if raw ~= normalized or curHidden ~= expectedHidden or needHeal then
        if raw ~= normalized or curHidden ~= expectedHidden then
            syncBackgroundMode(normalized)
        end
        writeResolvedDerived()
        refreshTheme()
    end
end

local function regenerateBlurredWallpaper(strength)
    local script = SKIN:ReplaceVariables('#CURRENTPATH#MakeBlurredWallpaper.ps1')
    local outFile = SKIN:ReplaceVariables('#@#Wallpaper\\blurred.png')
    local rmExe = SKIN:ReplaceVariables('#PROGRAMPATH#Rainmeter.exe')
    local grp = getThemeGroup()
    local cmd = string.format(
        '["powershell.exe" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%s" -Strength %d -OutFile "%s" -RainmeterExe "%s" -ThemeGroup "%s"]',
        script, math.floor(tonumber(strength) or 0), outFile, rmExe, grp
    )
    SKIN:Bang(cmd)
end

function SetBackgroundMode(mode)
    local normalized = syncBackgroundMode(mode)
    if normalized == 'Wallpaper' then
        local strength = tonumber(SKIN:GetVariable('BlurStrength')) or 0
        if strength <= 0 then
            writeVar('BlurStrength', 50)
        end
    end
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

function SetBlurCorner(corner)
    local radiusMap = {
        Round = 32,
        RoundSmall = 16,
        NotRound = 0
    }
    local radius = radiusMap[corner]
    if not radius then return end
    writeVar('BlurCorner', corner)
    writeVar('CornerRadius', radius)
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

function StepCornerRadius(delta)
    local current = tonumber(SKIN:GetVariable('CornerRadius')) or 32
    local step = tonumber(delta) or 0
    local nextRadius = clamp(math.floor(current + step + 0.5), 0, 64)
    writeVar('CornerRadius', nextRadius)
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

function StepStrokeWidth(delta)
    local current = tonumber(SKIN:GetVariable('StrokeWidth')) or 1
    local step = tonumber(delta) or 0
    local nextWidth = clamp(math.floor(current + step + 0.5), 0, 6)
    writeVar('StrokeWidth', nextWidth)
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

-- ---------------------------------------------------------------
-- Opacity (BgAlpha: 0..255) & Blur Strength (0..100, Wallpaper mode)
-- Strictly independent: changing one never mutates the other.
-- ---------------------------------------------------------------
function SetOpacityFromMouse(mouseX, startX, trackWidth)
    local x = (tonumber(mouseX) or 0) - (tonumber(startX) or 0)
    local w = tonumber(trackWidth) or 324
    if w <= 0 then w = 324 end
    local alpha = clamp(math.floor((x / w) * 255 + 0.5), 0, 255)
    writeVar('BgAlpha', alpha)
    writeResolvedDerived({ BgAlpha = alpha })
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

function StepOpacity(delta)
    local current = tonumber(SKIN:GetVariable('BgAlpha')) or 26
    local step = tonumber(delta) or 0
    local alpha = clamp(current + step, 0, 255)
    writeVar('BgAlpha', alpha)
    writeResolvedDerived({ BgAlpha = alpha })
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

function SetBlurStrengthFromMouse(mouseX, startX, trackWidth)
    local x = (tonumber(mouseX) or 0) - (tonumber(startX) or 0)
    local w = tonumber(trackWidth) or 264
    if w <= 0 then w = 264 end
    local strength = clamp(math.floor((x / w) * 100 + 0.5), 0, 100)
    writeVar('BlurStrength', strength)
    writeVar('ActivePreset', 'None')
    if normalizeBackgroundMode(SKIN:GetVariable('BlurType', 'Wallpaper')) == 'Wallpaper' then
        regenerateBlurredWallpaper(strength)
    else
        refreshTheme()
    end
end

function StepBlurStrength(delta)
    local current = tonumber(SKIN:GetVariable('BlurStrength')) or 50
    local step = tonumber(delta) or 0
    local strength = clamp(math.floor(current + step + 0.5), 0, 100)
    writeVar('BlurStrength', strength)
    writeVar('ActivePreset', 'None')
    if normalizeBackgroundMode(SKIN:GetVariable('BlurType', 'Wallpaper')) == 'Wallpaper' then
        regenerateBlurredWallpaper(strength)
    else
        refreshTheme()
    end
end

function UpdateBlurredWallpaper()
    local strength = tonumber(SKIN:GetVariable('BlurStrength')) or 50
    regenerateBlurredWallpaper(strength)
end

function ToggleGlassBorder()
    local current = tonumber(SKIN:GetVariable('StrokeAlpha')) or 60
    local nextAlpha = (current > 0) and 0 or 60
    writeVar('StrokeAlpha', nextAlpha)
    writeResolvedDerived({ StrokeAlpha = nextAlpha })
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

-- ---------------------------------------------------------------
-- Color Target & Parsing (Supports #RRGGBB, RRGGBB, #RGB, R,G,B, rgb())
-- ---------------------------------------------------------------
local function getTargetColorKey()
    local key = SKIN:GetVariable('TargetColorKey', 'ColorAccentRGB')
    if not VALID_COLOR_KEYS[key] then return 'ColorAccentRGB' end
    return key
end

local TARGET_BTN_META = {
    { key = 'ColorAccentRGB',  btn = 'BtnTargetAccent',  txt = 'TxtTargetAccent'  },
    { key = 'ColorBgRGB',      btn = 'BtnTargetBg',      txt = 'TxtTargetBg'      },
    { key = 'ColorStrokeRGB',  btn = 'BtnTargetBorder',  txt = 'TxtTargetBorder'  },
    { key = 'ColorTextRGB',    btn = 'BtnTargetText',    txt = 'TxtTargetText'    },
    { key = 'ColorSubTextRGB', btn = 'BtnTargetSubText', txt = 'TxtTargetSubText' }
}

local SWATCH_META = {
    { rgb = '56,189,248',  meter = 'SwatchSky'     },
    { rgb = '37,99,235',   meter = 'SwatchBlue'    },
    { rgb = '245,158,11',  meter = 'SwatchAmber'   },
    { rgb = '72,209,204',  meter = 'SwatchTeal'    },
    { rgb = '244,114,182', meter = 'SwatchPink'    },
    { rgb = '52,211,153',  meter = 'SwatchEmerald' },
    { rgb = '239,68,68',   meter = 'SwatchRed'     }
}

local FONT_PRESET_META = {
    { var = 'FontUI',         val = 'thmanyah serif display',      btn = 'BtnPresetUIThmanyah',     txt = 'TxtPresetUIThmanyah'     },
    { var = 'FontUI',         val = 'Readex Pro',                  btn = 'BtnPresetUIReadex',       txt = 'TxtPresetUIReadex'       },
    { var = 'FontUI',         val = 'IBM Plex Sans Arabic',        btn = 'BtnPresetUIIBM',          txt = 'TxtPresetUIIBM'          },
    { var = 'FontArabic',     val = 'thmanyah serif display',      btn = 'BtnPresetArThmanyah',     txt = 'TxtPresetArThmanyah'     },
    { var = 'FontArabic',     val = 'Readex Pro',                  btn = 'BtnPresetArReadex',       txt = 'TxtPresetArReadex'       },
    { var = 'FontArabic',     val = 'IBM Plex Sans Arabic',        btn = 'BtnPresetArIBM',          txt = 'TxtPresetArIBM'          },
    { var = 'FontArabicBold', val = 'thmanyah serif display Bold', btn = 'BtnPresetArBoldThmanyah', txt = 'TxtPresetArBoldThmanyah' },
    { var = 'FontArabicBold', val = 'Readex Pro',                  btn = 'BtnPresetArBoldReadex',   txt = 'TxtPresetArBoldReadex'   },
    { var = 'FontArabicBold', val = 'IBM Plex Sans Arabic',        btn = 'BtnPresetArBoldIBM',      txt = 'TxtPresetArBoldIBM'      }
}

function SyncFontUI()
    local curUI = SKIN:GetVariable('FontUI', 'Readex Pro')
    local curAr = SKIN:GetVariable('FontArabic', 'Readex Pro')
    local curArB = SKIN:GetVariable('FontArabicBold', 'Readex Pro')
    local curSize = SKIN:GetVariable('FontSizeBase', '12')

    SKIN:Bang('!SetOption', 'TxtInputFontUI', 'Text', curUI)
    SKIN:Bang('!SetOption', 'TxtInputFontArabic', 'Text', curAr)
    SKIN:Bang('!SetOption', 'TxtInputFontArabicBold', 'Text', curArB)
    SKIN:Bang('!SetOption', 'MeterFontSizeVal', 'Text', curSize .. ' px')

    local currentMap = {
        FontUI = string.lower(curUI),
        FontArabic = string.lower(curAr),
        FontArabicBold = string.lower(curArB)
    }
    for _, item in ipairs(FONT_PRESET_META) do
        local isAct = (currentMap[item.var] == string.lower(item.val))
        local shape = isAct
            and 'Rectangle 0,0,132,24,#ControlRadius# | #ActiveFill# | #ActiveStroke#'
            or  'Rectangle 0,0,132,24,#ControlRadius# | #PillFill# | #PillStroke#'
        local fg = isAct and '#ColorAccent#' or '#ColorSecondary#'
        SKIN:Bang('!SetOption', item.btn, 'Shape', shape)
        SKIN:Bang('!SetOption', item.txt, 'FontColor', fg)
    end
end

local function applyFontKey(varKey, fontName)
    if not fontName then return end
    local clean = string.gsub(tostring(fontName), '^%s*(.-)%s*$', '%1')
    if clean == '' then return end
    SKIN:Bang('!SetVariable', varKey, clean)
    writeVar(varKey, clean)
    writeVar('ActivePreset', 'None')
    SyncFontUI()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
    refreshTheme()
end

function SetFontUI(name)
    applyFontKey('FontUI', name)
end

function SetFontArabic(name)
    applyFontKey('FontArabic', name)
end

function SetFontArabicBold(name)
    applyFontKey('FontArabicBold', name)
end

function StepFontSize(delta)
    local current = tonumber(SKIN:GetVariable('FontSizeBase')) or 12
    local step = tonumber(delta) or 0
    local nextSize = clamp(math.floor(current + step + 0.5), 8, 24)
    SKIN:Bang('!SetVariable', 'FontSizeBase', tostring(nextSize))
    writeVar('FontSizeBase', nextSize)
    writeVar('ActivePreset', 'None')
    SyncFontUI()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
    refreshTheme()
end

function SyncTargetColorUI()
    local key = getTargetColorKey()
    local rgb = normalizeRgb(SKIN:GetVariable(key, '72,209,204')) or '72,209,204'

    SKIN:Bang('!SetVariable', 'CurrentTargetRGB', rgb)
    SKIN:Bang('!SetOption', 'MeterAccentLabel', 'Text', 'Theme Colors (' .. key .. ')')
    SKIN:Bang('!SetOption', 'TxtInputAccent', 'Text', 'HEX / RGB: ' .. rgb)
    SKIN:Bang('!SetOption', 'MeasureInputAccentColor', 'DefaultValue', rgb)
    SKIN:Bang('!SetOption', 'MeasureAccentSwatch', 'String', rgb)
    SKIN:Bang('!SetOption', 'MeterCurrentColorPreview', 'Shape2', 'Rectangle 5,5,24,16,5 | Fill Color ' .. rgb .. ',255 | StrokeWidth 1 | Stroke Color #ColorText#')
    SKIN:Bang('!SetOption', 'TxtCurrentColorPreview', 'Text', rgb)

    for _, item in ipairs(TARGET_BTN_META) do
        local isAct = (item.key == key)
        local shape = isAct
            and 'Rectangle 0,0,76,24,#ControlRadius# | #ActiveFill# | #ActiveStroke#'
            or  'Rectangle 0,0,76,24,#ControlRadius# | #PillFill# | #PillStroke#'
        local fg = isAct and '#ColorAccent#' or '#ColorSecondary#'
        SKIN:Bang('!SetOption', item.btn, 'Shape', shape)
        SKIN:Bang('!SetOption', item.txt, 'FontColor', fg)
    end

    for _, sw in ipairs(SWATCH_META) do
        local isMatch = (sw.rgb == rgb)
        local shape = isMatch
            and ('Rectangle 0,0,26,26,#SwatchRadius# | Fill Color ' .. sw.rgb .. ',255 | StrokeWidth 2.5 | Stroke Color #ColorText#')
            or  ('Rectangle 0,0,26,26,#SwatchRadius# | Fill Color ' .. sw.rgb .. ',255 | StrokeWidth 1 | Stroke Color #GlassStroke#')
        SKIN:Bang('!SetOption', sw.meter, 'Shape', shape)
    end
end

function SetColorTarget(key)
    if not VALID_COLOR_KEYS[key] then return end
    local rgb = normalizeRgb(SKIN:GetVariable(key, '72,209,204'))
    if not rgb then return end
    SKIN:Bang('!SetVariable', 'TargetColorKey', key)
    SKIN:Bang('!SetVariable', 'CurrentTargetRGB', rgb)
    writeVar('TargetColorKey', key)
    local ov = {}
    ov[key] = rgb
    writeResolvedDerived(ov)
    writeVar('ActivePreset', 'None')
    SyncTargetColorUI()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
    refreshTheme()
end

function ApplyColorSwatch(rgb)
    if not rgb or rgb == '' then return end
    local r, g, b = string.match(tostring(rgb), '^%s*(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%s*$')
    if not (r and g and b) then return end
    local clean = string.format('%d,%d,%d', clamp(tonumber(r), 0, 255), clamp(tonumber(g), 0, 255), clamp(tonumber(b), 0, 255))
    local key = getTargetColorKey()
    SKIN:Bang('!SetVariable', key, clean)
    SKIN:Bang('!SetVariable', 'CurrentTargetRGB', clean)
    writeVar(key, clean)
    local ov = {}
    ov[key] = clean
    writeResolvedDerived(ov)
    writeVar('ActivePreset', 'None')
    SyncTargetColorUI()
    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
    refreshTheme()
end

function SetAccentColor(input)
    if not input then return end
    local s = string.gsub(tostring(input), '^%s*(.-)%s*$', '%1')
    if s == '' then return end

    -- Strip optional rgb(...) wrapper
    local inner = string.match(s, '^[rR][gG][bB]%s*%((.-)%)$')
    if inner then s = inner end

    local r, g, b

    -- Check R,G,B format (supports negative/out-of-range numbers and clamps them)
    local mr, mg, mb = string.match(s, '^(-?%d+)%s*,%s*(-?%d+)%s*,%s*(-?%d+)$')
    if mr and mg and mb then
        r = clamp(tonumber(mr), 0, 255)
        g = clamp(tonumber(mg), 0, 255)
        b = clamp(tonumber(mb), 0, 255)
    else
        -- Check HEX format (#RRGGBB, RRGGBB, #RGB, RGB)
        local hex = string.gsub(s, '^#', '')
        if #hex == 3 then
            local h1, h2, h3 = string.match(hex, '^(%x)(%x)(%x)$')
            if h1 then
                r = tonumber(h1 .. h1, 16)
                g = tonumber(h2 .. h2, 16)
                b = tonumber(h3 .. h3, 16)
            end
        elseif #hex == 6 then
            local h1, h2, h3 = string.match(hex, '^(%x%x)(%x%x)(%x%x)$')
            if h1 then
                r = tonumber(h1, 16)
                g = tonumber(h2, 16)
                b = tonumber(h3, 16)
            end
        end
    end

    if r and g and b then
        local key = getTargetColorKey()
        local clean = string.format('%d,%d,%d', r, g, b)
        SKIN:Bang('!SetVariable', key, clean)
        SKIN:Bang('!SetVariable', 'CurrentTargetRGB', clean)
        writeVar(key, clean)
        local ov = {}
        ov[key] = clean
        writeResolvedDerived(ov)
        writeVar('ActivePreset', 'None')
        SyncTargetColorUI()
        SKIN:Bang('!UpdateMeter', '*')
        SKIN:Bang('!Redraw')
        refreshTheme()
    end
end

-- ---------------------------------------------------------------
-- Dark / Light Mode Switcher (Preserves ColorAccentRGB)
-- ---------------------------------------------------------------
local function applyThemeModeTokens(mode, customTokens)
    local t
    if mode == 'Light' then
        t = {
            ThemeMode = 'Light',
            ColorBgRGB = '248,250,254',
            ColorSurfaceRGB = '235,241,250',
            ColorStrokeRGB = '100,116,139',
            ColorTextRGB = '18,24,38',
            ColorSubTextRGB = '64,78,102',
            ColorHoverRGB = '15,23,42',
            ColorRingBackRGB = '24,30,44'
        }
    else
        t = {
            ThemeMode = 'Dark',
            ColorBgRGB = '16,22,34',
            ColorSurfaceRGB = '24,33,50',
            ColorStrokeRGB = '148,175,214',
            ColorTextRGB = '236,242,255',
            ColorSubTextRGB = '174,190,218',
            ColorHoverRGB = '255,255,255',
            ColorRingBackRGB = '255,255,255'
        }
    end
    if customTokens then
        for k, v in pairs(customTokens) do
            t[k] = v
        end
    end
    for k, v in pairs(t) do
        SKIN:Bang('!SetVariable', k, v)
        writeVar(k, v)
    end
    return t
end

function SetThemeMode(mode)
    local ov = applyThemeModeTokens(mode)
    writeResolvedDerived(ov)
    writeVar('ActivePreset', 'None')
    refreshTheme()
end

-- ---------------------------------------------------------------
-- Built-in & Custom Glass Presets (Wallpaper or Color only)
-- ---------------------------------------------------------------
local PRESETS = {
    -- Glass Presets
    FrostDark = {
        ThemeMode = 'Dark',
        BlurType = 'Wallpaper',
        BlurCorner = 'Round',
        CornerRadius = 32,
        StrokeWidth = 1,
        BgAlpha = 120,
        BlurStrength = 50,
        StrokeAlpha = 70,
        ColorBgRGB = '16,22,34',
        ColorSurfaceRGB = '24,33,50',
        ColorStrokeRGB = '148,175,214',
        ColorTextRGB = '236,242,255',
        ColorSubTextRGB = '174,190,218',
        ColorAccentRGB = '56,189,248'
    },
    ClearLight = {
        ThemeMode = 'Light',
        BlurType = 'Wallpaper',
        BlurCorner = 'RoundSmall',
        CornerRadius = 16,
        StrokeWidth = 1,
        BgAlpha = 165,
        BlurStrength = 40,
        StrokeAlpha = 55,
        ColorBgRGB = '248,250,254',
        ColorSurfaceRGB = '235,241,250',
        ColorStrokeRGB = '100,116,139',
        ColorTextRGB = '18,24,38',
        ColorSubTextRGB = '64,78,102',
        ColorAccentRGB = '37,99,235'
    },
    DeepMica = {
        ThemeMode = 'Dark',
        BlurType = 'Wallpaper',
        BlurCorner = 'Round',
        CornerRadius = 32,
        StrokeWidth = 1,
        BgAlpha = 145,
        BlurStrength = 35,
        StrokeAlpha = 45,
        ColorBgRGB = '12,15,24',
        ColorSurfaceRGB = '20,25,38',
        ColorStrokeRGB = '112,126,158',
        ColorTextRGB = '238,241,248',
        ColorSubTextRGB = '162,172,196',
        ColorAccentRGB = '245,158,11'
    },
    -- Brand Presets (Personal, Graphixy, Vectura — curated distinct palettes & geometry)
    BrandPersonal = {
        ThemeMode = 'Dark',
        BlurType = 'Wallpaper',
        BlurCorner = 'Round',
        CornerRadius = 28,
        StrokeWidth = 1,
        BgAlpha = 130,
        BlurStrength = 45,
        StrokeAlpha = 65,
        ColorBgRGB = '14,17,22',
        ColorSurfaceRGB = '23,28,36',
        ColorStrokeRGB = '148,163,184',
        ColorTextRGB = '244,243,238',
        ColorSubTextRGB = '178,184,196',
        ColorAccentRGB = '245,180,84'
    },
    BrandGraphixy = {
        ThemeMode = 'Dark',
        BlurType = 'Wallpaper',
        BlurCorner = 'Round',
        CornerRadius = 24,
        StrokeWidth = 1,
        BgAlpha = 136,
        BlurStrength = 48,
        StrokeAlpha = 68,
        ColorBgRGB = '17,15,31',
        ColorSurfaceRGB = '28,24,49',
        ColorStrokeRGB = '152,140,214',
        ColorTextRGB = '245,243,255',
        ColorSubTextRGB = '186,180,218',
        ColorAccentRGB = '236,96,178'
    },
    BrandVectura = {
        ThemeMode = 'Dark',
        BlurType = 'Wallpaper',
        BlurCorner = 'RoundSmall',
        CornerRadius = 18,
        StrokeWidth = 1,
        BgAlpha = 138,
        BlurStrength = 40,
        StrokeAlpha = 62,
        ColorBgRGB = '13,20,22',
        ColorSurfaceRGB = '21,31,34',
        ColorStrokeRGB = '112,162,156',
        ColorTextRGB = '238,248,247',
        ColorSubTextRGB = '166,196,192',
        ColorAccentRGB = '45,212,191'
    }
}

function ApplyPreset(name)
    local p = PRESETS[name]
    if not p then return end

    local prevBlur = tonumber(SKIN:GetVariable('BlurStrength')) or 50
    local customTokens = {
        ColorBgRGB = p.ColorBgRGB,
        ColorSurfaceRGB = p.ColorSurfaceRGB,
        ColorStrokeRGB = p.ColorStrokeRGB,
        ColorTextRGB = p.ColorTextRGB,
        ColorSubTextRGB = p.ColorSubTextRGB
    }
    local ov = applyThemeModeTokens(p.ThemeMode, customTokens)
    syncBackgroundMode(p.BlurType)
    writeVar('BlurCorner', p.BlurCorner)
    writeVar('CornerRadius', p.CornerRadius)
    writeVar('StrokeWidth', p.StrokeWidth or 1)
    writeVar('BgAlpha', p.BgAlpha)
    writeVar('BlurStrength', p.BlurStrength)
    writeVar('StrokeAlpha', p.StrokeAlpha)
    writeVar('ColorAccentRGB', p.ColorAccentRGB)
    writeVar('TargetColorKey', 'ColorAccentRGB')
    SKIN:Bang('!SetVariable', 'TargetColorKey', 'ColorAccentRGB')

    ov.BgAlpha = p.BgAlpha
    ov.StrokeAlpha = p.StrokeAlpha
    ov.ColorAccentRGB = p.ColorAccentRGB
    ov.TargetColorKey = 'ColorAccentRGB'
    writeResolvedDerived(ov)
    writeVar('ActivePreset', name)

    if p.BlurType == 'Wallpaper' and prevBlur ~= p.BlurStrength then
        regenerateBlurredWallpaper(p.BlurStrength)
    else
        refreshTheme()
    end
end

local CUSTOM_KEYS = {
    { key = 'ThemeMode', default = 'Dark' },
    { key = 'BlurType', default = 'Wallpaper' },
    { key = 'BlurCorner', default = 'Round' },
    { key = 'CornerRadius', default = '32' },
    { key = 'StrokeWidth', default = '1' },
    { key = 'BgAlpha', default = '120' },
    { key = 'BlurStrength', default = '50' },
    { key = 'StrokeAlpha', default = '70' },
    { key = 'ColorBgRGB', default = '16,22,34' },
    { key = 'ColorSurfaceRGB', default = '24,33,50' },
    { key = 'ColorStrokeRGB', default = '148,175,214' },
    { key = 'ColorTextRGB', default = '236,242,255' },
    { key = 'ColorSubTextRGB', default = '174,190,218' },
    { key = 'ColorAccentRGB', default = '56,189,248' },
    { key = 'ColorHoverRGB', default = '255,255,255' },
    { key = 'ColorRingBackRGB', default = '255,255,255' },
    { key = 'FontUI', default = 'Readex Pro' },
    { key = 'FontArabic', default = 'Readex Pro' },
    { key = 'FontArabicBold', default = 'Readex Pro' },
    { key = 'FontSizeBase', default = '12' }
}

function SaveCustomPreset()
    for _, item in ipairs(CUSTOM_KEYS) do
        local val = SKIN:GetVariable(item.key, item.default)
        if not val or val == '' then val = item.default end
        if item.key == 'BlurType' then val = normalizeBackgroundMode(val) end
        writeVar('CustomPreset' .. item.key, val)
    end
    writeVar('CustomPresetSaved', '1')
    writeVar('ActivePreset', 'Custom')
    refreshTheme()
end

function LoadCustomPreset()
    local savedMode = SKIN:GetVariable('CustomPresetThemeMode', 'Dark')
    if not savedMode or savedMode == '' then savedMode = 'Dark' end
    local ov = applyThemeModeTokens(savedMode)

    for _, item in ipairs(CUSTOM_KEYS) do
        if item.key ~= 'ThemeMode' then
            local val = SKIN:GetVariable('CustomPreset' .. item.key, '')
            if val and val ~= '' then
                if item.key == 'BlurType' then val = normalizeBackgroundMode(val) end
                writeVar(item.key, val)
                ov[item.key] = val
            elseif not VALID_COLOR_KEYS[item.key] and item.key ~= 'ColorSurfaceRGB' and item.key ~= 'ColorHoverRGB' and item.key ~= 'ColorRingBackRGB' then
                local def = item.default
                if item.key == 'BlurType' then def = normalizeBackgroundMode(def) end
                writeVar(item.key, def)
                ov[item.key] = def
            end
        end
    end
    syncBackgroundMode(SKIN:GetVariable('CustomPresetBlurType', 'Wallpaper'))
    writeResolvedDerived(ov)
    writeVar('ActivePreset', 'Custom')
    refreshTheme()
end

-- ---------------------------------------------------------------
-- Prayer Times Minute Offsets (-30..+30, step +-1; isolated from presets)
-- ---------------------------------------------------------------
local PRAYER_NAMES = { 'Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha' }
local VALID_PRAYER_NAMES = { Fajr = true, Dhuhr = true, Asr = true, Maghrib = true, Isha = true }

local function formatOffsetLabel(val)
    if val > 0 then return '+' .. tostring(val) end
    return tostring(val)
end

function SyncPrayerOffsetsUI()
    for _, name in ipairs(PRAYER_NAMES) do
        local val = clamp(math.floor((tonumber(SKIN:GetVariable('PrayerOffset' .. name, '0')) or 0) + 0.5), -30, 30)
        SKIN:Bang('!SetOption', 'TxtPrayerOff' .. name .. 'Val', 'Text', formatOffsetLabel(val))
        SKIN:Bang('!UpdateMeter', 'TxtPrayerOff' .. name .. 'Val')
    end
end

function StepPrayerOffset(prayerName, delta)
    if not VALID_PRAYER_NAMES[prayerName] then return end
    local key = 'PrayerOffset' .. prayerName
    local current = tonumber(SKIN:GetVariable(key, '0')) or 0
    local step = tonumber(delta) or 0
    local nextVal = clamp(math.floor(current + step + 0.5), -30, 30)
    SKIN:Bang('!SetVariable', key, tostring(nextVal))
    writeVar(key, tostring(nextVal))
    SyncPrayerOffsetsUI()
    SKIN:Bang('!Redraw')
    local rootCfg = SKIN:ReplaceVariables('#ROOTCONFIG#')
    SKIN:Bang('!Refresh', rootCfg .. '\\skins\\Prayer')
    SKIN:Bang('!Refresh', rootCfg .. '\\skins\\TaskbarStrip')
end

-- ---------------------------------------------------------------
-- Weather City (URL-encoded sync) & Optional OpenWeatherMap Key
-- ---------------------------------------------------------------
local function trimStr(s)
    if not s then return '' end
    return string.gsub(tostring(s), '^%s*(.-)%s*$', '%1')
end

local function urlEncodeCity(str)
    local s = trimStr(str)
    s = string.gsub(s, '([^%w%-_%.~,])', function(c)
        return string.format('%%%02X', string.byte(c))
    end)
    return s
end

function SyncWeatherApiUI()
    local key = trimStr(SKIN:GetVariable('APIKey', ''))
    local label = (key ~= '') and 'OpenWeatherMap active (click to edit/clear)' or 'Open-Meteo default (click to add OWM key)'
    SKIN:Bang('!SetOption', 'TxtInputWeatherApiKey', 'Text', label)
    SKIN:Bang('!UpdateMeter', 'TxtInputWeatherApiKey')
end

function SetPrayerCity(city)
    local clean = trimStr(city)
    if clean == '' then return end
    local encoded = urlEncodeCity(clean)
    local apiKey = trimStr(SKIN:GetVariable('APIKey', ''))
    local units = SKIN:GetVariable('Units', 'metric')
    local url = 'https://api.openweathermap.org/data/2.5/weather?q=' .. encoded .. '&units=' .. units .. '&appid=' .. apiKey

    writeVar('PrayerCity', clean)
    writeVar('Location', clean)
    writeVar('LocationEncoded', encoded)
    writeVar('URL', url)
    SKIN:Bang('!SetVariable', 'PrayerCity', clean)
    SKIN:Bang('!SetVariable', 'Location', clean)
    SKIN:Bang('!SetVariable', 'LocationEncoded', encoded)
    SKIN:Bang('!SetVariable', 'URL', url)
    refreshTheme()
end

function SetWeatherApiKey(rawKey)
    local clean = trimStr(rawKey)
    local disabled = (clean == '') and '1' or '0'
    local encoded = SKIN:GetVariable('LocationEncoded', 'Oued%20Athmania,DZ')
    local units = SKIN:GetVariable('Units', 'metric')
    local url = 'https://api.openweathermap.org/data/2.5/weather?q=' .. encoded .. '&units=' .. units .. '&appid=' .. clean

    writeVar('APIKey', clean)
    writeVar('WeatherOwmDisabled', disabled)
    writeVar('URL', url)
    SKIN:Bang('!SetVariable', 'APIKey', clean)
    SKIN:Bang('!SetVariable', 'WeatherOwmDisabled', disabled)
    SKIN:Bang('!SetVariable', 'URL', url)
    SyncWeatherApiUI()
    SKIN:Bang('!Redraw')
    local rootCfg = SKIN:ReplaceVariables('#ROOTCONFIG#')
    SKIN:Bang('!Refresh', rootCfg .. '\\skins\\Weather')
    SKIN:Bang('!Refresh', rootCfg .. '\\skins\\TaskbarStrip')
end


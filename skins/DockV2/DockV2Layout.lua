-- ═══════════════════════════════════════════════════════════════
-- DockV2Layout.lua
-- Dynamically shows/hides Dock V2 app slots from DockV2Vars.inc,
-- collapses unused space and group separators, and keeps hover
-- zoom centered on each tile's live X position.
-- When all 19 slots are visible, width is strictly 1622x100.
-- ═══════════════════════════════════════════════════════════════

local GROUPS = {
    { 0, 1, 2, 3 },             -- Browsers
    { 4, 5, 6, 7, 8, 9 },       -- Design & Video
    { 10, 11, 12 },             -- Office
    { 13, 14, 15, 16, 17, 18 }  -- Code, Notes & PWA
}

local PAD_X = 45
local TILE_W = 56
local TILE_GAP = 22
local STEP = TILE_W + TILE_GAP   -- 78
local SEP_W = 2
local SEP_Y = 24
local SEP_H = 52
local ICON_REST_OFFSET = 6       -- (56 - 44) / 2
local ICON_HOVER_OFFSET = 4      -- (56 - 48) / 2
local ICON_REST_Y = 28
local ICON_HOVER_Y = 26

local function setSlotActions(idx, tx)
    local tileName = 'MeterDockV2Tile' .. idx
    local iconName = 'MeterDockV2Icon' .. idx
    local over = string.format(
        '[!SetOption %s W "48"][!SetOption %s H "48"][!SetOption %s X "%d"][!SetOption %s Y "%d"][!SetOption %s Shape "Rectangle 0,0,#IconBox#,#IconBox#,#TileRadius# | Fill Color #DockTileHoverFill# | StrokeWidth 1 | Stroke Color #ColorAccent#"][!UpdateMeter %s][!UpdateMeter %s][!Redraw]',
        iconName, iconName, iconName, tx + ICON_HOVER_OFFSET, iconName, ICON_HOVER_Y, tileName, tileName, iconName
    )
    local leave = string.format(
        '[!SetOption %s W "#IconSize#"][!SetOption %s H "#IconSize#"][!SetOption %s X "%d"][!SetOption %s Y "%d"][!SetOption %s Shape "Rectangle 0,0,#IconBox#,#IconBox#,#TileRadius# | Fill Color #DockTileFill# | StrokeWidth 0"][!UpdateMeter %s][!UpdateMeter %s][!Redraw]',
        iconName, iconName, iconName, tx + ICON_REST_OFFSET, iconName, ICON_REST_Y, tileName, tileName, iconName
    )
    SKIN:Bang('!SetOption', tileName, 'MouseOverAction', over)
    SKIN:Bang('!SetOption', tileName, 'MouseLeaveAction', leave)
end

function ApplyLayout()
    local x = PAD_X
    local visibleGroups = 0
    local totalVisibleSlots = 0
    local sepIndex = 0

    -- Hide all 3 separators initially; we show only those between visible groups
    for s = 1, 3 do
        SKIN:Bang('!HideMeter', 'MeterDockV2Sep' .. s)
    end

    for _, group in ipairs(GROUPS) do
        local groupVisible = {}
        for _, idx in ipairs(group) do
            local flag = SKIN:GetVariable('DockSlot' .. idx, '1')
            if flag ~= '0' then
                table.insert(groupVisible, idx)
            else
                SKIN:Bang('!HideMeter', 'MeterDockV2Tile' .. idx)
                SKIN:Bang('!HideMeter', 'MeterDockV2Icon' .. idx)
            end
        end

        if #groupVisible > 0 then
            if visibleGroups > 0 then
                sepIndex = sepIndex + 1
                if sepIndex <= 3 then
                    local sepName = 'MeterDockV2Sep' .. sepIndex
                    SKIN:Bang('!SetOption', sepName, 'Shape',
                        string.format('Rectangle %d,%d,%d,%d,1 | Fill Color #DockDividerColor# | StrokeWidth 0',
                            x, SEP_Y, SEP_W, SEP_H))
                    SKIN:Bang('!ShowMeter', sepName)
                end
                x = x + SEP_W + TILE_GAP
            end

            for pos, idx in ipairs(groupVisible) do
                local tileName = 'MeterDockV2Tile' .. idx
                local iconName = 'MeterDockV2Icon' .. idx
                SKIN:Bang('!SetOption', tileName, 'X', tostring(x))
                SKIN:Bang('!SetOption', iconName, 'X', tostring(x + ICON_REST_OFFSET))
                setSlotActions(idx, x)
                SKIN:Bang('!ShowMeter', tileName)
                SKIN:Bang('!ShowMeter', iconName)
                totalVisibleSlots = totalVisibleSlots + 1
                if pos < #groupVisible then
                    x = x + STEP
                else
                    x = x + TILE_W + TILE_GAP
                end
            end
            visibleGroups = visibleGroups + 1
        end
    end

    local dockW
    if totalVisibleSlots == 0 then
        dockW = 140
    else
        -- Subtract trailing TILE_GAP after the last tile, add outer right margin
        dockW = (x - TILE_GAP) + PAD_X
    end

    local dockH = tonumber(SKIN:GetVariable('DockH', '100')) or 100
    SKIN:Bang('!SetVariable', 'DockW', tostring(dockW))
    SKIN:Bang('!SetVariable', 'Width', tostring(dockW))
    SKIN:Bang('!SetOption', 'MeterDockV2BG', 'Shape',
        string.format('Rectangle (#StrokeWidth#/2),(#StrokeWidth#/2),(%d-#StrokeWidth#),(%d-#StrokeWidth#),#DockRadius# | Fill Color #BgColor#,#BgAlpha# | StrokeWidth #StrokeWidth# | Stroke Color #BorderColor#,#BorderAlpha#',
            dockW, dockH))
    SKIN:Bang('!SetOption', 'MeterDockV2BG', 'Shape2',
        string.format('Rectangle 0,0,%d,%d,#DockRadius# | Fill Color 0,0,0,1 | StrokeWidth 0',
            dockW, dockH))
    SKIN:Bang('!SetOption', 'MeterGlassMask', 'Shape',
        string.format('Rectangle (#StrokeWidth#/2),(#StrokeWidth#/2),(%d-#StrokeWidth#),(%d-#StrokeWidth#),#BackdropRadius# | Fill Color 255,255,255,255 | StrokeWidth 0',
            dockW, dockH))
    local originX = tonumber(SKIN:GetVariable('MonitorOriginX', '0')) or 0
    local originY = tonumber(SKIN:GetVariable('MonitorOriginY', '0')) or 0
    SKIN:Bang('!SetOption', 'MeterGlassBlur', 'W', tostring(dockW))
    SKIN:Bang('!SetOption', 'MeterGlassBlur', 'ImageCrop',
        string.format('(#CURRENTCONFIGX# - %d),(#CURRENTCONFIGY# - %d),%d,%d,1',
            originX, originY, dockW, dockH))

    SKIN:Bang('!UpdateMeter', '*')
    SKIN:Bang('!Redraw')
end

function Initialize()
    -- ApplyLayout() is triggered by OnRefreshAction after all variables & meters initialize
end

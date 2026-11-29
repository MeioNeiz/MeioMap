-- Remembered zoom: each map keeps its zoom and position, across /reload and logout (kept in
-- MeioMapDB.zoomed). The client zooms out on every map change and every time the map opens
-- (ScrollContainer:ResetZoom); right after that, put back what the map had. Zoom is kept as a
-- multiple of the zoomed-out scale, so it survives switching between the small and the
-- maximised map.
local _, ns = ...

local container

-- mapID -> { zoom, x, y }; MeioMapDB only exists from our ADDON_LOADED on
local function Saved()
    local db = ns.db
    if not db then return {} end
    if type(db.zoomed) ~= "table" then db.zoomed = {} end
    return db.zoomed
end

local function Restore()
    local s = ns.db and ns.db.zoom and Saved()[container.mapID]
    if not (s and s.zoom and s.x and s.y) then return end
    local min, max = container:GetScaleForMinZoom(), container:GetScaleForMaxZoom()
    container:InstantPanAndZoom(math.min(s.zoom * min, max), s.x, s.y, true)
end

-- read every frame while the map is open: by the time a map change or ResetZoom runs, the
-- old map's view is already gone. Updated in place: no table per frame.
local function Track()
    local mapID, scale = container.mapID, container.targetScale
    if not (mapID and scale and container.targetScrollX) then return end
    local saved = Saved()
    local zoom = scale / container:GetScaleForMinZoom()
    if zoom < 1.01 then
        saved[mapID] = nil
        return
    end
    local s = saved[mapID]
    if not s then
        s = {}
        saved[mapID] = s
    end
    s.zoom, s.x, s.y = zoom, container.targetScrollX, container.targetScrollY
end


-- Smooth zoom (toggle smooth): finer wheel steps, eased, and the map point under the cursor
-- stays under it. The world map otherwise jumps between its few fixed steps
-- (SetShouldZoomInstantly). Blizzard's wheel handler is switched off with the client's own
-- NONE mode and ours runs from HookScript: no Blizzard script is replaced. Scale stays in
-- the client's own range: the art is 1002x668, deeper only blurs it.
local STEP, EASE = 1.15, 14
local anim, animMap, goal, anchorX, anchorY, offX, offY, oldMode

-- cursor's offset from the view's centre, container units, y down
local function CursorOffset()
    local x, y = GetCursorPosition()
    local es = container:GetEffectiveScale()
    local cx, cy = container:GetCenter()
    return x / es - cx, cy - y / es
end

local function PanFor(scale)
    return anchorX - container:NormalizeHorizontalSize(offX / scale),
        anchorY - container:NormalizeVerticalSize(offY / scale)
end

local function Animate(_, elapsed)
    local scale = container:GetCanvasScale()
    if not goal or container.mapID ~= animMap then
        anim:Hide()
        return
    end
    if math.abs(goal - scale) < goal * 0.002 then
        scale = goal
        anim:Hide()
    else
        scale = scale + (goal - scale) * math.min(1, EASE * elapsed)
    end
    local x, y = PanFor(scale)
    container:InstantPanAndZoom(scale, x, y, true)
end

local function OnWheel(_, delta)
    if not (ns.db and ns.db.smooth and container.zoomLevels) then return end
    local scale = container:GetCanvasScale()
    local min, max = container:GetScaleForMinZoom(), container:GetScaleForMaxZoom()
    goal = math.max(min, math.min(max, (anim:IsShown() and goal or scale) * STEP ^ delta))
    offX, offY = CursorOffset()
    anchorX = container:GetCurrentScrollX() + container:NormalizeHorizontalSize(offX / scale)
    anchorY = container:GetCurrentScrollY() + container:NormalizeVerticalSize(offY / scale)
    animMap = container.mapID
    anim:Show()
end

function ns.RefreshZoom()
    if not (anim and ns.db) then return end
    local none = MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE
    if ns.db.smooth then
        if container.mouseWheelZoomMode ~= none then
            oldMode = container.mouseWheelZoomMode
            container:SetMouseWheelZoomMode(none)
        end
    elseif oldMode then
        container:SetMouseWheelZoomMode(oldMode)
        oldMode = nil
        anim:Hide()
    end
end

function ns.SetupZoom(map)
    container = map.ScrollContainer
    if not (container and container.ResetZoom and container.InstantPanAndZoom) then return end
    hooksecurefunc(container, "ResetZoom", Restore)
    container:HookScript("OnUpdate", Track)
    if not (container.SetMouseWheelZoomMode and MAP_CANVAS_MOUSE_WHEEL_ZOOM_BEHAVIOR_NONE) then
        return
    end
    anim = CreateFrame("Frame", nil, map)
    anim:Hide()
    anim:SetScript("OnUpdate", Animate)
    container:HookScript("OnMouseWheel", OnWheel)
    map:HookScript("OnHide", function() anim:Hide() end)
    ns.RefreshZoom()
end

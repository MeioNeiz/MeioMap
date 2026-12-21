-- Your position inside an instance when UnitPosition gives none: super-track one flight
-- master pin at a time, read C_Navigation.GetDistance, and solve x, y, z by damped least
-- squares from 4 or more distances (anchors in DungeonData.lua). The player's own
-- super-track is saved first and put back on Stop, or at the next login after a /reload
-- mid-run. Each switch fires SUPER_TRACKING_CHANGED, which keeps Blizzard's on-screen
-- marker transparent for 0.2 s, so cycling faster than that never shows it. Distances that
-- come back secret or 0 give no fix: the arrow just stays hidden.
local _, ns = ...

local PIN_TYPE = Enum and Enum.SuperTrackingMapPinType
local TAXI = PIN_TYPE and PIN_TYPE.TaxiNode
local MAP_PIN = Enum and Enum.SuperTrackingType and Enum.SuperTrackingType.MapPin
-- distances older than this (seconds) are left out: you move while the round goes on
local MAX_AGE = 1
-- worst root-mean-square misfit (yards) a fix may have, and how long a fix lasts
local MAX_RMS, FIX_LIFE = 8, 2
local canaccess = canaccessvalue or function() return true end

local Locate = {}
ns.Locate = Locate

local activeID, anchors, step, current, blocked
local dist = {} -- node -> { yards, time }
local fix -- { x, y, z, time }

local function Usable()
    return TAXI and C_SuperTrack and C_SuperTrack.SetSuperTrackedMapPin
        and C_SuperTrack.ClearAllSuperTracked and C_Navigation and C_Navigation.GetDistance
        and ns.TAXI_POS
end

local function Snapshot()
    local st, saved = C_SuperTrack, { who = UnitGUID("player") }
    if st.IsSuperTrackingMapPin and st.IsSuperTrackingMapPin() then
        saved.pinType, saved.pinID = st.GetSuperTrackedMapPin()
    end
    if st.IsSuperTrackingUserWaypoint and st.IsSuperTrackingUserWaypoint() then
        saved.waypoint = true
    end
    local quest = st.GetSuperTrackedQuestID and st.GetSuperTrackedQuestID()
    if quest and quest ~= 0 then saved.quest = quest end
    return saved
end

-- quest, then waypoint, then pin: the last set wins if the client keeps only one
local function Restore(saved)
    local st = C_SuperTrack
    st.ClearSuperTrackedMapPin()
    if saved.quest and st.SetSuperTrackedQuestID then st.SetSuperTrackedQuestID(saved.quest) end
    if saved.waypoint and st.SetSuperTrackedUserWaypoint then
        st.SetSuperTrackedUserWaypoint(true)
    end
    if saved.pinType and saved.pinID then st.SetSuperTrackedMapPin(saved.pinType, saved.pinID) end
end

-- this instance's anchors usable by your faction
local function Anchors(d)
    local f = UnitFactionGroup("player")
    local bit = f == "Alliance" and 1 or f == "Horde" and 2 or 3
    local list = {}
    for id in d.anchors:gmatch("%d+") do
        local p = ns.TAXI_POS[tonumber(id)]
        if p and p[4] % (bit * 2) >= bit then list[#list + 1] = tonumber(id) end
    end
    return list
end

-- 3x3 solve by Cramer's rule; nil when singular
local function Solve3(a, b)
    local function Det(m)
        return m[1][1] * (m[2][2] * m[3][3] - m[2][3] * m[3][2])
            - m[1][2] * (m[2][1] * m[3][3] - m[2][3] * m[3][1])
            + m[1][3] * (m[2][1] * m[3][2] - m[2][2] * m[3][1])
    end
    local det = Det(a)
    if math.abs(det) < 1e-12 then return end
    local out = {}
    for c = 1, 3 do
        local m = { { a[1][1], a[1][2], a[1][3] }, { a[2][1], a[2][2], a[2][3] },
            { a[3][1], a[3][2], a[3][3] } }
        for r = 1, 3 do m[r][c] = b[r] end
        out[c] = Det(m) / det
    end
    return out
end

-- Levenberg-Marquardt on |X - p| = d. Anchors sit near one height, so z is weak; the damping
-- keeps it from running off without hurting x and y.
local function Fit(points, x, y, z)
    local lambda = 1e-3
    local function Cost(px, py, pz)
        local sum = 0
        for _, p in ipairs(points) do
            local r = math.sqrt((px - p[1]) ^ 2 + (py - p[2]) ^ 2 + (pz - p[3]) ^ 2) - p[4]
            sum = sum + r * r
        end
        return sum
    end
    local cost = Cost(x, y, z)
    for _ = 1, 20 do
        local a = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
        local g = { 0, 0, 0 }
        for _, p in ipairs(points) do
            local dx, dy, dz = x - p[1], y - p[2], z - p[3]
            local len = math.sqrt(dx * dx + dy * dy + dz * dz)
            if len > 1e-6 then
                local j = { dx / len, dy / len, dz / len }
                local res = len - p[4]
                for r = 1, 3 do
                    g[r] = g[r] - j[r] * res
                    for c = 1, 3 do a[r][c] = a[r][c] + j[r] * j[c] end
                end
            end
        end
        for r = 1, 3 do a[r][r] = a[r][r] * (1 + lambda) + 1e-9 end
        local delta = Solve3(a, g)
        if not delta then break end
        local nx, ny, nz = x + delta[1], y + delta[2], z + delta[3]
        local nextCost = Cost(nx, ny, nz)
        if nextCost < cost then
            x, y, z, cost = nx, ny, nz, nextCost
            lambda = lambda / 10
            if math.abs(delta[1]) + math.abs(delta[2]) + math.abs(delta[3]) < 0.01 then break end
        else
            lambda = lambda * 10
        end
    end
    return x, y, z, math.sqrt(cost / #points)
end

local function Update(now, guessX, guessY)
    local points = {}
    for node, r in pairs(dist) do
        local p = ns.TAXI_POS[node]
        if p and now - r[2] <= MAX_AGE then points[#points + 1] = { p[1], p[2], p[3], r[1] } end
    end
    if #points < 4 then return end
    local x, y, z = guessX or 0, guessY or 0, 0
    if fix then x, y, z = fix[1], fix[2], fix[3] end
    local rms
    x, y, z, rms = Fit(points, x, y, z)
    if rms <= MAX_RMS then fix = { x, y, z, now } end
end

local function Reset()
    activeID, anchors, current, fix = nil, nil, nil, nil
    step = 0
    wipe(dist)
end

-- the player picked something to track mid-run: theirs now, no more pins till Stop
local function TheirsNow()
    local st = C_SuperTrack
    if MAP_PIN and st.GetHighestPrioritySuperTrackingType then
        local kind = st.GetHighestPrioritySuperTrackingType()
        if not canaccess(kind) or kind ~= MAP_PIN then return true end
    end
    local pinType, pinID = st.GetSuperTrackedMapPin()
    return not (canaccess(pinType) and canaccess(pinID) and pinType == TAXI
        and pinID == current)
end

-- Puts the player's own super-track back. Also when the map reopens after a /reload.
function Locate.Stop()
    local saved = ns.db and ns.db.locateSaved
    if type(saved) == "table" and Usable() then
        ns.db.locateSaved = nil
        -- not over something you picked since the last step, nor another character's
        local who = UnitGUID("player")
        if not (current and TheirsNow()) and (saved.who == nil or saved.who == who) then
            Restore(saved)
        end
    end
    Reset()
    blocked = nil
end

-- One step of the round: read the pin set last step, set the next. guessX/Y: where to start
-- the first fit (the shown level's middle).
function Locate.Step(mapID, guessX, guessY)
    local d = ns.DUNGEONS[mapID]
    if blocked or not (Usable() and d and d.anchors and ns.db) then return end
    local st = C_SuperTrack
    if activeID ~= mapID then
        Reset()
        anchors = Anchors(d)
        if #anchors < 4 then return end
        activeID = mapID
        if type(ns.db.locateSaved) ~= "table" then ns.db.locateSaved = Snapshot() end
        st.ClearAllSuperTracked()
    end
    local now = GetTime()
    if current then
        if TheirsNow() then
            ns.db.locateSaved = nil
            Reset()
            blocked = true
            return
        end
        local yards = C_Navigation.GetDistance()
        if canaccess(yards) and yards and yards > 0 then dist[current] = { yards, now } end
    end
    step = step % #anchors + 1
    current = anchors[step]
    st.SetSuperTrackedMapPin(TAXI, current)
    Update(now, guessX, guessY)
end

-- world x, y, z (UnitPosition order) while the fix is fresh
function Locate.Get()
    if fix and GetTime() - fix[4] <= FIX_LIFE then return fix[1], fix[2], fix[3] end
end

-- a /reload or crash mid-run left a taxi pin tracked: put the player's own back
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function()
    if ns.db and type(ns.db.locateSaved) == "table" and not activeID then Locate.Stop() end
end)

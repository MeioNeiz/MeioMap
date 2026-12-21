-- Party dots where the client keeps party positions from us: each MeioMap with "Your
-- position" on tells the group its own spot inside an instance over addon messages, at most
-- every SEND_EVERY seconds and only when it moved, plus a heartbeat. The spot comes from
-- UnitPosition (any time inside) or Locate.lua's fix (while your dungeon map is open: it
-- borrows the super-track, so never in the background). The client blocks addon messages in
-- some instance fights; dots then go stale and hide.
local _, ns = ...

local PREFIX = "MeioMap"
local SEND_EVERY, HEARTBEAT, MOVED, STALE = 2, 6, 3, 8
local canaccess = canaccessvalue or function() return true end
local GROUP_CHANNEL = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

local Share = {}
ns.Share = Share

local last -- { instance, x, y, time } of our last message
local tried = -SEND_EVERY -- GetTime of the last attempt, sent or not
local spots = {} -- sender name as Ambiguate gives it -> { instance, x, y, time }

local function Channel()
    if LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return "INSTANCE_CHAT"
    end
    if IsInRaid() then return "RAID" end
    if IsInGroup() then return "PARTY" end
end

function Share.Send(instance, wx, wy)
    if not ns.PositionOn() then return end
    local channel = Channel()
    if not (channel and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    local now = GetTime()
    if now - tried < SEND_EVERY then return end
    if last and last[1] == instance and now - last[4] < HEARTBEAT
        and math.abs(wx - last[2]) + math.abs(wy - last[3]) < MOVED then
        return
    end
    local x, y = math.floor(wx + 0.5), math.floor(wy + 0.5)
    local msg = ("P1;%d;%d;%d"):format(instance, x, y)
    tried = now
    -- blocked or throttled gives a result code other than 0: try again next time round
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, channel)
    if ok and (result == nil or result == true or result == 0) then last = { instance, x, y, now } end
end

local function Key(unit)
    local name, realm = UnitName(unit)
    if not (canaccess(name) and name) then return end
    if canaccess(realm) and realm and realm ~= "" then return name .. "-" .. realm end
    return name
end

-- a group member's last told spot in this instance, while fresh
function Share.Get(unit, instance)
    local key = Key(unit)
    local s = key and canaccess(key) and spots[key]
    if s and s[1] == instance and GetTime() - s[4] <= STALE then return s[2], s[3] end
end

local function Receive(text, channel, sender)
    if not (ns.PositionOn() and GROUP_CHANNEL[channel]) then return end
    local instance, x, y = text:match("^P1;(%d+);(%-?%d+);(%-?%d+)$")
    if not instance then return end
    local name = Ambiguate and Ambiguate(sender, "none") or sender
    spots[name] = { tonumber(instance), tonumber(x), tonumber(y), GetTime() }
end

-- UnitPosition answers without the map open: tell the group even with it closed
local function Background()
    if not ns.PositionOn() then return end
    local _, kind, _, _, _, _, _, id = GetInstanceInfo()
    if kind == "none" or not (id and ns.DUNGEONS and ns.DUNGEONS[id]) then return end
    local wx, wy, _, instance = UnitPosition("player")
    if canaccess(wx) and canaccess(wy) and canaccess(instance) and wx and wy
        and instance == id then
        Share.Send(id, wx, wy)
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("CHAT_MSG_ADDON")
events:SetScript("OnEvent", function(_, event, prefix, text, channel, sender)
    if event == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
            C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
        end
        C_Timer.NewTicker(SEND_EVERY, Background)
        return
    end
    if not (canaccess(prefix) and prefix == PREFIX and canaccess(text)
        and canaccess(channel) and canaccess(sender))
        or type(text) ~= "string" or type(sender) ~= "string" then
        return
    end
    Receive(text, channel, sender)
end)

local widget = widget ---@type Widget

function widget:GetInfo()
	return {
		name = "Ping Guard",
		desc = "Replaces Mapmark Ping: rate-limits ping sounds per player, and plays at most one sound per burst for pings that aren't on your own units. No limits while spectating.",
		author = "OmarElabd",
		date = "December 2026",
		license = "GNU GPL, v2 or later",
		layer = 0,
		enabled = true,
		replaces = "Mapmark Ping",
	}
end

--------------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------------

-- A ping counts as "yours" when one of your units is within this many elmos of it.
local MY_STUFF_RADIUS = 400

-- Pings on your stuff: each player gets a burst of BURST sounds, then one more every REFILL_SECONDS.
local MINE_BURST = 2
local MINE_REFILL_SECONDS = 3

-- Pings on anything else: "once" = one sound per burst, "never" = silent.
-- A burst ends once that player has gone OTHER_QUIET_SECONDS without pinging off your stuff.
local OTHER_MODE = "once"
local OTHER_QUIET_SECONDS = 10

-- Never play two ping sounds closer together than this, whoever sent them.
local GLOBAL_MIN_GAP = 0.25

-- Your own pings skip the limits. Set true to test the limits solo in a skirmish.
local THROTTLE_OWN_PINGS = false

local mapmarkFile = "sounds/ui/mappoint2.wav"
local volume = 0.6

--------------------------------------------------------------------------------

local spGetUnitsInCylinder = Spring.GetUnitsInCylinder
local spGetMyTeamID = Spring.GetMyTeamID
local spGetLocalPlayerID = Spring.GetLocalPlayerID
local spGetSpectatingState = Spring.GetSpectatingState
local spPlaySoundFile = Spring.PlaySoundFile

local now = 0 -- seconds, advanced in Update (keeps running while paused)
local lastSoundTime = -math.huge
local mineTokens = {} -- [playerID] = { tokens, lastRefill }
local otherLast = {} -- [playerID] = time of that player's last off-your-stuff ping

local function isOnMyStuff(x, z)
	local units = spGetUnitsInCylinder(x, z, MY_STUFF_RADIUS, spGetMyTeamID())
	return units ~= nil and #units > 0
end

local function takeMineToken(playerID)
	local b = mineTokens[playerID]
	if not b then
		b = { tokens = MINE_BURST, lastRefill = now }
		mineTokens[playerID] = b
	end
	local refills = math.floor((now - b.lastRefill) / MINE_REFILL_SECONDS)
	if refills > 0 then
		b.tokens = math.min(MINE_BURST, b.tokens + refills)
		b.lastRefill = b.lastRefill + refills * MINE_REFILL_SECONDS
	end
	if b.tokens >= 1 then
		if b.tokens == MINE_BURST then
			b.lastRefill = now -- refill clock starts when the bucket stops being full
		end
		b.tokens = b.tokens - 1
		return true
	end
	return false
end

local function allowOther(playerID)
	local last = otherLast[playerID]
	otherLast[playerID] = now -- every ping, heard or not, extends the burst
	if OTHER_MODE == "never" then
		return false
	end
	return last == nil or (now - last) >= OTHER_QUIET_SECONDS
end

local function shouldPlay(playerID, x, z)
	if spGetSpectatingState() then
		return true -- spectating (incl. after resigning or dying): behave exactly like stock Mapmark Ping
	end
	if playerID == spGetLocalPlayerID() and not THROTTLE_OWN_PINGS then
		return true
	end
	local gapOk = (now - lastSoundTime) >= GLOBAL_MIN_GAP
	if isOnMyStuff(x, z) then
		return gapOk and takeMineToken(playerID) -- don't spend a token on a sound the gap would drop
	end
	return allowOther(playerID) and gapOk
end

--------------------------------------------------------------------------------

function widget:Initialize()
	-- same API as Mapmark Ping, so the volume slider in Settings > Sound keeps working
	WG.mapmarkping = {
		getMapmarkVolume = function()
			return volume
		end,
		setMapmarkVolume = function(value)
			volume = value
		end,
	}
end

function widget:Shutdown()
	WG.mapmarkping = nil
end

function widget:Update(dt)
	now = now + dt
end

function widget:MapDrawCmd(playerID, cmdType, x, y, z, a, b, c)
	if cmdType ~= "point" then
		return
	end
	if WG.ignoreList and WG.ignoreList.isPlayerIgnored(playerID) then
		return
	end
	if not shouldPlay(playerID, x, z) then
		return
	end
	lastSoundTime = now
	spPlaySoundFile(mapmarkFile, volume * 20, x, y, z, nil, nil, nil, "ui")
	spPlaySoundFile(mapmarkFile, volume * 0.3, nil, "ui") -- still audible when far away
end

function widget:GetConfigData()
	return { volume = volume }
end

function widget:SetConfigData(data)
	if data.volume ~= nil then
		volume = data.volume
	end
end

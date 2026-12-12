-- The cast bar (Interface › Cast Bar): FamiliarPad's own bar for your casts, or the game's, or none;
-- and the target's cast bar, the game's own on the Target Frame, with an orange edge when its
-- spell can be interrupted.
--
-- FamiliarPad's bar sits above FamiliarPad's bar, where the game's Cast Bar is (so Edit Mode's Cast Bar
-- piece moves it), or below the middle of the screen. It reads the game's cast functions
-- (UnitCastingInfo, UnitChannelInfo) on the spell cast events and runs only while a cast does.
-- The game's own cast bar is made see-through, never hidden or moved, so nothing taints, the
-- way the game's crossbar is (UI/Bar.lua). Latency Shading shades the end of the bar by your
-- latency (GetNetStats): a key pressed in the shade still queues the next spell in time.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

ns.defaults.cast = {
	show = "padline", -- "padline", "game" or "none"
	where = "bar", -- "bar" (above FamiliarPad's bar), "game" (where the game's Cast Bar is), "centre"
	width = 300,
	height = 18,
	name = true,
	time = "left", -- "left" (1.2 s), "total" (1.2 / 3.0 s) or "off"
	target = "game", -- "game" (on the Target Frame) or "off"
	interrupt = "edge", -- "edge" (orange edge when it can be interrupted) or "game"
	hideGame = true, -- the game's cast bar see-through while FamiliarPad's shows
	latency = true,
}

local CastBar = {}
UI.CastBar = CastBar

local ORANGE = { 1, 0.604, 0.235, 1 }
local CAST = { 0.941, 0.706, 0.298, 1 }
local CHANNEL = { 0.498, 0.820, 0.498, 1 }
local FAILED = { 1, 0.341, 0.278, 1 }

local frame
local cast -- { name, start, finish (seconds), channel } while casting

-- (With the game's Gamepad mode off, FamiliarPad is off: the cast bars are the game's own.)
local ASLEEP = { show = "game", target = "game", interrupt = "game" }
local function Set(key)
	if ASLEEP[key] and not ns.Active() then
		return ASLEEP[key]
	end
	return ns.db and ns.db.cast and ns.db.cast[key]
end

local function Try(what, fn)
	local ok, problem = pcall(fn)
	if not ok then
		ns.Log("error", "cast bar %s: %s", what, tostring(problem))
	end
end

local function Seconds(value)
	return ("%.1f s"):format(math.max(0, value))
end

local function TimeText(now)
	local when = Set("time")
	if not cast or when == "off" then
		return ""
	end
	local left = cast.finish - now
	if when == "total" then
		return ("%.1f / %s"):format(math.max(0, left), Seconds(cast.finish - cast.start))
	end
	return Seconds(left)
end

local function Draw(now)
	if not frame or not cast then
		return
	end
	local span = math.max(cast.finish - cast.start, 0.001)
	local share = math.max(0, math.min(1, (now - cast.start) / span))
	if cast.channel then
		share = 1 - share
	end
	local inner = frame:GetWidth() - 2
	frame.fill:SetWidth(math.max(1, inner * share))
	frame.time:SetText(TimeText(now))
end

local function OnUpdate(_, elapsed)
	if not cast then
		frame:SetScript("OnUpdate", nil)
		return
	end
	local now = GetTime()
	Draw(now)
	if now >= cast.finish then
		if cast.test and CastBar.testing then
			cast.start, cast.finish = now, now + 2 -- (the test cast runs over and over)
			return
		end
		cast = nil
		frame:SetScript("OnUpdate", nil)
		frame:Hide()
	end
end

-- The game's own cast bar: see-through while FamiliarPad's shows (or when None is picked).
function CastBar.GameBar()
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	if not game or InCombatLockdown() then
		return
	end
	local show = Set("show")
	local alpha = (show == "none" or (show == "padline" and Set("hideGame"))) and 0 or 1
	if game:GetAlpha() ~= alpha then
		Try("game alpha", function() game:SetAlpha(alpha) end)
		ns.Log("ui", "game's cast bar alpha %d", alpha)
	end
end

-- The target's cast bar: the game's own, see-through when Off; the orange edge on top of it.
local function TargetBar()
	return _G.TargetFrameSpellBar or (_G.TargetFrame and _G.TargetFrame.spellbar)
end

function CastBar.Target()
	local bar = TargetBar()
	if not bar then
		return
	end
	local alpha = Set("target") == "off" and 0 or 1
	if bar:GetAlpha() ~= alpha then
		Try("target alpha", function() bar:SetAlpha(alpha) end)
	end
	if not CastBar.edge then
		local edge = CreateFrame("Frame", nil, UIParent)
		UI.Name(edge, "castbar.edge")
		edge:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
		edge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
		edge.lines = { UI.Line(edge, "TOP"), UI.Line(edge, "BOTTOM"), UI.Line(edge, "LEFT"), UI.Line(edge, "RIGHT") }
		for _, line in ipairs(edge.lines) do
			UI.Fill(line, ORANGE)
		end
		edge:Hide()
		CastBar.edge = edge
	end
	-- (In a fight the game hands these back as secret values: they can be passed on but never
	-- tested. the author, 9 Dec, got "boolean test on a secret boolean" on entering combat. A secret
	-- answer is an answer, so something is being cast; whether it can be interrupted goes
	-- straight into the edge's alpha, which takes a secret.)
	local secret = _G.issecretvalue
	local function There(value)
		return (secret and secret(value)) or value ~= nil
	end
	local name, _, _, _, _, _, _, locked = UnitCastingInfo("target")
	local casting = There(name)
	if not casting then
		local channel, _, _, _, _, _, channelLocked = UnitChannelInfo("target")
		casting, locked = There(channel), channelLocked
	end
	local edge = CastBar.edge
	local wanted = casting and Set("target") ~= "off" and Set("interrupt") == "edge"
	if not wanted then
		edge:Hide()
	elseif secret and secret(locked) then
		if edge.SetAlphaFromBoolean then
			edge:SetAlphaFromBoolean(locked, 0, 1)
			edge:Show()
		else
			edge:Hide()
		end
	else
		edge:SetAlpha(1)
		edge:SetShown(not locked)
	end
end

-- Where FamiliarPad's bar sits.
function CastBar.Place()
	if not frame then
		return
	end
	frame:ClearAllPoints()
	frame:SetWidth(Set("width") or 300)
	frame:SetHeight(Set("height") or 18)
	local where = Set("where")
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	local bar = UI.Bar and UI.Bar.root
	if where == "game" and game then
		frame:SetPoint("CENTER", game, "CENTER")
	elseif where == "centre" then
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
	elseif bar and bar:IsShown() then
		frame:SetPoint("BOTTOM", bar, "TOP", 0, 64)
	else
		frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 260)
	end
	frame.name:SetShown(Set("name"))
end

local function Make()
	frame = CreateFrame("Frame", nil, UIParent)
	UI.Name(frame, "castbar")
	frame:SetHeight(18)
	frame:SetFrameStrata("MEDIUM")
	UI.Background(frame, C.box)
	frame.edgeLines = { UI.Line(frame, "TOP"), UI.Line(frame, "BOTTOM"), UI.Line(frame, "LEFT"), UI.Line(frame, "RIGHT") }
	frame.fill = UI.Fill(frame:CreateTexture(nil, "ARTWORK"), CAST)
	frame.fill:SetPoint("TOPLEFT", 1, -1)
	frame.fill:SetPoint("BOTTOMLEFT", 1, 1)
	frame.latency = UI.Fill(frame:CreateTexture(nil, "OVERLAY"), { 1, 0.2, 0.2, 0.45 })
	frame.latency:SetPoint("TOPRIGHT", -1, -1)
	frame.latency:SetPoint("BOTTOMRIGHT", -1, 1)
	frame.name = UI.Text(frame, "GameFontHighlightSmall", C.text)
	frame.name:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 2, 3)
	frame.time = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.time:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -2, 3)
	frame:Hide()
	UI.AddRoot(frame)
end

-- Your latency in seconds (GetNetStats: the larger of home and world). The cast ring uses it too.
function CastBar.LatencySeconds()
	local _, _, home, world = GetNetStats()
	return math.max(home or 0, world or 0) / 1000
end

-- The player's cast now, read from the game: { name, icon, start, finish (seconds), channel, locked
-- (can't be interrupted) }, or nil. The bar and the cast ring on the crosshair (UI/CastRing.lua)
-- both read it, so they never disagree. (A secret answer in a fight is passed on, never tested:
-- locked is then treated as interruptible.)
function CastBar.Read()
	local name, _, icon, startMS, endMS, _, _, locked = UnitCastingInfo("player")
	local channel = false
	if not name then
		local channelLocked
		name, _, icon, startMS, endMS, _, channelLocked = UnitChannelInfo("player")
		channel, locked = name ~= nil, channelLocked
	end
	if not name or not startMS or not endMS then
		return nil
	end
	local secret = _G.issecretvalue
	if secret and secret(locked) then
		locked = false
	end
	return { name = name, icon = icon, start = startMS / 1000, finish = endMS / 1000, channel = channel, locked = locked and true or false }
end

local function Latency()
	if not Set("latency") or not cast then
		frame.latency:Hide()
		return
	end
	local seconds = CastBar.LatencySeconds()
	local share = math.min(1, seconds / math.max(cast.finish - cast.start, 0.001))
	local width = (frame:GetWidth() - 2) * share
	if width < 1 then
		frame.latency:Hide()
		return
	end
	frame.latency:SetWidth(width)
	frame.latency:ClearAllPoints()
	if cast.channel then -- (a channel ends at the left)
		frame.latency:SetPoint("TOPLEFT", 1, -1)
		frame.latency:SetPoint("BOTTOMLEFT", 1, 1)
	else
		frame.latency:SetPoint("TOPRIGHT", -1, -1)
		frame.latency:SetPoint("BOTTOMRIGHT", -1, 1)
	end
	frame.latency:Show()
end

-- A cast starts or changes: read it from the game.
function CastBar.Start()
	if Set("show") ~= "padline" then
		cast = nil
		if frame then frame:Hide() end
		return
	end
	if not frame then
		Make()
	end
	local read = CastBar.Read()
	if not read then
		return
	end
	local name, channel = read.name, read.channel
	cast = { name = name, start = read.start, finish = read.finish, channel = channel }
	CastBar.Place()
	UI.Fill(frame.fill, channel and CHANNEL or CAST)
	frame.name:SetText(name)
	Latency()
	Draw(GetTime())
	frame:Show()
	frame:SetScript("OnUpdate", OnUpdate)
	ns.Log("ui", "cast bar: %s %.1f s%s", name, cast.finish - cast.start, channel and " (channel)" or "")
end

-- A cast ends: done (the bar goes), or stopped (Interrupted, shown in red for a moment).
function CastBar.Stop(failed)
	if not frame or not cast then
		return
	end
	cast = nil
	frame:SetScript("OnUpdate", nil)
	if failed then
		UI.Fill(frame.fill, FAILED)
		frame.fill:SetWidth(frame:GetWidth() - 2)
		frame.name:SetText(_G.INTERRUPTED or "Interrupted")
		frame.time:SetText("")
		frame.latency:Hide()
		C_Timer.After(0.5, function()
			if not cast then frame:Hide() end
		end)
	else
		frame:Hide()
	end
end

function CastBar.Apply()
	CastBar.GameBar()
	CastBar.Target()
	CastBar.Ghost()
	if Set("show") ~= "padline" then
		CastBar.Stop()
	else
		CastBar.Place()
		if CastBar.testing and not cast then
			CastBar.Test(true)
		end
	end
end

-- Live preview with the game's own cast bars (the author, 9 Dec: "cast bar shows nothing in live
-- preview"; 12 Dec, Target Cast Bar: "It would be nice to have it with the actual game's castbar").
-- The game draws its bars only during a real cast, and their frames are the game's to run, so
-- nothing is cast on them: a sample cast of FamiliarPad's, drawn with the game's own cast bar art
-- (castingbarframe.xml, file 5612742: CastingBarFrameBaseTemplate and SmallCastingBarFrameTemplate)
-- at the game's bar's place and size, fills over 2 seconds, again and again. Your Cast Bar: over
-- the game's (where Edit Mode put it). Target Cast Bar: where the Target Frame draws its own, with
-- the orange edge when Interruptible Spells says so. None or Off: nothing shows.
local samples = {}
local SAMPLE_TIME = 2
local function SampleTick(sample, elapsed)
	sample.at = (sample.at + elapsed) % SAMPLE_TIME
	local share = sample.at / SAMPLE_TIME
	sample.fill:SetWidth(math.max(1, (sample:GetWidth() or 0) * share))
	sample.spark:ClearAllPoints()
	sample.spark:SetPoint("CENTER", sample, "LEFT", (sample:GetWidth() or 0) * share, 0)
end
local function Sample(key)
	local sample = samples[key]
	if sample then
		return sample
	end
	sample = CreateFrame("Frame", nil, UIParent)
	UI.Name(sample, "castbar.sample", "overlay")
	sample:SetFrameStrata("HIGH")
	local function Art(layer, sub, atlas)
		local texture = sample:CreateTexture(nil, layer, nil, sub)
		texture:SetAtlas(atlas)
		return texture
	end
	sample.textBox = Art("BACKGROUND", 0, "ui-castingbar-textbox")
	sample.textBox:SetPoint("TOPLEFT")
	sample.textBox:SetPoint("BOTTOMRIGHT", 0, -12)
	sample.back = Art("BACKGROUND", 2, "ui-castingbar-background")
	sample.back:SetPoint("TOPLEFT", -1, 1)
	sample.back:SetPoint("BOTTOMRIGHT", 1, -1)
	sample.fill = Art("ARTWORK", 0, "ui-castingbar-filling-standard")
	sample.fill:SetPoint("TOPLEFT")
	sample.fill:SetPoint("BOTTOMLEFT")
	sample.border = Art("ARTWORK", 4, "ui-castingbar-frame")
	sample.border:SetPoint("TOPLEFT", -2, 2)
	sample.border:SetPoint("BOTTOMRIGHT", 2, -2)
	sample.spark = Art("OVERLAY", 0, "ui-castingbar-pip")
	sample.spark:SetSize(6, 16)
	sample.text = sample:CreateFontString(nil, "OVERLAY", _G.SystemFont_Shadow_Small and "SystemFont_Shadow_Small" or "GameFontHighlightSmall")
	sample.text:SetPoint("TOP", sample, "BOTTOM", 0, -1)
	sample.text:SetText("Test Cast")
	-- (Interruptible Spells, Orange edge: as CastBar.Target draws it on the game's own.)
	sample.edge = CreateFrame("Frame", nil, sample)
	sample.edge:SetPoint("TOPLEFT", -2, 2)
	sample.edge:SetPoint("BOTTOMRIGHT", 2, -2)
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		UI.Fill(UI.Line(sample.edge, edge), ORANGE)
	end
	sample.at = 0
	sample:SetScript("OnUpdate", SampleTick)
	sample:Hide()
	UI.AddRoot(sample, true)
	samples[key] = sample
	return sample
end

-- Lays the sample over a game frame, its size; else at a fallback place. Returns it shown.
local function SampleOn(key, game, fallback)
	local sample = Sample(key)
	sample:ClearAllPoints()
	local width, height = game and game:GetWidth() or 0, game and game:GetHeight() or 0
	if game and game:GetCenter() and width > 0 and height > 0 then
		sample:SetScale((game:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1))
		sample:SetPoint("CENTER", game, "CENTER")
		sample:SetSize(width, height)
	else
		sample:SetScale(1)
		fallback(sample)
	end
	sample.at = 0
	sample:Show()
	return sample
end

function CastBar.Ghost()
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	if not (CastBar.testing and game and Set("show") == "game") then
		if samples.player then
			samples.player:Hide()
		end
		return nil
	end
	local sample = SampleOn("player", game, function(bar)
		bar:SetSize(208, 11)
		bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)
	end)
	sample.edge:Hide()
	return sample
end

-- Target Cast Bar's sample: where the Target Frame draws its cast bar, whether or not something
-- is targeted (with nothing targeted, under where the Target Frame sits).
function CastBar.TargetSample(on)
	if not (on and CastBar.testing and Set("target") ~= "off") then
		if samples.target then
			samples.target:Hide()
		end
		return nil
	end
	local target = _G.TargetFrame
	local sample = SampleOn("target", TargetBar(), function(bar)
		bar:SetSize(150, 10)
		if target and target:GetCenter() then
			bar:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 25, -10)
		else
			bar:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 270, -130)
		end
	end)
	sample.edge:SetShown(Set("interrupt") == "edge")
	return sample
end

-- Live preview (UI/Live.lua): a test cast of 2 seconds, over and over, while Interface › Cast
-- Bar shows. A real cast takes the bar over; the test comes back when the page next asks.
function CastBar.Test(on)
	CastBar.testing = on or nil
	CastBar.Ghost()
	if UI.CastRing then
		UI.CastRing.Test(on) -- (the ring on the crosshair runs its own test cast beside it)
	end
	if not on then
		CastBar.TargetSample(false)
	end
	if not on then
		if cast and cast.test then
			CastBar.Stop()
		end
		return
	end
	if Set("show") ~= "padline" or (cast and not cast.test) then
		return
	end
	if not frame then
		Make()
	end
	local now = GetTime()
	cast = { name = "Test Cast", start = now, finish = now + 2, channel = false, test = true }
	CastBar.Place()
	UI.Fill(frame.fill, CAST)
	frame.name:SetText(cast.name)
	frame.latency:Hide()
	Draw(now)
	frame:Show()
	frame:SetScript("OnUpdate", OnUpdate)
end

function CastBar.Frame()
	return frame
end

function CastBar.Casting()
	return cast
end

local function Player(fn)
	return function(_, unit, ...)
		if unit == "player" then fn(...) end
	end
end
for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
	ns.On(event, Player(CastBar.Start))
end
ns.On("UNIT_SPELLCAST_STOP", Player(function() CastBar.Stop(false) end))
ns.On("UNIT_SPELLCAST_CHANNEL_STOP", Player(function() CastBar.Stop(false) end))
ns.On("UNIT_SPELLCAST_INTERRUPTED", Player(function() CastBar.Stop(true) end))
ns.On("UNIT_SPELLCAST_FAILED", Player(function()
	if not UnitCastingInfo("player") and not UnitChannelInfo("player") then
		CastBar.Stop(true)
	end
end))
for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
	"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
	ns.On(event, function(_, unit)
		if unit == "target" then CastBar.Target() end
	end)
end
ns.On("PLAYER_TARGET_CHANGED", function() CastBar.Target() end)
ns.On("PLAYER_REGEN_ENABLED", function() CastBar.GameBar() end)
ns.On("PLAYER_ENTERING_WORLD", function() CastBar.Apply() end)
ns.Listen("ACTIVE_CHANGED", function() CastBar.Apply() end)

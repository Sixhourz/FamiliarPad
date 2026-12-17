-- Immersion Mode (the author, 12 Dec 8:55 AM CT; spec doc "Immersion Mode: one switch that clears the
-- screen for questing", board ImmersionMode): one press fades the utility parts of the screen
-- (chat, damage meters, other add-ons' windows, any of the game's Edit Mode pieces set On) and the
-- same press brings them back.
--
-- How it fades: Controller Forever's Safer Fades way (facts only, own code). One Alpha animation per
-- part, in an animation group owned by FamiliarPad's own frame, aimed at the part (SetTarget),
-- looping at the faded value. Nothing is called or written on the game's frame; stopping the
-- animation puts it back as it was. So the game's windows rule holds with no exception (CLAUDE.md
-- rule 11): verify.py fails a Hide, Show, SetAlpha, SetShown, ShowUIPanel, HideUIPanel or focus
-- manager call in this file.
-- Chat goes through Hide Chat's engine (its own written exception), so whispers still glow and toast.
-- The author's calls, 12 Dec 9:06-9:08 AM CT: a fight changes nothing (faded parts stay faded); the slice is
-- on the Main Menu's Right page after Hide Chat; at first only chat and damage meters fade.
-- With the game's Gamepad mode off it counts as paused (the lifecycle, the author 14 Dec "Everything off"):
-- every part comes back and its game settings go back, by the same path as a dungeon's pause; its switch is
-- kept, so Gamepad mode on again fades again.

local addonName, ns = ...

local Im = {}
ns.Immersion = Im
local part = ns.Part("Immersion")

ns.defaults.immersion = {
	chat = true, -- Chat (Hide Chat's engine)
	meters = true, -- other add-ons' damage meters (Details!, Recount, Skada)
	parts = { DamageMeter = true }, -- the game's Edit Mode pieces by frame name (the rest start Off)
	addons = {}, -- other add-ons by name (all start Off)
	combatText = false, -- Floating Combat Text (a game setting, put back on leaving)
	friendlyNames = false, -- Friendly Player Names (the same)
	pause = true, -- Pause in Dungeons and Raids
}
ns.charDefaults.immersion = { on = false, hidChat = false }

local FADE_OUT, FADE_IN, AFTER_POINTER = 0.3, 0.2, 0.3
local LOOP = 3600 -- (CF: one long loop at the faded value)

-- The game's settings it can turn off while on, each put back on leaving.
Im.CVARS = {
	{ key = "combatText", cvar = "floatingCombatTextCombatDamage", label = "Floating Combat Text" },
	{ key = "friendlyNames", cvar = "UnitNameFriendlyPlayerName", label = "Friendly Player Names" },
}

-- Damage meter add-ons, by the folder name issecurevariable gives.
local METERS = { Details = true, Recount = true, Skada = true }
local function Meter(addon)
	return METERS[addon] or addon:match("^Details") ~= nil or addon:match("^Skada") ~= nil or addon:match("^Recount") ~= nil
end
Im.IsMeter = Meter

local function Settings()
	return ns.db.immersion
end
local function Char()
	return ns.char.immersion
end

-- The game's Edit Mode pieces that are utility, not fight parts (spec: not in scope: the player,
-- target and bar; chat is Hide Chat's). By the game's system, or FamiliarPad's fixed ids without it.
local FIGHT = { ActionBar = true, CastBar = true, UnitFrame = true, ChatFrame = true, ExtraAbilities = true,
	EncounterBar = true, CooldownViewer = true, SwingTimer = true, EncounterEvents = true, PartyFrame = true,
	RaidFrame = true, ArenaFrame = true, BossFrame = true, PlayerFrame = true, TargetFrame = true, FocusFrame = true,
	PetFrame = true, PossessActionBar = true, StanceBar = true, PetActionBar = true, VehicleLeaveButton = true }
local FIGHT_IDS = { player = true, target = true, focus = true, party = true, castbar = true, chat = true,
	essential = true, utility = true, bufficons = true, buffbars = true }

local function SystemName(system)
	for name, value in pairs(Enum and Enum.EditModeSystem or {}) do
		if value == system then
			return name
		end
	end
end

local fades = {} -- frame -> { group, anim, base, now, from, to, start, length, out, key }

-- A frame add-on code may touch: not one of the game's forbidden frames (any call but IsForbidden on one
-- errors "Attempt to access forbidden object from code tainted by an AddOn": Start Immersion met one
-- among UIParent's children, the author's report 12 Dec 1:24 PM CT), and its name, or nil.
local Usable, NameOf = ns.Game.Usable, ns.Game.NameOf -- (Game/Frames.lua)
Im.Usable = Usable

-- Other parts of FamiliarPad use the same fades (rule 9). Progress Bars (UI/ProgressBars.lua) holds the
-- game's two status bar holders see-through while its own bars show, whether Immersion Mode is on
-- or not: Im.Hold(frame, true, part). And it stands in for them: while its bars show, Immersion's
-- rows for those holders fade FamiliarPad's bars instead (Im.StandIn(key, fn), fn returns its frames
-- or nil when the game's own bars are the ones on the screen).
local holds = {} -- frame -> part { key, name, game = true }
local standIns = {} -- the game's part key -> fn() -> { frames } or nil
function Im.Hold(frame, on, part)
	if not frame then
		return
	end
	if on then
		holds[frame] = part or { key = NameOf(frame), name = NameOf(frame) }
		holds[frame].game = true
	else
		holds[frame] = nil
	end
	Im.Apply()
end
function Im.Held(frame)
	return holds[frame] ~= nil
end
function Im.StandIn(key, fn)
	standIns[key] = fn
end

-- The game's parts it can fade: { key, name, frame }, by name. A part faded now stays listed
-- (the game's list leaves out a piece it sees at alpha 0), and a part set On whose frame exists is
-- there even before it shows (the Damage Meter shows itself in a fight).
function Im.GameParts()
	local list, seen = {}, {}
	local function Add(key, name, frame)
		if key and frame and not seen[key] then
			seen[key] = true
			table.insert(list, { key = key, name = name, frame = frame })
		end
	end
	for _, piece in ipairs(ns.GamePieces and ns.GamePieces() or {}) do
		local ok, frame = pcall(piece.Frame, piece)
		if ok and Usable(frame) then
			local system = frame.system ~= nil and SystemName(frame.system) or nil
			local key = NameOf(frame) or piece.id
			if not (system and FIGHT[system]) and not FIGHT_IDS[piece.id] and not (key and FIGHT[key]) then
				Add(key, piece.name, frame)
			end
		end
	end
	for frame, fade in pairs(fades) do
		if fade.game then
			Add(fade.key, fade.name, frame)
		end
	end
	for key, on in pairs(Settings().parts) do
		local frame = on and rawget(_G, key)
		if Usable(frame) and frame.GetObjectType then
			Add(key, key == "DamageMeter" and (rawget(_G, "HUD_EDIT_MODE_DAMAGE_METER_LABEL") or "Damage Meter") or key, frame)
		end
	end
	table.sort(list, function(a, b) return tostring(a.name) < tostring(b.name) end)
	return list
end

-- Other add-ons' windows: named, shown children of UIParent whose global an add-on set
-- (issecurevariable(name) -> false, the add-on's folder name; unseen in Forever). FamiliarPad's own
-- are left out. { [addon] = { frames } }, and the add-ons in order.
function Im.AddonFrames()
	local by, order = {}, {}
	for _, child in ipairs(ns.Game.Children(UIParent)) do
		local name = NameOf(child)
		if name and (child:IsShown() or fades[child]) then
			local ok, secure, addon = pcall(issecurevariable, name)
			if ok and secure == false and type(addon) == "string" and addon ~= "" and addon ~= addonName then
				if not by[addon] then
					by[addon] = {}
					table.insert(order, addon)
				end
				table.insert(by[addon], child)
			end
		end
	end
	table.sort(order)
	return by, order
end

-- An add-on's title as its AddOns list shows it, without colour codes.
function Im.AddonTitle(addon)
	local title = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addon, "Title")
	title = type(title) == "string" and title ~= "" and title or addon
	return (title:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

-- The fades: an animation group per part on this frame, stepped on its OnUpdate.
local driver = CreateFrame("Frame")
Im.driver = driver
local waiting = {} -- protected parts held until the fight ends (ns.WhenSafe): frame -> out

local function SetLevel(fade, value)
	fade.now = value
	fade.anim:SetFromAlpha(value)
	fade.anim:SetToAlpha(value)
	if not fade.group:IsPlaying() then
		fade.group:Play()
	end
end

local Wake -- (the driver ticks again: below)
local function Fade(frame, out, piece)
	local fade = fades[frame]
	if out and fade and fade.out then
		return
	end
	if not out and not (fade and fade.group:IsPlaying()) then
		return
	end
	if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
		if waiting[frame] ~= out then
			waiting[frame] = out
			ns.Log("game", "immersion: %s is protected, %s after the fight", tostring(piece and piece.name or NameOf(frame)),
				out and "fades" or "comes back")
		end
		ns.WhenSafe("immersion fade " .. tostring(frame), function() Fade(frame, out) end, { kind = "secure" })
		return
	end
	waiting[frame] = nil
	if not fade then
		local group = driver:CreateAnimationGroup()
		local anim = group:CreateAnimation("Alpha")
		anim:SetTarget(frame)
		anim:SetDuration(LOOP)
		group:SetLooping("REPEAT")
		fade = { group = group, anim = anim }
		fades[frame] = fade
	end
	if piece then
		fade.key, fade.name, fade.game = piece.key, piece.name, piece.game
	end
	if out then
		if not fade.group:IsPlaying() then
			fade.base = frame:GetAlpha() or 1 -- (the alpha it had: back to it on the way in)
			fade.now = fade.base
		end
		fade.from, fade.to, fade.length = fade.now, 0, FADE_OUT
	else
		fade.from, fade.to, fade.length = fade.now, fade.base, FADE_IN
	end
	fade.start, fade.out = GetTime(), out
	Wake()
end

local function Step(now)
	for frame, fade in pairs(fades) do
		if fade.start then
			local share = math.min(1, (now - fade.start) / math.max(fade.length, 0.001))
			local value = fade.from + (fade.to - fade.from) * share
			if share >= 1 then
				fade.start = nil
				if not fade.out then
					fade.group:Stop() -- (nothing left on the game's frame)
					fade.now = fade.base
				else
					SetLevel(fade, value)
				end
			else
				SetLevel(fade, value)
			end
		end
	end
end

-- Plays a held fade again from its start, so it wins over the game's own fade animation on that
-- frame (the status bar holders replay a 0.5 s fade-in at login, reload and a new watched
-- reputation; CF re-applies its fade after those, its 11-10 fix).
function Im.Reassert(frame)
	local fade = fades[frame]
	if fade and fade.out and not fade.start then
		fade.group:Stop()
		SetLevel(fade, fade.now or 0)
	end
end

-- Whether a part is faded now (for /fpad check and the tests).
function Im.Faded(frame)
	local fade = fades[frame]
	return fade ~= nil and fade.out == true and fade.group:IsPlaying()
end

-- The game's pointer up or a game window open (read only, as Hide Chat reads the focus manager).
function Im.Uncovered()
	local shown = ns.Game.ShownFrames()
	if shown and next(shown) ~= nil then
		return true, "a game window"
	end
	if ns.Game.PointerShown() then
		return true, "the game's pointer"
	end
	if IsGamePadCursorControlEnabled then
		local ok, up = pcall(IsGamePadCursorControlEnabled)
		if ok and up then
			return true, "the game's pointer"
		end
	end
	return false
end

-- Inside a dungeon or raid, with Pause in Dungeons and Raids On.
function Im.Paused()
	if not part.on then
		return true -- (the game's Gamepad mode off)
	end
	if not Settings().pause then
		return false
	end
	local inside, kind = IsInInstance()
	return inside and (kind == "party" or kind == "raid") or false
end

function Im.On()
	return Char().on == true
end
-- On, and not paused: what it fades should be faded (unless uncovered for a moment).
function Im.Active()
	return Im.On() and not Im.Paused()
end

-- Chat, through Hide Chat's engine only (or Forever Chat Toggle's own toggle when it is the one on).
local function SyncChat()
	local CH = ns.ChatHide
	if not CH or (CH.Asleep and CH.Asleep()) then
		return -- (asleep with the game's Gamepad mode off: looked at again once it wakes)
	end
	local want = Im.Active() and Settings().chat
	local char = Char()
	if want and not char.hidChat then
		-- (A hide by hand, as Toggle Chat does: rules glow instead of showing chat. Only if chat shows now.)
		if CH.NextPress() == "hide" and (CH.Running() or CH.StandsDown()) then
			if CH.Running() then CH.SetHidden(true) else CH.Toggle() end
			char.hidChat = true
		end
	elseif not want and char.hidChat then
		-- (Chat shows again only if Immersion hid it and it is still hidden: hidden before, it stays hidden.)
		if CH.NextPress() == "show" then
			if CH.Running() then CH.SetHidden(false) else CH.Toggle() end
		end
		char.hidChat = false
	end
end

-- The game's settings: turned off while active, each put back as it was (held through the ledger,
-- Core/Ledger.lua: let go whenever Immersion isn't active for this character, so another character never
-- keeps this one's).
local function SyncCVars()
	for _, entry in ipairs(Im.CVARS) do
		local want = Im.Active() and Settings()[entry.key]
		if want and GetCVar(entry.cvar) ~= nil then
			ns.Hold("immersion", entry.cvar, "0")
		elseif not want then
			ns.Release("immersion", entry.cvar)
		end
	end
end

local uncoveredUntil = 0
local function Covered()
	local up = Im.Uncovered()
	if up then
		uncoveredUntil = GetTime() + AFTER_POINTER
		return false
	end
	return GetTime() >= uncoveredUntil
end

-- Live Preview on Interface › Immersion: the parts set On fade while it shows, Immersion Mode on
-- or not; chat and the game's settings are left (they change only with the switch).
Im.preview = false
function Im.Preview(on)
	Im.preview = on and true or false
	Im.Apply()
end

-- Everything as it should be now.
function Im.Apply()
	local active = (Im.On() or Im.preview) and not Im.Paused()
	local covered = active and Covered()
	local want = {}
	if active then
		local settings = Settings()
		for _, part in ipairs(Im.GameParts()) do
			if settings.parts[part.key] then
				local mine = standIns[part.key] and standIns[part.key]()
				if mine then
					for _, frame in ipairs(mine) do
						want[frame] = { key = part.key, name = part.name }
					end
				else
					part.game = true
					want[part.frame] = part
				end
			end
		end
		local by, order = Im.AddonFrames()
		for _, addon in ipairs(order) do
			local on = Meter(addon) and settings.meters or (not Meter(addon) and settings.addons[addon])
			if on then
				for _, frame in ipairs(by[addon]) do
					want[frame] = { key = addon, name = Im.AddonTitle(addon) }
				end
			end
		end
	end
	for frame, part in pairs(want) do
		if not holds[frame] then
			Fade(frame, covered, part) -- (uncovered: every part shows while it lasts)
		end
	end
	for frame, part in pairs(holds) do
		Fade(frame, true, part) -- (held by another part of FamiliarPad: faded whatever Immersion does)
		want[frame] = part
	end
	for frame, fade in pairs(fades) do
		if not want[frame] and fade.out then
			Fade(frame, false)
		end
	end
	SyncChat()
	SyncCVars()
end

local since, uncovered = 0, false
local function Moving()
	for _, fade in pairs(fades) do
		if fade.start then
			return true
		end
	end
	return false
end
local function OnUpdate(_, elapsed)
	local now = GetTime()
	Step(now)
	if not part.on then
		-- (Off: once every part is back, nothing ticks until on again or a fade starts.)
		if not Moving() then
			driver:SetScript("OnUpdate", nil)
		end
		return
	end
	if not (Im.On() or Im.preview) then
		return
	end
	since = since + elapsed
	-- (The pointer and game windows are read ten times a second; new windows, every two.)
	local up = Im.Uncovered()
	if up then
		uncoveredUntil = now + AFTER_POINTER -- (it fades again this long after the pointer goes)
	end
	-- (The two-second look for new windows walks every child of UIParent, one call each, and only matters
	-- while parts are faded: with the pointer or a game window up everything shows, so it waits. The author,
	-- 16 Dec: moving through the bag felt late, and the walk ran every two seconds under it.)
	if up ~= uncovered or (not up and uncoveredUntil > 0 and now >= uncoveredUntil) or (since >= 2 and not up and not uncovered) then
		if up ~= uncovered then
			ns.Log("game", "immersion: %s", up and "pointer or window up, parts show" or "pointer and windows gone, parts fade again")
		end
		uncovered = up
		if not up and now >= uncoveredUntil then
			uncoveredUntil = 0
		end
		since = 0
		Im.Apply()
	end
end
Wake = function()
	if not driver:GetScript("OnUpdate") then
		driver:SetScript("OnUpdate", ns.Metered("Immersion", OnUpdate))
	end
end
Wake()

function part.Enable()
	Wake()
	Im.Apply()
end
function part.Disable()
	Im.Apply()
end

-- The switch.
function Im.Set(on)
	Char().on = on and true or false
	uncoveredUntil = 0
	ns.Log("game", "immersion %s", on and "on" or "off")
	Im.Apply()
	ns.Send("IMMERSION_CHANGED", on)
end
function Im.Toggle()
	Im.Set(not Im.On())
end
-- What a press will do now: "start" or "end".
function Im.NextPress()
	return Im.On() and "end" or "start"
end

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do
	part.On(event, function() Im.Apply() end)
end
-- (The parts held in the fight fade by ns.WhenSafe first; then the whole is looked at again.)
part.On("PLAYER_REGEN_ENABLED", function()
	Im.Apply()
end)

-- /fpad immersion [on|off]: the special action's press.
part.Command("immersion", function(rest)
	local word = (rest or ""):lower():match("^%s*(%S*)")
	if word == "on" then
		Im.Set(true)
	elseif word == "off" then
		Im.Set(false)
	else
		Im.Toggle()
	end
end, "Immersion Mode: on, off, or the other way")

ns.SPECIALS.TOGGLEIMMERSION = {
	text = "Toggle Immersion Mode",
	icon = "Interface\\Icons\\Spell_Nature_Invisibilty",
	Macro = function() return "/fpad immersion" end,
}

-- The /fpad check line(s).
function Im.CheckLines()
	local lines = {}
	local settings = Settings()
	local parts = {}
	for _, part in ipairs(Im.GameParts()) do
		table.insert(parts, ("%s %s"):format(part.name, Im.Faded(part.frame) and "faded" or (settings.parts[part.key] and "On, shown" or "Off")))
	end
	local up, why = Im.Uncovered()
	table.insert(lines, ("Immersion Mode: %s%s; chat %s; the game's parts: %s"):format(Im.On() and "On" or "Off",
		Im.On() and Im.Paused() and " (paused in a dungeon or raid)" or (Im.On() and up and (" (showing: " .. why .. ")") or ""),
		Char().hidChat and "hidden by it" or "not hidden by it", #parts > 0 and table.concat(parts, ", ") or "none"))
	local by, order = Im.AddonFrames()
	local addons = {}
	for _, addon in ipairs(order) do
		table.insert(addons, ("%s (%d windows, %s)"):format(addon, #by[addon], Im.Faded(by[addon][1]) and "faded" or "shown"))
	end
	local probe = UIParent.GetName and pcall(issecurevariable, "UIParent")
	table.insert(lines, ("Immersion, other add-ons found: %s; issecurevariable answers: %s"):format(
		#addons > 0 and table.concat(addons, ", ") or "none", probe and "yes" or "no"))
	return lines
end

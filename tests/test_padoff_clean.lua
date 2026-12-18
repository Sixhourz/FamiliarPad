-- With the game's Gamepad mode off, FamiliarPad is off with no exception (the author, 14 Dec 9:14 AM CT:
-- "Everything off"): nothing of it drawn, no key bound, no game setting changed, nothing ticking, the
-- game's frames and other add-ons' frames as they were. Gamepad mode on again brings it all back.
--
-- The way: log in with Gamepad mode off and take a picture of the game (every frame FamiliarPad didn't
-- make: shown, alpha, parent, points; every setting; every binding). Turn it on, switch every feature
-- on, turn it off, and compare. Then in a fight. Who made a frame, wrote a setting or started a ticker
-- is told by the file the call came from (debug.getinfo), so a leak is named by its file.
--
-- KNOWN lists what leaks today (KNOWN_AT_LOGIN, a login with it off). They only shrink: a leak not on
-- them fails, and so does a listed leak that no longer shows (take its line out). The lifecycle's step 3
-- brings both to empty.
local KNOWN_AT_LOGIN = {
}
local KNOWN = {
}

-- Every part (ns.Part, Core/Lifecycle.lua) is switched on in the scene below (SCENE) or has nothing to
-- switch on (NOTHING_TO_SWITCH): a new part is added to one of them, so nothing escapes the test.
local SCENE = {
	"AddonButtons",
	"PeekMap", -- (shown in the scene, as a toggle)
	"TargetTooltip", -- (On at first; its switch is inside the part)
	"Immersion", -- (no switch of its own: Immersion Mode set on in the scene)
	"VendorAuto", -- (Sell Junk and Repair All set on in the scene)
	"HideChat", -- (chat hidden in the scene)
	-- (The second build's parts, with their switches.)
	"RezPrompt", -- (On at first)
	"PlayerOptions", -- (On at first)
	"InteractWatch", -- (on with Gamepad mode; asleep in a fight)
	"InteractPrompt", -- (set On in the scene, by its switch)
	"QuestSound", -- (Objective Done Sound set On in the scene)
	"BarButtons", -- (Classic picked in the scene: its Menu Buttons and Bag Buttons show)
}
local NOTHING_TO_SWITCH = {
	"NameplateStart", -- (on with Gamepad mode: sets the nameplate start values once)
	"MainMenu", -- (on with Gamepad mode)
	"FirstStepsPlate", -- (on with Gamepad mode)
	"Layer", -- (on with Gamepad mode: the frame FamiliarPad's own frames hang from)
	"Fit", -- (on with Gamepad mode: fits what shows again on a new resolution or UI scale; makes nothing)
	"InputLegend", -- (on with Gamepad mode: holds the game's Show Input Legend off through the ledger)
	"Starter", -- (on with Gamepad mode: puts the Starter Set in once for a new character; makes nothing)
	"Totems", -- (on with Gamepad mode: writes Drop Next Totem again when a totem is learnt; makes nothing)
	-- (The second build's: on with Gamepad mode, each with a Setup that makes its secure button or frames.)
	"GroupWalk",
	"Healer",
	"HealerEdge",
	"GameMenu",
	"Targeting", -- (FamiliarPad's Targeting set On in the scene)
	"StickHold",
	-- (Screens of the second build: on with Gamepad mode, nothing open in the scene.)
	"BagMenu",
	"MinimapMenu",
	"TrackerMenu",
	"Chat",
	"QuickBind",
	"EditMode",
	"EditPanel", -- (Edit Mode's panel: closed in the scene)
	"BarBuilder", -- (Customize Bar: closed in the scene; test_barbuilder.lua turns the mode off with it open)
	"Layouts", -- (on with Gamepad mode: follows the game's layout in use; makes nothing)
	"WorldMapPlace", -- (on with Gamepad mode: the world map to its place; no place set in the scene, makes nothing)
	"Setup",
	"SetupPages", -- (the first launch's pages: closed in the scene; test_setup_pages.lua turns the mode off on each)
	"MinimapPoint",
	"ListTest",
	"Window",
	"Ledger", -- (on with Gamepad mode: the game settings FamiliarPad holds)
	"KeyOwner", -- (on with Gamepad mode: the keys FamiliarPad binds)
	"Press", -- (on with Gamepad mode: Enable takes the keys, Disable gives them back)
	-- (The input spine, on with Gamepad mode; switched on in the scene through the binds and settings.)
	"DoubleTap",
	"Devices",
	"Aim",
	"Crossbar",
	"Ground",
	"StartAttack",
	"Specials",
	"Rings",
	"Zoom",
	"NewRank",
	-- (Quests, rings' sources, first steps, hints, chat memory: on with Gamepad mode.)
	"RingSources",
	"QuestItemProbe",
	"QuestMarks",
	"ZoneQuests",
	"FirstSteps",
	"Hints",
	"ChatMemory",
	-- (On-screen pieces and widget makers: on with Gamepad mode, their frames under the layer.)
	"HoldTimer",
	"Flyout",
	"RingLook",
	"Theme",
	"Confirm",
	"LivePreview",
	"Crosshair",
	"WalkHint",
	"BarSlot",
	"MovingDials",
	"NameplateSamples",
	"UnitSamples", -- (on with Gamepad mode: Edit Mode's sample Target Frame, shown only while Edit Mode asks)
	"Rows",
	"QuickMark",
	"Mouse",
	"Bar", -- (on with Gamepad mode: the bar)
	"CastBar",
	"CastRing",
	"ProgressBars",
	"StartMenu",
	"GameTracker",
	"PromptPlate",
	"ActionLists",
	"BagMoves",
	"GameBags",
	"GameBind",
	"InteractPlate",
	"HealerPage",
	"HomePage",
	"MinimapPage",
	"RingsPage",
	"KeyList", -- (always: /fpad keys, a diagnostic)
	"Safe", -- (always: the fight's-end queue)
	"Upgrade", -- (always: the saved file's steps)
	"SelfTest", -- (always: a diagnostic, its switch is a developer's)
	"Check", -- (always: /fpad check)
	"Recorder", -- (always: a diagnostic, Debug's layers)
	"Profiles", -- (on with Gamepad mode: /fpad profile)
	"CopyBox", -- (always: the copy box)
}

local ROOT = "Interface/AddOns/FamiliarPad/"
local madeBy = setmetatable({}, { __mode = "k" }) -- frame -> FamiliarPad's file that made it
local tickerBy = setmetatable({}, { __mode = "k" }) -- ticker -> FamiliarPad's file that started it
local timers = {} -- { file, done } for each C_Timer.After FamiliarPad asked for
local writes = {} -- { setting, file }, in order

local pending, tagged = nil, 0
function Tag()
	for i = tagged + 1, #MOCK.frames do
		local frame = MOCK.frames[i]
		if pending and not MOCK.guard.IsGame(frame) then
			madeBy[frame] = pending
		end
	end
	tagged = #MOCK.frames
end

-- The first FamiliarPad file in the call stack, or nil.
local function Caller()
	for level = 3, 40 do
		local info = debug.getinfo(level, "S")
		if not info then
			return nil
		end
		local file = info.source and info.source:match("^@" .. ROOT .. "(.+)$")
		if file then
			return file
		end
	end
end

local FANG = 3300
local made = {}
local function Global(name, value)
	_G[name] = value
	table.insert(made, name)
	return value
end

function BeforeLoad()
	MOCK.gamepadMode = false
	MOCK.cvarValues.GamePadStickAxisButtons = "0" -- (the game's default; the setting is always there)
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	Global("GamepadMainActionBarFrame", CreateFrame("Frame", nil, UIParent))
	GamepadMainActionBarFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	GamepadMainActionBarFrame:SetSize(656, 202)
	-- The game's chat, for Hide Chat (as tests/test_chathide.lua makes it).
	Global("CHAT_FRAMES", { "ChatFrame1" })
	Global("NUM_CHAT_WINDOWS", 1)
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1Tab", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
	Global("QuickJoinToastButton", CreateFrame("Frame", nil, UIParent))
	-- The game's Damage Meter, which Immersion Mode fades at first.
	Global("DamageMeter", CreateFrame("Frame", "DamageMeter", UIParent))
	Global("ChatEdit_ActivateChat", function(edit) edit:Show() end)
	Global("GameEvent", { HandleAddonActionForbidden = function() end })
	-- A grey item for Sell Junk, and something to repair.
	MOCK.cached[FANG], MOCK.itemTypes[FANG] = "Broken Fang", { "Junk", "Junk", "", 15, 0 }
	MOCK.qualities[FANG], MOCK.sellPrices[FANG] = 0, 9
	MOCK.bagLinks[0] = { MOCK.Link(FANG, "Broken Fang"), false }

	-- (A tail call, so the write guard still sees who called: the file is noted now and given to the
	-- frames made since, in Tag. A frame the guard holds for the game's is never FamiliarPad's.)
	local Create = CreateFrame
	function CreateFrame(...)
		Tag()
		pending = Caller()
		return Create(...)
	end
	-- (A timer that asks for itself again is a driver too: one still waiting after a while is named.)
	local After = C_Timer.After
	function C_Timer.After(delay, fn)
		local file = Caller()
		if not file then
			return After(delay, fn)
		end
		local entry = { file = file }
		table.insert(timers, entry)
		return After(delay, function(...)
			entry.done = true
			return fn(...)
		end)
	end
	local Ticker = C_Timer.NewTicker
	function C_Timer.NewTicker(...)
		local ticker = Ticker(...)
		tickerBy[ticker] = Caller()
		return ticker
	end
	local function Logged(fn)
		return function(name, ...)
			local file = Caller()
			if file then
				table.insert(writes, { name, file })
			end
			return fn(name, ...)
		end
	end
	SetCVar = Logged(SetCVar)
	C_CVar.SetCVar = Logged(C_CVar.SetCVar)
	if C_CVar.SetCVarBitfield then
		C_CVar.SetCVarBitfield = Logged(C_CVar.SetCVarBitfield)
	end
end

-- A frame of FamiliarPad's is drawn when it is visible and shows a texture or text of its own.
local function Drawn(frame)
	if not frame:IsVisible() or (frame.GetAlpha and frame:GetAlpha() == 0) then
		return false
	end
	for _, region in ipairs(frame.regions or {}) do
		if region:IsShown() and (region.GetAlpha == nil or region:GetAlpha() > 0) then
			return true
		end
	end
	return false
end

-- Under the layer (ns.Layer, hidden with Gamepad mode off) nothing is visible, so Drawn finds nothing there
-- whatever a part forgot to hide. A frame left shown under it would come back by itself when the layer
-- shows (in the game: a box or prompt with no keys behind it), so it is named too: it and every parent up
-- to the layer shown, and a texture or text of its own showing.
local layer
local function LeftUnderLayer(frame)
	if not layer or frame == layer then
		return false
	end
	local up = frame
	while up and up ~= layer do
		if not up:IsShown() or (up.GetAlpha and up:GetAlpha() == 0) then
			return false
		end
		up = up.parent
	end
	if up ~= layer then
		return false
	end
	for _, region in ipairs(frame.regions or {}) do
		if region:IsShown() and (region.GetAlpha == nil or region:GetAlpha() > 0) then
			return true
		end
	end
	return false
end

local function Points(frame)
	local list = {}
	for point, args in pairs(frame.points or {}) do
		local parts = { point }
		if type(args) == "table" then
			for i = 1, 5 do
				parts[#parts + 1] = tostring(args[i])
			end
		end
		list[#list + 1] = table.concat(parts, " ")
	end
	table.sort(list)
	return table.concat(list, "; ")
end

local function NameOf(frame)
	local name = rawget(frame, "name")
	if name then
		return name
	end
	for _, global in ipairs(made) do
		if rawget(_G, global) == frame then
			return global
		end
	end
	local parent = frame.parent
	return ("a frame on %s"):format(parent and (rawget(parent, "name") or "a frame") or "nothing")
end

local function Copy(t)
	local copy = {}
	for k, v in pairs(t or {}) do
		copy[k] = v
	end
	return copy
end

-- The game as it stands: frames not made by FamiliarPad, settings, bindings.
local function Picture()
	Tag()
	local frames = {}
	for _, frame in ipairs(MOCK.frames) do
		if not madeBy[frame] then
			frames[frame] = table.concat({ tostring(frame.shown), tostring(frame.alpha or 1),
				tostring(frame.parent), Points(frame) }, " | ")
		end
	end
	local binds = {}
	for key, list in pairs(MOCK.bindings) do
		if #list > 0 then
			binds[key] = #list
		end
	end
	return { frames = frames, values = Copy(MOCK.cvarValues), cvars = Copy(MOCK.cvars), binds = binds }
end

-- What differs from the picture, and what of FamiliarPad's is drawn or ticking: a set of leak names.
local function Leaks(before)
	Tag()
	local found = {}
	for _, frame in ipairs(MOCK.frames) do
		local file = madeBy[frame]
		if file then
			if Drawn(frame) then
				found["drawn: " .. file] = true
			elseif LeftUnderLayer(frame) then
				found["left shown under the layer: " .. file] = true
			end
			if frame:IsVisible() and frame.scripts and frame.scripts.OnUpdate then
				found["ticking: " .. file] = true
			end
			-- (A file's own event frame goes round the doors: hidden or not, it still hears its events.
			-- Core/Init.lua's is the doors' own.)
			if file ~= "Core/Init.lua" and next(frame.events or {}) then
				found["listening: " .. file] = true
			end
		elseif before.frames[frame] then
			local now = table.concat({ tostring(frame.shown), tostring(frame.alpha or 1),
				tostring(frame.parent), Points(frame) }, " | ")
			if now ~= before.frames[frame] then
				found["game frame changed: " .. NameOf(frame)] = true
			end
		end
	end
	for ticker, file in pairs(tickerBy) do
		if file and not ticker.cancelled then
			found["ticker: " .. file] = true
		end
	end
	for _, pair in ipairs({ { MOCK.cvarValues, before.values }, { MOCK.cvars, before.cvars } }) do
		local now, was = pair[1], pair[2]
		for name, value in pairs(now) do
			if was[name] ~= value then
				found["setting changed: " .. name] = true
			end
		end
		for name in pairs(was) do
			if now[name] == nil then
				found["setting changed: " .. name] = true
			end
		end
	end
	for key, list in pairs(MOCK.bindings) do
		if #list > 0 and not before.binds[key] then
			found["key bound: " .. key] = true
		end
	end
	for _, entry in ipairs(timers) do
		if not entry.done then
			found["timer waiting: " .. entry.file] = true
		end
	end
	return found
end

local function Faded(found, ns)
	if ns.Immersion.Faded(DamageMeter) then
		found["Immersion Mode fades: DamageMeter"] = true
	end
end

-- Fails on each leak not in KNOWN, and on each KNOWN line not seen.
local function Compare(found, when, list)
	list = list or KNOWN
	local known = {}
	for _, line in ipairs(list) do
		known[line] = true
	end
	local names = {}
	for name in pairs(found) do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		check(known[name], when .. ": leaks " .. name)
	end
	for _, line in ipairs(list) do
		check(found[line], when .. ": KNOWN lists " .. line .. ", which no longer shows (take its line out)")
	end
end

-- Time passes as in the game: timers, and each visible frame's OnUpdate.
local function Wait(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		MOCK.Advance(0.1)
		local frames = {}
		for _, frame in ipairs(MOCK.frames) do
			if frame.scripts and frame.scripts.OnUpdate and frame:IsVisible() then
				frames[#frames + 1] = frame
			end
		end
		for _, frame in ipairs(frames) do
			if frame.scripts.OnUpdate then
				frame.scripts.OnUpdate(frame, 0.1)
			end
		end
	end
end

-- With it off, everything a player can do that would wake a feature.
local function Poke()
	MOCK.repairCost = 250
	MOCK.bagLinks[0][1] = MOCK.Link(FANG, "Broken Fang")
	MOCK.OpenVendor(1234, "Vendor", {})
	CloseMerchant()
	for _, word in ipairs({ "immersion on", "addons", "chat hide", "" }) do
		SlashCmdList.FAMILIARPAD(word)
	end
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	-- (The overseer's asks for step 6: a spell cast, the bags, a fight's start and end; and what the input
	-- spine hears: a spell learnt, the bar's slots, the ranged slot, a mount, a controller.)
	MOCK.Fire("UNIT_SPELLCAST_SENT", "player", "", "", 20154)
	MOCK.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "", 20154)
	MOCK.Fire("BAG_UPDATE", 0)
	MOCK.Fire("BAG_UPDATE_DELAYED")
	MOCK.Fire("LEARNED_SPELL_IN_SKILL_LINE", 20154, 1)
	MOCK.Fire("SPELLS_CHANGED")
	MOCK.Fire("ACTIONBAR_SLOT_CHANGED", 1)
	MOCK.Fire("PLAYER_EQUIPMENT_CHANGED", 18, false)
	MOCK.Fire("NEW_MOUNT_ADDED", 1)
	MOCK.Fire("GAME_PAD_CONNECTED")
	MOCK.Fire("TRAINER_SHOW")
	MOCK.Fire("TRAINER_CLOSED")
	MOCK.EnterCombat()
	Wait(1)
	MOCK.LeaveCombat()
	Wait(12)
	-- (Last, as the Target Tooltip goes by itself after a few seconds.)
	MOCK.units.wolf = "Creature-0-0-0-0-299-0"
	MOCK.unitNames.wolf = "Young Wolf"
	MOCK.Target("Creature-0-0-0-0-299-0")
	Wait(0.5)
end

function Run(ns)
	local UI = ns.UI
	layer = ns.Layer
	check(not ns.PadModeOn(), "logged in with Gamepad mode off: FamiliarPad is off")

	-- 1. A login with it off writes no game setting.
	local atLogin = {}
	for _, write in ipairs(writes) do
		atLogin["login writes a game setting: " .. write[2]] = true
	end
	Compare(atLogin, "login with Gamepad mode off", KNOWN_AT_LOGIN)
	-- Other add-ons' minimap buttons (LibDBIcon's names, made after FamiliarPad loads), for Add-on Buttons.
	for _, name in ipairs({ "LibDBIcon10_Questie", "LibDBIcon10_Details" }) do
		local button = Global(name, CreateFrame("Button", name, Minimap))
		button:SetSize(31, 31)
		button:SetPoint("CENTER", Minimap, "CENTER", 60, -60)
		button:SetScript("OnClick", function() end)
		MOCK.globalOwners[name] = name:match("_(.+)$")
	end
	Wait(12)
	local before = Picture()
	local soldBefore, repairedBefore = #MOCK.sold, MOCK.repaired

	-- 2. On, with every feature on.
	MOCK.GamepadMode(true)
	ns.SetOwnTargeting(true)
	ns.db.welcomed = true
	ns.SetBind("LT", "bottom", "idle", { kind = "spell", id = 20154 })
	ns.db.addonButtons.on = true
	ns.QuestSound.Set(true)
	UI.AddonButtons.Gather()
	ns.db.bags.autoSell, ns.db.bags.autoRepair = true, true
	ns.SetPrompt(true)
	ns.db.crosshair.look = "dotcircle"
	UI.Crosshair.Apply()
	ns.db.cast.show = "padline"
	UI.CastBar.Apply()
	ns.db.chatHide.chatFadeDuration = 0
	ns.Immersion.Set(true)
	ns.ChatHide.Command("hide")
	CreateFrame("Button", "MainMenuBarBackpackButton", UIParent) -- (a stand-in for the game's)
	ns.BarLayouts.Pick("Classic")
	MOCK.map = 1429 -- (a zone with map art, so Peek Map stays up)
	UI.PeekMap.Show()
	Wait(12)
	check(ns.PadModeOn() and UI.Bar.root:IsShown(), "on: the bar shows")
	check(UI.PeekMap.IsShown(), "on: Peek Map shows")
	local bagButton = UI.BarButtons.Backpack()
	check(bagButton:IsShown(), "on: Classic's backpack button shows")
	local listed = {}
	for _, name in ipairs(SCENE) do
		listed[name] = true
	end
	for _, name in ipairs(NOTHING_TO_SWITCH) do
		listed[name] = true
	end
	for _, part in ipairs(ns.Parts()) do
		check(listed[part.name], "part " .. part.name .. " is in SCENE (switched on here) or NOTHING_TO_SWITCH")
		check(part.on, "the scene: part " .. part.name .. " is on")
	end
	check(UI.AddonButtons.Mark() and UI.AddonButtons.Mark():IsShown(), "on: Add-on Buttons' mark shows")
	check(ns.Immersion.On() and ns.Immersion.Faded(DamageMeter), "on: Immersion Mode is on, the Damage Meter faded")
	check(not ChatFrame1:IsShown(), "on: chat is hidden")
	-- The layer holds no protected frame (secure frames stay on UIParent), with every feature on.
	local protected = {}
	local function Walk(frame)
		for _, child in ipairs({ frame:GetChildren() }) do
			if child:IsProtected() then
				table.insert(protected, madeBy[child] or tostring(child))
			end
			Walk(child)
		end
	end
	Walk(ns.Layer)
	check(#protected == 0, "the layer holds no protected frame: " .. table.concat(protected, ", "))
	check(not ns.Layer:IsProtected() and ns.Layer:IsShown(), "on: the layer shows, unprotected")

	-- 3. Off: the game as it was.
	MOCK.GamepadMode(false)
	Wait(1)
	Poke()
	local found = Leaks(before)
	if #MOCK.sold > soldBefore then
		found["vendor: Sell Junk sold"] = true
	end
	if MOCK.repaired > repairedBefore then
		found["vendor: Repair All repaired"] = true
	end
	Faded(found, ns)
	Compare(found, "Gamepad mode off")
	check(not ns.Layer:IsShown(), "off: the layer is hidden")
	check(not bagButton:IsShown(), "off: the bar's bag buttons are hidden")
	-- (The check itself: a frame a part left shown under the hidden layer is named.)
	UI.Bar.root:Show()
	check(Leaks(before)["left shown under the layer: UI/Bar.lua"], "a frame left shown under the hidden layer is named")
	UI.Bar.root:Hide()

	-- 4. On again: all back.
	MOCK.GamepadMode(true)
	Wait(12)
	check(UI.Bar.root:IsShown() and ns.Layer:IsShown(), "on again: the bar is back, the layer shown")
	check(ns.BoundButtons() > 0, "and FamiliarPad's buttons are bound")
	check(UI.AddonButtons.Mark() and UI.AddonButtons.Mark():IsShown(), "and Add-on Buttons' mark")
	check(ns.Immersion.On() and ns.Immersion.Faded(DamageMeter), "Immersion Mode on again, the Damage Meter faded")
	check(not ChatFrame1:IsShown(), "and chat hidden again")

	-- 5. Off in a fight: what may wait for the fight's end waits; after it, the same as 3.
	soldBefore, repairedBefore = #MOCK.sold, MOCK.repaired
	MOCK.EnterCombat()
	MOCK.GamepadMode(false)
	Wait(1)
	check(not UI.Bar.root:IsShown(), "off in a fight: the bar goes at once")
	MOCK.LeaveCombat()
	Wait(1)
	Poke()
	found = Leaks(before)
	if #MOCK.sold > soldBefore then
		found["vendor: Sell Junk sold"] = true
	end
	if MOCK.repaired > repairedBefore then
		found["vendor: Repair All repaired"] = true
	end
	Faded(found, ns)
	Compare(found, "Gamepad mode off in a fight, after it")
	for _, name in ipairs(made) do
		_G[name] = nil
	end
	_G.MainMenuBarBackpackButton = nil
	Tag = nil
end

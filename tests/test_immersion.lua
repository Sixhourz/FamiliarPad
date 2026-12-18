-- Immersion Mode (Core/Immersion.lua, UI/Pages/Immersion.lua; spec doc "Immersion Mode", promises 1
-- to 11): one switch fades the utility parts by an Alpha animation of FamiliarPad's own (nothing
-- written on the game's frame), chat through Hide Chat's engine, other add-ons' windows by the
-- add-on that made them, two game settings put back; the pointer and game windows bring all back
-- for a moment; dungeons pause it; the switch survives a reload, per character.

local made = {}
local function Global(name, frame)
	_G[name] = frame
	table.insert(made, name)
	return frame
end

function BeforeLoad()
	MOCK.geometry = true
	CHAT_FRAMES = { "ChatFrame1" }
	NUM_CHAT_WINDOWS = 1
	Global("ChatFrame1", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1Tab", CreateFrame("Frame", nil, UIParent))
	Global("ChatFrame1EditBox", CreateFrame("EditBox", nil, UIParent)):Hide()
	ChatEdit_ActivateChat = function(edit) edit:Show() end
	GameEvent = { HandleAddonActionForbidden = function() end }
	Global("DamageMeter", CreateFrame("Frame", "DamageMeter", UIParent))
	Global("MinimapCluster", CreateFrame("Frame", "MinimapCluster", UIParent))
	Global("ObjectiveTrackerFrame", CreateFrame("Frame", "ObjectiveTrackerFrame", UIParent))
	Global("PlayerFrame", CreateFrame("Frame", "PlayerFrame", UIParent))
	Global("DetailsBaseFrame1", CreateFrame("Frame", "DetailsBaseFrame1", UIParent))
	Global("WeakAurasFrame", CreateFrame("Frame", "WeakAurasFrame", UIParent))
	Global("HiddenAddonFrame", CreateFrame("Frame", "HiddenAddonFrame", UIParent)):Hide()
	-- (One of the game's forbidden frames among UIParent's children: GetName on it errors, the author's
	-- Start Immersion report 12 Dec 1:24 PM CT.)
	Global("ForbiddenGameFrame", CreateFrame("Frame", "ForbiddenGameFrame", UIParent)).forbidden = true
	MOCK.globalOwners.DetailsBaseFrame1 = "Details"
	MOCK.globalOwners.WeakAurasFrame = "WeakAuras"
	MOCK.globalOwners.HiddenAddonFrame = "Hidden"
	MOCK.cvarValues.floatingCombatTextCombatDamage = "1"
	MOCK.cvarValues.UnitNameFriendlyPlayerName = "1"
end

-- What the frame shows as: its animation's value while one of FamiliarPad's plays on it, else its own alpha.
local function Seen(frame)
	for _, group in ipairs(ns_driver.animationGroups or {}) do
		local step = group.steps[1]
		if group.playing and step and step.target == frame then
			return step.toAlpha
		end
	end
	return frame:GetAlpha() or 1
end

function Run(ns)
	local Im, CH, UI = ns.Immersion, ns.ChatHide, ns.UI
	ns_driver = Im.driver
	local driver = Im.driver
	local function tick(seconds)
		local step = 0.05
		for _ = 1, math.ceil(seconds / step) do
			MOCK.now = MOCK.now + step
			-- (As the game runs them: only while set. Off, nothing of FamiliarPad's ticks.)
			if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver, step) end
			if CH.driver and CH.driver.scripts.OnUpdate then CH.driver.scripts.OnUpdate(CH.driver, step) end
		end
	end
	ns.db.chatHide.chatFadeDuration = 0
	DamageMeter:SetAlpha(0.8)

	-- The defaults (the author, 12 Dec 9:08 AM): chat and damage meters only.
	local settings = ns.db.immersion
	check(settings.chat and settings.meters and settings.parts.DamageMeter, "at first: chat, the game's Damage Meter, other add-ons' meters")
	check(not settings.combatText and not settings.friendlyNames and not settings.addons.WeakAuras, "not the game's settings, not other add-ons")
	equal(Im.NextPress(), "start", "off: the next press starts it")

	-- The parts: the game's utility pieces, never the fight parts.
	local names = {}
	for _, part in ipairs(Im.GameParts()) do names[part.key] = part end
	check(names.DamageMeter and names.MinimapCluster and names.ObjectiveTrackerFrame, "Damage Meter, Minimap, Objective Tracker are parts")
	check(not names.PlayerFrame and not names.ChatFrame1, "the Player Frame and chat aren't (chat is Hide Chat's)")
	local by, order = Im.AddonFrames()
	equal(table.concat(order, ","), "Details,WeakAuras", "other add-ons by the add-on that set the frame's name; a hidden one isn't listed")
	check(Im.IsMeter("Details") and not Im.IsMeter("WeakAuras"), "Details! is a damage meter")
	check(not Im.Usable(_G.ForbiddenGameFrame or { IsForbidden = function() return true end }), "a forbidden frame is left alone (no error)")

	-- Promise 1: one press fades every part set On within 0.3 s.
	Im.Set(true)
	tick(0.15)
	local half = Seen(DamageMeter)
	check(half > 0 and half < 0.8, "fading out: part way at 0.15 s")
	tick(0.2)
	equal(Seen(DamageMeter), 0, "the Damage Meter is faded within 0.3 s")
	equal(Seen(DetailsBaseFrame1), 0, "Details! too")
	check(Im.Faded(DamageMeter) and Im.Faded(DetailsBaseFrame1), "both marked faded")
	-- Promise 4: a part set Off is never touched.
	equal(Seen(MinimapCluster), 1, "the Minimap stays (Off)")
	check(not Im.Faded(WeakAurasFrame) and not Im.Faded(PlayerFrame), "WeakAuras and the Player Frame untouched")
	-- Promise 2: nothing written on the game's frame.
	equal(DamageMeter:GetAlpha(), 0.8, "the Damage Meter's own alpha is never written")
	check(DamageMeter:IsShown(), "and it is never hidden")
	-- Promise 3: chat through Hide Chat's engine.
	check(CH.ManualHidden(), "chat: a manual hide in Hide Chat's engine")
	tick(0.1)
	check(not ChatFrame1:IsShown(), "chat is hidden")
	check(ns.char.immersion.hidChat, "Immersion remembers it hid chat")
	equal(Im.NextPress(), "end", "on: the next press ends it")

	-- Promise 9: a fight changes nothing.
	MOCK.combat = true
	ns.Immersion.Apply()
	tick(0.5)
	equal(Seen(DamageMeter), 0, "in a fight the Damage Meter stays faded")
	MOCK.combat = false

	-- Promise 5: the pointer up shows everything; it fades again 0.3 s after.
	SmartNavigation = { IsShown = function() return true end }
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "pointer up: the Damage Meter shows, at the alpha it had")
	-- (The author, 16 Dec: moving through the bag felt late. With the pointer up everything shows, so the
	-- two-second walk of UIParent's children for new windows waits until the pointer goes.)
	local walks, realFrames = 0, Im.AddonFrames
	Im.AddonFrames = function(...)
		walks = walks + 1
		return realFrames(...)
	end
	tick(6.5)
	equal(walks, 0, "pointer up for 6.5 s: UIParent's children are never walked")
	Im.AddonFrames = realFrames
	SmartNavigation.IsShown = function() return false end
	tick(0.15)
	equal(Seen(DamageMeter), 0.8, "pointer gone: still showing for 0.3 s")
	tick(0.6)
	equal(Seen(DamageMeter), 0, "then it fades again")
	-- A game window open (the focus manager's list, read only).
	local gameWindow = MOCK.guard.Own(CreateFrame("Frame", nil, UIParent))
	gameWindow:Show()
	MOCK.UseFocusManager():FrameShown(gameWindow)
	tick(0.3)
	equal(Seen(DetailsBaseFrame1), 1, "a game window open: Details! shows")
	GamepadMode = nil
	SmartNavigation = nil
	tick(1)
	equal(Seen(DetailsBaseFrame1), 0, "closed: it fades again")

	-- Promise 6: inside a dungeon nothing is faded.
	MOCK.instance = { name = "The Deadmines", type = "party", id = 36 }
	MOCK.Fire("PLAYER_ENTERING_WORLD")
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "in a dungeon: the Damage Meter shows")
	check(not CH.ManualHidden(), "and chat shows")
	MOCK.instance = nil
	MOCK.Fire("PLAYER_ENTERING_WORLD")
	tick(0.4)
	equal(Seen(DamageMeter), 0, "leaving it: faded again")
	check(CH.ManualHidden(), "chat hidden again")

	-- A part switched On while on fades at once; Off comes back.
	settings.parts.MinimapCluster = true
	Im.Apply()
	tick(0.4)
	equal(Seen(MinimapCluster), 0, "the Minimap switched On: it fades")
	settings.parts.MinimapCluster = false
	Im.Apply()
	tick(0.3)
	equal(Seen(MinimapCluster), 1, "switched Off: it comes back")

	-- Promise 7: the game's settings, turned off and put back.
	settings.combatText = true
	Im.Apply()
	equal(GetCVar("floatingCombatTextCombatDamage"), "0", "Floating Combat Text off while on")
	local held = ns.db.held.floatingCombatTextCombatDamage
	equal(held and held.before, "1", "the setting it had is kept, by the ledger")
	equal(GetCVar("UnitNameFriendlyPlayerName"), "1", "Friendly Player Names untouched (Off)")

	-- Promise 11: the slice and the action read what the next press does.
	local slice
	for _, entry in ipairs(ns.MainMenu.PageSlices(3)) do
		if entry.name == "immersion" then slice = entry end
	end
	check(slice ~= nil, "a slice on the Main Menu's Right page")
	equal(slice and slice.Text(), "End Immersion", "it reads End Immersion while on")
	local found
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		if entry.action.name == "TOGGLEIMMERSION" then found = entry end
	end
	check(found and found.group == "Everyday" and found.which == "combat", "Toggle Immersion Mode: Everyday, in a fight too")
	equal(ns.SPECIALS.TOGGLEIMMERSION.Macro(), "/fpad immersion", "its press")

	-- /fpad check.
	local lines = Im.CheckLines()
	contains(lines[1], "Immersion Mode: On", "the check line says it is on")
	contains(lines[1], "faded", "and which parts are faded")
	contains(lines[2], "Details (1 windows, faded)", "each add-on found")
	contains(lines[2], "issecurevariable answers: yes", "and whether the game names who set a frame")

	-- Promise 1 again: End brings all back within 0.2 s; chat too; the settings back.
	SlashCmdList.FAMILIARPAD("immersion")
	tick(0.25)
	equal(Seen(DamageMeter), 0.8, "End: the Damage Meter is back, at its own alpha")
	equal(Seen(DetailsBaseFrame1), 1, "Details! back")
	check(not CH.ManualHidden(), "chat: the manual hide is lifted")
	check(ChatFrame1:IsShown(), "chat back")
	equal(GetCVar("floatingCombatTextCombatDamage"), "1", "Floating Combat Text put back")
	check(#ns.HeldBy("immersion") == 0, "nothing left to put back")
	check(not ns.char.immersion.on, "the switch is off, per character")
	for _, group in ipairs(driver.animationGroups or {}) do
		check(not group.playing, "no animation left on a game frame")
	end

	-- Chat hidden before Immersion stays hidden after it.
	CH.SetManualHidden(true)
	Im.Set(true)
	tick(0.4)
	check(not ns.char.immersion.hidChat, "chat was already hidden: Immersion didn't hide it")
	Im.Set(false)
	tick(0.3)
	check(CH.ManualHidden(), "so ending Immersion leaves it hidden")
	CH.SetManualHidden(false)

	-- In a fight a protected part waits.
	local protected = Global("ProtectedPart", CreateFrame("Frame", "ProtectedPart", UIParent))
	protected.IsProtected = function() return true end
	settings.parts.ProtectedPart = true
	MOCK.combat = true
	Im.Set(true)
	tick(0.4)
	equal(Seen(protected), 1, "a protected part in a fight: left until the fight ends")
	MOCK.combat = false
	MOCK.Fire("PLAYER_REGEN_ENABLED")
	tick(0.4)
	equal(Seen(protected), 0, "then it fades")
	Im.Set(false)
	tick(0.3)
	settings.parts.ProtectedPart = nil

	-- In a group: Forever Chat Toggle's flow, by Hide Chat's rule logic (the author, 18 Dec: joining a group
	-- didn't end Immersion Mode). Defaults: invite Reveal, party and raid Keep Shown, leaving Restore Solo.
	local groups = settings.groups
	CH.SetHidden(false) -- (chat shown, by the player's choice too)
	tick(0.2)
	check(groups.invite == "temporary" and groups.party == "keep" and groups.raid == "keep" and groups.leave == "restore",
		"the group rules start as Hide Chat's")
	Im.Set(true)
	tick(0.4)
	equal(Seen(DamageMeter), 0, "(on, solo: faded)")
	-- An invite shows everything for 3 s.
	MOCK.Fire("PARTY_INVITE_REQUEST", "Friend")
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "an invite: the Damage Meter shows")
	equal(Im.NextPress(), "start", "and the next press would fade it again")
	tick(3.4)
	equal(Seen(DamageMeter), 0, "3 s later it fades again")
	-- Joining a party keeps everything shown; chat too, by Hide Chat's own rule.
	MOCK.group = "party"
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "joined a party: the Damage Meter shows")
	equal(Seen(DetailsBaseFrame1), 1, "Details! too")
	check(ChatFrame1:IsShown(), "chat shows (Hide Chat's Join Party rule)")
	equal(Im.NextPress(), "start", "the slice reads Start Immersion in the party")
	contains(Im.CheckLines()[1], "(in a party)", "the check line says why")
	tick(5)
	equal(Seen(DamageMeter), 0.8, "it stays shown while in the party")
	-- A press inside the party fades again, until it is left.
	Im.Set(true)
	tick(0.4)
	equal(Seen(DamageMeter), 0, "a press in the party fades again")
	tick(0.1)
	check(not ChatFrame1:IsShown(), "chat too")
	Im.Set(false)
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "and the next brings it back")
	check(ChatFrame1:IsShown(), "chat back")
	-- Leaving puts back the solo choice: faded, chat hidden.
	MOCK.group = nil
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	tick(0.4)
	equal(Seen(DamageMeter), 0, "left the party: faded again (Restore Solo)")
	check(Im.On(), "Immersion Mode on again")
	check(not ChatFrame1:IsShown(), "chat hidden again")
	-- The bug it shared: chat shown by the party and hidden again by leaving was forgotten, so ending
	-- Immersion afterwards left chat hidden.
	Im.Set(false)
	tick(0.3)
	check(ChatFrame1:IsShown(), "End Immersion after a party: chat shows")
	check(not ns.char.immersion.hidChat and not CH.ManualHidden(), "nothing of Immersion's left on chat")
	-- Off, a party joined and left changes nothing.
	MOCK.group = "raid"
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	tick(0.3)
	equal(Seen(DamageMeter), 0.8, "off: a raid shows what was showing")
	-- A press in a raid survives a reload in it.
	Im.Set(true)
	tick(0.4)
	equal(Seen(DamageMeter), 0, "a press in the raid fades")
	MOCK.Fire("PLAYER_LOGOUT")
	equal(ns.char.immersion.session and ns.char.immersion.session.group, "raid", "the press is kept for a reload")
	Im.Model().group, Im.Model().override, Im.Model().suppressed = nil, nil, false -- (a fresh load)
	MOCK.Fire("PLAYER_ENTERING_WORLD")
	tick(0.4)
	equal(Seen(DamageMeter), 0, "after the reload, still faded in the raid")
	MOCK.group = nil
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	tick(0.4)
	equal(Seen(DamageMeter), 0.8, "left the raid: the solo choice (off)")
	-- A rule set to Ignore: joining changes nothing.
	Im.Set(true)
	tick(0.4)
	groups.party = "off"
	Im.GroupRulesChanged()
	MOCK.group = "party"
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	tick(0.4)
	equal(Seen(DamageMeter), 0, "Join Party Ignore: stays faded")
	MOCK.group = nil
	MOCK.Fire("GROUP_ROSTER_UPDATE")
	groups.party = "keep"
	Im.GroupRulesChanged()
	Im.Set(false)
	tick(0.4)
	CH.SetManualHidden(false)
	tick(0.3)

	-- The page: Interface › Immersion, its rows, layout at the three sizes.
	ns.db.welcomed = true
	UI.Open("Interface", "Immersion")
	local page = UI.CurrentPage()
	equal(page.tab, "Immersion", "Interface › Immersion opens")
	local rows = {}
	for _, row in ipairs(page.rows) do rows[row.label] = row end
	for _, label in ipairs({ "Immersion Mode", "Chat", "Damage Meters", "Floating Combat Text", "Friendly Player Names",
		"Pause in Dungeons and Raids", "Show While the Pointer Is Up", "Invite Received", "Join Party", "Join Raid", "Leave Group" }) do
		check(rows[label] ~= nil, label .. " is a row")
	end
	check(rows.WeakAuras ~= nil and rows.Details == nil, "WeakAuras has its own row; Details! is under Damage Meters")
	rows["Immersion Mode"].set(true)
	check(Im.On(), "the page's switch starts it")
	rows["Immersion Mode"].set(false)
	tick(0.3)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		UI.ShowPage(page)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end

	-- The game's Gamepad mode off: as paused, every part back and its settings put back; the switch is kept.
	UI.window:Hide()
	settings.combatText = true
	Im.Set(true)
	tick(0.5)
	check(Seen(DamageMeter) == 0 and GetCVar("floatingCombatTextCombatDamage") == "0", "(on: faded, its setting off)")
	MOCK.GamepadMode(false)
	tick(0.5)
	check(not Im.Faded(DamageMeter) and (Seen(DamageMeter) or 0.8) == 0.8, "Gamepad mode off: the Damage Meter as the game has it")
	equal(GetCVar("floatingCombatTextCombatDamage"), "1", "Floating Combat Text put back")
	check(Im.On(), "its switch kept")
	check(driver:GetScript("OnUpdate") == nil, "and nothing ticks")
	MOCK.ClearPrinted()
	SlashCmdList.FAMILIARPAD("immersion")
	check(Im.On(), "/fpad immersion changes nothing")
	contains(MOCK.Printed(), "off while the game's Gamepad mode is off", "and says why")
	MOCK.Fire("ZONE_CHANGED_NEW_AREA")
	check(driver:GetScript("OnUpdate") == nil, "a new zone wakes nothing")
	MOCK.GamepadMode(true)
	tick(0.5)
	equal(Seen(DamageMeter), 0, "on again: faded again")
	equal(GetCVar("floatingCombatTextCombatDamage"), "0", "its setting off again")
	Im.Set(false)
	settings.combatText = false
	tick(0.5)

	ns_driver = nil
	for _, name in ipairs(made) do _G[name] = nil end
	CHAT_FRAMES, NUM_CHAT_WINDOWS, ChatEdit_ActivateChat, GameEvent = nil, nil, nil, nil
end

-- The Main Menu ring (Core/MainMenu.lua, UI/Ring.lua; the author, 11 Dec): Padline's own copy of the
-- game's Start wheel, opened by Start, on by default. Its four pages (Left 8, Middle 12 with
-- Padline's own, Right 3, Emotes 8; Left has 7 since Minimap Settings went, 11 Dec) in a fixed
-- order; L1 / R1 change page, D-pad Up is Emotes, D-pad Down is Sit / Stand, Circle goes back or
-- closes, Start again closes. Every spot is a secure press; View Buffs presses the game's own
-- Shortcuts bar button (greyed with nothing to view), Game Menu gives Cross the game's Game Menu
-- key for a few seconds. The switch gives Start back, and so does
-- Padline being off. The ring passes the layout check on every page at every screen size.

function BeforeLoad()
	MOCK.geometry = true
	-- The game's own Start button (a named button the game makes for its Start binding): it notes
	-- each press it gets.
	local start = CreateFrame("Button", "InputFunctionBindingButton_PADFORWARD", UIParent)
	start.presses = {}
	start:SetScript("OnClick", function(self, mouse, down)
		table.insert(self.presses, down and "down" or "up")
	end)
	-- (The game's backpack button, which Bags clicks.)
	CreateFrame("Button", "MainMenuBarBackpackButton", UIParent)
	-- The game's Shortcuts bar button for View Buffs: it notes each press.
	local buffs = CreateFrame("Button", "GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton6", UIParent)
	buffs.presses = {}
	buffs:SetScript("OnClick", function(self, mouse, down)
		table.insert(self.presses, down and "down" or "up")
	end)
	-- The game's buff and debuff frames: whether there is anything to view.
	BuffFrame = { aura = true, HasActiveAura = function(self) return self.aura end }
	DebuffFrame = { aura = false, HasActiveAura = function(self) return self.aura end }
	-- The Game Menu's picture as the game has it: taller than wide (AtlasInfo, 1.60.1).
	MOCK.atlasInfo["gamepad-radial-icon-gamemenu"] = { file = 1, width = 82, height = 128,
		leftTexCoord = 0.708, rightTexCoord = 0.748, topTexCoord = 0.824, bottomTexCoord = 0.949 }
end

local function Names(display)
	local names = {}
	for index = 1, #display.used do
		table.insert(names, display.entries[index].name:GetText())
	end
	return table.concat(names, ", ")
end

-- A text with button tokens as drawn (the pictures' sizes left out).
local Keys
local function Keyed(text)
	-- (UI.Text leaves two spaces after a picture followed by a word, UI/Theme.lua.)
	return (Keys(text, 1):gsub(":%d+:%d+|a", "|a"):gsub("|a (%w)", "|a  %1"))
end
local function Drawn(region)
	return (region:GetText():gsub(":%d+:%d+|a", "|a"))
end

local function Tick(ring)
	ring.display:GetScript("OnUpdate")(ring.display, 0.02)
end

-- The stick to slice `index` of `count` (slice 1 at the top, then clockwise), and back.
local function Point(index, count)
	local angle = (index - 1) * 2 * math.pi / count
	MOCK.Stick(0.9 * math.sin(angle), 0.9 * math.cos(angle))
end

-- Cast On: Stick Release, the game's own way: push the stick to a spot (its direction key down),
-- bring it back to the middle (the key up): that spot.
local function Choose(index, count)
	Point(index, count)
	local angle = (index - 1) * 2 * math.pi / count
	local key = math.abs(math.sin(angle)) >= math.abs(math.cos(angle))
		and (math.sin(angle) > 0 and "PADRSTICKRIGHT" or "PADRSTICKLEFT")
		or (math.cos(angle) > 0 and "PADRSTICKUP" or "PADRSTICKDOWN")
	MOCK.Press(key)
	MOCK.Stick(0, 0)
	MOCK.Press(key, true)
end

local function Start()
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
end

function Run(ns)
	local UI, MainMenu = ns.UI, ns.MainMenu
	Keys = ns.Keys
	ns.SetOwnTargeting(false)
	local ring = ns.rings[MainMenu.ID]
	check(ring ~= nil, "the Main Menu ring is made at login")
	equal(ring.name, "Main Menu", "named as the game's own: Main Menu")
	equal(#ring.pages, 4, "four pages: Left, Middle, Right and Emotes")
	equal(#ring.pages[1] .. " " .. #ring.pages[2] .. " " .. #ring.pages[3] .. " " .. #ring.pages[4], "7 12 3 8",
		"Left 7 (the game's 8 less Minimap Settings), Middle 12 (the game's 8 and Padline's 4), Right 3 (closed up), Emotes 8")
	equal(ring.slices, ring.pages[2], "it opens on the Middle page, as the game's own")
	-- Everything the game's wheel has, and Padline's own on the page it opens on.
	local all = {}
	for page = 1, 4 do
		for _, slice in ipairs(ring.pages[page]) do
			all[slice.text] = page
		end
	end
	for _, name in ipairs({ "Bags", "Professions", "Character", "Talents", "Quest & Maps", "Chat", "Game Menu", "Spellbook",
		"Group Finder", "Legacy", "Shop", "Communities", "Social", "View Buffs", "Collections",
		"Clock", "Calendar", "PvP" }) do
		check(all[name] ~= nil and all[name] <= 3, name .. " is on it, on a main page")
	end
	equal(all["Minimap Settings"], nil, "Minimap Settings is not on it (only the game's wheel or the mouse opens it)")
	for _, name in ipairs({ "Padline", "Quick Bind", "Padline Edit Mode", "Reload UI" }) do
		equal(all[name], 2, name .. " is on the page it opens on")
	end
	-- The order is fixed (the thumb learns it): the game's four main entries at the compass points.
	local middle = ring.pages[2]
	equal(middle[1].text .. ", " .. middle[4].text .. ", " .. middle[7].text .. ", " .. middle[10].text,
		"Character, Bags, Game Menu, Quest & Maps", "the Middle page's north, east, south and west, as the game's")

	-- Start opens it, on by default (the author's one exception to "a first enable takes over nothing").
	equal(ns.db.mainMenu.start, true, "on by default")
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "PadlineButton" .. ns.SPOT.menu.index, "Start is Padline's")
	local sounds = {}
	local played = PlaySound
	PlaySound = function(id) table.insert(sounds, id) end
	MOCK.fired = {}
	MOCK.Stick(0, 0)
	Start()
	check(ring.frame:IsShown(), "Start: the Main Menu opens")
	check(ring.frame:IsShown(), "and stays open once Start is let go, as the game's own wheel")
	equal(sounds[1], 370991, "with the game's wheel's own opening sound")
	local display = ring.display
	check(display.game, "drawn as the Main Menu, not as an ordinary ring")
	equal(display.title:GetText(), "Main Menu", "the banner says Main Menu")
	-- Slice Tooltips (Interface › Rings look): the Main Menu follows it.
	Point(3, 12)
	display:GetScript("OnUpdate")(display, 0.02)
	MOCK.Advance(0.3)
	local sliceTip = _G.PadlineTargetTooltip
	check(sliceTip and sliceTip:IsShown(), "the lit entry shows its tooltip after a moment")
	equal(sliceTip and sliceTip.lines[1], "Padline", "its name")
	check(sliceTip and (sliceTip.lines[2] or ""):find("Opens Padline's window") ~= nil, "and its line")
	local _, beside = sliceTip:GetPoint(1)
	check(beside == display, "beside the wheel")
	MOCK.Stick(0, 0)
	MOCK.fired = {}
	Start()
	check(not ring.frame:IsShown() and not sliceTip:IsShown(), "Start closes it, nothing cast, the tooltip gone")
	equal(#MOCK.fired, 0, "(nothing fired)")
	sounds = {}
	Start()
	equal(Names(display), "Character, Professions, Padline, Bags, Quick Bind, Spellbook, Game Menu, Chat, Padline Edit Mode, Quest & Maps, Reload UI, Talents",
		"every name shows round the wheel, always")
	check(display.dots[2]:IsShown() and display.dots[2].atlas == "gamepad-radialgamemenu-cursorbg-neutral", "the page dots: the middle one lit")
	equal(display.dots[1].atlas, "gamepad-radialgamemenu-cursorbg-inactive", "the others not")
	equal(Drawn(display.prev), Keyed("{lb}"), "L1 on the banner")
	equal(display.prev.points.RIGHT[1], display.title, "L1 tied to the title's left end, R1 to its right: never under it")
	equal(display.next.points.LEFT[1], display.title, "(R1)")
	-- Each picture keeps its own shape inside its square: the Game Menu's is taller than wide.
	local gm = display.entries[7].icon
	equal(math.floor(gm:GetWidth() + 0.5) .. "x" .. math.floor(gm:GetHeight() + 0.5), "23x36", "the Game Menu's picture 23 by 36, not squeezed into 36 by 36")
	check(display.wheel.fill:GetAlpha() >= 0.95, "the wheel's fill nearly solid, so the bar doesn't show through")
	equal(Drawn(display.up), Keyed("{up} Emotes"), "the D-pad strip: Up is Emotes")
	equal(Drawn(display.down), Keyed("{down} Sit / Stand"), "Down is Sit / Stand")
	Tick(ring)
	equal(Drawn(display.name), Keyed("{rstick}"), "the hub, nothing picked: the stick that picks")
	equal(#MOCK.fired, 0, "nothing pressed yet")

	-- The hub names the entry picked.
	Point(3, 12)
	Tick(ring)
	equal(display.name:GetText(), "Padline", "the stick on Padline: the hub says Padline")
	check(display.wheel.slice:IsShown(), "its slice lit")
	local gold = UI.COLOR.gold
	equal(display.entries[3].name.color and display.entries[3].name.color[1], gold[1], "its name gold")
	equal(sounds[#sounds], 370996, "with the wheel's own pick sound")
	MOCK.Stick(0, 0)
	Tick(ring)

	-- L1 / R1 change page, round the three; the page's own spots.
	MOCK.Press("PADRSHOULDER")
	MOCK.Press("PADRSHOULDER", true)
	equal(display.page, 3, "R1: the Right page")
	equal(Names(display), "Calendar, Clock, PvP", "its three, closed up")
	equal(sounds[#sounds], 370999, "with the wheel's own page sound")
	check(display.dots[3].atlas == "gamepad-radialgamemenu-cursorbg-neutral", "the third dot lit")
	MOCK.Press("PADRSHOULDER")
	MOCK.Press("PADRSHOULDER", true)
	equal(display.page, 1, "R1 again: round to the Left page")
	equal(#display.used, 7, "its seven")
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADLSHOULDER", true)
	equal(display.page, 3, "L1: back round to the Right page")
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADLSHOULDER", true)
	equal(display.page, 2, "L1: the Middle page")

	-- Choosing an entry: Padline (slice 3 of 12) presses Padline's own Open Padline.
	MOCK.fired = {}
	Choose(3, 12)
	equal(MOCK.fired[1], "macro:" .. ns.SpecialMacro("OPENPADLINE"), "Padline chosen: Padline's own Open Padline, a secure press")
	check(not ring.frame:IsShown(), "and the Main Menu closes")
	equal(sounds[#sounds], 371001, "with the wheel's own closing sound")
	if UI.window and UI.window:IsShown() then UI.Close() end

	-- The pick is the slice lit (the author hit neighbours, 11 Dec): the stick crosses into the
	-- top-right quarter on Professions (slice 2), then moves inside that quarter to Padline (slice
	-- 3), which sends no direction key, and comes back: Padline, as lit.
	MOCK.fired = {}
	Start()
	Point(2, 12)
	Tick(ring)
	MOCK.Press("PADRSTICKUP")
	Point(3, 12)
	Tick(ring)
	equal(display.name:GetText(), "Padline", "Padline lit")
	MOCK.Stick(0.05, 0.05)
	Tick(ring)
	MOCK.Press("PADRSTICKUP", true)
	equal(MOCK.fired[1], "macro:" .. ns.SpecialMacro("OPENPADLINE"), "Padline picked, as lit, not Professions")
	if UI.window and UI.window:IsShown() then UI.Close() end
	-- A stick resting a little past a slice's edge keeps it lit (5 degrees), no flicker.
	Start()
	Point(3, 12)
	Tick(ring)
	local edge = math.rad(75 + 3) -- (Padline's edge with Bags is at 75 degrees; 3 past it)
	MOCK.Stick(0.9 * math.sin(edge), 0.9 * math.cos(edge))
	Tick(ring)
	equal(display.name:GetText(), "Padline", "3 degrees past its edge: still Padline")
	edge = math.rad(75 + 8)
	MOCK.Stick(0.9 * math.sin(edge), 0.9 * math.cos(edge))
	Tick(ring)
	equal(display.name:GetText(), "Bags", "8 past: Bags")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	if ring.frame:IsShown() then MOCK.Press("PAD2") MOCK.Press("PAD2", true) end
	-- In a fight the screen can't tell the secure pick: the stick is read at each direction key,
	-- and on the way back only while still half out, so the spring-back can't move the pick.
	MOCK.EnterCombat()
	MOCK.fired = {}
	Start()
	Point(4, 12)
	MOCK.Press("PADRSTICKRIGHT")
	MOCK.Stick(0.2, 0.25) -- (springing back, toward Character's side)
	MOCK.Press("PADRSTICKRIGHT", true)
	equal(MOCK.fired[1], "macro:/click MainMenuBarBackpackButton", "in a fight: Bags, the slice it was on, not where it sprang back through")
	MOCK.LeaveCombat()
	MOCK.Stick(0, 0)

	-- Bags: the game's own button clicked.
	MOCK.fired = {}
	Start()
	equal(display.page, 2, "it opens on the Middle page again")
	Choose(4, 12)
	equal(MOCK.fired[1], "macro:/click MainMenuBarBackpackButton", "Bags: a click of the game's own Bags button")

	-- D-pad Up: the Emotes page, its words; Circle back; Circle again closes.
	Start()
	MOCK.Press("PADDUP")
	MOCK.Press("PADDUP", true)
	equal(display.page, 4, "D-pad Up: the Emotes page")
	equal(display.title:GetText(), "Emotes", "the banner says Emotes")
	check(not display.dots[1]:IsShown() and not display.prev:IsShown(), "no page dots and no L1 / R1 there")
	equal(Drawn(display.down), Keyed("{right} Back"), "the strip: Circle goes back")
	check(not display.entries[1].icon:IsShown(), "emotes are words, as the game's")
	equal(sounds[#sounds], 371000, "with the wheel's own Emotes sound")
	MOCK.Press("PADRSHOULDER")
	MOCK.Press("PADRSHOULDER", true)
	equal(display.page, 4, "R1 does nothing on the Emotes page")
	MOCK.fired = {}
	Choose(3, 8)
	equal(MOCK.fired[1], "macro:/dance", "an emote chosen: /dance")
	Start()
	MOCK.Press("PADDUP")
	MOCK.Press("PADDUP", true)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	equal(display.page, 2, "Circle on Emotes: back to the Middle page")
	check(ring.frame:IsShown(), "still open")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	check(not ring.frame:IsShown(), "Circle again: closed")
	equal(MOCK.BindingOf("PADLSHOULDER"), nil, "and its page keys let go")
	equal(MOCK.BindingOf("PAD2"), nil, "Circle is the game's again")

	-- D-pad Down: Sit / Stand, and closed. Start again: closed.
	MOCK.fired = {}
	Start()
	MOCK.Press("PADDDOWN")
	MOCK.Press("PADDDOWN", true)
	equal(MOCK.fired[1], "macro:" .. ns.CommandMacro("SITORSTAND"), "D-pad Down: Sit / Stand")
	check(not ring.frame:IsShown(), "and closed")
	Start()
	check(ring.frame:IsShown(), "open")
	Start()
	check(not ring.frame:IsShown(), "Start again: closed, as the game's own")

	-- View Buffs (Left page, slice 5 of 7): a press of the game's own Shortcuts bar button for it,
	-- down and up (it acts on the down), as Controller Forever's View Buffs.
	local game = _G[MainMenu.BUFFS_BUTTON]
	ns.db.debug.on = true
	ns.db.debug.lines = ns.db.debug.lines or {}
	local logged = #ns.db.debug.lines
	MOCK.fired = {}
	Start()
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADLSHOULDER", true)
	equal(display.entries[5].name:GetText(), "View Buffs", "View Buffs fifth on the Left page")
	Choose(5, 7)
	local press = "/click " .. MainMenu.BUFFS_BUTTON .. " LeftButton 1\n/click " .. MainMenu.BUFFS_BUTTON .. " LeftButton 0"
	equal(MOCK.fired[1], "macro:" .. press, "View Buffs: a press of the game's own Shortcuts button")
	equal(table.concat(game.presses, " "), "down up", "the game's button gets its down and its up")
	local said = table.concat(ns.db.debug.lines, "\n", logged + 1)
	contains(said, "sends /click " .. MainMenu.BUFFS_BUTTON .. " LeftButton 1", "the log says what the choice sent")
	contains(said, MainMenu.BUFFS_BUTTON .. " there", "and that the game's button is there")
	-- Nothing to view: greyed, with the word why, as the game's wheel greys it.
	BuffFrame.aura = false
	Start()
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADLSHOULDER", true)
	Point(5, 7)
	Tick(ring)
	equal(display.note:GetText(), "No buffs to view", "no buff or debuff: the hub says there is nothing to view")
	equal(display.entries[5].name.color[1], UI.COLOR.muted[1], "its name greyed")
	DebuffFrame.aura = true
	UI.GameRingPick(display, 5)
	equal(display.note:GetText(), "", "a debuff is enough, as the game's")
	BuffFrame.aura, DebuffFrame.aura = true, false
	MOCK.Stick(0, 0)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)

	-- View Buffs as a special action for any button (the author, 11 Dec): the same press.
	local special = { kind = "special", name = "VIEWBUFFS" }
	equal(ns.ActionText(special), "View Buffs", "the special action View Buffs")
	equal(UI.ActionAtlas(special), "gamepad-radial-icon-viewbuffs", "with the game's picture")
	local listed
	for _, entry in ipairs(ns.SPECIAL_ACTIONS) do
		listed = listed or (entry.action.name == "VIEWBUFFS" and entry.group)
	end
	equal(listed, "Game Windows", "listed under Game Windows")
	ns.SetBind("LT", "menu", "combat", special)
	MOCK.fired, game.presses = {}, {}
	MOCK.Triggers(true, false)
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	MOCK.Triggers(false, false)
	equal(MOCK.fired[1], "macro:" .. press, "bound on LT + Start: the same press as the Main Menu's")
	equal(table.concat(game.presses, " "), "down up", "the game's button gets its down and its up")
	ns.SetBind("LT", "menu", "combat", nil)

	-- Game Menu (Middle page, slice 7): the game's button for it answers only the mouse, so the
	-- choice gives Cross the game's Game Menu key for a few seconds, with a word on the screen.
	MOCK.fired = {}
	Start()
	Choose(7, 12)
	equal(MOCK.fired[1], "macro:/padline gamemenu", "Game Menu: Padline's command")
	SlashCmdList.PADLINE("gamemenu")
	equal((MOCK.BindingOf("PAD1") or {}).target, "TOGGLEGAMEMENU", "Cross is the game's Game Menu key now")
	local notice = UI.Notice(MainMenu.Armed() and "{bottom} Game Menu" or nil)
	check(notice:IsShown(), "a word on the screen says so")
	MOCK.Advance(MainMenu.ARM_SECONDS + 0.1)
	check(not MainMenu.Armed(), "a few seconds later it is taken back")
	check((MOCK.BindingOf("PAD1") or {}).target ~= "TOGGLEGAMEMENU", "Cross is Padline's again")
	check(not notice:IsShown(), "and the word goes")
	SlashCmdList.PADLINE("gamemenu")
	MOCK.EnterCombat()
	check(not MainMenu.Armed(), "a fight starting takes it back at once")
	SlashCmdList.PADLINE("gamemenu")
	check(not MainMenu.Armed(), "in a fight it gives nothing")
	MOCK.LeaveCombat()

	-- In a fight: it opens, pages change, a spot presses; nothing is bound again from Lua.
	MOCK.EnterCombat()
	MOCK.fired = {}
	Start()
	check(ring.frame:IsShown(), "in a fight: it opens")
	MOCK.Press("PADRSHOULDER")
	MOCK.Press("PADRSHOULDER", true)
	equal(Names(display), "Calendar, Clock, PvP", "and R1 changes page")
	Choose(3, 3)
	equal(MOCK.fired[1], "macro:/pvp", "PvP chosen: /pvp")
	MOCK.LeaveCombat()

	-- The greyed fallback: on a client without the game's Shortcuts button, View Buffs is greyed.
	_G[MainMenu.BUFFS_BUTTON] = nil
	ns.RebuildRings("test")
	ns.ApplyBinds("test")
	local buffs = ring.pages[1][5]
	equal(buffs.macro, nil, "no button: View Buffs has no press")
	equal(buffs.missing, "Not on this client", "it says so")
	MOCK.fired = {}
	Start()
	MOCK.Press("PADLSHOULDER")
	MOCK.Press("PADLSHOULDER", true)
	Point(5, 7)
	Tick(ring)
	equal(display.note:GetText(), "Not on this client", "the hub says so")
	equal(display.entries[5].name.color[1], UI.COLOR.muted[1], "its name greyed")
	check(display.entries[5].icon.desaturated, "its picture greyed")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	_G[MainMenu.BUFFS_BUTTON] = game
	ns.RebuildRings("test")
	ns.ApplyBinds("test")
	check(ring.pages[1][5].macro ~= nil, "the button back: View Buffs presses again")

	-- The switch gives Start back to the game's wheel; on again, Padline's.
	MainMenu.SetStart(false)
	equal(MOCK.BindingOf("PADFORWARD"), nil, "switch off: Start is the game's own again")
	equal(ns.BoundButtons(), 0, "and no button is taken")
	MainMenu.SetStart(true)
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "PadlineButton" .. ns.SPOT.menu.index, "on: Padline's again")
	-- Padline off (the game's Gamepad setting off): Start is the game's.
	MOCK.padEnabled = false
	MOCK.Fire("CVAR_UPDATE", "GamePadEnable", "0")
	equal(MOCK.BindingOf("PADFORWARD"), nil, "Padline off: Start is the game's own")
	MOCK.padEnabled = nil
	MOCK.Fire("CVAR_UPDATE", "GamePadEnable", "1")
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "PadlineButton" .. ns.SPOT.menu.index, "on again: Padline's")

	-- {menu} Goes Back First (the author, 11 Dec 9:31-9:35 AM CT): Off by default; On, Start is the game's
	-- Game Menu key, so the game's Escape order closes things first, and Padline's handler, the last,
	-- opens the Main Menu once nothing is left. In a fight the game's Game Menu opens instead.
	check(MainMenu.escRegistered, "Padline's Escape handler is registered at login")
	check(not MainMenu.BackFirst(), "Off by default")
	local menuRing = ns.rings[MainMenu.ID].frame
	local window = { shown = true }
	RegisterGameMenuEscHandler(GameMenuEscPriority.AddOnPost, function()
		if window.shown then window.shown = false return true end
		return false
	end)
	MainMenu.SetBackFirst(true)
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "TOGGLEGAMEMENU", "On: Start is the game's Game Menu key")
	MOCK.Stick(0, 0)
	MOCK.units.target = "Creature-0-1-36-1-299-0000000001"
	MOCK.gameMenus = 0
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not menuRing:IsShown() and not window.shown and MOCK.units.target ~= nil, "first press: the game closes its window (AddOnPost comes before World)")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not menuRing:IsShown() and MOCK.units.target == nil, "next press: the game clears the target (its World handler; Padline's waits while there is one)")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(menuRing:IsShown(), "nothing left: Start opens the Main Menu")
	equal(MOCK.gameMenus, 0, "and the game's Game Menu stays shut")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not menuRing:IsShown(), "Start again: the Main Menu closes, as today")
	equal(MOCK.gameMenus, 0, "still no Game Menu")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(menuRing:IsShown(), "and opens again")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	check(not menuRing:IsShown(), "Circle closes it")
	-- The game's cursor set to come and go by itself: a press that would only move it counts as
	-- nothing left, so Start never loops on, off, on.
	MOCK.cursorAuto, MOCK.cursorOn = true, false
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(MOCK.cursorOn and not menuRing:IsShown(), "cursor coming by itself: the first press turns the game's cursor on (the game's own step)")
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(menuRing:IsShown(), "the next press: nothing left, the Main Menu opens (no loop)")
	check(not MOCK.cursorOn, "and the game's cursor is put away")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	MOCK.units.target = "Creature-0-1-36-1-299-0000000001"
	MOCK.cursorOn = true
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	check(not menuRing:IsShown(), "with a target the game's World steps go first")
	for _ = 1, 3 do
		if menuRing:IsShown() then break end
		MOCK.Press("PADFORWARD")
		MOCK.Press("PADFORWARD", true)
	end
	check(menuRing:IsShown() and MOCK.units.target == nil, "the target cleared, the Main Menu opens within a few presses")
	MOCK.Press("PAD2")
	MOCK.Press("PAD2", true)
	MOCK.cursorAuto, MOCK.cursorOn = nil, nil
	-- The keyboard's Escape (Start not down): Padline's handler lets it be.
	ToggleGameMenu()
	equal(MOCK.gameMenus, 1, "Escape on the keyboard with nothing to close: the game's Game Menu")
	check(not menuRing:IsShown(), "not Padline's Main Menu")
	MOCK.EnterCombat()
	MOCK.Press("PADFORWARD")
	MOCK.Press("PADFORWARD", true)
	equal(MOCK.gameMenus, 2, "in a fight, nothing left: the game's Game Menu (the one gap)")
	check(not menuRing:IsShown(), "no Main Menu in a fight")
	MOCK.LeaveCombat()
	MainMenu.SetStart(false)
	check(not MainMenu.BackFirst(), "Main Menu Off: Back First does nothing")
	equal(MOCK.BindingOf("PADFORWARD"), nil, "and Start is the game's own wheel")
	MainMenu.SetStart(true)
	check(MainMenu.BackFirst(), "Main Menu On again: Back First is back")
	MainMenu.SetBackFirst(false)
	equal((MOCK.BindingOf("PADFORWARD") or {}).target, "PadlineButton" .. ns.SPOT.menu.index, "Off: Start is Padline's button, as before")

	-- The Rings page lists it under From the game, drawn with the game's own pictures; it passes
	-- the layout check at every size.
	ns.db.welcomed = true
	UI.Open("Rings", "Rings")
	local listed = {}
	for _, group in ipairs(UI.RingCardGroups()) do
		table.insert(listed, "[" .. group.name .. "]")
		for _, entry in ipairs(group.entries) do
			table.insert(listed, entry.id or "+")
		end
	end
	contains(table.concat(listed, ","), "[From the game]", "the Rings tab: a From the game group")
	check(table.concat(listed, ","):find("%[From the game%].*mainmenu") ~= nil, "with the Main Menu card in it")
	UI.RingEdit.id = MainMenu.ID
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.Open("Rings", "Rings")
		UI.FitToScreen()
		UI.ShowPage(UI.RingCardsPage)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Rings cards, Main Menu, at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
		UI.ShowPage(UI.RingsPage)
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("Rings page, Main Menu, at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	local atlases = {}
	for _, atlas in pairs(MOCK.atlasesUsed) do
		atlases[atlas] = true
	end
	check(atlases["gamepad-radial-icon-character"] and atlases["gamepad-radial-icon-gamemenu"], "drawn with the game's own pictures (its entries, and the ring's own on its card)")
	UI.window:Hide()

	-- Its own Edit Mode piece (the author, 11 Dec): its own place and size, apart from other rings',
	-- with the Main Menu itself held open under its box while Edit Mode shows.
	MOCK.uiParentSize = { 1920, 1080 }
	local EM = UI.EditMode
	local piece = ns.Piece("mainmenu")
	check(piece and piece.own, "Edit Mode has a Main Menu piece of Padline's")
	equal(piece.name, "Main Menu", "named Main Menu")
	check(EM.Enter(), "Edit Mode opens")
	local state = EM.State()
	check(state.boxes[piece], "the Main Menu has its own box")
	check(state.boxes[ns.Piece("ring")], "beside the rings' one")
	local preview = UI.RingDemoFrame("mainmenu")
	check(preview and preview:IsShown(), "the Main Menu is held open as a live preview")
	check(UI.RingDemoFrame("ring"), "and a ring where rings open")
	local w, h = piece.Size()
	near(w, ring.frame:GetWidth(), 0.5, "the box is the Main Menu's size")
	near(h, ring.frame:GetHeight(), 0.5, "both ways")
	EM.Focus("mainmenu")
	equal(state.at, piece, "the Main Menu picked")
	MOCK.Pad("PAD1")
	equal(state.held, piece, "Cross picks it up")
	EM.MoveBy(-300, 120, true)
	MOCK.Pad("PADRTRIGGER")
	near(ns.db.layout.mainMenuScale, 1.05, 0.001, "RT makes it bigger")
	MOCK.Pad("PAD1")
	equal(ns.db.layout.mainMenu.x .. "," .. ns.db.layout.mainMenu.y, "-300,120", "it has its own place")
	equal(ns.db.layout.ring, nil, "other rings stay where they were")
	local _, _, _, x, y = ring.frame:GetPoint(1)
	near(x * 1.05, -300, 0.5, "the Main Menu opens there")
	near(y * 1.05, 120, 0.5, "both ways")
	near(ring.frame:GetScale(), 1.05, 0.001, "at its size")
	local _, _, _, px, py = preview:GetPoint(1)
	near(px * 1.05, -300, 0.5, "the preview went with it")
	near(preview:GetScale(), 1.05, 0.001, "and grew with it")
	for _, other in pairs(ns.rings) do
		if other ~= ring and other.frame then
			near(other.frame:GetScale(), 1, 0.001, "another ring keeps the rings' size")
			local _, _, _, ox = other.frame:GetPoint(1)
			near(ox, 0, 0.01, "and their place")
			break
		end
	end
	EM.Save()
	check(not EM.IsOpen(), "Save closes Edit Mode")
	check(not UI.RingDemoFrame("mainmenu") and not UI.RingDemoFrame("ring"), "and the previews with it")
	equal(ns.db.layout.mainMenu.x, -300, "the place is kept")
	-- Leaving without saving puts it back.
	EM.Enter()
	state = EM.State()
	EM.Focus("mainmenu")
	MOCK.Pad("PAD1")
	EM.MoveBy(200, 0, true)
	MOCK.Pad("PAD1")
	equal(ns.db.layout.mainMenu.x, -100, "moved again")
	EM.Leave(true)
	equal(ns.db.layout.mainMenu.x, -300, "left without saving: back where it was")
	local _, _, _, back = ring.frame:GetPoint(1)
	near(back * 1.05, -300, 0.5, "and the Main Menu opens there again")
	piece.Reset()
	equal(ns.db.layout.mainMenu, nil, "Reset: the middle of the screen")
	equal(ns.db.layout.mainMenuScale, 1, "at its own size")
	MOCK.uiParentSize = nil

	-- Every page passes the layout check at every screen size, the longest names wrapped inside
	-- their slices ("Padline Edit Mode", "Quest & Maps"), and stays on the screen.
	PlaySound = played
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Stick(0, 0)
		Start()
		for _, page in ipairs({ 2, 3, 1, 4 }) do
			if page == 3 or page == 1 then
				MOCK.Press("PADRSHOULDER")
				MOCK.Press("PADRSHOULDER", true)
			elseif page == 4 then
				MOCK.Press("PADDUP")
				MOCK.Press("PADDUP", true)
			end
			equal(display.page, page, "page " .. page)
			for pick = 0, 1 do
				-- (Nothing picked, then the longest name picked: the hub holds it.)
				if pick == 1 then
					local longest, at = 0, 1
					for index, slice in ipairs(display.used) do
						if #slice.text > longest then longest, at = #slice.text, index end
					end
					Point(at, #display.used)
				else
					MOCK.Stick(0, 0)
				end
				Tick(ring)
				MOCK.Flush()
				MOCK.ResolveLayout()
				for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ display }))) do
					check(false, ("%dx%d (%s), page %d: %s"):format(size[1], size[2], size[3] or "", page, problem.text))
				end
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(display))) do
					check(false, ("%dx%d (%s), page %d: %s"):format(size[1], size[2], size[3] or "", page, problem.text))
				end
				for index = 1, #display.used do
					check(not display.entries[index].name:IsTruncated(), ("%s: whole, not cut"):format(display.used[index].text))
				end
			end
		end
		MOCK.Stick(0, 0)
		MOCK.Press("PAD2")
		MOCK.Press("PAD2", true)
		MOCK.Press("PAD2")
		MOCK.Press("PAD2", true)
		check(not ring.frame:IsShown(), "closed")
	end
	_G[MainMenu.START_BUTTON] = nil
	MainMenuBarBackpackButton = nil
	-- /padline check names each spot's game button, there or missing.
	local report = ns.CheckReport()
	contains(report, "The Main Menu ring: ", "/padline check has a Main Menu line")
	contains(report, "missing: ", "the buttons this mock lacks are named")
	contains(report, "View Buffs's button there", "and View Buffs's button is there")

	-- (The stand-ins for the game's frames go, so no global is left behind.)
	rawset(_G, "BuffFrame", nil)
	rawset(_G, "DebuffFrame", nil)
	rawset(_G, MainMenu.BUFFS_BUTTON, nil)
end

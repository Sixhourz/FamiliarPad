-- The Main Menu ring (the author, 11 Dec 11:13 PM CT: "we cannot add anything to WoW's default game
-- menu wheel ... we'd want everything that exists and our own"; 11:15 PM CT: "Reuse its icons
-- please. The game menu wheel should look slightly different"). Padline's own copy of the game's
-- Start wheel, made as one of Padline's built-in rings (rule 9: Core/Rings.lua, UI/Ring.lua).
--
-- Everything here is the game's own: its entries, places, pages, names (RADIAL_LABEL_*) and
-- icons (gamepad-radial-icon-*), from blizzard_gamepad gamepadradial.lua (fdid 8131543) at
-- 1.60.1.71309. The game's three pages, opening on the Middle page, L1 / R1 between them; while
-- it is open D-pad Up is the Emotes page and D-pad Down is Sit / Stand. The order is fixed, so
-- the thumb learns it (overseer, 11 Dec): the game's own at its compass points.
--
-- Each place is a secure press: a /click of the game's own button for that window, or a slash
-- command. Nothing is opened from Padline's Lua (an add-on opening the game's windows breaks the
-- game's controller handling of them: Controller Forever's notes, the author's rule of 10 Dec). The
-- game's wheel itself can't be added to: an add-on's entry is tainted data it reads each time it
-- fills (docs/GAME_FACTS.md). Three of its entries need another way in. View Buffs presses the
-- game's own button for it on its LB + RB Shortcuts bar (as Controller Forever's View Buffs does;
-- the author saw it work, typed in chat, 11 Dec). The game's Game Menu button answers only a real mouse
-- pointer over it, so Game Menu gives {bottom} the game's own Game Menu key for a few seconds
-- (Controller Forever's wheel does the same). Chat opens Padline's Chat Keyboard. Minimap Settings
-- is not here: it opens only from the game's own wheel or with the mouse (the author, 11 Dec: opening
-- the game's wheel for it "isn't needed").
--
-- Padline's own on the page it opens on: Padline, Quick Bind, Padline Edit Mode and Reload UI
-- (the author, 11 Dec 11:38 PM CT; Reload UI the overseer's call). A fixed layout: nothing here is
-- edited from the Rings page. Start opens it, on by default (the author's own exception to "a first
-- enable takes over nothing"): ns.db.mainMenu.start (Core/MainMenu.lua, below).

local _, ns = ...

local MainMenu = {}
ns.MainMenu = MainMenu

MainMenu.ID = "mainmenu"
MainMenu.PAGES = 4 -- Left, Middle, Right, and the Emotes page (D-pad Up)
MainMenu.FIRST = 2 -- the Middle page, as the game's wheel opens
MainMenu.EMOTES = 4
MainMenu.PAGE_NAMES = { "Left", "Middle", "Right", "Emotes" }

-- The game's own Start button: a press of it opens the game's own wheel, as Controller Forever's
-- Start Menu action does (a CLICK of this button; the game's OPENRADIAL binding opened it with
-- every trigger held too). Down, then up, as the game's binding would send it.
MainMenu.START_BUTTON = "InputFunctionBindingButton_PADFORWARD"
MainMenu.GAME_START = "/click InputFunctionBindingButton_PADFORWARD LeftButton 1\n/click InputFunctionBindingButton_PADFORWARD LeftButton 0"

local function Label(global, fallback)
	local text = _G[global]
	return type(text) == "string" and text ~= "" and text or fallback
end

-- An entry: key, the game's name (its global and the English text), the game's icon atlas, and
-- how it opens: command (a game command Padline already fires, ns.CommandMacro), click (the game's
-- buttons, the first this client has), press (a game button that acts on the down press: a down,
-- then an up), slash (a slash command) or special (Padline's own special action). usable: greyed
-- while it says no (unusable: the word why). about: a line for the Rings page.
local E = {}
E.groupfinder = { label = { "RADIAL_LABEL_GROUP_FINDER", "Group Finder" }, icon = "gamepad-radial-icon-groupfinder", click = { "LFDMicroButton" } }
E.legacy = { label = { "RADIAL_LABEL_LEGACY", "Legacy" }, icon = "gamepad-radial-icon-legacy", click = { "LegacyMicroButton" } }
E.shop = { label = { "RADIAL_LABEL_SHOP", "Shop" }, icon = "gamepad-radial-icon-shop", click = { "StoreMicroButton" } }
E.communities = { label = { "RADIAL_LABEL_GUILD", "Communities" }, icon = "gamepad-radial-icon-communities", click = { "GuildMicroButton" } }
-- Social: Forever has no social button (its micro menu and chat have none; the game's wheel calls
-- ToggleFriendsFrame, and the author's check of 11 Dec found no SocialsMicroButton). The game's own
-- /friends opens the same window (slashcommands.lua: ToggleFriendsPanel), run from the slice's
-- secure macro.
E.social = { label = { "RADIAL_LABEL_SOCIAL", "Social" }, icon = "gamepad-radial-icon-social", slash = "/friends" }
-- View Buffs: the game's own Shortcuts bar button for it (shortcutsactionbar.lua SetUpFaceTop: the
-- same code as the game's wheel runs). It acts on the down press, so the click sends a down, then an
-- up. Greyed with no buff or debuff to view, as the game's wheel greys it.
MainMenu.BUFFS_BUTTON = "GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton6"
E.buffs = { label = { "RADIAL_LABEL_BUFFS", "View Buffs" }, icon = "gamepad-radial-icon-viewbuffs", press = MainMenu.BUFFS_BUTTON,
	usable = function()
		local buffs, debuffs = _G.BuffFrame, _G.DebuffFrame
		return (buffs and buffs.HasActiveAura and buffs:HasActiveAura()) or (debuffs and debuffs.HasActiveAura and debuffs:HasActiveAura()) or false
	end,
	unusable = "No buffs to view",
	about = "The game's own View Buffs: {dleft} {dright} move between them." }
E.collections = { label = { "RADIAL_LABEL_COLLECTIONS", "Collections" }, icon = "gamepad-radial-icon-collections", click = { "CollectionsMicroButton" } }
E.bags = { label = { "RADIAL_LABEL_BAGS", "Bags" }, icon = "gamepad-radial-icon-bags", command = "TOGGLEBACKPACK" }
E.professions = { label = { "RADIAL_LABEL_PROFESSIONS", "Professions" }, icon = "gamepad-radial-icon-professions", click = { "ProfessionMicroButton" } }
E.character = { label = { "RADIAL_LABEL_CHARACTER", "Character" }, icon = "gamepad-radial-icon-character", command = "TOGGLECHARACTER0" }
E.talents = { label = { "RADIAL_LABEL_TALENTS", "Talents" }, icon = "gamepad-radial-icon-talents", command = "TOGGLETALENTS" }
E.quests = { label = { "RADIAL_LABEL_QUEST_MAPS", "Quest & Maps" }, icon = "gamepad-radial-icon-quests", command = "TOGGLEQUESTLOG" }
E.chat = { label = { "RADIAL_LABEL_CHAT", "Chat" }, icon = "gamepad-radial-icon-chat", special = "CHAT",
	about = "Opens Padline's Chat Keyboard. The game's own Chat opens only from the game's own wheel." }
-- Game Menu: the game's button for it (MainMenuMicroButton) does nothing unless the mouse pointer
-- is over it (MainMenuMicroButtonMixin:OnClick, IsMouseOver), so a click of it does nothing (the author,
-- 11 Dec). Picking it gives {bottom} the game's own Game Menu key for a few seconds (MainMenu.Arm).
E.gamemenu = { label = { "RADIAL_LABEL_GAME_MENU", "Game Menu" }, icon = "gamepad-radial-icon-gamemenu", slash = "/padline gamemenu",
	arm = "TOGGLEGAMEMENU", about = "Then {bottom} opens the game's Game Menu. Out of a fight only." }
E.spellbook = { label = { "RADIAL_LABEL_SPELLBOOK", "Spellbook" }, icon = "gamepad-radial-icon-spellbook", command = "TOGGLESPELLBOOK" }
E.clock = { label = { "RADIAL_LABEL_CLOCK", "Clock" }, icon = "gamepad-radial-icon-stopwatch", click = { "TimeManagerClockButton" }, slash = "/stopwatch" }
E.calendar = { label = { "RADIAL_LABEL_CALENDAR", "Calendar" }, icon = "gamepad-radial-icon-calendar", click = { "GameTimeFrame" }, slash = "/calendar" }
E.pvp = { label = { "RADIAL_LABEL_PVP", "PvP" }, icon = "Crosshair_PVP_128", slash = "/pvp" }
E.padline = { label = { nil, "Padline" }, icon = "gamepad-radial-icon-controllermap", special = "OPENPADLINE", own = true,
	about = "Opens Padline's window. Out of a fight only." }
E.quickbind = { label = { nil, "Quick Bind" }, icon = "gamepad-radial-icon-editcrossbars-up", special = "QUICKBIND", own = true,
	about = "Opens Quick Bind. Out of a fight only." }
E.editmode = { label = { nil, "Padline Edit Mode" }, icon = "gamepad-radial-icon-editradials-up", slash = "/padline edit", own = true,
	about = "Opens Padline Edit Mode. Out of a fight only." }
E.reload = { label = { "RELOADUI", "Reload UI" }, icon = "gamepad-radial-icon-gamemenu2", slash = "/reload", own = true,
	about = "Reloads the interface." }
-- The Emotes page: the game's eight target emotes, in its order, drawn as words (no icons).
local EMOTES = {
	{ "dance", "RADIAL_LABEL_DANCE", "Dance" }, { "point", "RADIAL_LABEL_POINT", "Point" },
	{ "wave", "RADIAL_LABEL_WAVE", "Wave" }, { "kneel", "RADIAL_LABEL_KNEEL", "Kneel" },
	{ "train", "RADIAL_LABEL_TRAIN", "Train" }, { "chicken", "RADIAL_LABEL_CHICKEN", "Chicken" },
	{ "angry", "RADIAL_LABEL_ANGRY", "Angry" }, { "cheer", "RADIAL_LABEL_CHEER", "Cheer" },
}
for _, emote in ipairs(EMOTES) do
	E["emote_" .. emote[1]] = { label = { emote[2], emote[3] }, slash = "/" .. emote[1], words = true }
end
MainMenu.ENTRIES = E

-- The pages in Padline's order: slice 1 at the top, then clockwise (ns.SliceAt), each page its own
-- size. the author, 11 Dec 11:38 PM CT: "More slices on the main page so Padline's own slices are a part
-- of the main page." Left: the game's eight at its places, less Minimap Settings (closed up). Middle, the page it opens on: twelve,
-- the game's eight at its places as near as twelve allow (its north, east, south and west on the
-- same; its diagonals one step toward north and south) and Padline's four between them. Right:
-- the game's three, closed up (its five empty places gone). Emotes: the game's eight at its places.
MainMenu.PAGE_KEYS = {
	{ "shop", "legacy", "groupfinder", "collections", "buffs", "social", "communities" },
	{ "character", "professions", "padline", "bags", "quickbind", "spellbook", "gamemenu", "chat", "editmode", "quests", "reload", "talents" },
	{ "calendar", "clock", "pvp" },
	{ "emote_wave", "emote_point", "emote_dance", "emote_cheer", "emote_angry", "emote_chicken", "emote_train", "emote_kneel" },
}

-- The press for an entry: macro text, or nil when this client has nothing for it.
function MainMenu.Macro(entry)
	if entry.press then
		return _G[entry.press] and ("/click %s LeftButton 1\n/click %s LeftButton 0"):format(entry.press, entry.press) or nil
	end
	if entry.command then
		return ns.CommandMacro(entry.command)
	end
	if entry.special then
		return ns.SpecialMacro and ns.SpecialMacro(entry.special)
	end
	return ns.ClickMacro(entry.click) or entry.slash
end

-- The game's button an entry's press clicks (nil: a slash command or Padline's own), for the log
-- and /padline check.
function MainMenu.Target(entry)
	if entry.press then
		return entry.press
	end
	local names = entry.click or (entry.command and ns.COMMAND_CLICK[entry.command])
	if not names then
		return nil
	end
	for _, name in ipairs(names) do
		if _G[name] then
			return name
		end
	end
	return names[1]
end

function MainMenu.Label(entry)
	return Label(entry.label[1] or "", entry.label[2])
end

-- One page's slices in Padline's order, each a "menu" action:
-- { kind = "menu", name = key, text = label, macro, atlas, about, own, words, target, usable }.
function MainMenu.PageSlices(page)
	local slices = {}
	for slice, key in ipairs(MainMenu.PAGE_KEYS[page]) do
		local entry = E[key]
		local macro = MainMenu.Macro(entry)
		slices[slice] = { kind = "menu", name = key, text = MainMenu.Label(entry), macro = macro,
			atlas = entry.icon, about = entry.about, own = entry.own, words = entry.words,
			target = MainMenu.Target(entry), usable = entry.usable, unusable = entry.unusable,
			missing = not macro and "Not on this client" or nil }
	end
	return slices
end

-- Game Menu: {bottom} on its own runs the game's Game Menu key (TOGGLEGAMEMENU) for a few seconds,
-- with a word on the screen, as Controller Forever's wheel arms its Game Menu (a key bound to the
-- game's own command is the game's own press). Out of a fight only (rule 3); taken back at once
-- when the Game Menu opens, when the time is up, or as a fight starts.
MainMenu.ARM_SECONDS = 4
local armOwner, armedAt
local function Disarm(why)
	if not armOwner or not armedAt then
		return
	end
	if InCombatLockdown() then
		C_Timer.After(1, function() Disarm(why) end)
		return
	end
	ClearOverrideBindings(armOwner)
	armedAt = nil
	if ns.UI and ns.UI.Notice then
		ns.UI.Notice(nil)
	end
	ns.Log("ring", "game menu: {bottom} given back (%s)", why)
end
MainMenu.Disarm = Disarm
function MainMenu.Arm(command)
	if InCombatLockdown() then
		ns.Log("ring", "game menu: not in a fight")
		return false
	end
	if not armOwner then
		armOwner = CreateFrame("Frame")
		armOwner:RegisterEvent("PLAYER_REGEN_DISABLED")
		armOwner:SetScript("OnEvent", function() Disarm("a fight") end)
		local menu = _G.GameMenuFrame
		if menu and menu.HookScript then
			menu:HookScript("OnShow", function() Disarm("Game Menu open") end)
		end
	end
	SetOverrideBinding(armOwner, true, "PAD1", command)
	local at = GetTime()
	armedAt = at
	if ns.UI and ns.UI.Notice then
		ns.UI.Notice("{bottom} " .. Label("MAINMENU_BUTTON", "Game Menu"))
	end
	ns.Log("ring", "game menu: {bottom} runs %s for %d s", command, MainMenu.ARM_SECONDS)
	C_Timer.After(MainMenu.ARM_SECONDS, function()
		if armedAt == at then
			Disarm("time up")
		end
	end)
	return true
end
function MainMenu.Armed() return armedAt ~= nil end
ns.Command("gamemenu", function()
	MainMenu.Arm(E.gamemenu.arm)
end, "{bottom} opens the game's Game Menu for a few seconds")

-- The ring's pages, made again with the rings (out of a fight).
ns.AddRingSource(MainMenu.ID, Label("FRAME_LABEL_MAIN_MENU", "Main Menu"), function()
	local pages = {}
	for page = 1, MainMenu.PAGES do
		pages[page] = MainMenu.PageSlices(page)
	end
	-- (What the banner and the D-pad strip say: the game's own words.)
	pages.first = MainMenu.FIRST
	pages[MainMenu.EMOTES].title = Label("RADIAL_LABEL_TARGET_EMOTES", "Emotes")
	pages.down = Label("RADIAL_LABEL_TOGGLE_SIT", "Sit / Stand")
	pages.back = Label("BACK", "Back")
	return pages[MainMenu.FIRST], pages
end, "The game's own menu wheel as a Padline ring: everything on its wheel, in its places, with Padline's own on the page it opens on. {lb} / {rb} change page, {up} is Emotes, {down} is Sit / Stand. Its order is fixed.",
	{ game = true, atlas = "gamepad-radial-icon-gamemenu" })

-- Start opens it (the author, 11 Dec 11:38 PM CT: "On by default"), on its own (no trigger or shoulder
-- held: those sets stay as they were, so a ring bound there isn't listed seven times). The switch (Keybindings › Config) gives Start back
-- to the game's wheel; so do turning Padline off and disabling it, since then Padline takes no
-- button at all (Core/Press.lua). Start is no button Quick Bind can put anything on.
ns.defaults.mainMenu = { start = true }
function MainMenu.Action(layer, spot)
	if spot ~= "menu" or layer ~= "" or not (ns.db and ns.db.mainMenu and ns.db.mainMenu.start) then
		return nil
	end
	if not (ns.rings and ns.rings[MainMenu.ID]) then
		return nil
	end
	return { kind = "ring", name = MainMenu.ID, default = true }
end
ns.MainMenuAction = MainMenu.Action

function MainMenu.SetStart(on)
	ns.db.mainMenu.start = on and true or false
	ns.ApplyBinds("Main Menu on Start " .. (on and "on" or "off"))
end

-- {menu} Goes Back First (the author, 11 Dec 9:31-9:35 AM CT: "I just want to hook into it natively,
-- because what if we forget a UI component"; "I don't want to deviate from behavior if this
-- toggle's on"). Off by default. On, Start runs the game's own Game Menu key, TOGGLEGAMEMENU, so
-- the game's Escape order closes what it closes, in its order (blizzard_gamemenuesc.lua: every
-- handler by priority, Dialog first, World last; the Game Menu only if none took it). Padline's
-- handler comes once every window has had its turn (AddOnPost2, below): with Start down it presses
-- Start's own button, which opens the Main Menu exactly as Start does today, and takes the press. Never in a fight: Padline's
-- Lua can't press a secure button then, so the game's Game Menu opens (the one gap). Not with the
-- Main Menu Off: opening the game's own wheel from Padline's Lua is what the author's rule on the game's
-- windows forbids.
function MainMenu.BackFirst()
	local db = ns.db and ns.db.mainMenu
	return db ~= nil and db.start == true and db.backFirst == true
end

function MainMenu.SetBackFirst(on)
	ns.db.mainMenu.backFirst = on and true or false
	ns.ApplyBinds("Start Goes Back First " .. (on and "on" or "off"))
end

local function StartDown()
	local index = C_GamePad and C_GamePad.ButtonBindingToIndex and C_GamePad.ButtonBindingToIndex("PADFORWARD")
	local state = index and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState()
	return state ~= nil and state.buttons ~= nil and state.buttons[index + 1] == true
end

-- The handler: true takes the press (nothing else runs), false lets the game go on.
-- It sits at AddOnPost2, after CloseAllWindows (AddOnPost), so everything that closes has had its
-- turn. Left after it, at World, are the game's target clear and its controller cursor step. With a
-- target, the game goes on and clears it. Without one, only the cursor step is left: a press
-- that would only move the game's cursor counts as nothing left (11 Dec: otherwise, with the cursor
-- set to come and go by itself, Start could turn it on, off, on and never reach the Main Menu).
-- The cursor is put away as the game's step would, and the Main Menu opens.
function MainMenu.EscapeHandler()
	if not MainMenu.BackFirst() or InCombatLockdown() or not StartDown() then
		return false
	end
	if UnitExists("target") then
		return false
	end
	local button = ns.SpotButton and ns.SpotButton("menu")
	if not button then
		return false
	end
	if CanAutoSetGamePadCursorControl and SetGamePadCursorControl and CanAutoSetGamePadCursorControl(false) then
		SetGamePadCursorControl(false)
	end
	button:Click("LeftButton", true)
	button:Click("LeftButton", false)
	ns.Log("bind", "Start: nothing left to close, Main Menu %s", ns.RingOpen and ns.RingOpen() and "opened" or "closed")
	return true
end

-- Registered at login, after the game's own handlers of the same priority (registration order
-- decides within one).
ns.On("PLAYER_LOGIN", function()
	if RegisterGameMenuEscHandler and GameMenuEscPriority and GameMenuEscPriority.AddOnPost2 then
		local ok, problem = pcall(RegisterGameMenuEscHandler, GameMenuEscPriority.AddOnPost2, MainMenu.EscapeHandler)
		MainMenu.escRegistered = ok
		if not ok then
			ns.Log("bind", "Escape handler not registered: %s", tostring(problem))
		end
	end
end)

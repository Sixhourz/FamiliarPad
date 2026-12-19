-- The Main Menu ring (the author, 11 Dec 11:13 PM CT: "we cannot add anything to WoW's default game
-- menu wheel ... we'd want everything that exists and our own"; 11:15 PM CT: "Reuse its icons
-- please. The game menu wheel should look slightly different"). FamiliarPad's own copy of the game's
-- Start wheel, made as one of FamiliarPad's built-in rings (rule 9: Core/Rings.lua, UI/Ring.lua).
--
-- Everything here is the game's own: its entries, places, pages, names (RADIAL_LABEL_*) and
-- icons (gamepad-radial-icon-*), from blizzard_gamepad gamepadradial.lua (fdid 8131543) at
-- 1.60.1.71309. The game's three pages, opening on the Middle page, L1 / R1 between them; while
-- it is open D-pad Up is the Emotes page and D-pad Down is Sit / Stand. The order is fixed, so
-- the thumb learns it (overseer, 11 Dec): the game's own at its compass points.
--
-- Each place is a secure press: a /click of the game's own button for that window, or a slash
-- command. Nothing is opened from FamiliarPad's Lua (an add-on opening the game's windows breaks the
-- game's controller handling of them: Controller Forever's notes, the author's rule of 10 Dec). The
-- game's wheel itself can't be added to: an add-on's entry is tainted data it reads each time it
-- fills (docs/GAME_FACTS.md). Three of its entries need another way in. View Buffs presses the
-- game's own button for it on its LB + RB Shortcuts bar (as Controller Forever's View Buffs does;
-- The author saw it work, typed in chat, 11 Dec). The game's Game Menu button answers only a real mouse
-- pointer over it, so Game Menu gives {bottom} the game's own Game Menu key for a few seconds
-- (Controller Forever's wheel does the same). Chat opens FamiliarPad's Chat Keyboard. Minimap Settings
-- opens only from the game's own wheel or with the mouse, so FamiliarPad's opens its own menu by the
-- minimap, the game's one to one (UI/MinimapMenu.lua; the author, 12 Dec 4:44 PM CT).
--
-- FamiliarPad's own on the page it opens on: FamiliarPad, Quick Bind, FamiliarPad Edit Mode and Reload UI
-- (the author, 11 Dec 11:38 PM CT; Reload UI the overseer's call). A fixed layout: nothing here is
-- edited from the Rings page. Start opens it, on by default (the author's own exception to "a first
-- enable takes over nothing"): ns.db.mainMenu.start (Core/MainMenu.lua, below).

local _, ns = ...

local MainMenu = {}
ns.MainMenu = MainMenu
-- (Off with the game's Gamepad mode: its hooks, events, ticker and /fpad gamemenu stop. Core/Lifecycle.lua.)
local part = ns.Part("MainMenu")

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
-- how it opens: command (a game command FamiliarPad already fires, ns.CommandMacro), click (the game's
-- buttons, the first this client has), press (a game button that acts on the down press: a down,
-- then an up), slash (a slash command) or special (FamiliarPad's own special action). usable: greyed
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
-- View Objectives: the game's own Shortcuts bar D-pad Up (shortcutsactionbar.lua SetUpDpadTop:
-- the controller goes to the quest tracker on the right, FrameControlsManager:FrameShown), its
-- button 2 on that bar, pressed as View Buffs is. Greyed while the tracker isn't shown, as the game's
-- button does nothing then (the author, 12 Dec 8:58 AM). Greyed too while the game holds the tracker
-- with the pad on the world (Game.TrackerHeld: its FrameShown does nothing then), saying {view} gives
-- the pad back to it (seen 16 Dec).
MainMenu.OBJECTIVES_BUTTON = "GamepadMainActionBarFramePageUnitShortcutsActionBarActionButton2"
local function TrackerShown()
	local tracker = _G.ObjectiveTrackerFrame
	return tracker and tracker.IsShown and tracker:IsShown() and true or false
end
E.objectives = { label = { nil, "View Objectives" }, icon = "gamepad-radial-icon-quests", press = MainMenu.OBJECTIVES_BUTTON,
	usable = function()
		return TrackerShown() and not ns.Game.TrackerHeld()
	end,
	unusable = function()
		return TrackerShown() and "Press {view} to go back to the tracker" or "No objectives to view"
	end,
	about = "The game's own View Objectives: the controller goes to the quest tracker on the right." }
-- Minimap Settings: the game's opens its tracking menu, which only the mouse can open (GAME_FACTS);
-- this opens FamiliarPad's menu by the minimap: the same list and order, the right stick zooms (UI/MinimapMenu.lua).
E.minimap = { label = { "RADIAL_LABEL_TRACKING", "Minimap Settings" }, icon = "gamepad-radial-icon-minimapsettings", slash = "/fpad minimap",
	about = "Opens Minimap Settings by the minimap, as the game's: its tracking, ticked with {bottom}, and {rstick} zooms the minimap. Out of a fight only." }
E.collections = { label = { "RADIAL_LABEL_COLLECTIONS", "Collections" }, icon = "gamepad-radial-icon-collections", click = { "CollectionsMicroButton" } }
E.bags = { label = { "RADIAL_LABEL_BAGS", "Bags" }, icon = "gamepad-radial-icon-bags", command = "TOGGLEBACKPACK" }
E.professions = { label = { "RADIAL_LABEL_PROFESSIONS", "Professions" }, icon = "gamepad-radial-icon-professions", click = { "ProfessionMicroButton" } }
E.character = { label = { "RADIAL_LABEL_CHARACTER", "Character" }, icon = "gamepad-radial-icon-character", command = "TOGGLECHARACTER0" }
E.talents = { label = { "RADIAL_LABEL_TALENTS", "Talents" }, icon = "gamepad-radial-icon-talents", command = "TOGGLETALENTS" }
E.quests = { label = { "RADIAL_LABEL_QUEST_MAPS", "Quest & Maps" }, icon = "gamepad-radial-icon-quests", command = "TOGGLEQUESTLOG" }
E.chat = { label = { "RADIAL_LABEL_CHAT", "Chat" }, icon = "gamepad-radial-icon-chat", special = "CHAT",
	about = "Opens FamiliarPad's Chat Keyboard. The game's own Chat opens only from the game's own wheel." }
-- Game Menu, in one press (the author, 11 Dec 2:37 PM CT: "a must"). The game's button for it
-- (MainMenuMicroButton) acts only with the mouse pointer over it (MainMenuMicroButtonMixin:OnClick,
-- IsMouseOver, mainmenubarmicrobuttons.lua 71346); that check is all that stops a click. So the
-- pick's macro puts the button under the pointer for that instant (its place and alpha only, kept
-- and put back on the next frame: MainMenu.PlaceGameMenu), clicks it (the game's own code opens the
-- Game Menu, in a fight too), then looks: not open, and {bottom} is the game's own Game Menu key for
-- a few seconds (MainMenu.Arm), out of a fight.
MainMenu.GAME_MENU_BUTTON = "MainMenuMicroButton"
E.gamemenu = { label = { "RADIAL_LABEL_GAME_MENU", "Game Menu" }, icon = "gamepad-radial-icon-gamemenu",
	slash = "/fpad gamemenu place\n/click " .. MainMenu.GAME_MENU_BUTTON .. "\n/fpad gamemenu after",
	arm = "TOGGLEGAMEMENU", about = "Opens the game's Game Menu, in a fight too." }
E.spellbook = { label = { "RADIAL_LABEL_SPELLBOOK", "Spellbook" }, icon = "gamepad-radial-icon-spellbook", command = "TOGGLESPELLBOOK" }
E.clock = { label = { "RADIAL_LABEL_CLOCK", "Clock" }, icon = "gamepad-radial-icon-stopwatch", click = { "TimeManagerClockButton" }, slash = "/stopwatch" }
E.calendar = { label = { "RADIAL_LABEL_CALENDAR", "Calendar" }, icon = "gamepad-radial-icon-calendar", click = { "GameTimeFrame" }, slash = "/calendar" }
E.pvp = { label = { "RADIAL_LABEL_PVP", "PvP" }, icon = "Crosshair_PVP_128", slash = "/pvp" }
E.padline = { label = { nil, "FamiliarPad" }, icon = ns.MENU_ICONS.familiarpad, special = "OPENPADLINE", own = true,
	about = "Opens FamiliarPad's window. Out of a fight only." }
E.quickbind = { label = { nil, "Quick Bind" }, icon = ns.MENU_ICONS.keybindings, special = "QUICKBIND", own = true,
	about = "Opens Quick Bind. Out of a fight only." }
E.editmode = { label = { nil, "FamiliarPad Edit Mode" }, icon = ns.MENU_ICONS.editmode, slash = "/fpad edit", own = true,
	about = "Opens FamiliarPad Edit Mode. Out of a fight only." }
-- Hide Chat (Forever Chat Toggle inside FamiliarPad, Core/ChatHide; the author, 12 Dec 1:23 AM CT: the Right
-- page). Its name says what the press will do now: Hide Chat while chat shows, Show Chat while it is
-- hidden, read each time the ring draws (Text).
E.hidechat = { label = { nil, "Hide Chat" }, icon = ns.MENU_ICONS.hidechat, special = "TOGGLECHAT", own = true,
	Text = function() return ns.ChatHide and ns.ChatHide.NextPress and ns.ChatHide.NextPress() == "show" and "Show Chat" or "Hide Chat" end,
	about = "Hides the game's chat, or shows it, in a fight too. Its name says what the press will do." }
-- Immersion Mode (Core/Immersion.lua; the author, 12 Dec 9:06 AM CT: the Right page, after Hide Chat). Its
-- name says what the press will do: Start Immersion while off, End Immersion while on.
E.immersion = { label = { nil, "Start Immersion" }, icon = ns.MENU_ICONS.immersion, special = "TOGGLEIMMERSION", own = true,
	Text = function() return ns.Immersion and ns.Immersion.NextPress() == "end" and "End Immersion" or "Start Immersion" end,
	about = "Fades chat, damage meters and the other parts set On in Interface › Immersion; the same press brings them back." }
E.reload = { label = { "RELOADUI", "Reload UI" }, icon = ns.MENU_ICONS.reload, slash = "/reload", own = true,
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

-- The pages in FamiliarPad's order: slice 1 at the top, then clockwise (ns.SliceAt), each page its own
-- size. The author, 11 Dec 11:38 PM CT: "More slices on the main page so FamiliarPad's own slices are a part
-- of the main page." Left: the game's eight, Minimap Settings opening FamiliarPad's own menu by the minimap, and
-- View Objectives (the game's Shortcuts bar's; the author, 12 Dec 8:58 AM) beside View Buffs. Middle, the page it opens on: ten,
-- the game's eight in its order (Character north, Game Menu south) with FamiliarPad and Reload UI
-- between them. Right (R1): the game's three, closed up (its five empty places gone), then Quick
-- Bind and FamiliarPad Edit Mode (the author, 11 Dec 3:16 PM CT: the main page was too crowded with twelve),
-- then Hide Chat (the author, 12 Dec 1:23 AM CT).
-- Emotes: the game's eight at its places.
MainMenu.PAGE_KEYS = {
	{ "shop", "legacy", "groupfinder", "collections", "buffs", "objectives", "minimap", "social", "communities" },
	{ "character", "professions", "padline", "bags", "spellbook", "gamemenu", "chat", "quests", "reload", "talents" },
	{ "calendar", "clock", "pvp", "quickbind", "editmode", "hidechat", "immersion" },
	{ "emote_wave", "emote_point", "emote_dance", "emote_cheer", "emote_angry", "emote_chicken", "emote_train", "emote_kneel" },
}

-- An entry by key (the bar's Menu Buttons, UI/BarButtons.lua, open the same windows the same way).
function MainMenu.Entry(key)
	return E[key]
end

-- The entry whose press clicks this game button (nil: none does).
function MainMenu.EntryFor(buttonName)
	if buttonName == MainMenu.GAME_MENU_BUTTON then
		return E.gamemenu
	end
	for _, entry in pairs(E) do
		local names = entry.click or (entry.command and ns.COMMAND_CLICK[entry.command])
		for _, name in ipairs(names or {}) do
			if name == buttonName then
				return entry
			end
		end
	end
	return nil
end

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

-- The game's button an entry's press clicks (nil: a slash command or FamiliarPad's own), for the log
-- and /fpad check.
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
	if entry.Text then
		return entry.Text()
	end
	return Label(entry.label[1] or "", entry.label[2])
end

-- One page's slices in FamiliarPad's order, each a "menu" action:
-- { kind = "menu", name = key, text = label, Text (a name that changes: read when drawn), macro, atlas,
-- about, own, words, target, usable }.
function MainMenu.PageSlices(page)
	local slices = {}
	for slice, key in ipairs(MainMenu.PAGE_KEYS[page]) do
		local entry = E[key]
		local macro = MainMenu.Macro(entry)
		slices[slice] = { kind = "menu", name = key, text = MainMenu.Label(entry), Text = entry.Text, macro = macro,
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
		ns.WhenSafe("game menu arm", function() Disarm(why) end, { kind = "keys" })
		return
	end
	ns.KeyOwner.Clear("game menu arm", armOwner)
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
		armOwner = CreateFrame("Frame") -- (the keys' owner; a fight disarms: PLAYER_REGEN_DISABLED below)
		local menu = _G.GameMenuFrame
		if menu and menu.HookScript then
			part.HookScript(menu, "OnShow", function() Disarm("Game Menu open") end)
		end
	end
	ns.KeyOwner.Command("game menu arm", "modal", armOwner, "PAD1", command)
	local at = GetTime()
	armedAt = at
	if ns.UI and ns.UI.Notice then
		ns.UI.Notice("{bottom} " .. Label("MAINMENU_BUTTON", "Game Menu"))
	end
	ns.Log("ring", "game menu: {bottom} runs %s for %d s", command, MainMenu.ARM_SECONDS)
	part.After(MainMenu.ARM_SECONDS, function()
		if armedAt == at then
			Disarm("time up")
		end
	end)
	return true
end
function MainMenu.Armed() return armedAt ~= nil end
-- The game's Game Menu button under the pointer for the pick's click. Only its place and alpha
-- change (frame state, as Controller Forever and BagPad set the game's frames); the button is no
-- secure one, so in a fight too. Put back on the next frame, after the macro's click.
local placed
local function PutBack()
	local button = placed and placed.button
	if not button then
		return
	end
	button:ClearAllPoints()
	for _, point in ipairs(placed.points) do
		button:SetPoint(unpack(point))
	end
	button:SetAlpha(placed.alpha)
	placed = nil
end
MainMenu.PutBackGameMenu = PutBack
function MainMenu.PlaceGameMenu()
	local button = _G[MainMenu.GAME_MENU_BUTTON]
	if not button or not GetCursorPosition then
		return false, "no " .. MainMenu.GAME_MENU_BUTTON
	end
	if not placed then
		placed = { button = button, alpha = button:GetAlpha(), points = {} }
		for index = 1, button:GetNumPoints() do
			placed.points[index] = { button:GetPoint(index) }
		end
	end
	local x, y = GetCursorPosition()
	local scale = button:GetEffectiveScale()
	button:ClearAllPoints()
	button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
	button:SetAlpha(0)
	part.After(0, PutBack)
	return button:IsMouseOver() and true or false, button:IsVisible() and "shown" or "hidden"
end
part.Command("gamemenu", function(rest)
	if rest == "place" then
		local over, how = MainMenu.PlaceGameMenu()
		ns.Log("ring", "game menu: the game's button under the pointer: %s (%s)", over and "yes" or "no", tostring(how))
		return
	end
	local menu = _G.GameMenuFrame
	if menu and menu:IsShown() then
		ns.Log("ring", "game menu: opened by the game's own button, one press")
		return
	end
	if rest == "after" then
		ns.Log("ring", "game menu: the game's button did not open it")
	end
	MainMenu.Arm(E.gamemenu.arm)
end, "opens the game's Game Menu ({bottom} for a few seconds if its button can't be pressed)")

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
end, "The game's own menu wheel as a FamiliarPad ring: everything on its wheel, in its places, with FamiliarPad's own on the page it opens on. {lb} / {rb} change page, {up} is Emotes, {down} is Sit / Stand. Its order is fixed.",
	{ game = true, atlas = "gamepad-radial-icon-gamemenu" })

-- Start opens it (the author, 11 Dec 11:38 PM CT: "On by default"), on its own (no trigger or shoulder
-- held: those sets stay as they were, so a ring bound there isn't listed seven times). The switch (Keybindings › Config) gives Start back
-- to the game's wheel; so do turning FamiliarPad off and disabling it, since then FamiliarPad takes no
-- button at all (Core/Press.lua). Start is no button Quick Bind can put anything on.
ns.defaults.mainMenu = { start = true, backFirst = true }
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

-- {menu} Goes Back First (the author, 11 Dec 9:31-9:35 AM CT: "I just want to hook into it natively";
-- 12:19 PM: "back out, and when there's nothing left, it opens FamiliarPad, inside and outside of
-- combat"; 19 Dec: "default on"). On by default. On:
--   Out of a fight, while the game's own lists say something is open (a window in the game's
--   panel places, one of UISpecialFrames, a pop-up, a menu, a spell waiting for its target, the
--   Game Menu), Start is the game's own Game Menu key, TOGGLEGAMEMENU: its Escape order closes
--   that, in its order. Once nothing is open, Start is FamiliarPad's button again.
--   FamiliarPad's button (in a fight too, decided in its secure snippet, Core/Press.lua): with a
--   target, the game's own Back, as Circle presses it (the /click of the game's bar button);
--   without one, the Main Menu.
--   As a fight starts Start is FamiliarPad's button, whatever is open (a window open in a fight
--   closes with {right}).
-- FamiliarPad adds no step to the game's Escape order and never presses a button from its Lua: a
-- handler of an add-on's in that order taints all of it (the author's game, 11 Dec 12:15 PM CT:
-- GAME_FACTS, "The Escape order"). Not with the Main Menu Off: Start is the game's own wheel then.
function MainMenu.BackFirst()
	local db = ns.db and ns.db.mainMenu
	return db ~= nil and db.start == true and db.backFirst == true
end

function MainMenu.SetBackFirst(on)
	ns.db.mainMenu.backFirst = on and true or false
	ns.ApplyBinds("Start Goes Back First " .. (on and "on" or "off"))
end

-- What the game's own lists say is open, or nil: no list of named windows of FamiliarPad's, only the
-- game's (UIParent's panel places, UISpecialFrames, its pop-ups, its menus, a spell waiting for its
-- target, the Game Menu). Read out of a fight.
local PANELS = { "left", "center", "right", "doublewide", "fullscreen" }
function MainMenu.SomethingOpen()
	if SpellIsTargeting and SpellIsTargeting() then
		return "a spell waiting for its target"
	end
	local menu = _G.GameMenuFrame
	if menu and menu:IsShown() then
		return "the Game Menu"
	end
	if GetUIPanel then
		for _, place in ipairs(PANELS) do
			local frame = GetUIPanel(place)
			if frame and frame:IsShown() then
				return (frame.GetName and frame:GetName()) or "a window"
			end
		end
	end
	for _, name in ipairs(_G.UISpecialFrames or {}) do
		local frame = _G[name]
		if type(frame) == "table" and frame.IsShown and frame:IsShown() then
			return name
		end
	end
	local popups = _G.StaticPopup_HasDisplayedFrames or _G.StaticPopup_IsAnyDialogShown
	if popups and popups() then
		return "a pop-up"
	end
	local manager = _G.Menu and _G.Menu.GetManager and _G.Menu.GetManager()
	if manager and manager.IsAnyMenuOpen and manager:IsAnyMenuOpen() then
		return "a menu"
	end
	return nil
end

-- Start's key follows: on every change the game makes to its windows (post-hooks only, which
-- don't taint), on its events, and every quarter second out of a fight for a window shown some
-- other way. Only a change rebinds the one key (ns.ApplyStartKey, Core/Press.lua).
local function Follow()
	if ns.ApplyStartKey and MainMenu.BackFirst() and not InCombatLockdown() then
		ns.ApplyStartKey()
	end
end
MainMenu.Follow = Follow
local hooked
local function Hook()
	if hooked then
		return
	end
	hooked = true
	for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "ToggleGameMenu", "CloseSpecialWindows",
		"StaticPopup_Show", "StaticPopup_Hide" }) do
		if type(_G[name]) == "function" then
			part.Hook(name, Follow)
		end
	end
	part.Ticker(0.25, Follow) -- (cancelled with the game's Gamepad mode off, made again on: Core/Lifecycle.lua)
end
part.On("PLAYER_LOGIN", Hook)
for _, event in ipairs({ "CURRENT_SPELL_CAST_CHANGED", "PLAYER_REGEN_ENABLED" }) do
	part.On(event, Follow)
end
-- (A fight starting: Start is FamiliarPad's button again, while that can still be changed.)
part.On("PLAYER_REGEN_DISABLED", function()
	Disarm("a fight")
	if ns.ApplyStartKey and MainMenu.BackFirst() then
		ns.ApplyStartKey(true)
	end
end)

-- Off with the game's Gamepad mode: the Game Menu's {bottom} given back, its button put back.
function part.Disable()
	Disarm("off")
	PutBack()
end

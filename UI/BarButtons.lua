-- The bar's Menu Buttons and Bag Buttons (bar layout extras "menu" and "bags", Classic's): the game's own
-- micro menu and bags, for the mouse, at the end of the bar. Each is a button of FamiliarPad's that opens
-- the game's window the way the Main Menu ring does: a secure button whose macro clicks the game's own
-- button (/click, Controller Forever's way, docs/facts/taint.md), so the game's own code opens it, in a
-- fight too. That is CLAUDE.md rule 11's written exception for these buttons: the player's click, never
-- FamiliarPad's code by itself.
--
-- The buttons are unnamed (no global), made once out of a fight (life.Setup), in a secure holder on
-- UIParent (a secure button hung from the bar would make the bar itself fixed in a fight), and put over
-- their place on the bar after it is placed (UI/Bar.lua calls BarButtons.Follow), through ns.WhenSafe in a
-- fight. The holder comes and goes with the bar in a fight too: a visibility state driver, set out of a
-- fight from the bar's Show (Always, In Combat, Out of Combat), as the bar's root follows Bar.Wanted().
-- Their pictures are the game's own buttons' (copied when drawn), else the game's ring pictures.

local _, ns = ...
local life = ns.Part("BarButtons")
local UI = ns.UI

local BarButtons = {}
UI.BarButtons = BarButtons

-- The micro menu, in the game's order (MicroMenuMixin:GenerateButtonInfos, micromenucontaineroverrides):
-- the Main Menu ring's entries, so each opens as its slice does.
BarButtons.MENU = { "character", "spellbook", "talents", "professions", "quests", "communities", "groupfinder",
	"collections", "shop", "gamemenu" }
-- The bags: the backpack, then the four bag slots (the game's bag bar's buttons, bagsbar.lua).
BarButtons.BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
	"CharacterBag3Slot" }
local GAP = 2
local MOST = 30 -- (a button's size at most: the bar's square slot is 32)

local made = { menu = {}, bags = {} }
BarButtons.made = made

-- The game's button a menu entry clicks, for its picture (nil: the ring's picture).
local function GameButton(key, entry)
	local target = ns.MainMenu.Target(entry)
	return target and _G[target] or nil
end

-- A picture copied from one of the game's buttons: its atlas, else its file and the part of it shown.
local function Copy(texture, from)
	local atlas = from and from.GetAtlas and from:GetAtlas()
	if atlas then
		texture:SetTexCoord(0, 1, 0, 1)
		texture:SetAtlas(atlas)
		return true
	end
	local file = from and from.GetTexture and from:GetTexture()
	if file then
		texture:SetTexture(file)
		if from.GetTexCoord then
			texture:SetTexCoord(from:GetTexCoord())
		end
		return true
	end
	return false
end

local function Tooltip(button)
	if not button.label or not GameTooltip then
		return
	end
	GameTooltip:SetOwner(button, "ANCHOR_TOP")
	GameTooltip:SetText(button.label)
	GameTooltip:Show()
end
local function TooltipGone()
	if GameTooltip then
		GameTooltip:Hide()
	end
end

local holder -- (the secure parent whose state driver shows and hides them all, made in life.Setup)
local function Make(kind, key, label)
	local button = CreateFrame("Button", nil, holder, "SecureActionButtonTemplate")
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(50) -- (over the bar's art and slots)
	button:RegisterForClicks("AnyUp")
	button:SetAttribute("useOnKeyDown", false)
	button:SetAttribute("type", "macro")
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints()
	button.lit = button:CreateTexture(nil, "HIGHLIGHT")
	button.lit:SetAllPoints()
	button.lit:SetColorTexture(1, 1, 1, 0.15)
	button.key, button.kind, button.label = key, kind, label
	life.HookScript(button, "OnEnter", Tooltip)
	life.HookScript(button, "OnLeave", TooltipGone)
	button:Hide()
	return button
end

-- Once, out of a fight: every button, hidden until a bar layout places it. (What each clicks is set when it
-- is placed, out of a fight: a game button this client lacks leaves its button hidden.)
function life.Setup()
	holder = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
	holder:SetAllPoints(UIParent)
	holder:SetFrameStrata("MEDIUM")
	BarButtons.holder = holder
	for _, key in ipairs(BarButtons.MENU) do
		local entry = ns.MainMenu.Entry(key)
		if entry then
			local button = Make("menu", key, ns.MainMenu.Label(entry))
			button.entry = entry
			table.insert(made.menu, button)
		end
	end
	for _, name in ipairs(BarButtons.BAGS) do
		local button = Make("bags", name, nil)
		button.count = UI.Text(button, "NumberFontNormalSmall")
		button.count:SetPoint("BOTTOMRIGHT", -1, 1)
		table.insert(made.bags, button)
	end
end

-- The macro a button runs: the ring's for a menu entry, a click of the game's bag button; nil if this client
-- has no such button.
local function Macro(button)
	if button.kind == "menu" then
		return ns.MainMenu.Macro(button.entry)
	end
	return ns.ClickMacro({ button.key }) -- (the ring's own helper: its Bags slice clicks the backpack the same way)
end

-- The pictures: the game's own buttons' as they are now, the backpack's free slots on it.
function BarButtons.Draw()
	for _, button in ipairs(made.menu) do
		local game = GameButton(button.key, button.entry)
		local normal = game and game.GetNormalTexture and game:GetNormalTexture()
		if not Copy(button.icon, normal) then
			button.icon:SetTexCoord(0, 1, 0, 1)
			button.icon:SetAtlas(button.entry.icon)
		end
	end
	for index, button in ipairs(made.bags) do
		local game = _G[button.key]
		button.count:SetText("")
		local icon = game and (game.icon or game.Icon or _G[button.key .. "IconTexture"])
		if not Copy(button.icon, icon) then
			button.icon:SetTexCoord(0, 1, 0, 1)
			button.icon:SetAtlas(ns.MainMenu.Entry("bags").icon)
		end
		local bag = index - 1
		button.label = game and game.tooltipText or (bag == 0 and "Backpack") or ("Bag " .. bag)
		if index == 1 then
			button.count:SetText(("(%d)"):format(BarButtons.Free()))
		end
	end
end

-- Free slots in every bag, as the game's backpack shows them.
function BarButtons.Free()
	local free = 0
	if C_Container and C_Container.GetContainerNumFreeSlots then
		for bag = 0, 4 do
			free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
		end
	end
	return free
end

-- Where each row of buttons goes: over its holder on the bar (UI/Bar.lua's extras.menuHolder and
-- bagsHolder, as wide as the piece's w), or hidden when the bar layout has no such piece. In a fight it
-- waits (a secure button can't move or show then).
local function Lay(list, holder, shown)
	local live = {}
	for _, button in ipairs(list) do
		local macro = shown and Macro(button)
		button:SetAttribute("macrotext", macro)
		if macro then
			live[#live + 1] = button
		else
			button:Hide()
		end
	end
	list = live
	if not holder or #list == 0 then
		return
	end
	local scale = holder:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local x, y = holder:GetCenter()
	if not x then
		return
	end
	x, y = x * scale, y * scale
	local wide = holder:GetWidth() * scale
	local step = wide / #list
	local size = math.min(step - GAP * scale, MOST * scale)
	for index, button in ipairs(list) do
		button:ClearAllPoints()
		button:SetSize(size, size * (button.kind == "menu" and 1.3 or 1))
		button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x - wide / 2 + step * (index - 0.5), y)
		button:Show()
	end
end

-- The holder's visibility condition: hidden with FamiliarPad off or no menu or bag piece; else the bar's
-- Show (Always, or a settings page showing the bar: always; In Combat; Out of Combat).
function BarButtons.Visibility(any)
	local bar = UI.Bar
	if not any or not life.on or not bar then
		return "hide"
	end
	local when = ns.db.bar.when or "always"
	if when == "always" or bar.live then
		return "show"
	end
	return when == "combat" and "[combat] show; hide" or "[combat] hide; show"
end

function BarButtons.Follow()
	ns.WhenSafe("the bar: menu and bag buttons", function()
		local bar = UI.Bar
		local extras = bar and bar.extras
		local place = extras and extras.place or {}
		local menu, bags = place.menu, place.bags
		local showMenu = life.on and menu ~= nil and not menu.hidden
		local showBags = life.on and bags ~= nil and not bags.hidden
		Lay(made.menu, extras and extras.menuHolder, showMenu)
		Lay(made.bags, extras and extras.bagsHolder, showBags)
		BarButtons.Draw()
		-- (With the bar in a fight: its Show as a state driver, so the buttons go and come as the bar does.)
		if holder then
			RegisterStateDriver(holder, "visibility", BarButtons.Visibility(showMenu or showBags))
		end
	end, { kind = "secure" })
end

life.On("BAG_UPDATE_DELAYED", function()
	local backpack = made.bags[1]
	if backpack and backpack.count then
		backpack.count:SetText(("(%d)"):format(BarButtons.Free()))
	end
end)
life.On("PLAYER_EQUIPMENT_CHANGED", function() BarButtons.Draw() end) -- (a bag put on or taken off)
life.On("UPDATE_BINDINGS", function() BarButtons.Draw() end)

function life.Enable()
	BarButtons.Follow()
end
function life.Disable()
	-- (Hidden with Gamepad mode off; in a fight after it.)
	BarButtons.Follow()
end

-- Forever's own face buttons on the bare layer (Interact on X, Inspect on Y, Back on B, Jump on
-- A) aren't actions: the game draws each on its own button and changes the picture as things
-- change (what Interact would do now, Back on a flight, the flash while attacking). FamiliarPad's
-- Button bar shows the game's buttons as they are, on black as the game's, and follows them.
-- A press the game's bar takes shows on FamiliarPad's slot for the bar it went to. The class
-- action buttons show the two buttons that press them as pictures, for the controller in use.

local faces = {}

function BeforeLoad()
	MOCK.geometry = true
	local main = CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	main:SetSize(656, 202)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 110)
	local unit = CreateFrame("Frame", nil, main)
	main.PageUnit = unit
	-- (mainactionbarframe.lua: the top bar's buttons 5 to 8 are X, Y, B, A, each 38 across,
	-- drawn on SpecialActionIcon; Back's picture reaches 6 past the button, cut by its mask.)
	local function GameBar()
		local bar = CreateFrame("Frame", nil, unit)
		local buttons = {}
		for index = 5, 8 do
			local button = CreateFrame("CheckButton", nil, bar)
			button:SetSize(38, 38)
			button.icon = button:CreateTexture()
			button.icon:Hide()
			button.SpecialActionIcon = button:CreateTexture()
			button.SpecialActionIcon:SetAllPoints()
			function button:IsFlashing() return self.flashingNow == true end
			buttons[index] = button
		end
		function bar:GetActionButtonByIndex(index) return buttons[index] end
		bar.buttons = buttons
		return bar
	end
	local top = GameBar()
	unit.actionBars = { topBar = top, leftBar = GameBar(), rightBar = GameBar(), bottomBar = GameBar() }
	faces.x, faces.y, faces.b, faces.a = top.buttons[5], top.buttons[6], top.buttons[7], top.buttons[8]
	faces.x.SpecialActionIcon:SetTexture("Interface\\Cursor\\Interact")
	faces.y.SpecialActionIcon:SetAtlas("crosshair_inspect_32")
	faces.b.SpecialActionIcon:SetAtlas("128-redbutton-exit")
	faces.b.SpecialActionIcon:ClearAllPoints()
	faces.b.SpecialActionIcon:SetPoint("TOPLEFT", faces.b, "TOPLEFT", -6, 6)
	faces.b.SpecialActionIcon:SetPoint("BOTTOMRIGHT", faces.b, "BOTTOMRIGHT", 6, -6)
	faces.a.SpecialActionIcon:SetAtlas("gamepad-ability-icon-jump")
	unit.active = top
	function unit:GetActiveBar() return self.active end
	function main:UpdateInteractIcons() end
	function main:UpdateBackIcons() end
	function main:RefreshAttackFlash() end
	function main:PressActionButton() end
	for _, side in ipairs({ "Left", "Right" }) do
		local action = CreateFrame("CheckButton", nil, unit)
		action.icon = action:CreateTexture()
		action.icon:SetTexture("Interface\\Icons\\Pet" .. side)
		action:Hide()
		unit[side .. "ClassAction"] = action
	end
end

local function Near(value, wanted, message)
	check(value and math.abs(value - wanted) < 0.01, ("%s (%s, wanted %s)"):format(message, tostring(value), tostring(wanted)))
end

function Run(ns)
	local UI, Bar = ns.UI, ns.UI.Bar
	local main, unit = GamepadMainActionBarFrame, GamepadMainActionBarFrame.PageUnit
	local slots = Bar.bars[""].slots
	MOCK.Flush()
	MOCK.ResolveLayout()

	-- The game's own buttons, as the game draws them.
	equal(slots.bottom.icon.atlas, "gamepad-ability-icon-jump", "A: the game's Jump")
	check(slots.bottom.backdrop:IsShown(), "on black, as the game's (the picture is see-through)")
	equal(slots.left.icon.texture, "Interface\\Cursor\\Interact", "X: the game's Interact")
	equal(slots.top.icon.atlas, "crosshair_inspect_32", "Y: the game's Inspect")
	equal(slots.right.icon.atlas, "128-redbutton-exit", "B: the game's Back")
	Near(slots.right.icon.points.TOPLEFT[1], -6, "Back's picture reaches 6 past the slot, as the game's (cut by the mask)")
	Near(slots.bottom.icon.points.TOPLEFT[1], 0, "Jump's doesn't")
	for _, spot in ipairs({ "bottom", "left", "top", "right" }) do
		local tint = slots[spot].icon.vertexColor or { 1, 1, 1 }
		check(tint[1] == 1 and tint[2] == 1 and tint[3] == 1, spot .. ": in its own colours, never red")
		check(not slots[spot].range:IsShown() and not slots[spot].checked:IsShown(), spot .. ": no range dot, no border")
	end

	-- The game changes a picture: FamiliarPad's follows.
	faces.x.SpecialActionIcon:SetTexture("Interface\\Cursor\\Attack")
	main:UpdateInteractIcons()
	equal(slots.left.icon.texture, "Interface\\Cursor\\Attack", "an enemy targeted: Interact turns to Attack on FamiliarPad's too")
	-- A vendor targeted (the author, 9 Dec: FamiliarPad's Interact went black). The game draws the unit's
	-- cursor straight onto its texture, which leaves nothing to copy: FamiliarPad draws it the same way.
	MOCK.units.target = MOCK.units.target or {}
	UnitIsInteractable = function(unit) return unit == "target" end
	SetUnitCursorTexture = function(texture, unit)
		texture:SetTexture("cursor of " .. unit)
		return true
	end
	faces.x.SpecialActionIcon:SetTexture(nil)
	main:UpdateInteractIcons()
	equal(slots.left.icon.texture, "cursor of target", "a vendor targeted: the unit's cursor picture, drawn as the game draws it")
	-- An NPC that only talks has no cursor picture of its own: the game falls back to its cog
	-- (the author, 9 Dec: FamiliarPad's slot was black there, the game's showed a cog wheel).
	SetUnitCursorTexture = function(texture)
		texture:SetTexture(nil)
		return false
	end
	UnitIsInInteractRange = function() return true end
	main:UpdateInteractIcons()
	equal(slots.left.icon.texture, "Interface\\Cursor\\Interact", "an NPC that only talks: the game's cog, as the game falls back")
	UnitIsInInteractRange = function() return false end
	main:UpdateInteractIcons()
	equal(slots.left.icon.texture, "Interface\\Cursor\\UnableInteract", "out of reach: the game's greyed cog")
	UnitIsInInteractRange = nil
	MOCK.units.target = nil
	UnitIsInteractable, SetUnitCursorTexture = nil, nil
	faces.x.SpecialActionIcon:SetTexture("Interface\\Cursor\\Attack")
	main:UpdateInteractIcons()
	-- The game's Interact put on another button (the author, 8 Dec: it showed a cog there, the game's a
	-- sword): it shows what the game's Interact shows, and follows it.
	ns.SetBind("", "dleft", "combat", { kind = "command", name = "INTERACTTARGET" })
	Bar.Refresh()
	equal(Bar.bars[""].slots.dleft.icon.texture, "Interface\\Cursor\\Attack", "Interact on D-pad left: the game's Attack picture too")
	faces.x.SpecialActionIcon:SetTexture("Interface\\Cursor\\Interact")
	main:UpdateInteractIcons()
	equal(Bar.bars[""].slots.dleft.icon.texture, "Interface\\Cursor\\Interact", "and follows it")
	ns.SetBind("", "dleft", "combat", nil)
	faces.x.SpecialActionIcon:SetTexture("Interface\\Cursor\\Attack")
	main:UpdateInteractIcons()
	faces.b.SpecialActionIcon:SetTexture("Interface\\VEHICLES\\UI-Vehicles-Button-Exit-Down")
	main:UpdateBackIcons()
	equal(slots.right.icon.texture, "Interface\\VEHICLES\\UI-Vehicles-Button-Exit-Down", "on a flight: Back turns to Leave")
	-- Attacking: the game flashes its Interact button; so does FamiliarPad's.
	faces.x.flashingNow = true
	main:RefreshAttackFlash()
	local tick = Bar.root:GetScript("OnUpdate")
	check(tick ~= nil, "the game's Interact flashes: FamiliarPad's does")
	tick(Bar.root, 0.05)
	check(slots.left.flash:IsShown(), "the flash is on")
	-- Buttons mashed while it flashes (the author, 9 Dec: "visually the animations stop"). Each press
	-- brings the game's cooldown, state and cast-changed events; the flash keeps its 0.4 s beat
	-- and the slot's cooldown isn't cleared and set again each time.
	local function Mash(seconds, step)
		local seen = { on = 0, off = 0 }
		local cleared = 0
		local clear = slots.left.cooldown.Clear
		slots.left.cooldown.Clear = function(self, ...)
			cleared = cleared + 1
			return clear(self, ...)
		end
		for _ = 1, math.floor(seconds / step + 0.5) do
			main:PressActionButton(5, "LeftButton", true)
			for _, event in ipairs({ "CURRENT_SPELL_CAST_CHANGED", "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN",
				"ACTIONBAR_UPDATE_STATE", "SPELL_UPDATE_USABLE" }) do
				MOCK.Fire(event)
			end
			main:PressActionButton(5, "LeftButton", false)
			MOCK.Fire("ACTIONBAR_UPDATE_STATE")
			tick(Bar.root, step)
			local shown = slots.left.flash:IsShown() and "on" or "off"
			seen[shown] = seen[shown] + 1
		end
		slots.left.cooldown.Clear = clear
		return seen, cleared
	end
	local seen, cleared = Mash(1.2, 0.1)
	check(seen.on >= 4 and seen.off >= 4, ("mashed for 1.2 s: the flash still goes on and off (on %d, off %d of 12)"):format(seen.on, seen.off))
	equal(cleared, 0, "and the slot's cooldown isn't cleared at each press")
	faces.x.flashingNow = false
	main:RefreshAttackFlash()
	check(not slots.left.flash:IsShown(), "the attack stops: no flash")

	-- A press the game's bar takes: the slot of the bar it went to, for as long as it is down.
	local before = slots.bottom:GetWidth()
	main:PressActionButton(8, "LeftButton", true)
	MOCK.ResolveLayout()
	Near(slots.bottom:GetWidth(), before - 4, "the game presses A on its top bar: FamiliarPad's Button + A shows pressed")
	equal(slots.bottom.border.atlas, "gamepad-actionbar-circleslot-border-pressed", "with the pressed border")
	main:PressActionButton(8, "LeftButton", false)
	MOCK.ResolveLayout()
	Near(slots.bottom:GetWidth(), before, "let go: back")
	unit.active = unit.actionBars.rightBar
	local rt = Bar.bars.RT.slots.bottom
	before = rt:GetWidth()
	main:PressActionButton(8, "LeftButton", true)
	MOCK.ResolveLayout()
	Near(rt:GetWidth(), before - 4, "the press goes to the game's right bar: FamiliarPad's RT + A shows it")
	unit.active = unit.actionBars.topBar
	main:PressActionButton(8, "LeftButton", false)
	MOCK.ResolveLayout()
	Near(rt:GetWidth(), before, "let go after the bar changed: the slot that went down comes back")

	-- Once FamiliarPad takes a button, its slot shows FamiliarPad's action.
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	ns.SetBind("", "bottom", "idle", { kind = "spell", id = 20154 })
	equal(slots.bottom.icon.texture, 135960, "A given a spell: the slot shows the spell")
	check(not slots.bottom.backdrop:IsShown(), "and no black behind it")
	ns.SetBind("", "bottom", "idle", nil)
	equal(slots.bottom.icon.atlas, "gamepad-ability-icon-jump", "taken off again: the game's Jump is back")

	-- The class action buttons: the two buttons that press each, as pictures.
	local action = Bar.extras.actions[1]
	unit.LeftClassAction:Show()
	MOCK.Flush()
	check(action.holder:IsShown(), "the game shows a class action button: so does FamiliarPad")
	equal(action.keys.glyphs[1].picture.atlas, "gamepad-xbox1-trigger-lb-normal", "its first button: LB's picture")
	equal(action.keys.glyphs[2].picture.atlas, "gamepad-xbox1-trigger-lt-normal", "then LT's")
	equal(action.keys.plus[1].atlas, "gamepad-symbols-plus", "with the game's plus between")
	ns.db.device = "ps"
	ns.Send("DEVICE_CHANGED")
	equal(action.keys.glyphs[1].picture.atlas, "gamepad-ps-triggerl1-normal", "PlayStation: L1")
	equal(action.keys.glyphs[2].picture.atlas, "gamepad-ps-triggerl2-normal", "and L2")
	ns.db.device = "auto"
	ns.Send("DEVICE_CHANGED")
	unit.RightClassAction:Show()
	MOCK.Flush()

	-- Everything in its box, at every size, with the class actions showing.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		Bar.Apply()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Bar.root))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	GamepadMainActionBarFrame = nil
end

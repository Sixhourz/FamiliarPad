-- Forms and stances in v1 (spec "Forms and stances in v1"): while the game's stance bar covers one
-- of its sets (C_ActionBar.HasBonusActionBar; the set GamepadStanceBarOverride picks), Quick Bind
-- and Your Buttons read and write the form's own slots for that set, as the spellbook's Bind
-- does, and say which form; out of the form, the set's own actions are there again. Nothing of
-- FamiliarPad's own binds changes for it.

local bonus = false
local form = 0

-- The game's stance bar as Forever builds it (stancebar.lua): eight buttons, each holding the
-- action slot UpdateWithStorageId gave it.
local function StanceBar(anchor)
	local bar = CreateFrame("Frame", nil, anchor)
	local buttons = {}
	for index = 1, 8 do
		local button = CreateFrame("Button", nil, bar)
		button.action = 200 + index
		button.SpecialActionIcon = button:CreateTexture()
		buttons[index] = button
	end
	bar.GetActionButtonByIndex = function(_, index) return buttons[index] end
	bar:Hide()
	return bar
end

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.class = "DRUID"
	MOCK.spells[768] = { "Cat Form", 132115 }
	MOCK.spells[5487] = { "Bear Form", 132276 }
	MOCK.spells[5176] = { "Wrath", 136006 }
	MOCK.spells[1079] = { "Rip", 132152 }
	MOCK.spellbook = { { "General", 135000, { 768, 5487 } }, { "Balance", 135001, { 5176 } }, { "Feral", 135002, { 1079 } } }
	MOCK.forms = { 5487, 768 }
	local main = CreateFrame("Frame", "GamepadMainActionBarFrame", UIParent)
	main:SetSize(656, 202)
	main:SetPoint("BOTTOM", UIParent, "BOTTOM", 40, 110)
	local unit = CreateFrame("Frame", nil, main)
	main.PageUnit = unit
	for _, key in ipairs({ "TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor", "BottomCenteredAnchor" }) do
		unit[key] = CreateFrame("Frame", nil, unit)
	end
	unit.TopCenteredAnchor.StanceBar = StanceBar(unit.LeftCenteredAnchor)
	unit.overrideBars = { unit.TopCenteredAnchor.StanceBar }
	C_ActionBar.HasBonusActionBar = function() return bonus end
	GetShapeshiftForm = function() return form end
end

local WRATH, RIP = { kind = "spell", id = 5176 }, { kind = "spell", id = 1079 }

function Run(ns)
	local UI = ns.UI
	local Quick = UI.QuickBind
	ns.db.welcomed = true
	local stance = GamepadMainActionBarFrame.PageUnit.TopCenteredAnchor.StanceBar

	-- Out of a form: nothing covers a set; the buttons are their own.
	equal(ns.FormCover(), nil, "no form: no form's bar")
	equal(ns.FormSlot("LT", "left"), nil, "and no form's slot")
	ns.SetBind("LT", "left", "combat", WRATH)

	-- Cat Form, its bar over the {lt} set (Stance Bar Override, Page 1 Left Bar).
	bonus, form = true, 2
	stance:Show()
	local layer, name = ns.FormCover()
	equal(layer, "LT", "Cat Form: its bar covers the {lt} set")
	equal(name, "Cat Form", "named")
	equal(ns.FormSlot("LT", "left"), 205, "{lt} + {left}: the form's slot the game's stance button holds")
	equal(ns.FormSlot("LT", "dleft"), 201, "{lt} + {dleft}: the first")
	equal(ns.FormSlot("RT", "left"), nil, "another set: its own")
	equal(ns.FormSlot("LT", "lb"), nil, "a shoulder: no form's slot")
	equal(ns.FormAction("LT", "left"), false, "the form's slot is empty")

	-- Quick Bind: the box names the form; an action in hand lands in the form's slot.
	check(Quick.Enter(), "Quick Bind opens")
	local overlay = Quick.Frame()
	contains(overlay.sub:GetText(), "Cat Form: the", "the box names the form")
	contains(overlay.sub:GetText(), "set is your form's bar", "and whose bar the set is")
	Quick.Leave(true)
	check(Quick.Enter({ carry = { action = RIP, text = "Rip" } }), "Rip in hand")
	MOCK.Triggers(true, false)
	MOCK.Advance(0.1)
	MOCK.Pad("PAD3")
	MOCK.Triggers(false, false)
	MOCK.Advance(0.1)
	local kind, id = GetActionInfo(205)
	equal(kind, "spell", "{lt} + {left} in Cat Form: Rip goes in the form's slot")
	equal(id, 1079, "(Rip)")
	local own = ns.GetBind("LT", "left")
	equal(own and own.combat and own.combat.id, 5176, "the set's own action is untouched: Wrath")
	if Quick.IsOpen() then
		Quick.Leave(true)
	end

	-- Your Buttons shows the form's slot, named, while the form's bar covers the set.
	local says = UI.ButtonCallout("LT", "left")
	equal(says.text, "Rip (Cat Form)", "Your Buttons: the form's action, the form named")
	equal(says.action and says.action.id, 1079, "with its picture")
	equal(UI.ButtonCallout("LT", "top").text, "Not Bound (Cat Form)", "an empty form's slot: Not Bound, the form named")

	-- Out of the form: the set's own action is back on every screen.
	bonus, form = false, 0
	stance:Hide()
	equal(ns.FormSlot("LT", "left"), nil, "out of the form: no form's slot")
	equal(ns.ActionText(ns.ButtonAction("LT", "left")), "Wrath", "{lt} + {left} is Wrath again")

	-- In a fight nothing is placed (the game's slots are protected).
	bonus, form = true, 2
	stance:Show()
	MOCK.EnterCombat()
	equal(ns.PlaceInSlot(206, WRATH), false, "in a fight: nothing placed")
	MOCK.LeaveCombat()
	check(ns.PlaceInSlot(206, WRATH), "out of it: placed")
	bonus, form = false, 0
	stance:Hide()

	C_ActionBar.HasBonusActionBar, GetShapeshiftForm, GamepadMainActionBarFrame = nil, nil, nil
end

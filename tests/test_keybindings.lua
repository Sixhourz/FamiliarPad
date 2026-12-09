-- Keybindings: the controller page shows each button's actions; A opens the editor, where a
-- spell from the spellbook is set as In Combat and a command as Out of Combat; X unbinds; the
-- List view shows every layer; long names stay inside their boxes.

local LONG = "Seal of the Exceptionally Long Spell Name Crusader"

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[99999] = { LONG, 135961 }
	MOCK.spellbook = { { "General", 135000, { 20271 } }, { "Retribution", 135001, { 20154, 99999 } } }
end

local function Find(list, text)
	for index, entry in ipairs(list) do
		if entry.text == text then
			return index
		end
	end
end

function Run(ns)
	local UI = ns.UI
	UI.Open("Keybindings")
	local page = UI.CurrentPage()
	equal(page.tab, "Controller", "Keybindings opens on the controller view")
	equal(page.order[1].spot, "lt", "the first callout is LT")
	-- Nothing changed yet: the bare face buttons show the game's own.
	local shown = {}
	for _, callout in ipairs(page.order) do
		shown[callout.spot] = callout.name:GetText()
	end
	equal(shown.top, "Inspect", "Y starts as the game's Inspect")
	equal(shown.right, "Back", "B starts as the game's Back")
	check(shown.bottom ~= "Not Bound" and shown.left ~= "Not Bound", "A and X start as the game's Jump and Interact")

	-- Each button shows every layer's action small, the layer shown edged (as ConsolePort's).
	local calloutA
	for _, callout in ipairs(page.order) do
		if callout.spot == "bottom" then calloutA = callout end
	end
	equal(#calloutA.minis, 4, "A shows its four layers small")
	check(calloutA.minis[1]:IsShown() and calloutA.minis[1].edge:IsShown() and not calloutA.minis[2].edge:IsShown(),
		"the Button layer's is edged")
	check(calloutA.minis[1].icon.atlas == "gamepad-ability-icon-jump", "with the game's Jump picture")
	local dot = page.dots.bottom
	check(dot:GetWidth() < 10, "a button's dot is a small round end, not a square")

	-- Pick the A callout (bottom) on the LT layer.
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADLTRIGGER")
	MOCK.Pad("PADLTRIGGER")
	equal(page.layer, "RB", "LT from Button goes round to the last layer, the right shoulder's")
	MOCK.Pad("PADLTRIGGER")
	MOCK.Pad("PADLTRIGGER")
	equal(page.layer, "LTRT", "and on back to LT + RT")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	MOCK.Pad("PADRTRIGGER")
	equal(page.layer, "", "RT steps on round to Button")
	MOCK.Pad("PADRTRIGGER")
	equal(page.layer, "LT", "RT again: LT + Button")
	for index, callout in ipairs(page.order) do
		if callout.spot == "bottom" then
			page:Select(index)
		end
	end
	MOCK.Pad("PAD1")
	local editor = UI.CurrentPage()
	equal(editor.tab, "Edit", "A opens the editor")
	contains(editor.heading:GetText(), "trigger-lt-normal", "for LT + A: the trigger's picture")
	contains(editor.heading:GetText(), "buttona-normal", "and the button's")
	equal(editor.list[1].header, "General", "spells come under their spellbook tab")
	local at = Find(editor.list, "Seal of Righteousness")
	check(at ~= nil, "Retribution's spells listed")
	editor.at = at
	MOCK.Pad("PAD1")
	local slot = ns.CrossbarSlot("LT", "bottom")
	equal(MOCK.actions[slot] and MOCK.actions[slot][2], 20154, "A sets it, in the crossbar slot")

	MOCK.Pad("PADDRIGHT")
	equal(editor.which, "idle", "D-pad right: Out of Combat")
	MOCK.Pad("PADLTRIGGER")
	equal(editor.tabIndex, 6, "LT from Spells goes round to None")
	MOCK.Pad("PADLTRIGGER")
	equal(editor.tabIndex, 5, "then Rings")
	MOCK.Pad("PADLTRIGGER")
	equal(editor.tabIndex, 4, "then Key Bindings")
	editor.at = Find(editor.list, ns.ActionText({ kind = "command", name = "INTERACTTARGET" }))
	MOCK.Pad("PAD1")
	equal(ns.GetBind("LT", "bottom").idle.name, "INTERACTTARGET", "Out of Combat: Interact")

	-- A long name on the callout and in the editor stays in its box.
	editor.tabIndex, editor.at, editor.which = 1, 1, "combat"
	editor:Show()
	editor.at = Find(editor.list, LONG)
	editor:Show()
	MOCK.Flush()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "editor: " .. problem.text)
	end
	MOCK.Pad("PAD1")
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage().tab, "Controller", "B goes back to the controller view")
	MOCK.Flush()
	MOCK.ResolveLayout()
	for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
		check(false, "controller view: " .. problem.text)
	end

	-- X unbinds the selected button.
	MOCK.Pad("PAD3")
	equal(MOCK.actions[slot], nil, "X empties the crossbar slot")
	equal(ns.GetBind("LT", "bottom"), nil, "and Padline's bind")

	-- R3: the List view.
	MOCK.Pad("PADRSTICK")
	equal(UI.CurrentPage().tab, "List", "R3 swaps to the List view")
	MOCK.Pad("PADRSTICK")
	equal(UI.CurrentPage().tab, "Controller", "and back")
	-- Each controller with a picture: the picture shows, and every button listed has a place on it.
	for _, deviceType in ipairs({ "xbox", "ps", "deck", "switch", "steam", "other" }) do
		ns.db.device = deviceType
		page:Show()
		local picture = ns.DevicePicture(deviceType)
		equal(page.pad.picture:IsShown(), picture ~= nil, deviceType .. ": picture shown only when there is one")
		if picture then
			for _, callout in ipairs(page.order) do
				check(picture.spots[callout.spot] ~= nil, deviceType .. ": " .. callout.spot .. " has a place on the picture")
			end
		end
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, deviceType .. " picture: " .. problem.text)
		end
	end
	ns.db.device = "auto"
end

-- The on-screen bar: four bars in Forever's places; holding LT grows the LT bar to Forever's
-- held size with its slots in Forever's held places, flashes the trigger and fades the glow
-- over Forever's times; letting go puts it back. Slots show the In Combat action in a fight
-- and the Out of Combat one out of it, with cooldown, count and tint. A press shows pressed.
-- The spellbook's Bind lights the bar and makes the game's own see-through. Every screen size
-- keeps the bar on the screen.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	GamepadActionBarEditFrame = CreateFrame("Frame", nil, UIParent)
	GamepadActionBarEditFrame.PageUnit = CreateFrame("Frame", nil, GamepadActionBarEditFrame)
	GamepadActionBarEditFrame:Hide()
end

local function Near(value, wanted, message)
	check(value and math.abs(value - wanted) < 0.01, ("%s (%s, wanted %s)"):format(message, tostring(value), tostring(wanted)))
end

local function Centre(frame)
	MOCK.ResolveLayout()
	return frame:GetLeft() + frame:GetWidth() / 2, frame:GetBottom() + frame:GetHeight() / 2
end

local function Settle()
	MOCK.Flush()
	MOCK.ResolveLayout()
end

function Run(ns)
	local UI, Bar = ns.UI, ns.UI.Bar
	check(Bar.root and Bar.root:IsShown(), "the bar is made at login and shows")
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "the game's own bar is made see-through, not hidden")
	check(GamepadMainActionBarFrame:IsShown(), "and stays shown, so nothing taints")

	-- Places: Forever's offsets from the middle.
	Settle()
	local cx, cy = Centre(Bar.root)
	for layer, where in pairs(Bar.WHERE) do
		local x, y = Centre(Bar.bars[layer])
		Near(x - cx, where[1], ns.LAYER_NAME[layer] .. " bar across")
		Near(y - cy, where[2], ns.LAYER_NAME[layer] .. " bar up")
	end
	local top = Bar.bars[""]
	Near(top.back:GetWidth(), 266, "nothing held: the Button bar is the held one, 266 wide")
	local lt = Bar.bars.LT
	Near(lt.back:GetWidth(), 208, "the LT bar rests too")
	Near(lt.slots.up:GetWidth(), 32, "a resting D-pad slot is 32")
	Near(lt.slots.bottom:GetWidth(), 30, "a resting face slot is 30")
	check(not lt.slots.bottom.glyph:IsShown(), "resting bars show no button glyphs")

	-- Hold LT (the game's Shift for pad buttons).
	MOCK.shift = true
	MOCK.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
	Settle()
	equal(Bar.HeldLayer(), "LT", "Shift held is LT")
	Near(lt.back:GetWidth(), 266, "held: the LT bar grows to 266")
	Near(lt.back:GetHeight(), 86, "and 86 tall")
	Near(top.back:GetWidth(), 208, "the Button bar rests")
	Near(lt.slots.up:GetWidth(), 40, "held D-pad slots are 40")
	Near(lt.slots.bottom:GetWidth(), 38, "held face slots are 38")
	local bx, by = Centre(lt)
	local sx, sy = Centre(lt.slots.dleft)
	Near(sx - bx, -119, "D-pad left at Forever's held place across")
	Near(sy - by, 0, "and up")
	sx, sy = Centre(lt.slots.top)
	Near(sx - bx, 70, "the top face slot at Forever's held place across")
	Near(sy - by, 23, "and up")
	check(lt.focus:IsShown(), "the glow behind the held bar shows")
	Near(lt.focus:GetAlpha(), 0.375, "at Forever's 37.5%")
	check(lt.slots.bottom.glyph:IsShown(), "the held bar shows its button glyphs")
	equal(lt.slots.bottom.glyph.atlas, "gamepad-actionbar-circleslot-xbox-a-normal", "A on the bottom slot")

	local trigger = Bar.root -- (find the LT trigger under the LT bar)
	for _, child in ipairs({ lt:GetChildren() }) do
		if child.side == "L" then
			trigger = child
		end
	end
	Near(trigger.top:GetAlpha(), 1, "the trigger's flash starts full")
	Near(trigger.behind:GetAlpha(), 0.7, "the glow behind it starts at 70%")
	local slotFocus = lt.slots.up.focus
	Near(slotFocus:GetAlpha(), 1, "held slots' shadows start dark")
	local tick = Bar.root:GetScript("OnUpdate")
	tick(Bar.root, 0.15)
	Near(trigger.top:GetAlpha(), 0.5, "half of Forever's 0.3 s: the flash is half gone")
	tick(Bar.root, 0.2)
	Near(trigger.top:GetAlpha(), 0, "after 0.3 s the flash is gone")
	Near(slotFocus:GetAlpha(), 0.4, "after 0.33 s the shadows are at 40%")
	tick(Bar.root, 0.2)
	Near(trigger.behind:GetAlpha(), 0.2, "after 0.5 s the glow settles at 20%")
	equal(#Bar.fades, 0, "nothing left fading")
	equal(Bar.root:GetScript("OnUpdate"), nil, "nothing fading, no target: no code runs each frame")

	-- Let go.
	MOCK.shift = false
	MOCK.Fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
	Settle()
	Near(lt.back:GetWidth(), 208, "let go: the LT bar rests again")
	Near(top.back:GetWidth(), 266, "and the Button bar is held")
	tick(Bar.root, 0.33)
	Near(trigger.behind:GetAlpha(), 0, "the trigger's glow is gone 0.33 s after letting go")

	-- LT + RT.
	MOCK.shift, MOCK.ctrl = true, true
	MOCK.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 1)
	Settle()
	equal(Bar.HeldLayer(), "LTRT", "both held: LT + RT")
	Near(Bar.bars.LTRT.back:GetWidth(), 266, "the bottom bar grows")
	MOCK.shift, MOCK.ctrl = false, false
	MOCK.Fire("MODIFIER_STATE_CHANGED", "LCTRL", 0)

	-- What a slot shows.
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("LT", "bottom", "idle", { kind = "command", name = "INTERACTTARGET" })
	ns.SetBind("RT", "left", "combat", { kind = "spell", id = 20271 })
	local slot = lt.slots.bottom
	equal(slot.label:GetText(), "Use", "out of a fight: the Out of Combat action (Interact shows as Use)")
	MOCK.EnterCombat()
	equal(slot.icon.texture, 135960, "in a fight: the In Combat spell's icon")
	equal(slot.label:GetText(), "", "and no command name")
	MOCK.LeaveCombat()
	equal(slot.label:GetText(), "Use", "after the fight: back to Out of Combat")

	local judgement = ns.CrossbarSlot("RT", "left")
	MOCK.cooldowns[judgement] = { 100, 8 }
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	local left = Bar.bars.RT.slots.left
	equal(left.cooldown.cooldownDuration, 8, "a cooldown shows on its slot")
	MOCK.cooldowns[judgement] = { 100, 1 }
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	check(not left.cooldown:IsShown(), "the global cooldown alone doesn't")
	MOCK.noMana[judgement] = true
	MOCK.Fire("ACTIONBAR_UPDATE_USABLE")
	equal(left.icon.vertexColor[3], 1, "no mana: blue")
	equal(left.icon.vertexColor[1], 0.5, "no mana: blue (red half)")
	MOCK.noMana[judgement] = nil
	MOCK.outOfRange[judgement] = true
	MOCK.Fire("ACTIONBAR_UPDATE_USABLE")
	equal(left.icon.vertexColor[1], 0.8, "out of range: red")
	MOCK.outOfRange[judgement] = nil

	-- A press shows pressed for a moment, 4 smaller and 2 lower.
	Settle()
	local before = left:GetWidth()
	ns.Send("PRESSED", "RT", "left")
	Settle()
	Near(left:GetWidth(), before - 4, "pressed: 4 smaller")
	equal(left.border.atlas, "gamepad-actionbar-circleslot-border-pressed", "with the pressed border")
	MOCK.Advance(0.2)
	Settle()
	Near(left:GetWidth(), before, "then back")

	-- A button with a Hold shows a small ring: it acts on release.
	ns.SetBind("RT", "left", "hold", { kind = "spell", id = 20154 })
	check(left.holdMark:IsShown(), "a Hold: the ring shows")
	check(not Bar.bars.LT.slots.bottom.holdMark:IsShown(), "no Hold: no ring")
	ns.SetBind("RT", "left", "hold", nil)

	-- Empty slots.
	ns.db.bar.empty = false
	Bar.Apply()
	check(not Bar.bars.RT.slots.up:IsShown(), "Show Empty Slots off: an empty slot hides")
	check(left:IsShown(), "a bound one stays")
	ns.db.bar.empty = true
	ns.db.bar.all = false
	Bar.Apply()
	check(not lt:IsShown(), "Show All Bars off: only the held layer's bar")
	check(top:IsShown(), "(nothing held: Button)")
	ns.db.bar.all = true
	Bar.Apply()

	-- PlayStation glyphs.
	ns.db.device = "ps"
	ns.Send("DEVICE_CHANGED")
	equal(top.slots.bottom.glyph.atlas, "gamepad-actionbar-circleslot-ps-cross-normal", "PlayStation: Cross on the bottom")
	equal(trigger.top.atlas, "gamepad-actionbar-fx-triggerL-top-ps", "and PlayStation's trigger art")
	ns.db.device = "switch"
	ns.Send("DEVICE_CHANGED")
	equal(top.slots.bottom.glyph.atlas, "gamepad-actionbar-circleslot-xbox-b-normal", "Switch: B on the bottom")
	ns.db.device = "auto"
	ns.Send("DEVICE_CHANGED")

	-- The spellbook's Bind.
	GamepadActionBarEditFrame:Show()
	GamepadActionBarEditFrame:GetScript("OnShow")(GamepadActionBarEditFrame)
	equal(GamepadActionBarEditFrame.PageUnit:GetAlpha(), 0, "Bind waiting: the game's copy of the bar is see-through")
	check(top.keybind:IsShown(), "and Padline's held bar lights up for binding")
	GamepadActionBarEditFrame:Hide()
	GamepadActionBarEditFrame:GetScript("OnHide")(GamepadActionBarEditFrame)
	equal(GamepadActionBarEditFrame.PageUnit:GetAlpha(), 1, "Bind done: the game's copy back")
	check(not top.keybind:IsShown(), "Padline's bar back to normal")

	-- On the screen at every size, at the smallest and biggest bar.
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		for _, scale in ipairs({ 1, 1.4 }) do
			MOCK.uiParentSize = { size[1], size[2] }
			ns.db.bar.scale = scale
			Bar.Apply()
			Settle()
			for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ Bar.root }))) do
				check(false, ("%dx%d size %.1f: %s"):format(size[1], size[2], scale, problem.text))
			end
			for _, problem in ipairs(LayoutFailures(UI.CheckLayout(Bar.root))) do
				check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
			end
		end
	end
	ns.db.bar.scale = 1

	ns.db.bar.show = false
	Bar.Apply()
	check(not Bar.root:IsShown(), "Show Bar off: no bar")
	equal(GamepadMainActionBarFrame:GetAlpha(), 1, "and the game's bar is back")
	GamepadMainActionBarFrame, GamepadActionBarEditFrame = nil, nil
end

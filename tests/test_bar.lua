-- The on-screen bar: four bars in Forever's places; holding LT grows the LT bar to Forever's
-- held size with its slots in Forever's held places, flashes the trigger and fades the glow
-- over Forever's times; letting go puts it back. Slots show the In Combat action in a fight
-- and the Out of Combat one out of it, drawn as Forever's buttons are: the cooldown (the global
-- one too, and one the game hides), charges, loss of control, the count, grey or blue when it
-- can't be used, the range dot (never a red icon), the selected border and the attack flash, a
-- cast crossing the slot and bursting, an interrupt, a spell lit up. A press shows pressed for
-- as long as the button is down. The spellbook's Bind lights the bar and makes the game's own
-- see-through. Every screen size keeps the bar on the screen.

function BeforeLoad()
	MOCK.geometry = true
	-- (A saved file from before Show Bar was taken out, with it Off: the author's, 12 Dec.)
	FamiliarPadDB = { bar = { show = false } }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	GamepadMainActionBarFrame = CreateFrame("Frame", nil, UIParent)
	-- (The game's own press of a button FamiliarPad hasn't taken: FamiliarPad watches it.)
	function GamepadMainActionBarFrame:PressActionButton() end
	-- (PlayStation's L2 is one of the game's newer pictures, with room round it for its shadow.)
	MOCK.atlasInfo["gamepad-ps-triggerl2-normal"] = { width = 76, height = 75 }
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
	check(not top.back:IsShown() and not Bar.bars.LT.back:IsShown(), "no box behind the bars: Forever keeps that frame hidden")
	local lt = Bar.bars.LT
	Near(lt.back:GetWidth(), 208, "the LT bar rests too")
	Near(lt.slots.up:GetWidth(), 32, "a resting D-pad slot is 32")
	Near(lt.slots.bottom:GetWidth(), 30, "a resting face slot is 30")
	check(not lt.slots.bottom.prompt:IsShown(), "resting bars show no button prompts")
	equal(lt.slots.bottom.art.atlas, "gamepad-actionbar-circleslot-xbox-a-normal", "an empty slot is the pad's own art for it")
	equal(lt.slots.up.art.atlas, "gamepad-actionbar-squareslot-generic-dpadup-normal", "the D-pad's too")
	equal(lt.slots.bottom.empty, nil, "and no square behind a round slot")
	equal(lt.slots.bottom.mask.atlas, "CircleMask", "a round slot's icon is cut by the game's round mask")
	equal(lt.slots.up.mask.atlas, "SquareMask", "a square one's by its square mask")

	-- Hold LT (the game's Shift for pad buttons).
	MOCK.Triggers(true, false)
	Settle()
	equal(Bar.HeldLayer(), "LT", "LT held (the game's crossbar modifier)")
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
	check(lt.slots.bottom.prompt:IsShown(), "the held bar shows its buttons' prompts")
	equal(lt.slots.bottom.prompt.picture.atlas, "gamepad-xbox1-buttona-normal", "A's picture on the bottom slot")
	Near(lt.slots.bottom.prompt:GetWidth(), 15, "15 across, as Forever's")

	local trigger = Bar.root -- (find the LT trigger under the LT bar)
	for _, child in ipairs({ lt:GetChildren() }) do
		if child.side == "L" then
			trigger = child
		end
	end
	Near(trigger:GetWidth(), 24, "the trigger's picture is 24, as Forever's")
	equal(trigger.glyph.picture.atlas, "gamepad-xbox1-trigger-lt-focus", "the trigger's own picture, lit while it holds its bar")
	equal(trigger.name, nil, "and never its name in letters")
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
	MOCK.Triggers(false, false)
	Settle()
	Near(lt.back:GetWidth(), 208, "let go: the LT bar rests again")
	equal(trigger.glyph.picture.atlas, "gamepad-xbox1-trigger-lt-normal", "the trigger's picture rests too")
	Near(top.back:GetWidth(), 266, "and the Button bar is held")
	tick(Bar.root, 0.33)
	Near(trigger.behind:GetAlpha(), 0, "the trigger's glow is gone 0.33 s after letting go")

	-- LT + RT.
	MOCK.Triggers(true, true)
	Settle()
	equal(Bar.HeldLayer(), "LTRT", "both held: LT + RT")
	Near(Bar.bars.LTRT.back:GetWidth(), 266, "the bottom bar grows")
	MOCK.Triggers(false, false)

	-- What a slot shows.
	ns.SetBind("LT", "bottom", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("LT", "bottom", "idle", { kind = "command", name = "INTERACTTARGET" })
	ns.SetBind("RT", "left", "combat", { kind = "spell", id = 20271 })
	local slot = lt.slots.bottom
	equal(slot.icon.texture, "Interface\\Cursor\\Interact", "out of a fight: the Out of Combat action (Interact, with the game's hand)")
	MOCK.EnterCombat()
	equal(slot.icon.texture, 135960, "in a fight: the In Combat spell's icon")
	equal(slot.label:GetText(), "", "and no command name")
	MOCK.LeaveCombat()
	equal(slot.icon.texture, "Interface\\Cursor\\Interact", "after the fight: back to Out of Combat")

	-- Forever's own face buttons (Jump on A): never tinted. (Seen red in the game, 8 Dec.)
	local jump = top.slots.bottom
	check(jump.icon:IsShown(), "Button + A shows the game's Jump")
	local tint = jump.icon.vertexColor or { 1, 1, 1 }
	check(tint[1] == 1 and tint[2] == 1 and tint[3] == 1, "in its own colours, not red")
	check(not jump.range:IsShown(), "and with no range dot")

	-- Cooldowns, as Forever's: the global one too.
	local judgement = ns.CrossbarSlot("RT", "left")
	local left = Bar.bars.RT.slots.left
	MOCK.cooldowns[judgement] = { 100, 8 }
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	equal(left.cooldown.cooldownDuration, 8, "a cooldown shows on its slot")
	equal(left.cooldown.swipeTexture, "Interface\\CharacterFrame\\TempPortraitAlphaMask", "a round swipe on a round slot")
	equal(left.cooldown.drawEdge, false, "with no edge, as Forever's")
	MOCK.cooldowns[judgement] = { 100, 1.5, gcd = true }
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	equal(left.cooldown.cooldownDuration, 1.5, "the global cooldown shows too, as Forever's")
	ns.db.bar.globalCooldown = false
	Bar.Apply()
	equal(left.cooldown.cooldownDuration, nil, "Show Global Cooldown off: it doesn't")
	ns.db.bar.globalCooldown = true
	Bar.Apply()
	-- (In a restricted fight the game hides the numbers; the swipe still shows.)
	MOCK.cooldowns[judgement] = { 100, 8 }
	MOCK.secretCooldowns = true
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	equal(left.cooldown.cooldownDuration, 8, "a cooldown the game hides still shows")
	MOCK.secretCooldowns = nil
	MOCK.cooldowns[judgement] = nil
	MOCK.Fire("ACTIONBAR_UPDATE_COOLDOWN")
	equal(left.cooldown.cooldownDuration, nil, "and goes when it's over")
	-- Charges: the count, and the edge that runs while one comes back.
	MOCK.charges[judgement] = { 1, 2, 100, 20 }
	MOCK.displayCounts[judgement] = "1"
	MOCK.Fire("SPELL_UPDATE_CHARGES")
	equal(left.chargeCooldown.cooldownDuration, 20, "a charge coming back runs round the slot")
	equal(left.chargeCooldown.drawSwipe, false, "as an edge, with no dark swipe")
	equal(left.count:GetText(), "1", "and the charges left are counted")
	MOCK.charges[judgement], MOCK.displayCounts[judgement] = nil, nil
	MOCK.Fire("SPELL_UPDATE_CHARGES")
	equal(left.count:GetText(), "", "no charges: no count")
	-- Loss of control: the red swipe.
	MOCK.lossOfControl[judgement] = { 100, 4 }
	MOCK.Fire("LOSS_OF_CONTROL_ADDED")
	equal(left.locCooldown.cooldownDuration, 4, "stunned: the loss of control swipe")
	MOCK.lossOfControl[judgement] = nil
	MOCK.Fire("LOSS_OF_CONTROL_UPDATE")
	equal(left.locCooldown.cooldownDuration, nil, "over: gone")

	-- Use: blue without the mana, grey when it can't be used. The game hands the change over.
	MOCK.noMana[judgement] = true
	MOCK.Fire("ACTION_USABLE_CHANGED", { { slot = judgement, usable = false, noMana = true } })
	equal(left.icon.vertexColor[3], 1, "no mana: blue")
	equal(left.icon.vertexColor[1], 0.5, "no mana: blue (red half)")
	MOCK.noMana[judgement] = nil
	MOCK.Fire("ACTION_USABLE_CHANGED", { { slot = judgement, usable = false, noMana = false } })
	equal(left.icon.vertexColor[1], 0.4, "can't be used: grey")
	MOCK.Fire("ACTION_USABLE_CHANGED", { { slot = judgement, usable = true, noMana = false } })
	equal(left.icon.vertexColor[1], 1, "usable again: its own colours")
	-- Range: Forever's dot, never a red icon.
	check(not left.range:IsShown(), "no target: no range dot")
	MOCK.Fire("ACTION_RANGE_CHECK_UPDATE", judgement, false, true)
	check(left.range:IsShown(), "out of range: the dot shows")
	equal(left.range.color[1], 1, "red")
	equal(left.icon.vertexColor[1], 1, "and the icon keeps its colours")
	MOCK.Fire("ACTION_RANGE_CHECK_UPDATE", judgement, true, true)
	Near(left.range.color[1], 0.6, "in range: the dot is grey")
	MOCK.Fire("ACTION_RANGE_CHECK_UPDATE", judgement, false, false)
	check(not left.range:IsShown(), "nothing to be in range of: no dot")

	-- On or queued: the selected border. Attacking: the flash, on and off every 0.4 s.
	MOCK.currentActions[judgement] = true
	MOCK.Fire("ACTIONBAR_UPDATE_STATE")
	check(left.checked:IsShown(), "the action is on: the selected border")
	check(not left.flash:IsShown(), "no flash for a spell")
	MOCK.attackActions[judgement] = true
	MOCK.Fire("PLAYER_ENTER_COMBAT")
	tick = Bar.root:GetScript("OnUpdate")
	check(tick ~= nil, "attacking: the flash runs")
	tick(Bar.root, 0.05)
	check(left.flash:IsShown(), "the flash is on")
	tick(Bar.root, 0.4)
	check(not left.flash:IsShown(), "0.4 s later it is off")
	tick(Bar.root, 0.4)
	check(left.flash:IsShown(), "and on again")
	MOCK.currentActions[judgement], MOCK.attackActions[judgement] = nil, nil
	MOCK.Fire("PLAYER_LEAVE_COMBAT")
	check(not left.flash:IsShown() and not left.checked:IsShown(), "the attack stops: no flash, no border")
	tick(Bar.root, 0.1)
	equal(Bar.root:GetScript("OnUpdate"), nil, "and again no code runs each frame")

	-- A cast: the fill crosses the slot over the cast's time, and the ring bursts when it lands.
	MOCK.casting.player = { "Judgement", 135959, 1000, 3500, false, 20271 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player", "cast-1", 20271)
	check(left.cast:IsShown() and left.cast.sweep:IsPlaying(), "casting: the fill starts crossing the slot")
	Near(left.cast.move.duration, 2.5, "over the cast's 2.5 s")
	equal(left.cast.glow.atlas, "gamepad-actionbar-circleslot-casting", "with the round slot's cast glow")
	equal(left.cast.fill.atlas, "gamepad-hud-actionbar-cast-fill", "and the cast fill")
	check(left.cast.move.offset[1] > 0, "moving to the right")
	equal(left.cooldown.swipeColor[4], 0, "the cooldown's swipe hides while it casts")
	check(not lt.slots.bottom.cast:IsShown(), "other slots don't show it")
	-- The button mashed while it casts (the author, 9 Dec): each extra press fails ("another action
	-- is in progress") and brings the cooldown and state events; the fill goes on crossing.
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 20271)
	MOCK.FinishAnimation(left.alert.starting)
	for press = 1, 10 do
		ns.Send("PRESS", "RT", "left", true)
		for _, event in ipairs({ "CURRENT_SPELL_CAST_CHANGED", "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN",
			"ACTIONBAR_UPDATE_STATE", "SPELL_UPDATE_USABLE" }) do
			MOCK.Fire(event)
		end
		MOCK.Fire("UNIT_SPELLCAST_FAILED", "player", "cast-x" .. press, 20271)
		ns.Send("PRESS", "RT", "left", false)
	end
	check(left.cast.sweep:IsPlaying() and left.cast.sweep.plays == 1, "mashed while casting: the fill goes on, never started again")
	check(left.alert.looping:IsPlaying() and left.alert.looping.plays == 1, "and the glow goes on")
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 20271)
	MOCK.Fire("UNIT_SPELLCAST_START", "target", "cast-2", 20271)
	equal(left.cast.sweep.plays, 1, "someone else's cast changes nothing")
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 20271)
	check(left.burst:IsShown() and left.burst.grow:IsPlaying(), "the cast lands: the ring bursts")
	equal(left.burst.ring.atlas, "gamepad-hud-actionbar-casting-complete-glow", "the cast's ring")
	MOCK.Fire("UNIT_SPELLCAST_STOP", "player", "cast-1", 20271)
	check(left.burst.grow:IsPlaying(), "(the stop that follows doesn't cut it short)")
	MOCK.FinishAnimation(left.burst.grow)
	check(not left.cast:IsShown() and not left.burst:IsShown(), "then it all goes")
	Near(left.cooldown.swipeColor[4], 0.64, "and the cooldown's swipe is back")
	-- Interrupted: the red slot.
	MOCK.casting.player = { "Judgement", 135959, 1000, 3500, false, 20271 }
	MOCK.Fire("UNIT_SPELLCAST_START", "player", "cast-3", 20271)
	MOCK.casting.player = nil
	MOCK.Fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast-3", 20271)
	check(not left.cast:IsShown(), "interrupted: the fill goes")
	check(left.interrupt:IsShown() and left.interrupt.fade:IsPlaying(), "and the slot shows interrupted")
	equal(left.interrupt.base.atlas, "gamepad-actionbar-circleslot-interrupt", "the round slot's interrupt art")
	MOCK.FinishAnimation(left.interrupt.fade)
	check(not left.interrupt:IsShown(), "for a moment")
	-- A channel fills from the other side, and bursts when it ends.
	MOCK.channeling.player = { "Judgement", 135959, 1000, 4000, false, 20271 }
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_START", "player", "cast-4", 20271)
	equal(left.cast.fill.atlas, "gamepad-hud-actionbar-channel-fill", "a channel: its own fill")
	check(left.cast.move.offset[1] < 0, "moving to the left")
	MOCK.channeling.player = nil
	MOCK.Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "cast-4", 20271)
	check(left.burst:IsShown(), "the channel ends: the ring bursts")
	MOCK.FinishAnimation(left.burst.grow)
	-- A spell waiting for its place on the ground.
	MOCK.Fire("UNIT_SPELLCAST_RETICLE_TARGET", "player", "cast-5", 20271)
	check(left.reticle:IsShown() and left.reticle.turn:IsPlaying(), "an area spell waiting: the highlight turns round the slot")
	MOCK.Fire("UNIT_SPELLCAST_RETICLE_CLEAR", "player", "cast-5", 20271)
	check(not left.reticle:IsShown(), "placed: gone")
	-- Cast Effects off: none of it.
	ns.db.bar.castEffects = false
	Bar.Apply()
	MOCK.Fire("UNIT_SPELLCAST_START", "player", "cast-6", 20271)
	check(not left.cast:IsShown(), "Cast Effects off: a cast shows nothing on the slot")
	ns.db.bar.castEffects = true
	Bar.Apply()

	-- A spell the game lights up glows as the game's buttons do.
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 20271)
	check(left.alert and left.alert:IsShown(), "a spell lit up: its slot glows")
	check(left.alert.starting:IsPlaying(), "starting with the game's flare")
	MOCK.FinishAnimation(left.alert.starting)
	check(left.alert.looping:IsPlaying(), "then its loop")
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 20271)
	check(not left.alert:IsShown(), "no longer lit: no glow")
	ns.db.bar.alerts = false
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 20271)
	check(not left.alert:IsShown(), "Spell Alerts off: no glow")
	MOCK.Fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 20271)
	ns.db.bar.alerts = true

	-- A press shows pressed for as long as the button is down, 4 smaller and 2 lower.
	Settle()
	local before = left:GetWidth()
	local _, beforeY = Centre(left)
	local pad = MOCK.padState
	MOCK.padState = { buttons = { [MOCK.ButtonIndex("PAD3") + 1] = true } } -- (down on the pad too)
	ns.Send("PRESS", "RT", "left", true)
	Settle()
	Near(left:GetWidth(), before - 4, "pressed: 4 smaller")
	Near(select(2, Centre(left)), beforeY - 2, "and 2 lower")
	equal(left.border.atlas, "gamepad-actionbar-circleslot-border-pressed", "with the pressed border")
	MOCK.Advance(1)
	Settle()
	Near(left:GetWidth(), before - 4, "still pressed a second later: the button is still down")
	ns.Send("PRESS", "", "left", false)
	MOCK.padState = pad
	Settle()
	Near(left:GetWidth(), before, "let go: back, whatever is held by then")
	equal(left.border.atlas, "gamepad-actionbar-circleslot-border-normal", "with its own border")
	-- (A button FamiliarPad hasn't taken is pressed by the game's bar: the same look.)
	local a = top.slots.bottom
	before = a:GetWidth()
	GamepadMainActionBarFrame:PressActionButton(8, "LeftButton", true)
	Settle()
	Near(a:GetWidth(), before - 4, "the game presses its A: FamiliarPad's slot shows it")
	GamepadMainActionBarFrame:PressActionButton(8, "LeftButton", false)
	Settle()
	Near(a:GetWidth(), before, "and lets go")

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
	equal(lt.slots.bottom.art.atlas, "gamepad-actionbar-circleslot-ps-cross-normal", "PlayStation: Cross on the bottom")
	equal(lt.slots.bottom.prompt.picture.atlas, "gamepad-ps-buttoncrox-normal", "and Cross as its prompt")
	equal(trigger.top.atlas, "gamepad-actionbar-fx-triggerL-top-ps", "PlayStation's trigger flash")
	equal(trigger.glyph.picture.atlas, "gamepad-ps-triggerl2-normal", "and L2's picture")
	equal(trigger.glyph.picture.points.TOPLEFT[1], -5, "drawn 5 out on each side, as the game draws its newer pictures")
	ns.db.device = "switch"
	ns.Send("DEVICE_CHANGED")
	equal(lt.slots.bottom.art.atlas, "gamepad-actionbar-circleslot-xbox-b-normal", "Switch: B on the bottom")
	ns.db.device = "auto"
	ns.Send("DEVICE_CHANGED")

	-- The spellbook's Bind.
	GamepadActionBarEditFrame:Show()
	GamepadActionBarEditFrame:GetScript("OnShow")(GamepadActionBarEditFrame)
	equal(GamepadActionBarEditFrame.PageUnit:GetAlpha(), 0, "Bind waiting: the game's copy of the bar is see-through")
	check(top.keybind:IsShown(), "and FamiliarPad's held bar lights up for binding")
	GamepadActionBarEditFrame:Hide()
	GamepadActionBarEditFrame:GetScript("OnHide")(GamepadActionBarEditFrame)
	equal(GamepadActionBarEditFrame.PageUnit:GetAlpha(), 1, "Bind done: the game's copy back")
	check(not top.keybind:IsShown(), "FamiliarPad's bar back to normal")

	-- On the screen at every size, at the smallest and biggest bar.
	for _, size in ipairs(MOCK.SCREENS) do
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

	-- Layouts (the author, 8 Dec: compact and other layouts are in v1).
	local function Where(layer)
		local _, _, _, x, y = Bar.bars[layer]:GetPoint(1)
		return x, y
	end
	equal(ns.db.bar.layout, "cross", "the bar starts as Forever's cross")
	ns.db.bar.layout = "row"
	ns.db.bar.all = true
	Bar.Apply()
	local x1, y1 = Where("")
	local x2, y2 = Where("LTRT")
	check(y1 == y2 and x1 < x2, "Row: the bars side by side")
	equal(Bar.root:GetWidth(), Bar.LAYOUTS.row.size[1], "and the bar's box as wide as the row, for Edit Mode")
	ns.db.bar.layout = "compact"
	Bar.Apply()
	MOCK.Triggers(false, false)
	Bar.Update(false)
	check(Bar.bars[""]:IsShown() and not Bar.bars.LT:IsShown(), "Compact: one bar, the Button bar with nothing held")
	MOCK.Triggers(true, false)
	Bar.Update(false)
	check(Bar.bars.LT:IsShown() and not Bar.bars[""]:IsShown(), "and the LT bar while LT is held, in the same place")
	equal(select(4, Bar.bars.LT:GetPoint(1)), select(4, Bar.bars[""]:GetPoint(1)), "the same place")
	MOCK.Triggers(false, false)
	ns.db.bar.layout = "cross"
	Bar.Apply()

	-- (Show Bar is gone, the author 12 Dec 10:09 AM: an Off saved before is dropped at load, and nothing
	-- else hides the bar while FamiliarPad is on.)
	equal(ns.db.bar.show, nil, "a saved Show Bar Off is dropped at load")
	Bar.Apply()
	check(Bar.root:IsShown(), "and the bar shows")
	equal(GamepadMainActionBarFrame:GetAlpha(), 0, "over the game's, see-through")
	local labels = {}
	UI.Open("Interface", "Bar")
	for _, row in ipairs(UI.CurrentPage().rows or {}) do
		labels[#labels + 1] = row.label
	end
	check(not table.concat(labels, ","):find("Show Bar", 1, true), "Interface › Bar has no Show Bar row")
	UI.window:Hide()
	GamepadMainActionBarFrame, GamepadActionBarEditFrame = nil, nil
end

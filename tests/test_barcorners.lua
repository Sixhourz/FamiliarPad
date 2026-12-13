-- L1's and R1's sets on the bar at rest (the author, 13 Dec: "Something I just realize that isn't
-- shown is L1/R1 in the layout. Even if targeting is no longer used, it can still be shown"; he
-- picked the top corners on the card).
--
-- Scope: the bar's resting look. The game's own bar has four sets (Button, LT, RT, LT + RT); a
-- shoulder's set shows only while it is held, in the Button bar's place. That stays as it is.
-- Added: a bar each for the LB and RB sets, always showing what they hold.
--
-- Promises:
--  1. In the cross, LB's set sits at the top left corner and RB's at the top right, above LT's and
--     RT's, each with its shoulder's picture under it as LT's has.
--  2. They show the set's actions: FamiliarPad's defaults and anything bound there.
--  3. They touch no other bar, the shoulders' pictures, or each other, with nothing held, LT held,
--     RT held or both; a corner bar never grows.
--  4. Holding a shoulder still shows its set on the Button bar, as the game does; its corner bar
--     stays, its picture lit while that shoulder alone is down.
--  5. They show while FamiliarPad's targeting has the shoulders, with Show All Bars on; not in
--     Compact (one bar), not with FamiliarPad's targeting off (the shoulders are the game's
--     targeting bars again). Row puts them at its two ends. Quick Bind opens them too.
--  6. The four sets don't move: the box grows round them.
--
-- Done when seen in the game: no trigger held, the bar shows five clusters plus L1's and R1's at
-- the top corners with L1 and R1 under them; hold L1: its set shows on the Button bar and the L1
-- picture lights.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
end

local function Settle()
	MOCK.Flush()
	MOCK.ResolveLayout()
end

-- A frame's box on the screen.
local function Box(frame)
	local left, bottom = frame:GetLeft(), frame:GetBottom()
	return { left = left, right = left + frame:GetWidth(), bottom = bottom, top = bottom + frame:GetHeight() }
end
local function Apart(a, b)
	return a.right <= b.left or b.right <= a.left or a.top <= b.bottom or b.top <= a.bottom
end

function Run(ns)
	local UI, Bar = ns.UI, ns.UI.Bar
	ns.db.welcomed = true
	Settle()
	local lb, rb = Bar.bars.LB, Bar.bars.RB

	-- 1, 5. Where, and shown.
	check(ns.OwnTargeting(), "FamiliarPad's targeting is on by default")
	check(lb and rb and lb:IsShown() and rb:IsShown(), "the LB and RB sets show at rest")
	local _, _, _, x, y = lb:GetPoint(1)
	check(x < 0 and y > Bar.WHERE.LT[2], "LB's at the top left, above LT's")
	_, _, _, x, y = rb:GetPoint(1)
	check(x > 0 and y > Bar.WHERE.RT[2], "RB's at the top right, above RT's")
	check(Bar.labels.LB.glyph:IsShown() and Bar.labels.LB.spot == "lb" and Bar.labels.RB.spot == "rb", "each with its shoulder's picture")

	-- 2. What they show: the defaults, and a bind.
	local slot = lb.slots.bottom
	check(slot:IsShown() and slot.action ~= nil, "LB + Cross shows its default action")
	ns.SetBind("RB", "left", "combat", { kind = "spell", id = 20154 })
	Bar.Refresh()
	check(rb.slots.left.spell == 20154 or (rb.slots.left.action and rb.slots.left.action.id == 20154), "RB + Square shows the spell bound there")

	-- 3. Touching nothing, whatever is held.
	local function Slots(bar)
		local list = {}
		for _, each in pairs(bar.slots) do
			if each:IsShown() then
				list[#list + 1] = Box(each)
			end
		end
		list[#list + 1] = Box(Bar.labels[bar.layer] or bar.slots.bottom)
		return list
	end
	local function Clear(state)
		Settle()
		for _, corner in ipairs({ lb, rb }) do
			check(corner.state == "rest", state .. ": the corner bar " .. corner.layer .. " rests")
			for _, layer in ipairs({ "", "LT", "RT", "LTRT", corner == lb and "RB" or "LB" }) do
				for _, a in ipairs(Slots(corner)) do
					for _, b in ipairs(Slots(Bar.bars[layer])) do
						if not Apart(a, b) then
							check(false, ("%s: %s touches the %s bar"):format(state, corner.layer, ns.LAYER_NAME[layer]))
							return
						end
					end
				end
			end
			for _, shoulder in ipairs(Bar.extras.shoulders) do
				for _, a in ipairs(Slots(corner)) do
					local bg = shoulder.bg
					local l, b = bg:GetLeft(), bg:GetBottom()
					if l and not Apart(a, { left = l, right = l + bg:GetWidth(), bottom = b, top = b + bg:GetHeight() }) then
						check(false, state .. ": " .. corner.layer .. " touches a shoulder's picture")
					end
				end
			end
		end
	end
	for _, held in ipairs({ { false, false, "nothing held" }, { true, false, "LT held" }, { false, true, "RT held" }, { true, true, "LT + RT held" } }) do
		MOCK.Triggers(held[1], held[2])
		Bar.Update(false)
		Clear(held[3])
	end
	MOCK.Triggers(false, false)
	Bar.Update(false)

	-- 4. A shoulder held: its set on the Button bar, the corner stays, its picture lit.
	Bar.Press("", "lb", true)
	equal(Bar.ShoulderHeld(), "LB", "LB down: the Button bar shows LB's set, as the game's does")
	check(lb:IsShown(), "and LB's corner bar stays")
	equal(Bar.labels.LB.glyph.state, "focus", "its picture lit")
	equal(Bar.labels.RB.glyph.state, "normal", "RB's not")
	Bar.Press("", "rb", true)
	equal(Bar.labels.LB.glyph.state, "normal", "both down (LB + RB's set): neither lit")
	Bar.Press("", "rb", false)
	Bar.Press("", "lb", false)
	equal(Bar.labels.LB.glyph.state, "normal", "let go: not lit")

	-- 5. When they show.
	ns.db.bar.all = false
	Bar.Apply()
	Bar.Update(false)
	check(not lb:IsShown(), "Show All Bars off: not shown")
	ns.db.bar.all = true
	ns.db.bar.layout = "compact"
	Bar.Apply()
	Bar.Update(false)
	check(not lb:IsShown() and not rb:IsShown(), "Compact: not shown")
	ns.db.bar.layout = "row"
	Bar.Apply()
	Bar.Update(false)
	Settle()
	check(lb:IsShown(), "Row: shown")
	check(Box(lb).right <= Box(Bar.bars[""]).left and Box(rb).left >= Box(Bar.bars.LTRT).right, "at the row's two ends")
	ns.db.bar.layout = "cross"
	Bar.Apply()
	ns.db.ownTargeting = false
	Bar.Update(false)
	check(not lb:IsShown() and not rb:IsShown(), "FamiliarPad's targeting off: not shown (the shoulders are the game's)")
	ns.db.ownTargeting = true
	Bar.Update(false)
	check(lb:IsShown(), "on again: shown")

	-- 6. The four sets stay where they were: the bottom of their 220 box at the bar's y.
	Settle()
	local base = Bar.root:GetBottom() + (Bar.root:GetHeight() - 220) / 2
	check(math.abs(base - ns.db.bar.y) < 0.5, ("the four sets' box starts at y %d (%.1f)"):format(ns.db.bar.y, base))
end

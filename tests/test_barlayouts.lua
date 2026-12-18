-- Bar layouts (Core/BarLayouts.lua, the Bar Builder's part A): the bar is drawn from a list of pieces.
-- The done test's twin lines: Cross, Row and Compact as pieces make the frames, places and sizes of the bar
-- as built before (promise 1); each of the four settings before bar layouts is drawn as its bar layout (1);
-- customizing a ready-made one leaves it as it was and makes a copy (3); in three made-up bar layouts every
-- button shows what its button does under the set it shows, in every set held (4); a bar layout with no
-- button showing is refused (6); twenty bad ones each change nothing and name the rule (8). And the model's
-- contract: pick, preview, Used By, rename, delete, the settings a bar layout holds; the 96-button test
-- bar; a bar layout too big for the screen shrinks as one.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
	MOCK.spells[20271] = { "Judgement", 135959 }
	MOCK.spells[635] = { "Holy Light", 135920 }
end

local function Near(value, wanted, message)
	check(value and math.abs(value - wanted) < 0.01, ("%s (%s, wanted %s)"):format(message, tostring(value), tostring(wanted)))
end

local function Settle()
	MOCK.Flush()
	MOCK.ResolveLayout()
end

local function Centre(frame)
	return frame:GetLeft() + frame:GetWidth() / 2, frame:GetBottom() + frame:GetHeight() / 2
end

-- A bar layout written out in a fixed order, to see that it didn't change.
local function Text(value)
	if type(value) ~= "table" then
		return tostring(value)
	end
	local keys = {}
	for key in pairs(value) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}
	for _, key in ipairs(keys) do
		out[#out + 1] = tostring(key) .. "=" .. Text(value[key])
	end
	return "{" .. table.concat(out, ",") .. "}"
end

-- Forever's places as the bar had them before bar layouts (the numbers of UI/Bar.lua at 3187b3c).
local BEFORE = {
	cross = { where = { [""] = { 0, 58 }, LT = { -195, 0 }, RT = { 195, 0 }, LTRT = { 0, -58 } }, size = { 680, 220 } },
	row = { where = { [""] = { -420, 0 }, LT = { -140, 0 }, RT = { 140, 0 }, LTRT = { 420, 0 } }, size = { 1140, 130 } },
	compact = { where = { [""] = { 0, 0 }, LT = { 0, 0 }, RT = { 0, 0 }, LTRT = { 0, 0 } }, size = { 300, 130 } },
}
local REST = {
	up = { -58, 17 }, down = { -58, -17 }, dleft = { -92, 0 }, dright = { -24, 0 },
	top = { 55, 18 }, bottom = { 55, -18 }, left = { 25, 0 }, right = { 85, 0 },
}

function Run(ns)
	local UI, Bar, M = ns.UI, ns.UI.Bar, ns.BarLayouts
	MOCK.uiParentSize = { 1920, 1080 }

	-- 1. Cross, Row and Compact as pieces: the frames, places and sizes of before.
	for _, key in ipairs({ "cross", "row", "compact" }) do
		ns.db.bar.layout, ns.db.bar.all = key, true
		Bar.Apply()
		MOCK.Triggers(false, false)
		Bar.Update(false)
		Settle()
		local before = BEFORE[key]
		equal(select(2, M.Current()), M.Get(({ cross = "Cross", row = "Row", compact = "Compact" })[key]), key .. ": its bar layout is the ready-made one")
		Near(Bar.root:GetWidth(), before.size[1], key .. ": the bar's box as wide as before")
		Near(Bar.root:GetHeight(), before.size[2], key .. ": and as tall")
		equal(#Bar.faces, 4, key .. ": four faces, one per set, as the four bars before")
		local cx, cy = Centre(Bar.root)
		for set, where in pairs(before.where) do
			local face = Bar.bars[set]
			check(face ~= nil, key .. ": a face for " .. ns.LAYER_NAME[set])
			local x, y = Centre(face)
			Near(x - cx, where[1], key .. ": " .. ns.LAYER_NAME[set] .. " across")
			Near(y - cy, where[2], key .. ": " .. ns.LAYER_NAME[set] .. " up")
			local count = 0
			for _ in pairs(face.slots) do
				count = count + 1
			end
			equal(count, 8, key .. ": eight slots on " .. ns.LAYER_NAME[set])
		end
		local lt = Bar.bars.LT
		local bx, by = Centre(lt)
		for spot, place in pairs(REST) do
			local sx, sy = Centre(lt.slots[spot])
			Near(sx - bx, place[1], key .. ": " .. spot .. " at rest across")
			Near(sy - by, place[2], key .. ": " .. spot .. " at rest up")
		end
		local shown = 0
		for _, face in ipairs(Bar.faces) do
			shown = shown + (face:IsShown() and 1 or 0)
		end
		equal(shown, key == "compact" and 1 or 4, key .. ": the faces shown with nothing held")
	end

	-- 2. The four settings before bar layouts, each drawn as its bar layout.
	ns.db.bar.layout, ns.db.bar.all = "cross", false
	Bar.Apply()
	local name, layout = M.Current()
	equal(name, "Cross", "Cross with Show All Bars Off: Cross's places")
	for _, piece in ipairs(layout.pieces) do
		if piece.kind == "group" then
			equal(piece.shown, "held", "each group shown only while its set is held")
		end
	end
	MOCK.Triggers(true, false)
	Bar.Update(false)
	check(Bar.bars.LT:IsShown() and not Bar.bars[""]:IsShown() and not Bar.bars.RT:IsShown(), "LT held: only the LT group shows")
	MOCK.Triggers(false, false)
	Bar.Update(false)
	check(Bar.bars[""]:IsShown() and not Bar.bars.LT:IsShown(), "let go: only the nothing-held group")
	ns.db.bar.layout, ns.db.bar.all = "compact", false
	equal(select(2, M.Current()), M.Get("Compact"), "Compact is Compact whatever Show All Bars says")
	ns.db.bar.layout, ns.db.bar.all = "cross", true
	Bar.Apply()

	-- 3. A ready-made bar layout is never altered: a copy is made.
	local was = Text(M.Get("Compact"))
	local copy = M.Copy("Compact")
	equal(copy, "Compact (Custom)", "the copy's name")
	local mine = ns.CopyTable(M.Get(copy))
	mine.pieces[1].x = 300
	table.insert(mine.pieces, { kind = "group", id = 9, shows = "", shown = "always", x = -300, y = 0, use = { "dleft", "up", "dright", "down" } })
	check(M.Save(copy, mine), "the copy changed and saved")
	equal(Text(M.Get("Compact")), was, "Compact is byte for byte as it was")
	equal(M.Copy("Compact"), "Compact (Custom 2)", "a second copy is numbered")
	check(not M.Save("Compact", mine), "a ready-made one can't be saved over")
	check(not M.Rename("Cross", "Mine"), "nor renamed")
	check(not M.Delete("Row"), "nor deleted")
	equal(ns.db.barLayouts[copy].pieces[1].x, 300, "the copy is kept for the account")

	-- Pick: the bar follows, and drops back when the pick is gone.
	check(M.Pick(copy), "picked")
	Settle()
	equal((M.Current()), copy, "in use")
	equal(#Bar.faces, 5, "drawn: Compact's four faces and the new group")
	local dpad = Bar.faces[5]
	local count = 0
	for _ in pairs(dpad.slots) do
		count = count + 1
	end
	equal(count, 4, "the new group holds the D-pad four")
	check(dpad:IsShown(), "and shows")
	check(M.Rename(copy, "My Bar"), "renamed")
	equal((M.Current()), "My Bar", "the pick follows the new name")
	check(not M.Rename("My Bar", "cross"), "a ready-made name is refused, whatever its letters")
	check(M.Delete("My Bar"), "deleted")
	equal((M.Current()), "Cross", "the pick of a deleted one goes back to Cross")
	M.Delete("Compact (Custom 2)")

	-- Used By: one bar layout for every spec, or this spec its own.
	M.Copy("Row", "Healer Bar")
	M.Pick("Row")
	equal(M.UsedBy(), "all", "Used By: every spec at first")
	M.SetUsedBy("spec")
	M.Pick("Healer Bar")
	equal((M.Current()), "Healer Bar", "this spec has its own")
	equal((M.Current(2)), "Row", "the other spec keeps the shared one")
	M.SetUsedBy("all")
	equal((M.Current()), "Row", "every spec again: the shared one")

	-- Preview draws, settings untouched; use applies what the bar layout holds and gives it back after.
	local setting = "Off"
	table.insert(M.HOLDS, { key = "sample", Wants = function(l) return l.from == "row" and "On" or nil end,
		Get = function() return setting end, Set = function(value) setting = value end })
	M.Pick("Cross")
	M.Preview("Row")
	equal((M.Shown()), "Row", "a preview is what the bar draws")
	equal((M.Current()), "Cross", "while the pick stays")
	equal(setting, "Off", "a preview never changes a setting")
	M.Preview(nil)
	M.Pick("Row")
	equal(setting, "On", "used: the setting it holds is on")
	equal(M.Held()[1], "sample", "and it says so")
	M.Pick("Cross")
	equal(setting, "Off", "another pick: put back as it was")
	M.Pick("Row")
	setting = "Something Else" -- (the player changes it meanwhile)
	M.Pick("Cross")
	equal(setting, "Something Else", "changed by the player meanwhile: left as the player set it")
	table.remove(M.HOLDS)
	M.Reset()
	equal((M.Current()), "Cross", "/fpad bar reset: Cross")

	-- 4. Three made-up bar layouts: every button shows what its button does under its set, in every set held.
	ns.SetBind("", "bottom", "combat", { kind = "spell", id = 20154 })
	ns.SetBind("LT", "top", "combat", { kind = "spell", id = 20271 })
	ns.SetBind("RT", "dleft", "combat", { kind = "spell", id = 635 })
	ns.SetBind("LTRT", "right", "combat", { kind = "spell", id = 20271 })
	local made = {
		["Cluster"] = { pieces = {
			{ kind = "group", id = 1, shows = "", shown = "always", x = 0, y = 0, size = 1.3, buttons = {
				{ b = "top", shows = "LT", x = 90, y = 44, size = 0.6 }, { b = "dleft", shows = "RT", x = -150, y = 40 },
				{ b = "right", shows = "LTRT", x = 150, y = -40 }, { b = "left", hide = true } } },
		} },
		["Split"] = { pieces = {
			{ kind = "group", id = 1, shows = "held", follows = { LT = true, RTRT = true }, shown = "always", x = -400, y = 0,
				use = { "dleft", "up", "dright", "down" } },
			{ kind = "group", id = 2, shows = "held", follows = { RT = true, LTRT = true }, shown = "always", x = 400, y = 0,
				use = { "left", "top", "right", "bottom" }, shape = "square" },
			{ kind = "art", id = 3, art = "gryphon", x = 520, y = 0, flip = true, order = "behind" },
			{ kind = "extra", id = "shoulders", x = 0, y = 80, size = 0.8 },
		} },
		["Sides"] = { pieces = {
			{ kind = "group", id = 1, shows = "LT", shown = "held", x = -300, y = 0, size = 0.7 },
			{ kind = "group", id = 2, shows = "RT", shown = "always", x = 300, y = 0 },
			{ kind = "group", id = 3, shows = "", shown = "nothing", x = 0, y = 0 },
			{ kind = "group", id = 4, shows = "LTRT", shown = "notheld", x = 0, y = -80, size = 1.5 },
		} },
	}
	local HELD = { [""] = { false, false }, LT = { true, false }, RT = { false, true }, LTRT = { true, true } }
	for title, data in pairs(made) do
		check(M.Save(title, data), title .. ": saved")
		M.Pick(title)
		for set, triggers in pairs(HELD) do
			MOCK.Triggers(triggers[1], triggers[2])
			Bar.Update(false)
			Bar.Refresh()
			for _, face in ipairs(Bar.faces) do
				for _, slot in pairs(face.slots) do
					local shows = slot.button.shows or face.layer
					local action = Bar.Shows(shows, slot.spot)
					local wanted = action and action.kind == "spell" and MOCK.spells[action.id][2] or nil
					if slot.hidden then
						check(not slot:IsShown(), ("%s, %s held: a hidden button never shows"):format(title, set))
					elseif wanted then
						equal(slot.icon.texture, wanted, ("%s, %s held: %s on %s shows its own action"):format(title,
							ns.LAYER_NAME[set], ns.LAYER_NAME[shows], slot.spot))
					end
				end
			end
		end
	end
	-- The Visible choices, in Sides.
	M.Pick("Sides")
	local function Face(set)
		for _, face in ipairs(Bar.faces) do
			if face.layer == set then
				return face
			end
		end
	end
	MOCK.Triggers(false, false)
	Bar.Update(false)
	check(not Face("LT"):IsShown(), "While Held: the LT group hides with nothing held")
	check(Face(""):IsShown(), "While Nothing Is Held: the nothing-held group shows")
	check(Face("LTRT"):IsShown(), "While Not Held: the LT + RT group shows")
	check(Face("RT"):IsShown(), "Always: always")
	MOCK.Triggers(true, true)
	Bar.Update(false)
	check(not Face(""):IsShown(), "both held: the nothing-held group hides")
	check(not Face("LTRT"):IsShown(), "and the While Not Held LT + RT group")
	check(not Face("LT"):IsShown(), "LT + RT is a set of its own: LT's While Held group hides")
	MOCK.Triggers(true, false)
	Bar.Update(false)
	check(Face("LT"):IsShown(), "LT held: its group shows")
	MOCK.Triggers(false, false)
	Bar.Update(false)
	-- Split: a whatever-is-held group with a Double Tap set; the art never takes the mouse.
	M.Pick("Split")
	Settle()
	equal(#Bar.arts, 1, "the gryphon is drawn")
	check(not Bar.arts[1]:IsMouseEnabled(), "and never takes the mouse")
	equal(Bar.arts[1].texture.atlas, "UI-HUD-ActionBar-Gryphon-Left", "the gallery's picture")
	Near(Bar.extras.shouldersHolder:GetScale(), 0.8, "the shoulders sized as their piece says")
	MOCK.Triggers(true, false)
	Bar.Update(false)
	local shownSets = {}
	for _, face in ipairs(Bar.faces) do
		if face:IsShown() then
			shownSets[#shownSets + 1] = face.layer
		end
	end
	table.sort(shownSets)
	equal(table.concat(shownSets, ","), ",LT", "LT held: the left group on LT, the right one (not following LT) on nothing held")
	MOCK.Triggers(false, false)
	Bar.Update(false)
	for title in pairs(made) do
		M.Delete(title)
	end

	-- 6. Empty is a bar layout too (17 Dec, New Button Layout; it was refused before): no piece at all, or every
	-- button hidden, saves, picks and draws nothing, without an error.
	local hiddenAll = M.Validate({ pieces = { { kind = "group", id = 1, shows = "", buttons = {
		{ b = "up", hide = true }, { b = "down", hide = true }, { b = "dleft", hide = true }, { b = "dright", hide = true },
		{ b = "top", hide = true }, { b = "bottom", hide = true }, { b = "left", hide = true }, { b = "right", hide = true } } } } })
	check(hiddenAll ~= nil, "every button hidden: a bar layout")
	local pickWas = (M.Current())
	local okEmpty, emptyName = M.Save("Nothing Yet", { version = 1, pieces = {} })
	check(okEmpty and emptyName == "Nothing Yet", "an empty bar layout saves")
	local drawn = pcall(function()
		check(M.Pick("Nothing Yet"), "and is picked")
		Bar.Update(true)
		MOCK.Triggers(true, false)
		Bar.Update(false)
		MOCK.Triggers(false, false)
		Bar.Update(false)
	end)
	check(drawn, "an empty bar layout draws without an error")
	local slotShown = false
	for _, set in ipairs(M.SETS) do
		slotShown = slotShown or (Bar.bars[set] and Bar.bars[set]:IsShown() or false)
	end
	check(not slotShown, "an empty bar layout draws no group")
	local code = ns.BarKeep.Code("Nothing Yet")
	check(code ~= nil and ns.BarKeep.Read(code) ~= nil, "it shares and reads back")
	M.Pick(pickWas)
	M.Delete("Nothing Yet")

	-- 8. Twenty bad ones: each changes nothing and names its rule.
	local bad = {
		"not a table",
		{ pieces = "no" },
		{ version = 2, pieces = {} },
		{ pieces = { { kind = "spell", id = 1 } } },
		{ pieces = { { kind = "group", id = 1, shows = "LT2" } } },
		{ pieces = { { kind = "group", id = 1, shows = "held", follows = { LB = true } } } },
		{ pieces = { { kind = "group", id = 1, shown = "sometimes" } } },
		{ pieces = { { kind = "group", id = 1, start = "spiral" } } },
		{ pieces = { { kind = "group", id = 1, buttons = { { b = "lt" } } } } },
		{ pieces = { { kind = "group", id = 1, buttons = { { b = "top", shows = "XY" } } } } },
		{ pieces = { { kind = "group", id = 1, shape = "star" } } },
		{ pieces = { { kind = "group", id = 1 }, { kind = "group", id = 1 } } },
		{ pieces = { { kind = "group" } } },
		{ pieces = { { kind = "group", id = 1 }, { kind = "art", id = 2, art = "Interface\\AddOns\\Evil\\pic" } } },
		{ pieces = { { kind = "group", id = 1 }, { kind = "art", id = 2, art = "gryphon", order = "under" } } },
		{ pieces = { { kind = "group", id = 1 }, { kind = "extra", id = "globes" } } },
		{ pieces = { { kind = "group", id = 1 }, { kind = "extra", id = "shoulders" }, { kind = "extra", id = "shoulders" } } },
		{ pieces = { { kind = "group", id = 1, use = { "lt" } } } },
	}
	local many = { pieces = {} }
	for index = 1, 17 do
		many.pieces[index] = { kind = "group", id = index }
	end
	bad[#bad + 1] = many
	local tooMany = { pieces = {} }
	for index = 1, 13 do
		tooMany.pieces[index] = { kind = "group", id = index }
	end
	bad[#bad + 1] = tooMany
	local arty = { pieces = { { kind = "group", id = 1 } } }
	for index = 2, 26 do
		arty.pieces[index] = { kind = "art", id = index, art = "gryphon" }
	end
	bad[#bad + 1] = arty
	local savedBefore = Text(ns.db.barLayouts)
	local pickBefore = Text(ns.char.barLayout)
	for index, data in ipairs(bad) do
		local saved, why = M.Save("Bad " .. index, data)
		check(not saved, ("bad bar layout %d refused"):format(index))
		check(type(why) == "string" and #why > 5, ("bad bar layout %d names its rule (%s)"):format(index, tostring(why)))
	end
	equal(Text(ns.db.barLayouts), savedBefore, "the kept bar layouts are as they were")
	equal(Text(ns.char.barLayout), pickBefore, "and the pick")
	-- Clamped and cleaned, not refused: places, sizes, a name's text codes, fields it doesn't know.
	local clean = M.Validate({ pieces = { { kind = "group", id = 1, x = 99999, size = 40, name = "|cffff0000Heals|r", run = "evil()" } } })
	equal(clean.pieces[1].x, M.LIMITS.place[1], "a place far off the screen is pulled back")
	equal(clean.pieces[1].size, 2, "a size past 200% is 200%")
	equal(clean.pieces[1].name, "cffff0000Healsr", "a name's text codes are dropped")
	equal(clean.pieces[1].run, nil, "an unknown field is dropped")
	check(not M.Save("", { pieces = { { kind = "group", id = 1 } } }), "a bar layout needs a name")
	check(not M.Save(("x"):rep(40), { pieces = { { kind = "group", id = 1 } } }), "a name of 40 letters is too long")

	-- The 96-button test bar (/fpad bar test): drawn, every slot.
	Bar.Test(true)
	local slots = 0
	for _, face in ipairs(Bar.faces) do
		for _ in pairs(face.slots) do
			slots = slots + 1
		end
	end
	equal(slots, 96, "the test bar holds 96 buttons")
	Bar.Test(false)
	equal(#Bar.faces, 4, "and the picked bar is back")

	-- A bar layout wider than the screen shrinks as one and stays on it; on a big screen it is as sized.
	M.Pick("Row")
	ns.db.bar.scale = 1.4
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		Bar.Apply()
		Settle()
		for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ Bar.root }))) do
			check(false, ("Row at %dx%d, size 1.4: %s"):format(size[1], size[2], problem.text))
		end
	end
	MOCK.uiParentSize = { 3440, 1440 }
	Bar.Apply()
	Near(Bar.root:GetScale(), 1.4, "on a wide screen Row is as sized")
	ns.db.bar.scale = 1
	MOCK.uiParentSize = { 1920, 1080 }
	M.Reset()
	Bar.Apply()

	-- The contract's lists come from the add-on's own: the sets, the buttons.
	equal(#M.SETS, #ns.BIND_LAYERS, "every set of the add-on, and no other")
	equal(#M.BUTTONS, 12, "twelve buttons a group can hold: D-pad, face, L1, R1, L3, R3")
end

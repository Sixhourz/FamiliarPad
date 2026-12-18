-- The Bar Builder's part D (Core/BarLayouts.lua, UI/Bar.lua, UI/BarButtons.lua): Gryphon Row, Classic and
-- Cross Hotbar drawn from their pieces. A group that follows a Double Tap set (Cross Hotbar), Steady, the
-- buttons' pictures in the corner (Classic) or under (Gryphon Row), L1, R1, L3 and R3 as slots with their
-- name when empty, the keyboard bar's frame in nine parts, a gryphon flipped from its own place in its file
-- (docs/facts/look.md), the held buttons' plaque, the Menu Buttons and Bag Buttons that open the game's
-- windows by clicking the game's own buttons, and the settings a bar layout holds (Double Tap, Experience
-- Bar): turned on when picked, given back after, never forced again over the player's own change, and
-- switched with a spec that has a bar layout of its own.

function BeforeLoad()
	MOCK.geometry = true
	-- (The game's atlas table for the gryphon, Forever's atlas list, AtlasInfo.lua.)
	-- (Forever's own: interface/hud/uiactionbarc60, file 7948328, 240 by 140.)
	MOCK.atlasInfo["UI-HUD-ActionBar-Gryphon-Left"] = { file = 7948328, width = 240, height = 140,
		leftTexCoord = 0.001953125, rightTexCoord = 0.470703125, topTexCoord = 0.001953125, bottomTexCoord = 0.275390625 }
	MOCK.spells[20154] = { "Seal of Righteousness", 135960 }
end

local function Settle()
	MOCK.Flush()
	MOCK.ResolveLayout()
end

local function Centre(frame)
	return frame:GetLeft() + frame:GetWidth() / 2, frame:GetBottom() + frame:GetHeight() / 2
end

-- (In game, 17 Dec: switching Gryphon Row to Classic broke the left gryphon, its frame handed on from another
-- picture. Each gryphon: its own frame, its file and its own corners, unflipped on the left.)
local function GryphonsWhole(Bar, when)
	local info = C_Texture.GetAtlasInfo("UI-HUD-ActionBar-Gryphon-Left")
	local seen = 0
	for _, art in ipairs(Bar.arts) do
		if art.piece.art == "gryphon" and art:IsShown() then
			seen = seen + 1
			local l, r, t, b = art.texture:GetTexCoord()
			local wantL, wantR = info.leftTexCoord, info.rightTexCoord
			if art.piece.flip then wantL, wantR = wantR, wantL end
			check(art.key == "gryphon" and art.texture:GetTexture() == info.file and l == wantL and r == wantR
				and t == info.topTexCoord and b == info.bottomTexCoord and not art.texture.atlasCutLost
				and art.texture:IsShown() and not (art.parts and next(art.parts)),
				("%s: the %s gryphon whole"):format(when, art.piece.flip and "right" or "left"))
		end
	end
	equal(seen, 2, when .. ": two gryphons")
end

local function Count(map)
	local n = 0
	for _ in pairs(map) do
		n = n + 1
	end
	return n
end

function Run(ns)
	local UI, Bar, M = ns.UI, ns.UI.Bar, ns.BarLayouts
	MOCK.uiParentSize = { 1920, 1080 }
	local function Use(name)
		M.Pick(name)
		Bar.Apply()
		MOCK.Triggers(false, false)
		Bar.Update(false)
		Settle()
	end

	-- 1. Gryphon Row: one group that follows what is held, eight square buttons, Steady, pictures under.
	Use("Gryphon Row")
	equal((M.Current()), "Gryphon Row", "Gryphon Row picked")
	equal(#Bar.faces, 4, "one group, a face for nothing held and each set it follows")
	local face = Bar.bars[""]
	equal(Count(face.slots), 8, "eight buttons")
	for _, slot in pairs(face.slots) do
		check(slot.square, "square: " .. slot.spot)
		check(slot.under and slot.under:IsShown(), "its picture under it: " .. slot.spot)
		check(not slot.prompt:IsShown(), "no corner picture as well: " .. slot.spot)
	end
	local restWide = face.slots.top:GetWidth()
	MOCK.Triggers(true, false)
	Bar.Update(false)
	Settle()
	check(Bar.bars.LT:IsShown() and not Bar.bars[""]:IsShown(), "{lt} held: the group shows {lt}")
	equal(Bar.bars.LT.slots.top:GetWidth(), restWide, "Steady: the buttons keep their rest size while held")
	equal(Bar.bars.LT.state, "rest", "and their rest places")
	check(Bar.bars.LT.focus:IsShown(), "the held glow still shows")
	local lit = {}
	for _, glyph in ipairs(Bar.extras.plaque) do
		lit[glyph.spot] = glyph.state
	end
	equal(lit.lt, "focus", "the plaque lights {lt} while it is held")
	equal(lit.rt, "normal", "and not {rt}")
	check(Bar.extras.plaqueHolder:IsShown(), "the plaque shows")
	check(not Bar.extras.shouldersHolder:IsShown(), "the shoulders' pictures give way to it")
	MOCK.Triggers(false, false)
	Bar.Update(false)
	-- The art: one frame in nine parts, a divider in front, a gryphon at each end, the right one flipped.
	equal(#Bar.arts, 4, "four art pieces")
	local frames, gryphons = 0, {}
	for _, art in ipairs(Bar.arts) do
		check(art:IsShown(), "after the bar's update, the art still shows: " .. art.piece.art)
		if art.piece.art == "diamondframe" then
			frames = frames + 1
			equal(Count(art.parts or {}), 9, "a frame of nine parts")
			check(not art.texture:IsShown(), "and no single picture")
			check(art.parts.topLeft:IsShown() and art.parts.center:IsShown(), "corners and middle drawn")
			equal(art.parts.topLeft:GetAtlas(), "UI-Frame-DiamondMetal-CornerTopLeft", "the Diamond Frame's corner (17 Dec)")
		elseif art.piece.art == "gryphon" then
			gryphons[#gryphons + 1] = art
		end
	end
	equal(frames, 1, "one frame round the buttons and their pictures")
	equal(#gryphons, 2, "two gryphons")
	local flipped = gryphons[1].piece.flip and gryphons[1] or gryphons[2]
	local plain = flipped == gryphons[1] and gryphons[2] or gryphons[1]
	check(flipped.piece.flip and not plain.piece.flip, "one flipped")
	-- (Twin: SetTexCoord after SetAtlas cuts from the whole file; a flip is cut from the atlas's place.)
	check(not flipped.texture.atlasCutLost, "the flipped gryphon keeps its cut of the file (not the whole sheet)")
	local left, right = flipped.texture:GetTexCoord()
	local info = C_Texture.GetAtlasInfo("UI-HUD-ActionBar-Gryphon-Left")
	equal(left, info.rightTexCoord, "flipped: its left edge is the atlas's right")
	equal(right, info.leftTexCoord, "and its right edge the atlas's left")
	local l2, r2, t2, b2 = plain.texture:GetTexCoord()
	check(plain.texture:GetTexture() == info.file and l2 == info.leftTexCoord and r2 == info.rightTexCoord
		and t2 == info.topTexCoord and b2 == info.bottomTexCoord, "the other is its own cut of the file, unflipped")
	local gx = Centre(flipped)
	local px = Centre(plain)
	check(gx > px, "the flipped one at the right end")
	-- (The in-game test, 17 Dec: the gryphons looked squashed, and the bar's box was twice its height.)
	local ratio = plain:GetWidth() / plain:GetHeight()
	check(math.abs(ratio - 240 / 140) < 0.02, ("a gryphon keeps Forever's 240 by 140 shape (%.2f)"):format(ratio))
	-- (In game, 17 Dec: a gap between each gryphon and the frame. The picture's body ends 23% short of its
	-- inner side, file 7948328: the body must meet the frame's end, overlapping it a little.)
	local frameLeft = math.huge
	for _, art in ipairs(Bar.arts) do
		if art.piece.art == "diamondframe" then
			frameLeft = math.min(frameLeft, art:GetLeft())
		end
	end
	local body = plain:GetRight() - 0.23 * plain:GetWidth()
	check(body >= frameLeft and body <= frameLeft + 15, ("the gryphon's body meets the frame's end (%.0f past it)"):format(body - frameLeft))
	-- (The author's picture, 17 Dec: the gryphons went under the spells. Each in front of the frame's end, its
	-- head over the frame's top, never over a button; the pictures under the buttons inside the frame; the
	-- plaque a tab on the frame's top over the face four; the divider with its caps; the experience bar along
	-- the bottom.)
	local frameArt, divider
	for _, art in ipairs(Bar.arts) do
		frameArt = art.piece.art == "diamondframe" and art or frameArt
		divider = art.piece.art == "divider" and art or divider
	end
	local face = Bar.faces[1] and Bar.bars[""] or nil
	local slotsTop, slotsLeft, slotsRight = -math.huge, math.huge, -math.huge
	-- (Edges on the screen: a frame's own are in its own scale.)
	local function Edges(f)
		local k = f:GetEffectiveScale() / Bar.root:GetEffectiveScale()
		return f:GetLeft() * k, f:GetRight() * k, f:GetTop() * k, f:GetBottom() * k
	end
	local _, _, _, frameBottom = Edges(frameArt)
	local picturesBottom = math.huge
	for _, slot in pairs(Bar.bars[""].slots) do
		local l, r, t, b = Edges(slot)
		slotsTop = math.max(slotsTop, t)
		slotsLeft, slotsRight = math.min(slotsLeft, l), math.max(slotsRight, r)
		local _, _, ut, ub = Edges(slot.under)
		picturesBottom = math.min(picturesBottom, ub)
		-- (18 Dec, the author's picture: the frame round the buttons alone, each in the keyboard bar's slot; a
		-- frame round the pictures too cut them off.)
		check(ut < frameBottom - 2 and ut < b,
			("a button's picture under the frame, clear of it: %s (%.0f..%.0f, slot bottom %.0f, frame bottom %.0f)"):format(slot.spot, ub, ut, b, frameBottom))
		equal(slot.art:GetAtlas(), "UI-HUD-ActionBar-IconFrame-Slot", "each button in the keyboard bar's slot: " .. slot.spot)
		check(b > frameBottom and t < select(3, Edges(frameArt)), "each button inside the frame: " .. slot.spot)
	end
	for _, g in ipairs(gryphons) do
		check(g:GetFrameLevel() > Bar.bars[""]:GetFrameLevel(), "a gryphon in front of the buttons")
		local head = g:GetTop() - 40 / 140 * g:GetHeight() -- (the head's lowest row, file 7948328)
		local inner = g.piece.flip and g:GetLeft() or g:GetRight()
		local over = g.piece.flip and inner < slotsRight or not g.piece.flip and inner > slotsLeft
		check(not over or head >= slotsTop, ("a gryphon's head clears the buttons (%.0f over their top)"):format(head - slotsTop))
		check(math.abs(g:GetBottom() * g:GetEffectiveScale() / Bar.root:GetEffectiveScale() - picturesBottom) < 4,
			("its feet level with the pictures' bottom (%.0f, %.0f)"):format(g:GetBottom(), picturesBottom))
	end
	local plaque = Bar.extras.plaqueHolder
	local px2 = Centre(plaque)
	check(px2 > Centre(frameArt) + 60, "the plaque over the face four")
	check(plaque:GetBottom() < frameArt:GetTop() and plaque:GetTop() > frameArt:GetTop(), "on the frame's top, a tab")
	-- (The right gryphon's head reaches in over the frame's top: the tab stays clear of it.)
	local right = gryphons[1].piece.flip and gryphons[1] or gryphons[2]
	local headIn = right:GetLeft() + (1 - 0.97) * right:GetWidth()
	check(plaque:GetRight() < headIn, ("the tab clear of the right gryphon's head (%.0f apart)"):format(headIn - plaque:GetRight()))
	check(divider.caps and divider.caps.top:GetAtlas() == "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeTop"
		and divider.caps.bottom:GetAtlas() == "UI-HUD-ActionBar-Frame-Divider-ThreeSlice-EdgeBottom", "the divider with the game's caps")
	equal(ns.db.progress.show, "padline", "FamiliarPad's experience bar, as the player has it")
	local PB0 = ns.UI.ProgressBars
	PB0.Apply()
	check(PB0.OnBar() ~= nil and PB0.Thin() and PB0.Frame():GetTop() <= frameArt:GetBottom() + 1, "along the bar's bottom, the game's thin keyboard bar")
	check(PB0.Frame():GetWidth() > frameArt:GetWidth(), "as wide as the gryphons reach")
	local top, bottom = -math.huge, math.huge
	for _, art in ipairs(Bar.arts) do
		top, bottom = math.max(top, art:GetTop()), math.min(bottom, art:GetBottom())
	end
	bottom = math.min(bottom, Bar.extras.experienceHolder:GetBottom())
	top = math.max(top, Bar.extras.plaqueHolder:GetTop())
	check(Bar.root:GetTop() - top < 30 and bottom - Bar.root:GetBottom() < 30,
		("the box hugs what it draws: %.0f over, %.0f under"):format(Bar.root:GetTop() - top, bottom - Bar.root:GetBottom()))

	-- (In game, 18 Dec: Gryphon Row's D-pad Left now and then stayed smaller: pressed, its release never
	-- came, so the slot kept the pressed look. A button up on the pad, past Press Time, is let go.)
	local realIndex = C_GamePad.ButtonBindingToIndex
	C_GamePad.ButtonBindingToIndex = function(key) return key == "PADDLEFT" and 12 or realIndex(key) end
	MOCK.padState = { buttons = {} }
	MOCK.padState.buttons[13] = true
	local dleft = Bar.bars[""].slots.dleft
	local restW = dleft:GetWidth()
	Bar.Press("", "dleft", true)
	check(dleft.pressed, "D-pad Left pressed: the pressed look")
	MOCK.Advance(0.5)
	check(dleft.pressed, "held on the pad: still pressed")
	MOCK.padState.buttons[13] = false -- (up on the pad; the release never comes)
	MOCK.Advance(0.5)
	check(not dleft.pressed and math.abs(dleft:GetWidth() - restW) < 0.5, "up on the pad, its release lost: let go, its size back")
	C_GamePad.ButtonBindingToIndex = realIndex
	MOCK.padState = nil

	-- 2. Classic: three rows of twelve, the button's picture in each corner. (17 Dec: a player who had the game's
	-- own experience bar keeps it; Classic only offers FamiliarPad's a spot between its rows.)
	ns.db.progress.show = "game"
	Use("Classic")
	equal(ns.db.progress.show, "game", "Classic leaves Experience Bar › Show as the player has it")
	equal(#M.Held(), 0, "and holds nothing")
	ns.db.progress.show = "padline"
	ns.UI.ProgressBars.Apply()
	equal(#Bar.faces, 4, "three groups: nothing held (and {lt} + {rt}), {lt}, {rt}")
	local caps = 0
	for _, art in ipairs(Bar.arts) do
		caps = caps + (art.piece.art == "gryphon" and art:IsShown() and 1 or 0)
	end
	equal(caps, 2, "a gryphon at each end, as the game's keyboard bar")
	GryphonsWhole(Bar, "Gryphon Row, then Classic")
	Use("Gryphon Row")
	GryphonsWhole(Bar, "and back to Gryphon Row")
	Use("Classic")
	local bottom = Bar.bars[""]
	equal(Count(bottom.slots), 12, "twelve buttons in a row")
	for _, spot in ipairs({ "lb", "rb", "l3", "r3" }) do
		local slot = bottom.slots[spot]
		check(slot ~= nil, "a slot for " .. spot)
		check(slot.prompt:IsShown(), "its picture in its corner at rest: " .. spot)
	end
	-- (Each shows what it does: a bound action, else the game's own (L3: Auto Run), else its name alone.)
	check(bottom.slots.l3.action and bottom.slots.l3.action.kind == "game" and bottom.slots.l3.icon:IsShown(),
		"L3 with nothing bound: the game's own Auto Run")
	local named = 0
	for _, spot in ipairs({ "lb", "rb", "l3", "r3" }) do
		local slot = Bar.bars.LT.slots[spot]
		if slot.action == nil then
			named = named + 1
			equal(slot.label:GetText(), ns.SpotName(spot), "with nothing on it, the button's name alone: " .. spot)
		end
	end
	check(named > 0, "and one with nothing at all ({lt} row) shows its name")
	ns.SetBind("", "r3", "combat", { kind = "spell", id = 20154 })
	Bar.Refresh()
	equal(bottom.slots.r3.label:GetText(), "", "a bound R3 slot shows its action, no name")
	check(bottom.slots.r3.icon:IsShown(), "with its picture")
	ns.SetBind("", "r3", "combat", nil)
	Bar.Refresh()
	-- Rows side by side and stacked.
	local bx, by = Centre(Bar.bars[""])
	local lx, ly = Centre(Bar.bars.LT)
	local rx, ry = Centre(Bar.bars.RT)
	check(ly > by and ry > by, "{lt} and {rt} rows above the bottom one")
	check(rx > lx, "{rt} right of {lt}")
	-- (In game, 17 Dec: Classic must copy the game's keyboard bars piece for piece. Forever's own numbers
	-- (camelot files): buttons 45, 2 apart; bars 2 and 3 22 and 606 from the main bar's left, 70 over its
	-- bottom; the experience bar 1192 by 17, 49 over it.)
	local function At(f)
		local k = f:GetEffectiveScale() / Bar.root:GetEffectiveScale()
		return f:GetLeft() * k, f:GetRight() * k, f:GetTop() * k, f:GetBottom() * k
	end
	local xs, bl, bb = {}, nil, nil
	for _, spot in ipairs({ "left", "top", "bottom", "right", "dleft", "up", "down", "dright", "lb", "rb", "l3", "r3" }) do
		local l, r, _, b = At(bottom.slots[spot])
		xs[#xs + 1] = l
		bl, bb = bl or l, b
		check(math.abs(r - l - 45) < 0.5, "a button 45 wide, as the game's: " .. spot)
	end
	local even = true
	for index = 2, #xs do
		even = even and math.abs(xs[index] - xs[index - 1] - 47) < 0.5
	end
	check(even, "Classic: a button every 47 along the row (2 apart), in the game's order")
	local l2, _, _, b2 = At(Bar.bars.LT.slots.left)
	local l3 = At(Bar.bars.RT.slots.left)
	check(math.abs(l2 - bl - 22) < 0.5 and math.abs(l3 - bl - 606) < 0.5 and math.abs(b2 - bb - 70) < 0.5,
		("bars 2 and 3 where the game puts them: %.0f, %.0f in, %.0f up"):format(l2 - bl, l3 - bl, b2 - bb))
	-- (In game, 17 Dec: empty slots looked transparent beside others. Every slot the keyboard bar's own slot,
	-- shown empty too.)
	local same = true
	for _, bar in ipairs({ Bar.bars[""], Bar.bars.LT, Bar.bars.RT }) do
		for _, slot in pairs(bar.slots) do
			same = same and slot.art:GetAtlas() == "UI-HUD-ActionBar-IconFrame-Slot" and slot:IsShown()
		end
	end
	check(same, "every Classic slot: the keyboard bar's own empty slot, shown")
	-- FamiliarPad's experience bar full width between the rows (the author's pick, 17 Dec).
	local PB = ns.UI.ProgressBars
	PB.Apply()
	local xp = PB.Frame()
	-- The end caps: 95 high as the game's, in front, 30 in from the main bar's left and the bags' right.
	for _, art in ipairs(Bar.arts) do
		if art.piece.art == "gryphon" then
			local gl, gr, gt, gb = At(art)
			check(math.abs(gt - gb - 95) < 0.5 and art:GetFrameLevel() > Bar.bars[""]:GetFrameLevel(), "an end cap 95 high, in front")
			if not art.piece.flip then
				check(math.abs(gl + 154 / 2 + (gr - gl) / 2 - 30 - bl - 154 / 2) < 0.5 or math.abs((gl + gr) / 2 - (bl + 30 - 77)) < 0.5,
					"the left cap's middle where the game's is: 30 in from the main bar's left, 154 wide")
			end
		end
	end
	check(PB.OnBar() ~= nil and PB.Thin(), "Classic: the experience bar on its place, thin as the game's")
	local xl, xr, xt, xb = At(xp)
	check(math.abs(xl - bl) < 0.5 and math.abs(xr - xl - 1192) < 0.5 and math.abs(xt - xb - 17) < 0.5
		and math.abs(xb - bb - 49) < 0.5, ("the game's 1192 by 17, from the main bar's left, 49 up (%.0f, %.0f by %.0f, %.0f up)"):format(
		xl - bl, xr - xl, xt - xb, xb - bb))
	check(not xp.medal:IsShown(), "thin: no level plate")
	-- (In game, 17 Dec: "the experience bar isn't the classic one". Thin, it is the game's own keyboard bar's
	-- look, Forever's "-Camelot" atlases.)
	check(xp.classic and xp.classic:IsShown() and xp.classic.back:GetAtlas() == "UI-HUD-ExperienceBar-Background-Camelot"
		and xp.classic.edge:GetAtlas() == "UI-HUD-ExperienceBar-Frame-Camelot", "thin: the game's keyboard experience bar")
	-- (The author, 18 Dec: L2 and R2 centred over their top rows.)
	for set, spot in pairs({ LT = "lt", RT = "rt" }) do
		local row = Bar.bars[set]
		local trigger = row.triggers[1]
		check(trigger and trigger:IsShown() and trigger.spot == spot, "a picture of " .. spot .. " with its row")
		local tl, tr, _, tb = At(trigger)
		local rl, rr, rt = At(row.slots.left)
		local _, r12 = At(row.slots.r3)
		check(tb > rt and math.abs((tl + tr) / 2 - (rl + r12) / 2) < 0.5, spot .. ": centred over its row")
	end
	-- (In game, 17 Dec: Classic couldn't go to the screen's bottom, its box reaching past its lowest piece.)
	local lowest = math.huge
	for _, art in ipairs(Bar.arts) do
		local _, _, _, ab = At(art)
		lowest = math.min(lowest, ab)
	end
	local _, _, _, rootBottom = At(Bar.root)
	check(lowest - rootBottom < 3, ("Classic's box ends at its lowest piece (%.0f under it)"):format(lowest - rootBottom))
	-- Menu Buttons and Bag Buttons: the game's own buttons, clicked.
	local clicked = {}
	local micro = CreateFrame("Button", "CollectionsMicroButton", UIParent)
	micro:SetSize(24, 34)
	micro:SetScript("OnClick", function() clicked.collections = (clicked.collections or 0) + 1 end)
	local backpack = CreateFrame("Button", "MainMenuBarBackpackButton", UIParent)
	backpack:SetScript("OnClick", function() clicked.backpack = (clicked.backpack or 0) + 1 end)
	Bar.Place()
	Settle()
	local buttons = UI.BarButtons.made
	equal(#buttons.menu, 14, "a menu button for each of Forever's micro buttons")
	equal(#buttons.bags, 7, "the keyring, the reagent bag, four bags and the backpack")
	equal(buttons.bags[7].key, "MainMenuBarBackpackButton", "the backpack at the end, as the game's bag bar")
	local collections, bag
	for _, button in ipairs(buttons.menu) do
		if button.key == "CollectionsMicroButton" then
			collections = button
		end
	end
	bag = UI.BarButtons.Backpack()
	check(collections:IsShown(), "Collections shows: the game has its button")
	check(bag:IsShown(), "the backpack shows")
	check(not buttons.bags[2]:IsShown(), "a bag slot the game lacks stays hidden")
	equal(collections:GetName(), nil, "no global name")
	local holder = Bar.extras.menuHolder
	local cx = Centre(collections)
	check(cx >= holder:GetLeft() and cx <= holder:GetRight(), "Collections sits over the bar's menu place")
	local bx2 = Centre(bag)
	check(bx2 >= Bar.extras.bagsHolder:GetLeft() and bx2 <= Bar.extras.bagsHolder:GetRight(), "the backpack sits over the bags' place")
	collections:Click("LeftButton")
	equal(clicked.collections, 1, "a click opens Collections: the game's own button clicked")
	bag:Click("LeftButton")
	equal(clicked.backpack, 1, "a click on the backpack clicks the game's")
	contains(bag.count:GetText(), "(", "the backpack shows its free slots")
	-- Bar › Show other than Always: the buttons go and come with the bar in a fight too.
	for _, when in ipairs({ "idle", "combat" }) do
		ns.db.bar.when = when
		Bar.Apply()
		MOCK.Flush()
		equal(collections:IsVisible(), Bar.root:IsShown(), when .. ": out of a fight, the menu buttons as the bar")
		MOCK.EnterCombat()
		MOCK.Flush()
		check(Bar.root:IsShown() == (when == "combat"), when .. ": in a fight the bar " .. (when == "combat" and "shows" or "goes"))
		equal(collections:IsVisible(), Bar.root:IsShown(), when .. ": in a fight, the menu buttons with it")
		equal(bag:IsVisible(), Bar.root:IsShown(), when .. ": and the bag buttons")
		MOCK.LeaveCombat()
		MOCK.Flush()
		equal(collections:IsVisible(), Bar.root:IsShown(), when .. ": after the fight, as the bar again")
	end
	ns.db.bar.when = "always"
	Bar.Apply()
	MOCK.Flush()
	-- In a fight: moved after it, never in it.
	MOCK.EnterCombat()
	M.Pick("Cross")
	Bar.Apply()
	check(collections:IsShown(), "Cross picked in a fight: the menu buttons wait for its end")
	MOCK.LeaveCombat()
	MOCK.Flush()
	check(not collections:IsShown() and not bag:IsShown(), "after the fight: gone with Cross")
	equal(ns.db.progress.show, "padline", "another pick: the Experience Bar as the player has it")
	_G.CollectionsMicroButton, _G.MainMenuBarBackpackButton = nil, nil -- (the stand-ins for the game's)

	-- 3. Cross Hotbar: {lt} and {rt} each follow their Double Tap set, so Double Tap turns on.
	ns.SetDoubleTap("LT", false)
	ns.SetDoubleTap("RT", false)
	MOCK.Flush()
	-- (Picked as a fight starts, as Customize Bar's close does: Double Tap's binds wait for its end.)
	MOCK.EnterCombat()
	local blocked = MOCK.blocked
	M.Pick("Cross Hotbar")
	Bar.Apply()
	equal(MOCK.blocked, blocked, "Cross Hotbar picked in a fight: nothing blocked")
	check(ns.DoubleTapOn("LT"), "Double Tap {lt} on at once, its binds after the fight")
	MOCK.LeaveCombat()
	MOCK.Flush()
	Use("Cross Hotbar")
	check(ns.DoubleTapOn("LT") and ns.DoubleTapOn("RT"), "Cross Hotbar turns Double Tap {lt} and {rt} on")
	check(Bar.bars.LTLT ~= nil and Bar.bars.LTLT.group.id == 1, "the {lt} group has a face for {lt} {lt}")
	check(Bar.bars[""]:IsShown(), "nothing held: the middle group shows")
	equal(Bar.bars[""]:GetScale(), 0.8, "small")
	check(not Bar.bars.LTRT:IsShown(), "{lt} + {rt} hidden while not held")
	MOCK.Triggers(true, true)
	Bar.Update(false)
	check(Bar.bars.LTRT:IsShown() and not Bar.bars[""]:IsShown(), "{lt} + {rt} held: it takes the middle")
	Settle()
	local function Edges(face)
		local l, r = math.huge, -math.huge
		for _, slot in pairs(face.slots) do
			l, r = math.min(l, slot:GetLeft()), math.max(r, slot:GetRight())
		end
		return l, r
	end
	local _, ltRight = Edges(Bar.bars.LT)
	local midLeft, midRight = Edges(Bar.bars.LTRT)
	local rtLeft = Edges(Bar.bars.RT)
	check(ltRight < midLeft and midRight < rtLeft, "{lt} + {rt} held in the middle overlaps neither side")
	check(Bar.bars.LTRT:GetFrameLevel() > Bar.bars.LT:GetFrameLevel(), "and draws over them")
	MOCK.Triggers(true, false)
	Bar.DoubleTap("LTLT")
	check(Bar.bars.LTLT:IsShown() and not Bar.bars.LT:IsShown(), "{lt} {lt} held: the {lt} group shows it")
	check(Bar.bars.RT:IsShown(), "{rt} stays")
	local trigger = Bar.bars.LTLT.triggers[1]
	check(trigger and trigger.twin:IsShown(), "its trigger's picture twice")
	equal(Bar.SlotOf("LTLT", "top"), Bar.bars.LTLT.slots.top, "Quick Bind finds {lt} {lt}'s own slot")
	Bar.DoubleTap(nil)
	MOCK.Triggers(false, false)
	Bar.Update(false)
	check(Bar.bars.LT:IsShown() and not Bar.bars.LTLT:IsShown(), "let go: {lt} again")
	-- The player turns Double Tap {rt} off by hand: never forced on again while Cross Hotbar stays.
	ns.SetDoubleTap("RT", false)
	MOCK.Flush()
	M.SpecChanged()
	Bar.Apply()
	check(not ns.DoubleTapOn("RT"), "the player's own change stands")
	M.Pick("Cross")
	check(not ns.DoubleTapOn("LT"), "another pick: Double Tap {lt} given back off")
	check(not ns.DoubleTapOn("RT"), "and {rt} left as the player set it")

	-- (17 Dec: no bar layout holds the experience bar. The Game's Bars chosen on Classic stays over a login, a
	-- pick of another and Classic again.)
	M.Pick("Classic")
	ns.db.progress.show = "game"
	M.SpecChanged()
	M.Pick("Gryphon Row")
	M.Pick("Classic")
	M.SpecChanged()
	MOCK.Flush()
	equal(ns.db.progress.show, "game", "The Game's Bars on Classic sticks: no pick changes it back")
	ns.db.progress.show = "padline"
	M.Pick("Cross")
	ns.db.progress.show = "game"
	M.Pick("Cross")

	-- 4. A spec with its own bar layout: switching specs gives back the one's settings and turns on the other's.
	ns.SetDoubleTap("LT", false)
	MOCK.Flush()
	M.Pick("Cross")
	M.SetUsedBy("spec", 1)
	M.Pick("Cross Hotbar", 1)
	check(ns.DoubleTapOn("LT"), "spec 1 uses Cross Hotbar: Double Tap {lt} on")
	MOCK.talentGroup = 2
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
	MOCK.Flush()
	equal((M.Current()), "Cross", "spec 2: Cross")
	check(not ns.DoubleTapOn("LT"), "switching to it gives Double Tap {lt} back")
	MOCK.talentGroup = 1
	MOCK.Fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
	MOCK.Flush()
	check(ns.DoubleTapOn("LT"), "and back to spec 1: Cross Hotbar's again")
	M.SetUsedBy("all", 1)
	M.Reset()
	MOCK.Flush()
	check(not ns.DoubleTapOn("LT"), "reset: Cross, nothing held, the player's own back")
	ns.db.progress.show = "padline"

	-- 5b. (In game, 17 Dec: in Customize Bar the whole bar shrank as one piece was moved far out.) The fit
	-- goes by what is drawn, end to end, not by a box round the middle; and it holds still while the builder
	-- is open.
	local far = M.Copy("Cross", "Far Piece")
	local copy = M.Get(far)
	local one = { version = 1, from = "cross", pieces = { copy.pieces[1] } }
	one.pieces[1].x, one.pieces[1].y = 0, 0
	local up = { version = 1, from = "cross", pieces = { copy.pieces[1], { kind = "art", id = 9, art = "diamondframe", x = 0, y = 300, w = 300, h = 20 } } }
	local tall = Bar.View(up).size
	check(tall.span[2] < tall[2] * 0.65, ("a piece moved far up counts once (%.0f drawn, %.0f round the middle)"):format(tall.span[2], tall[2]))
	local realOpen = ns.ScreenIsOpen
	local open = true
	ns.ScreenIsOpen = function(name) return name == "Customize Bar" and open or realOpen(name) end
	local before = Bar.ScreenFit(Bar.View(one), 1)
	local higher = { version = 1, from = "cross", pieces = { copy.pieces[1], { kind = "art", id = 9, art = "diamondframe", x = 0, y = 900, w = 300, h = 20 } } }
	equal(Bar.ScreenFit(Bar.View(higher), 1), before, "in Customize Bar: moving a piece far out keeps the bar's size")
	open = false
	check(Bar.ScreenFit(Bar.View(higher), 1) < before, "once it closes, a bar taller than the screen is fitted")
	ns.ScreenIsOpen = realOpen
	M.Delete(far)

	-- 6. The build review's findings.
	-- (Quick Bind on Cross Hotbar: the two groups in the middle never show together.)
	Use("Cross Hotbar")
	Bar.Quick("")
	check(Bar.bars[""]:IsShown() and not Bar.bars.LTRT:IsShown(), "Quick Bind, nothing held: only the small middle group")
	Bar.Quick("LTRT")
	check(Bar.bars.LTRT:IsShown() and not Bar.bars[""]:IsShown(), "Quick Bind, {lt} + {rt}: only its group in the middle")
	check(Bar.bars.LT:IsShown() and Bar.bars.RT:IsShown(), "{lt} and {rt} stay")
	Bar.Quick(nil)
	-- (Holds are account-wide, as the settings: each character's need settled at its login.)
	local realKey, charA = ns.CharacterKey, ns.char
	local charB = {} -- (another character: A's saved settings but its own bar layout pick)
	for key, value in pairs(charA) do
		charB[key] = value
	end
	charB.barLayout = { all = "Cross" }
	local function As(key, char)
		ns.CharacterKey = function() return key end
		ns.char = char
		M.SpecChanged() -- (as at that character's login)
		MOCK.Flush()
	end
	check(ns.DoubleTapOn("LT"), "A on Cross Hotbar: Double Tap {lt} on")
	As("B-Realm", charB)
	check(not ns.DoubleTapOn("LT"), "B logs in on Cross: Double Tap {lt} given back for B")
	equal(#M.Held(), 0, "and B's bar layout holds nothing")
	As(realKey(), charA)
	check(ns.DoubleTapOn("LT"), "A logs in again: on again for A")
	equal(M.Held()[1], "doubleTapLT", "and A's row says so")
	-- (A turned Double Tap {rt} off by hand: B's login and A's again leave it off, until A picks again.)
	ns.SetDoubleTap("RT", false)
	MOCK.Flush()
	As("B-Realm", charB)
	As(realKey(), charA)
	check(not ns.DoubleTapOn("RT"), "A's own change stands across B's login and A's")
	M.Pick("Cross Hotbar")
	MOCK.Flush()
	check(ns.DoubleTapOn("RT"), "A picks Cross Hotbar again: on again")
	-- (Used By switching the layout in use: its settings switch with it.)
	M.SetUsedBy("spec")
	M.Pick("Cross Hotbar") -- (this spec's own)
	charA.barLayout.all = "Cross" -- (every other spec's, as kept)
	check(ns.DoubleTapOn("LT"), "this spec on Cross Hotbar: Double Tap {lt} on")
	M.SetUsedBy("all")
	MOCK.Flush()
	equal((M.Current()), "Cross", "Used By back to every spec: Cross")
	check(not ns.DoubleTapOn("LT"), "and Double Tap {lt} given back at once")
	-- (A rename on another character: this one's pick follows at its login.)
	M.Save("Mine", M.Get("Row"))
	M.Pick("Mine")
	As("B-Realm", charB)
	equal((M.Rename("Mine", "Yours")), true, "B renames it")
	As(realKey(), charA)
	equal((M.Current()), "Yours", "A's pick follows the rename")
	equal(charA.barLayout.all or ns.db.barLayoutPick, "Yours", "and is kept under the new name (the account's pick, as A shares: Core/Shared.lua)")
	M.Delete("Yours")
	ns.CharacterKey = realKey
	-- (Copy with a name too long for "(Custom)": "Custom N", the first one free; nothing replaced.)
	local long = ("L"):rep(30)
	M.Save(long, M.Get("Row"))
	M.Save("Custom 1", M.Get("Compact"))
	M.Save("Custom 2", M.Get("Compact"))
	local copied = M.Copy(long)
	equal(copied, "Custom 3", "a long name's copy: the first free Custom N")
	equal(M.Get("Custom 2").from, "compact", "Custom 2 left as it was")
	M.Delete(long)
	M.Delete("Custom 1")
	M.Delete("Custom 2")
	M.Delete("Custom 3")
	-- (A group of a shoulder set, While Held, shows while that shoulder is down.)
	Bar.testing = { version = 1, pieces = {
		{ kind = "group", id = 1, shows = "", shown = "always", x = 0, y = 0 },
		{ kind = "group", id = 2, shows = "LB", shown = "held", x = 0, y = 80 },
	} }
	Bar.Place()
	Bar.Update(false)
	check(not Bar.bars.LB:IsShown(), "{lb} group While Held: hidden at rest")
	Bar.Press("", "lb", true)
	check(Bar.bars.LB:IsShown(), "{lb} down: it shows")
	Bar.Press("", "lb", false)
	MOCK.Advance(0.1)
	check(not Bar.bars.LB:IsShown(), "{lb} up: gone")
	-- (Art While Held {lb}: by the same rule.)
	Bar.testing = { version = 1, pieces = {
		{ kind = "group", id = 1, shows = "", shown = "always", x = 0, y = 0 },
		{ kind = "art", id = 2, art = "gryphon", shown = "held", shows = "LB", x = 0, y = 80 },
	} }
	Bar.Place()
	Bar.Update(false)
	check(not Bar.arts[1]:IsShown(), "art While Held {lb}: hidden at rest")
	Bar.Press("", "lb", true)
	check(Bar.arts[1]:IsShown(), "{lb} down: the art shows")
	Bar.Press("", "lb", false)
	MOCK.Advance(0.1)
	Bar.testing = nil
	M.Reset()
	Bar.Apply()

	-- 5. Every ready-made bar layout fits each screen (the layout rule), with every button in its box.
	for _, size in ipairs({ { 1280, 800 }, { 1920, 1080 }, { 3440, 1440 } }) do
		MOCK.uiParentSize = size
		for _, name in ipairs(M.READY_ORDER) do
			Use(name)
			local k = Bar.root:GetEffectiveScale() / UIParent:GetEffectiveScale()
			local left, right = Bar.root:GetLeft() * k, Bar.root:GetRight() * k
			check(left >= -0.5 and right <= size[1] + 0.5, ("%s fits %dx%d"):format(name, size[1], size[2]))
		end
	end
	-- (Review, 18 Dec: on a screen narrower than Classic the experience bar kept the size before the fit.)
	MOCK.uiParentSize = { 1280, 800 }
	Use("Classic")
	Settle()
	local place = Bar.extras.experienceHolder
	local frame = ns.UI.ProgressBars.Frame()
	local k = place:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local kf = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	check(Bar.root:GetScale() < 1 and math.abs(frame:GetLeft() * kf - place:GetLeft() * k) < 1
		and math.abs(frame:GetRight() * kf - place:GetRight() * k) < 1 and math.abs(frame:GetHeight() * kf - place:GetHeight() * k) < 1,
		("1280x800: the experience bar shrinks with Classic (%.0f..%.0f, its place %.0f..%.0f)"):format(frame:GetLeft() * kf,
		frame:GetRight() * kf, place:GetLeft() * k, place:GetRight() * k))
	MOCK.uiParentSize = { 1920, 1080 }
	M.Reset()
	Bar.Apply()
end

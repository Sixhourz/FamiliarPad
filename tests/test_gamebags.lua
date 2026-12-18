-- Bags (promises at the top of UI/GameBags.lua): the game's own bag and frame, with item level added. Every press
-- stays the game's: FamiliarPad binds nothing and never opens, closes or hides the bag; it draws the
-- window's frame round it (the glow only while the bag has the controller), the band "Bags · Free X
-- of Y", the bar's slot art on every cell with the edge in the item's quality colour, the item
-- level on gear, and the pointer's glow in the item's colour. Off: the game's bag as the game
-- draws it. Position and Size set where it sits, out of a fight; the bags are a piece of Edit Mode.
-- At a vendor, Sell Junk and Repair All on their own.

local BREAD, SWORD, HELM, FANG, PELT = 8075, 6469, 3392, 3300, 4865

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	local items = {
		[BREAD] = { "Conjured Sourdough", { "Consumable", "Food & Drink", "", 0, 5 }, 1, 2 },
		[SWORD] = { "Venomstrike", { "Weapon", "Sword", "INVTYPE_WEAPON", 2, 7 }, 3, 10200 },
		[HELM] = { "Raider's Helm", { "Armor", "Mail", "INVTYPE_HEAD", 4, 3 }, 2, 1400 },
		[FANG] = { "Broken Fang", { "Junk", "Junk", "", 15, 0 }, 0, 9 },
		[PELT] = { "Ruined Pelt", { "Trade Goods", "Leather", "", 7, 6 }, 1, 40 },
	}
	for itemID, item in pairs(items) do
		MOCK.cached[itemID] = item[1]
		MOCK.itemTypes[itemID] = item[2]
		MOCK.qualities[itemID] = item[3]
		MOCK.sellPrices[itemID] = item[4]
	end
	MOCK.itemLevels[SWORD], MOCK.itemLevels[HELM] = { 42, 37 }, { 31, 26 }
	local L = MOCK.Link
	MOCK.bagLinks[0] = { L(BREAD, "Conjured Sourdough"), L(SWORD, "Venomstrike"), false, false }
	MOCK.bagLinks[1] = { L(HELM, "Raider's Helm"), L(FANG, "Broken Fang"), L(PELT, "Ruined Pelt"), false, false, false }
end

function Run(ns)
	local UI = ns.UI
	local G = UI.GameBags
	local bag = ContainerFrameCombinedBags
	equal(G.Frame(), bag, "FamiliarPad dresses the game's own bag")
	equal(ns.db.bags.look, true, "FamiliarPad's Look is On to start")
	equal(ns.db.bags.where, "bottomright", "and the bags open where the game puts them")
	local dress = G.Dress()
	check(dress ~= nil and not dress:IsVisible(), "its frame is made at login, before the bag is ever open")
	equal(dress:GetParent(), bag, "inside the game's bag")
	check(dress:GetFrameLevel() < bag:GetFrameLevel() or dress:GetFrameLevel() == 0, "and under its cells")
	check(not dress:IsMouseEnabled(), "taking no mouse, so the game's pointer never lands on it")

	-- The game's bag key opens the game's bag, in FamiliarPad's frame.
	ToggleAllBags()
	check(bag:IsShown(), "the bag key opens the game's bag")
	-- (16 Dec: FamiliarPad's frame round the bag looked worse than the game's; the game's frame stays.)
	check(not dress:IsShown(), "in the game's own frame: none of FamiliarPad's round it")
	equal(bag.NineSlice:GetAlpha(), 1, "the game's own border shows")
	equal(bag.TitleContainer:GetAlpha(), 1, "and its title")
	equal(bag.CountContainer:GetAlpha(), 1, "and its free count")
	check(bag.NineSlice:IsShown() and bag.TitleContainer:IsShown(), "never hidden")
	bag:UnfocusGamepad()
	check(not (dress.glow and dress.glow:IsShown()), "no glow of FamiliarPad's when L2 / R2 move on")
	bag:FocusGamepad()
	check(not (dress.glow and dress.glow:IsShown()), "nor when the bag has the controller")
	-- Item cooldowns are the game's own drawing (the author, 12 Dec 8:45 AM): the look never touches a cell's
	-- Cooldown, and /fpad check and the recorder say what the game gives for it.
	do
		local Bags = ns.UI.GameBags
		local cell
		for _, button in ipairs(Bags.Cells()) do
			if button.GetBagID and button:GetBagID() == 0 and button:GetID() == 1 then cell = button end
		end
		check(cell ~= nil, "the bread's cell")
		local cooldown = cell.Cooldown or CreateFrame("Frame", nil, cell)
		cell.Cooldown = cooldown
		cooldown:Show()
		local was = C_Container.GetContainerItemCooldown
		C_Container.GetContainerItemCooldown = function(b, s) if b == 0 and s == 1 then return 100, 60, 1 end return 0, 0, 1 end
		Bags.Refresh()
		check(cooldown:IsShown() and cooldown:GetAlpha() == 1, "FamiliarPad's look leaves the cell's Cooldown as the game set it")
		local lines = Bags.CooldownLines()
		equal(#lines, 1, "one item on cooldown")
		contains(lines[1], "Conjured Sourdough: the game's cooldown start 100.0, length 60.0, enable 1; the cell's Cooldown shown", "what the game says, and that it shows")
		cooldown:Hide()
		contains(Bags.CooldownLines()[1], "the cell's Cooldown hidden", "a cooldown the game gives but doesn't draw is said so")
		local hadWord, hadNav = rawget(_G, "ERR_ITEM_COOLDOWN"), rawget(_G, "SmartNavigation")
		ERR_ITEM_COOLDOWN = "Item is not ready yet."
		cell.buttonContext = "ButtonContext_ContainerFrameItemButton"
		SmartNavigation = { GetCurrentButton = function() return cell end }
		local wasOn = ns.DebugOn()
		if not wasOn then SlashCmdList.FAMILIARPAD("debug") end
		MOCK.Fire("UI_ERROR_MESSAGE", 0, ERR_ITEM_COOLDOWN)
		contains(ns.LogText(), "bag cooldown: Conjured Sourdough: the game's cooldown start 100.0, length 60.0", "the recorder writes it on Item is not ready yet")
		if not wasOn then SlashCmdList.FAMILIARPAD("debug") end
		ERR_ITEM_COOLDOWN, SmartNavigation = hadWord, hadNav
		C_Container.GetContainerItemCooldown = was
		if cooldown ~= nil then cooldown:Hide() end
	end

	-- The cells.
	local cells = G.Cells()
	equal(#cells, 10, "every slot is its own cell, the free ones too")
	local byItem = {}
	for _, cell in ipairs(cells) do
		local info = C_Container.GetContainerItemInfo(cell:GetBagID(), cell:GetID())
		byItem[info and info.itemID or ("empty" .. #cells)] = cell
	end
	local sword, helm, bread = G.Parts(byItem[SWORD]), G.Parts(byItem[HELM]), G.Parts(byItem[BREAD])
	local empty = G.Parts(byItem["empty10"])
	check(sword and not sword.edge:IsShown() and not sword.shadow:IsShown(), "the cells are the game's: no slot art of FamiliarPad's")
	check(empty ~= nil, "an empty slot is a cell too")
	local r, g, b
	local q
	equal(sword.level:GetText(), "42", "the item level on a weapon")
	equal(helm.level:GetText(), "31", "and on armour")
	equal(bread.level:GetText(), "", "never on food")
	equal(byItem[SWORD].IconBorder:GetAlpha(), 1, "the game's quality border shows")
	equal(byItem[SWORD].NormalTexture:GetAlpha(), 1, "and its slot edge")
	-- The pointer: the game runs the cell's OnEnter as it lands.
	MOCK.PointAt(byItem[HELM])
	check(helm.point:IsShown(), "the pointer's cell glows")
	r, g, b = helm.point:GetVertexColor()
	q = ITEM_QUALITY_COLORS[2]
	check(math.abs(r - q.r) < 0.01 and math.abs(g - q.g) < 0.01, "in the item's quality colour (green)")
	MOCK.PointOff(byItem[HELM])
	check(not helm.point:IsShown(), "and stops when it moves on")
	MOCK.PointAt(byItem[BREAD])
	r, g, b = bread.point:GetVertexColor()
	check(r == 1 and g == 1 and b == 1, "white on a plain item")
	MOCK.PointOff(byItem[BREAD])

	-- A change in the bags draws again (the game's own Update).
	MOCK.bagLinks[0][3] = MOCK.Link(PELT, "Ruined Pelt")
	bag:Update()
	check(sword.level:IsShown(), "drawn again: the item level still there")

	-- Look Off: the game's bag exactly as the game draws it.
	G.SetLook(false)
	check(not dress:IsShown(), "Off: no frame of FamiliarPad's")
	equal(bag.NineSlice:GetAlpha(), 1, "the game's border is back")
	equal(byItem[SWORD].IconBorder:GetAlpha(), 1, "its quality border too")
	check(not sword.edge:IsShown() and not sword.level:IsShown(), "no slot art or item level of FamiliarPad's")
	MOCK.PointAt(byItem[HELM])
	check(not helm.point:IsShown(), "no glow of FamiliarPad's on the pointer")
	MOCK.PointOff(byItem[HELM])
	G.SetLook(true)
	check(sword.level:IsShown() and bag.NineSlice:GetAlpha() == 1, "On again: item level, the game's frame")

	-- Where they sit: the game's place at the game's size leaves the game's anchor alone.
	local point, _, rel, x, y = bag:GetPoint(1)
	equal(point .. " " .. rel .. " " .. x .. " " .. y, "BOTTOMRIGHT BOTTOMRIGHT -16 100", "Where the Game Puts Them: the game's own place")
	-- Size 150% at the game's place: the same corner, bigger.
	ns.db.bags.scale = 1.5
	G.Place()
	near(bag:GetScale(), 1.5, 0.001, "Size 150%: bigger")
	point, _, rel, x, y = bag:GetPoint(1)
	near(x * 1.5, -16, 0.01, "the corner kept on the screen")
	near(y * 1.5, 100, 0.01, "both ways")
	ns.db.bags.scale = 1
	-- The game places them again on every open; FamiliarPad's place follows straight after.
	G.SetPosition("left")
	ToggleAllBags()
	ToggleAllBags()
	point = bag:GetPoint(1)
	equal(point, "CENTER", "Left: placed again after the game's own placing")
	MOCK.ResolveLayout()
	local w = G.Size()
	check(#G.SidePictures() > 0 and G.Dress().side:IsShown(), "the bags' column shows left of the bag (Bags On The Side)")
	near(G.Dress().side:GetLeft(), 24, 1, "24 from the screen's left edge: the column, the bag right of it")
	near(bag:GetLeft() - G.SideWidth(), 24, 1, "the bag the column's room further in")
	-- In a fight the game's place stands until the fight ends.
	G.SetPosition("right")
	MOCK.EnterCombat()
	ToggleAllBags()
	ToggleAllBags()
	equal(bag:GetPoint(1), "BOTTOMRIGHT", "in a fight: the game's own place")
	MOCK.LeaveCombat()
	equal(bag:GetPoint(1), "CENTER", "placed once the fight ends")
	MOCK.ResolveLayout()
	near(bag:GetRight(), 1920 - 24, 1, "Right: 24 from the right edge")
	-- Whole on the screen at any size.
	ns.db.bags.scale = 1.5
	G.SetPosition("edit")
	ns.db.bags.at = { x = 5000, y = -5000 }
	G.Place()
	MOCK.ResolveLayout()
	check(bag:GetRight() <= 1920 + 1 and bag:GetBottom() >= -1, "an Edit Mode place past the edge stays whole on the screen")
	ns.db.bags.scale, ns.db.bags.at = 1, nil
	G.SetPosition("bottomright")
	ToggleAllBags()
	ToggleAllBags()
	equal(bag:GetPoint(1), "BOTTOMRIGHT", "back to the game's place")

	-- FamiliarPad never touches the game's presses: no binding for the bags, nothing of the game's
	-- called while it is open.
	for _, key in ipairs({ "PAD1", "PAD2", "PAD3", "PAD4", "PADDUP", "PADLTRIGGER" }) do
		local action = GetBindingAction(key, true)
		check(not tostring(action or ""):find("Bag", 1, true), key .. ": no bag binding of FamiliarPad's (" .. tostring(action) .. ")")
	end

	-- Edit Mode: the bags are a piece, its box their size.
	ToggleAllBags()
	local EM = UI.EditMode
	check(EM.Enter(), "Edit Mode opens")
	EM.Focus("bags")
	local piece = EM.State().at
	equal(piece and piece.id, "bags", "the bags are a piece")
	local bw, bh = G.Size()
	local box = EM.State().boxes[piece]
	MOCK.ResolveLayout()
	check(math.abs(box:GetWidth() - bw) < 2 and math.abs(box:GetHeight() - bh) < 2, "its box is the bags' size")
	MOCK.Pad("PAD1")
	EM.MoveBy(-300, 0)
	MOCK.Pad("PAD1")
	equal(ns.db.bags.where, "edit", "moved: Position is Where Edit Mode puts it")
	MOCK.Pad("PADFORWARD")
	MOCK.Pad("PAD1") -- (Options asks first: Save and Exit)
	check(not EM.IsOpen(), "saved")
	equal(bag:GetPoint(1), "CENTER", "the open bag moved there")
	G.SetPosition("bottomright")

	-- Edit Mode's sample (the author, 12 Dec 1:32 PM CT): with the bags picked, a sample of the bag fades in
	-- where they open, at their size, with the player's own items; the game's bag stays shut (rule 11).
	if bag:IsShown() then
		ToggleAllBags()
	end
	check(not bag:IsShown(), "the bag shut before Edit Mode")
	check(EM.Enter(), "Edit Mode opens again")
	EM.Focus("bar")
	check(G.SampleFrame() == nil, "another piece picked: no sample")
	EM.Focus("bags")
	local sample = G.SampleFrame()
	check(sample ~= nil, "the bags picked: the sample shows")
	check(not bag:IsShown(), "and the game's bag stays shut")
	check(not sample:IsMouseEnabled(), "the sample takes no mouse")
	local freeText, free, total = G.FreeText()
	equal(sample.title:GetText(), freeText, "its band as the bag's: Bags · Free X of Y")
	MOCK.ResolveLayout()
	box = EM.State().boxes[EM.State().at]
	local function Screen(frame)
		local x, y = frame:GetCenter()
		local s = frame:GetEffectiveScale()
		return x * s, y * s, frame:GetWidth() * s, frame:GetHeight() * s
	end
	-- (The box holds the bag and its column of bags: the sample's two frames together.)
	check(sample.side and sample.side:IsShown(), "the sample has the bags' column too")
	local sx, sy, sw, sh = Screen(sample)
	local sampleX = sx
	local cx, _, cw = Screen(sample.side)
	local right = sx + sw / 2
	local left = sx - sw / 2 - G.SideWidth() * sample:GetEffectiveScale()
	near(cx - cw / 2, left, 2, "the column's frame at the box's left edge")
	sx, sw = (left + right) / 2, right - left
	local bx, by, bw2, bh2 = Screen(box)
	check(math.abs(sx - bx) < 2 and math.abs(sy - by) < 2, ("on the box: sample %.0f,%.0f, box %.0f,%.0f"):format(sx, sy, bx, by))
	check(math.abs(sw - bw2) < 2 and math.abs(sh - bh2) < 2, ("at the box's size: sample %.0f x %.0f, box %.0f x %.0f"):format(sw, sh, bw2, bh2))
	local icons, empty, inside = 0, 0, true
	for _, cell in ipairs(sample.cells) do
		if cell:IsShown() then
			if cell.icon:IsShown() then icons = icons + 1 end
			if cell.empty:IsShown() then empty = empty + 1 end
			local l, b, r, t = cell:GetLeft(), cell:GetBottom(), cell:GetRight(), cell:GetTop()
			inside = inside and l >= sample:GetLeft() and r <= sample:GetRight() and b >= sample:GetBottom() and t <= sample:GetTop()
		end
	end
	equal(icons, total - free, "the items in the player's bags")
	equal(empty, free, "and the free slots, as empty sockets")
	check(inside, "every cell inside the sample")
	local sword
	for _, cell in ipairs(sample.cells) do
		if cell:IsShown() and cell.level:GetText() == "42" then sword = cell end
	end
	check(sword ~= nil, "the sword's cell, its item level 42")
	sword = sword or sample.cells[1]
	local r, g, b = sword.edge:GetVertexColor()
	check(sword.icon:IsShown() and b > g, "the sword's edge in its quality colour (rare: blue)")
	MOCK.Pad("PAD1")
	EM.MoveBy(-200, 0, true) -- (exact: a slide may snap to another piece on the way)
	MOCK.ResolveLayout()
	local nx = Screen(sample)
	check(math.abs((sampleX - nx) - 200 * box:GetEffectiveScale()) < 3, ("held and moved, the sample follows (%.0f to %.0f)"):format(sampleX, nx))
	MOCK.Pad("PAD1")
	EM.Focus("bar")
	check(G.SampleFrame() == nil, "picking another piece hides it")
	EM.Focus("bags")
	check(G.SampleFrame() ~= nil, "back on the bags, it shows again")
	EM.Leave(true)
	check(not EM.IsOpen() and G.SampleFrame() == nil, "and Edit Mode closed, it's gone")
	check(not bag:IsShown(), "the game's bag never opened")
	G.SetPosition("bottomright")

	-- Interface › Bags.
	UI.Open("Interface", "Bags")
	local page = UI.CurrentPage()
	local labels = {}
	for _, row in ipairs(page.rows) do labels[row.label] = row end
	check(labels["FamiliarPad's Look"] and labels["Position"] and labels["Size"], "the page has the Look, Position and Size")
	check(not labels["Use FamiliarPad's Bags"] and not labels["Open Bags"], "FamiliarPad's own bag window is gone")
	equal(labels["Position"].get(), "bottomright", "Position: Where the Game Puts Them")
	UI.window:Hide()

	-- At a vendor: Sell Junk and Repair All on their own, when switched on.
	ns.db.bags.autoSell, ns.db.bags.autoRepair = true, true
	MOCK.repairCost = 250
	local soldWas = #MOCK.sold
	MOCK.OpenVendor(1234, "Vendor", {})
	equal(#MOCK.sold, soldWas + 1, "Sell Junk on its own sells the grey Broken Fang as the vendor opens")
	equal(MOCK.repaired, 1, "and Repair All repairs")
	-- Gamepad mode off and on again with the vendor open: the vendor is known again (the bag's moves read
	-- it), and nothing more is sold or repaired then.
	MOCK.GamepadMode(false)
	check(not ns.atVendor, "Gamepad mode off at a vendor: the vendor forgotten")
	MOCK.GamepadMode(true)
	check(ns.atVendor, "Gamepad mode on with the vendor open: the vendor known again")
	check(#MOCK.sold == soldWas + 1 and MOCK.repaired == 1, "and nothing more sold or repaired")
	CloseMerchant()
	check(not ns.atVendor, "(closed: not at a vendor)")
	ns.db.bags.autoSell, ns.db.bags.autoRepair = false, false
	ToggleAllBags()

	-- A hook's error never runs on inside the game's code (the author's run, 11 Dec 9:28 PM: an error in
	-- the hook on the bag's Update stopped the game's own code on every open). It is logged, and
	-- shown on the next frame, out of the game's call.
	local shown = {}
	geterrorhandler = function() return function(err) table.insert(shown, err) end end
	local game = { steps = 0 }
	function game:Step() self.steps = self.steps + 1 end
	ns.Hook(game, "Step", function() error("broken hook") end)
	local function Caller()
		game:Step()
		game.after = true -- (the game's code after the call)
	end
	check(pcall(Caller), "the game's code that called it goes on")
	check(game.after and game.steps == 1, "to its end")
	equal(#shown, 0, "the error is not shown inside the game's call")
	MOCK.Advance(0.1)
	-- (the author's log, 18 Dec: an error of FamiliarPad's in the game's error window left the game's
	-- controller keys and BuffFrame tainted by FamiliarPad until a /reload.)
	equal(#shown, 0, "nor later: FamiliarPad's errors never reach the game's error window")
	check(ns.Trouble().last and ns.Trouble().last:find("broken hook", 1, true) ~= nil, "it is kept for /fpad check")
	contains(MOCK.Printed(), "a Lua error was kept out of the game's error window", "and said in chat")
	-- An event handler's error too: kept, the other listeners still run; chat has had its one line.
	MOCK.ClearPrinted()
	local after = 0
	ns.On("FAMILIARPAD_TEST_EVENT", function() error("broken listener") end)
	ns.On("FAMILIARPAD_TEST_EVENT", function() after = after + 1 end)
	MOCK.Fire("FAMILIARPAD_TEST_EVENT")
	MOCK.Fire("FAMILIARPAD_TEST_EVENT")
	MOCK.Advance(0.1)
	equal(#shown, 0, "a listener's error never reaches the game's error window")
	equal(after, 2, "the other listener still runs")
	local lines = {}
	for _, line in ipairs(ns.CheckGame()) do
		table.insert(lines, line.text)
	end
	contains(table.concat(lines, "\n"), "The last one: FAMILIARPAD_TEST_EVENT:", "/fpad check names the last error")
	lacks(MOCK.Printed(), "a Lua error was kept", "said in chat once a session, not each time")
	geterrorhandler = nil

	-- The item tooltip beside the bag, not on it (the author's screenshot, 16 Dec: it sat on the bag's top
	-- corner). The game sets the anchor type ANCHOR_LEFT / RIGHT and its point on the cell
	-- (containerframe.lua 5613773 l.1624); that type places the tooltip on the cell again as it shows, so
	-- FamiliarPad sets ANCHOR_NONE before its own point.
	if not bag:IsShown() then ToggleAllBags() end
	local realTip = GameTooltip
	local tip = { anchorType = "ANCHOR_NONE", points = {} }
	function tip:SetAnchorType(kind) self.anchorType = kind end
	function tip:ClearAllPoints() self.points = {} end
	function tip:SetPoint(...) table.insert(self.points, { ... }) end
	GameTooltip = tip
	local cell = G.Cells()[1]
	check(cell ~= nil, "a cell of the bag")
	tip:SetAnchorType("ANCHOR_LEFT") -- (as the game does just before)
	ContainerFrameItemButton_CalculateItemTooltipAnchors(cell, tip)
	equal(tip.anchorType, "ANCHOR_NONE", "the anchor type the game set is taken off, so the point holds")
	local point = tip.points[#tip.points]
	check(point and (point[2] == bag or point[2] == G.Dress().side), "the tooltip hangs from the bag (or its column on the left), not the cell")
	check(point and (point[1] == "BOTTOMLEFT" and point[3] == "BOTTOMRIGHT" or point[1] == "BOTTOMRIGHT" and point[3] == "BOTTOMLEFT"),
		"beside it, at its foot")
	GameTooltip = realTip

end

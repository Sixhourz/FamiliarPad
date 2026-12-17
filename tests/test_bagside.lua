-- Bags On The Side (UI/GameBags.lua; the author, 16 Dec, board BagSidePanel; spec doc "Bags: your bags in a
-- column on the left"): the game's pictures of the worn bags leave its grid for a column left of the bag,
-- and the game's own pointer still walks every slot. The walk is the twin's copy of the game's
-- (MOCK.PadGrid / MOCK.PadMove: smartnavigation.lua 6188143, one column per centre X, columns lined up
-- from the bottom, wrap-round, the jump Up from the backpack).

function BeforeLoad()
	MOCK.geometry = true
	MOCK.uiParentSize = { 1920, 1080 }
	MOCK.bagSizes[0], MOCK.bagSizes[1], MOCK.bagSizes[2], MOCK.bagSizes[3], MOCK.bagSizes[4] = 16, 10, 10, 6, 0
	-- The column's metal: the game's layout (NineSliceLayouts.ButtonFrameTemplateNoPortrait, 1.60.1) and its
	-- corners' sizes (UiTextureAtlasMember ui-frame-metal-corner*-2x: 150 and 64 pixels, at half in the UI).
	MOCK.metalLayout = { ButtonFrameTemplateNoPortrait = {
		TopLeftCorner = { atlas = "UI-Frame-Metal-CornerTopLeft", x = -8, y = 16 },
		TopRightCorner = { atlas = "UI-Frame-Metal-CornerTopRight", x = 4, y = 16 },
		BottomLeftCorner = { atlas = "UI-Frame-Metal-CornerBottomLeft", x = -8, y = -3 },
		BottomRightCorner = { atlas = "UI-Frame-Metal-CornerBottomRight", x = 4, y = -3 },
	} }
	MOCK.atlasInfo["UI-Frame-Metal-CornerTopLeft"] = { width = 75, height = 75 }
	MOCK.atlasInfo["UI-Frame-Metal-CornerTopRight"] = { width = 75, height = 75 }
	MOCK.atlasInfo["UI-Frame-Metal-CornerBottomLeft"] = { width = 32, height = 32 }
	MOCK.atlasInfo["UI-Frame-Metal-CornerBottomRight"] = { width = 32, height = 32 }
end

local function Count(grid)
	local n = 0
	for _, column in ipairs(grid) do n = n + #column end
	return n
end

local function PictureColumn(grid, bar)
	for _, column in ipairs(grid) do
		if column[1] == bar:GetBagButton(0) then return column end
	end
end

function Run(ns)
	local G = ns.UI.GameBags
	local bag = ContainerFrameCombinedBags
	local bar = GamepadBagBar
	NineSliceLayouts = MOCK.metalLayout -- (taken away again at the end: no global stays behind)
	equal(ns.db.bags.side, true, "Bags On The Side is On to start")
	ToggleAllBags()
	MOCK.ResolveLayout()
	local pictures = G.SidePictures()
	equal(#pictures, 5, "the five pictures (backpack and four bags) are in the column")
	equal(pictures[1], bar:GetBagButton(0), "the backpack's picture on top")
	equal(pictures[5], bar:GetBagButton(4), "the last bag's at the bottom")
	for index = 2, 5 do
		near(pictures[index]:GetLeft(), pictures[1]:GetLeft(), 0.01, "one column: picture " .. index .. " under the backpack's")
	end
	check(pictures[1]:GetRight() < bag:GetLeft(), "the column stands left of the bag")
	check(G.Dress().side:IsShown(), "in a frame of its own")
	-- Its metal is the bag's, whose two top corners (67 and 71 inside the frame) are wider together than the
	-- column (55): unscaled, the nine-slice draws its edges inside out, out past the column (in the game 16 Dec).
	local side = G.Dress().side
	local scale = side.art and side.art:GetScale() or 1
	check((67 + 71) * scale <= side:GetWidth() + 0.01, "the column's metal is shrunk until its corners fit its width")
	check(scale > 0.3, "but no smaller than it must be")
	equal(G.SideArtScale(400, 400), 1, "a frame room enough for its corners keeps the metal's own size")

	-- The pointer's grid: the column first, then the slots, every one of them still reachable.
	local grid = MOCK.PadGrid(bag)
	equal(#grid, 11, "eleven columns: the bags' and the ten of slots")
	equal(Count(grid), 42 + 5, "every slot and every picture is still a button of the grid")
	equal(grid[1][1], bar:GetBagButton(0), "the column is the grid's first, the backpack on top")
	equal(#grid[1], 5, "five pictures in it")
	for index = 2, #grid do
		for _, button in ipairs(grid[index]) do
			check(not button.isBag, "no picture among the slots (column " .. index .. ")")
		end
	end
	-- 42 slots: four full rows and two on top, on the right (the game fills from the bottom right).
	equal(#grid[2], 4, "a slot column under the short top row has four")
	equal(#grid[11], 5, "the last column five")

	-- The walk (the author, 16 Dec: "will that break functionality with moving the cursor through the slots?").
	equal(MOCK.PadOpenBag(), bar:GetBagButton(0), "the pointer opens on the backpack's picture, as before")
	equal(MOCK.PadMove(bag, "UP"), bag.PortraitButton, "Up from it: the bag menu button, as before")
	equal(MOCK.PadMove(bag, "DOWN"), bar:GetBagButton(0), "and back")
	-- Bottom-aligned: picture j (from the top) is on the row of its height; Left / Right cross straight.
	for j = 2, 5 do
		local row = j - 1 -- (the slot columns under the top row have four: the column's 2nd..5th are their 1st..4th)
		MOCK.pad.current = grid[2][row]
		equal(MOCK.PadMove(bag, "LEFT"), grid[1][j], "Left from row " .. row .. "'s first slot: the bag on that row")
		equal(MOCK.PadMove(bag, "RIGHT"), grid[2][row], "Right from it: back to that slot")
		check(math.abs(grid[1][j]:GetBottom() - grid[2][row]:GetBottom()) < 0.01, "the bag sits on that row's height")
	end
	MOCK.pad.current = bar:GetBagButton(0)
	equal(MOCK.PadMove(bag, "RIGHT"), grid[2][1], "Right from the backpack: the first slot below the short row")
	MOCK.pad.current = grid[1][5]
	equal(MOCK.PadMove(bag, "DOWN"), grid[1][1], "Down from the last bag wraps to the backpack")
	MOCK.pad.current = grid[3][2]
	equal(MOCK.PadMove(bag, "UP"), grid[3][1], "Up and Down in a slot column stay on slots")
	equal(MOCK.PadMove(bag, "UP"), grid[3][4], "wrapping inside it")
	MOCK.pad.current = grid[11][5]
	equal(MOCK.PadMove(bag, "RIGHT"), grid[1][5], "Right off the last column: the game's wrap, onto the column")
	-- Every slot can be reached from the backpack by the D-pad.
	local seen, queue = { [bar:GetBagButton(0)] = true }, { bar:GetBagButton(0) }
	while #queue > 0 do
		local from = table.remove(queue, 1)
		for _, direction in ipairs({ "UP", "DOWN", "LEFT", "RIGHT" }) do
			MOCK.pad.current = from
			local to = MOCK.PadMove(bag, direction)
			if to and not seen[to] and to ~= bag.PortraitButton then
				seen[to] = true
				table.insert(queue, to)
			end
		end
	end
	local reached = 0
	for _ in pairs(seen) do reached = reached + 1 end
	equal(reached, 47, "every slot and every bag reached from the backpack with the D-pad")

	-- A bag folded (the game's Square on its picture lays the bag out again): the column stays.
	bar:GetBagButton(2).isCollapsed = true
	bag:UpdateItemLayout()
	MOCK.ResolveLayout()
	grid = MOCK.PadGrid(bag)
	equal(#G.SidePictures(), 5, "a bag folded: all five pictures still in the column")
	equal(Count(grid), 42 - 10 + 5, "its slots leave the grid, as the game folds them")
	equal(grid[1][1], bar:GetBagButton(0), "the column still first")
	bar:GetBagButton(2).isCollapsed = nil
	bag:UpdateItemLayout()

	-- In a fight the game's own layout stands (its buttons are secure) until the fight ends.
	MOCK.EnterCombat()
	bag:UpdateItemLayout()
	MOCK.ResolveLayout()
	equal(#MOCK.PadGrid(bag), 10, "laid out in a fight: the game's own grid, the pictures in it")
	MOCK.LeaveCombat()
	MOCK.ResolveLayout()
	equal(#MOCK.PadGrid(bag), 11, "the fight over: the column again")

	-- The switch Off: every piece back on the game's own square.
	local before = { bar:GetBagButton(0):GetPoint(1) }
	G.SetSide(false)
	MOCK.ResolveLayout()
	grid = MOCK.PadGrid(bag)
	equal(#grid, 10, "Off: ten columns, as the game lays them")
	check(not G.Dress().side:IsShown(), "and no column frame")
	local point, rel, relPoint, x, y = bar:GetBagButton(0):GetPoint(1)
	equal(rel, bag.MoneyFrame, "the backpack's picture back on the game's anchor")
	check(x ~= before[4], "on the game's own square")
	G.SetSide(true)
	MOCK.ResolveLayout()
	equal(#MOCK.PadGrid(bag), 11, "On again: the column")

	-- FamiliarPad's Look Off: the game's bag as the game has it.
	G.SetLook(false)
	MOCK.ResolveLayout()
	equal(#MOCK.PadGrid(bag), 10, "Look Off: the pictures back in the grid")
	G.SetLook(true)
	MOCK.ResolveLayout()
	equal(#MOCK.PadGrid(bag), 11, "Look On: the column")
	ToggleAllBags()
	NineSliceLayouts = nil
end

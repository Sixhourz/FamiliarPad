-- The rail and the page tabs (spec "Home, Your Buttons, All Actions, Reset", part A; the author's pick from
-- the mockup, 11 Dec 4:54 PM: the lit section floats as a pill with the gold glow, the page tabs join
-- the page under them like folder tabs).
--  1. Each section on the rail shows its picture from ns.MENU_ICONS, none an Interface\Icons
--     painting, with a 1 px dark shadow.
--  2. The lit section: the game's lit tab, inset top and bottom (it floats), in the game's pad focus
--     glow, three parts so its ends keep their shape; the others have neither.
--  3. The page tabs: each filled, its edge tinted; the one showing covers the strip's line and its
--     fill ends in the page's colour; the others stand above the line.
--  4. Without the glow the rail still draws the pill.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	UI.Open("Interface")
	local window = UI.window
	-- 1.
	for _, tab in ipairs(window.tabs) do
		local name = tab.section
		check(tab.picture ~= nil, name .. ": a picture")
		check(not tostring(tab.picture):find("Interface\\Icons", 1, true), name .. ": not a painting on black")
		check(tab.shadow and tab.shadow:IsShown(), name .. ": a shadow under it")
		local color = tab.shadow and tab.shadow.vertexColor or {}
		equal(("%s,%s,%s"):format(color[1], color[2], color[3]), "0,0,0", name .. ": the shadow is dark")
		local _, _, _, x, y = tab.shadow:GetPoint(1)
		equal(("%d,%d"):format(x, y), "1,-1", name .. ": 1 right and 1 down")
	end
	-- 2.
	local lit
	for _, tab in ipairs(window.tabs) do
		if tab.section == "Interface" then
			lit = tab
		else
			check(not tab.art:IsShown(), tab.section .. ": no pill when not showing")
			check(not tab.glow[1]:IsShown(), tab.section .. ": no glow when not showing")
		end
	end
	check(lit.art:IsShown(), "the lit section has the pill")
	equal(lit.art[2]:GetHeight(), UI.SIZES.rail - 2 * UI.PILL.inset, "inset top and bottom: it floats")
	local _, _, _, _, bottom = lit.art[1]:GetPoint(1)
	equal(bottom, UI.PillFoot(UI.SIZES.rail, UI.SIZES.rail - 2 * UI.PILL.inset), "standing off the rail's foot")
	check(bottom > 0, "and inside the rail")
	-- (the pill itself, above its shadow, centres on the name: the author 11 Dec 10:56 PM)
	local pill = lit.art[2]:GetHeight()
	local middle = bottom + pill - pill * UI.PILL.body / 2
	check(math.abs(middle - UI.SIZES.rail / 2) <= 0.5, ("the pill's middle %.1f on the name's %d"):format(middle, UI.SIZES.rail / 2))
	for index = 1, 3 do
		check(lit.glow[index]:IsShown(), "glow part " .. index .. " shows")
		equal(lit.glow[index].blendMode, "ADD", "glow part " .. index .. " lights")
	end
	equal(lit.glow[1]:GetHeight(), lit.art[2]:GetHeight() + 2 * UI.PILL.glowY, "the glow stands round it")
	check(lit.glow[1]:GetWidth() > 4 and lit.glow[1]:GetWidth() == lit.glow[3]:GetWidth(), "its two ends alike")
	UI.ShowSection("Profiles")
	check(not lit.glow[1]:IsShown(), "the glow moves with the section")
	-- 3.
	UI.Open("Interface")
	local on, off
	for _, tab in ipairs(window.pageTabs) do
		if tab:IsShown() then
			if tab.on then on = tab else off = off or tab end
		end
	end
	check(on and off, "a tab showing and another")
	local onFoot = select(5, on.fill:GetPoint(1))
	local offFoot = select(5, off.fill:GetPoint(1))
	equal(onFoot, 0, "the one showing covers the strip's line")
	equal(offFoot, 1, "the others stand on it")
	local low = on.fill.gradient and on.fill.gradient[2]
	local C = UI.COLOR.window
	check(low and low.r == C[1] and low.g == C[2] and low.b == C[3], "and its fill ends in the page's colour")
	check(on.fill.gradient[3].r > off.fill.gradient[3].r, "lighter at the top than the others")
	local edge, edgeOff = on.art[1].vertexColor, off.art[1].vertexColor
	check(edge[1] > edgeOff[1], "its edge brighter")
	-- 4.
	MOCK.atlasInfo["gamepad-smartnavcursor-panel-tab1-selected-glow"] = nil
end

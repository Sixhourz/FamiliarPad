-- Keybindings › List: every button and every layer in one table. A row per button, a column
-- per layer (the four bars, then the two shoulder layers); a cell shows the In Combat action, with the Out of Combat one in blue below.
-- The D-pad moves between cells, A edits one, X unbinds it.

local _, ns = ...
local UI = ns.UI
local S, C = UI.SIZES, UI.COLOR

local SPOTS = { "bottom", "right", "left", "top", "up", "down", "dleft", "dright", "lb", "rb", "l3", "r3", "view", "menu" }
local NAME_W, CELL_W, ROW_H = 120, 160, 36 -- (seven columns: the four bars, LB, RB and LB + RB)
local page = { section = "Keybindings", tab = "List", title = "Keybindings",
	hints = { { "bottom", "Edit" }, { "right", "Back" }, { "left", "Unbind Key" }, { "lbrb", "Section" }, { "r3", "Controller" } } }

function page:Build(frame)
	self.rows = {}
	local grid = CreateFrame("Frame", nil, frame)
	UI.Name(grid, "keylist.grid")
	grid:SetPoint("TOPLEFT", S.pad, -14)
	grid:SetSize(NAME_W + #ns.BIND_LAYERS * CELL_W, ROW_H * (#SPOTS + 1))
	self.headers = {}
	for column, layer in ipairs(ns.BIND_LAYERS) do
		local header = UI.Text(grid, "GameFontNormalSmall", C.muted)
		header:SetPoint("TOPLEFT", NAME_W + (column - 1) * CELL_W + 8, -10)
		self.headers[column] = header
	end
	self.cells = {}
	self.names = {}
	for row, spot in ipairs(SPOTS) do
		local name = UI.Text(grid, "GameFontHighlight", C.text)
		name.keySize = 20
		name:SetPoint("LEFT", grid, "TOPLEFT", 8, -(row * ROW_H) - (ROW_H - 4) / 2)
		self.names[row] = name
		self.cells[row] = {}
		for column, layer in ipairs(ns.BIND_LAYERS) do
			local cell = CreateFrame("Button", nil, grid)
			UI.Name(cell, "keylist.cell")
			cell:SetSize(CELL_W - 6, ROW_H - 4)
			cell:SetPoint("TOPLEFT", NAME_W + (column - 1) * CELL_W, -(row * ROW_H))
			cell.bg = UI.Fill(cell:CreateTexture(nil, "BACKGROUND"), C.box)
			cell.bg:SetAllPoints()
			cell.text = UI.Text(cell, "GameFontHighlightSmall", C.text)
			cell.text:SetPoint("LEFT", 8, 0)
			cell.text:SetWidth(CELL_W - 20)
			cell.text:SetJustifyH("LEFT")
			cell.text:SetWordWrap(false)
			cell.layer, cell.spot = layer, spot
			cell:SetScript("OnClick", function()
				self.at = { row, column }
				if not ns.CanBind(layer, spot) then
					return
				end
				UI.EditButton(layer, spot, self)
			end)
			self.cells[row][column] = cell
		end
	end
	self.at = { 1, 1 }
end

function page:Show()
	for column, layer in ipairs(ns.BIND_LAYERS) do
		-- (The row picked: its button's picture in each layer's name, not the word.)
		self.headers[column]:SetText(ns.LayerTitle(layer, SPOTS[self.at[1]]))
	end
	for row, spot in ipairs(SPOTS) do
		self.names[row]:SetText("{" .. spot .. "}")
		for column, layer in ipairs(ns.BIND_LAYERS) do
			local cell = self.cells[row][column]
			local combat = ns.CombatAction(layer, spot)
			local bind = ns.GetBind(layer, spot)
			local text = combat and ns.ActionText(combat) or "|cff6b7480Not Bound|r"
			if not ns.CanBind(layer, spot) then
				text = "" -- (a shoulder has no place on a shoulder layer)
			elseif not combat and ns.SHOULDER_SPOT[layer] and not ns.OwnTargeting() then
				-- (the game's own button, until changed)
				local game = ns.GameLayerAction and ns.GameLayerAction(layer, spot)
				text = "|cff6b7480" .. (game and game.text or "Not Bound") .. "|r"
			end
			if bind and bind.idle then
				text = text .. "  |cff7fb6ff" .. ns.ActionText(bind.idle) .. "|r"
			end
			cell.text:SetText(text)
			local on = self.at[1] == row and self.at[2] == column
			UI.Fill(cell.bg, on and C.selected or C.box)
		end
	end
end

function page:OnPad(spot)
	local row, column = self.at[1], self.at[2]
	if spot == "up" or spot == "down" then
		self.at[1] = math.max(1, math.min(#SPOTS, row + (spot == "up" and -1 or 1)))
	elseif spot == "dleft" or spot == "dright" then
		self.at[2] = math.max(1, math.min(#ns.BIND_LAYERS, column + (spot == "dleft" and -1 or 1)))
	elseif (spot == "bottom" or spot == "left") and not ns.CanBind(ns.BIND_LAYERS[column], SPOTS[row]) then
		return true
	elseif spot == "bottom" then
		UI.EditButton(ns.BIND_LAYERS[column], SPOTS[row], self)
		return true
	elseif spot == "left" then
		ns.SetBind(ns.BIND_LAYERS[column], SPOTS[row], "combat", nil)
		ns.SetBind(ns.BIND_LAYERS[column], SPOTS[row], "idle", nil)
	elseif spot == "r3" then
		UI.Open("Keybindings", "Controller")
		return true
	else
		return false
	end
	self:Show()
	return true
end
UI.AddPage(page)

-- Interface › Crosshair (held list item 18, board CrosshairLooks approved by the author 11 Dec 10:41 PM):
-- what the game's aiming dot in the middle of the screen looks like. The drawing is UI/Crosshair.lua.
-- The page docks to the left like every live page, so the real crosshair stays in view and changes
-- as a row changes.

local _, ns = ...
local UI = ns.UI
local Cross = UI.Crosshair

local function IsGame()
	return Cross.Setting("look") == "game"
end

local function Row(kind, label, key, about, extra)
	local row
	row = {
		label = label, kind = kind, default = ns.defaults.crosshair[key], about = about,
		get = function() return Cross.Setting(key) end,
		set = function(value)
			ns.db.crosshair[key] = value
			ns.Log("ui", "crosshair %s = %s", key, tostring(value))
			Cross.Apply()
			-- (Rows that grey with this one follow at once: the author's screenshot, 12 Dec.)
			for _, other in ipairs(row.page and row.page.rows or {}) do
				if other.frame then
					UI.RefreshRow(other)
				end
			end
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Choices(list, icons)
	local out = {}
	for _, entry in ipairs(list) do
		table.insert(out, { entry[1], entry[2], icons and Cross.Icon(entry[1]) or nil })
	end
	return out
end

UI.AddPage({
	section = "Interface",
	tab = "Crosshair",
	title = "Crosshair",
	sub = "The game's aiming dot in the middle of the screen.",
	live = {
		side = "left",
		note = function()
			if IsGame() then
				return "Live: the crosshair in the middle of your screen is the game's own dot."
			end
			return "Live: the crosshair in the middle of your screen changes as you change a row."
		end,
		Start = function() Cross.Preview(true) end,
		Stop = function() Cross.Preview(false) end,
		Target = function() return Cross.Frame() end,
		-- (Each row shows its own change on the crosshair, or says why not: the author, 12 Dec.)
		Watch = function(row)
			local frame = Cross.Frame()
			return frame and frame:IsShown() and frame or nil, "the crosshair"
		end,
		noPreview = function(row)
			if row.dim and IsGame() then
				return "Game's Dot leaves the game's own dot exactly as it is, so this changes nothing. Pick another Crosshair to see it."
			end
			local frame = Cross.Frame()
			if not (frame and frame:IsShown()) then
				return "the crosshair isn't on the screen now (the game hides it while the mouse pointer shows)."
			end
		end,
	},
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Look", {
					Row("choice", "Crosshair", "look", "What the crosshair looks like. Game's Dot leaves the game's own dot exactly as it is.", {
						choices = Choices(Cross.LOOKS, true),
						icon = function() return Cross.Icon(Cross.Setting("look")) end,
						iconColour = function()
							if IsGame() then
								return 1, 1, 1
							end
							return Cross.Colour(Cross.Setting("colour"))
						end }),
					Row("choice", "Color", "colour", "The crosshair's color. Four that read on any ground. Game's Dot stays the game's white.", {
						choices = Choices(Cross.COLOURS), dim = IsGame, dimWhy = "Game's Dot leaves the game's own dot as it is. Pick another Crosshair to change this." }),
					Row("choice", "Size", "size", "How big the crosshair is. Small is that look's own size.", {
						choices = Choices(Cross.SIZES), dim = IsGame, dimWhy = "Game's Dot leaves the game's own dot as it is. Pick another Crosshair to change this." }),
					Row("toggle", "Dark Edge", "edge", "A thin dark line round the crosshair, so it reads on snow, sand and lit walls.", {
						dim = IsGame, dimWhy = "Game's Dot leaves the game's own dot as it is. Pick another Crosshair to change this." }),
				} },
			},
		})
	end,
})

-- Edit Mode's page: open it, snapping, and every piece with where it is now. A on a piece opens
-- Edit Mode on that piece. (Edit Mode itself is UI/EditMode.lua.)

local _, ns = ...
local UI = ns.UI

local function Signed(value)
	value = math.floor(value + 0.5)
	return value > 0 and ("+" .. value) or tostring(value)
end

-- (The row says what a press does, and Locked; the place in numbers is on the About line only:
-- X and Y mean nothing on a glance, the review of 15 Dec.)
local function Where(piece)
	return ns.db.layout.locked[piece.id] and "Locked · Open ›" or "Open ›"
end

local function PlaceLine(piece)
	local x, y = piece:Get()
	return x and ("\nPlace: %s across, %s up from the middle"):format(Signed(x), Signed(y)) or ""
end

local function Open(piece)
	return function()
		if UI.EditMode.Enter() and piece then
			UI.EditMode.Focus(piece.id)
		end
	end
end

local function PieceRows(game)
	local rows = {}
	for _, piece in ipairs(ns.PiecesInUse()) do
		if (piece.game or false) == game then
			table.insert(rows, {
				label = piece.name, kind = "text",
				get = function() return Where(piece) end,
				open = Open(piece),
				about = function()
					return (game and "One of the game's own pieces. Edit Mode moves it and sizes it ({lt} {rt}), saved in the game's own Edit Mode layout. Its other settings stay in the game's Edit Mode."
						or "One of FamiliarPad's pieces. Edit Mode moves it, sizes it ({lt} {rt}), and can show it only in or out of combat, hide it or lock it.") .. PlaceLine(piece)
				end,
			})
		end
	end
	return rows
end

UI.AddPage({
	section = "Edit Mode",
	tab = "Edit Mode",
	title = "Edit Mode",
	sub = "Move the screen's pieces with the pad: boxes with names, jump between them, pick up and slide.",
	Build = function(page, frame)
		local first = {
			{ "Edit Mode", {
				{ label = "Open Edit Mode", kind = "text", get = function() return #ns.PiecesInUse() .. " pieces" end, open = Open(nil),
					about = "Every piece that can move gets a blue box and its name.\nNext piece: {dpad} or {rstick}.\nPick up: {bottom}. Slide: {lstick}. Nudge: {dpad}. Size: {lt} {rt}.\nLeave: {menu} or {right}; with a change, the game asks Save and Exit, Exit or Cancel." },
				{ label = "Snap", kind = "toggle",
					get = function() return ns.db.layout.snap end,
					set = function(value) ns.db.layout.snap = value end,
					default = true,
					about = "A piece being moved lines up with the middle of the screen and the middle of other pieces when it comes close, and a blue line shows it. {l3} turns it on and off in Edit Mode." },
				{ label = "Show Grid", kind = "toggle",
					get = function() return ns.db.layout.grid end,
					set = function(value) ns.db.layout.grid = value end,
					default = false,
					about = "Lines across the screen while Edit Mode is open, from its middle out. With Snap on, a piece moved near a line lines up with it. {r3} turns it on and off in Edit Mode." },
				{ label = "Grid Size", kind = "slider", min = 20, max = 100, step = 10,
					get = function() return ns.db.layout.gridSize end,
					set = function(value) ns.db.layout.gridSize = value end,
					default = 40, format = function(value) return value and (value .. "") or "" end,
					about = "How far apart the grid's lines are." },
				{ label = "Move Speed", kind = "choice",
					choices = { { "slow", "Slow" }, { "normal", "Normal" }, { "fast", "Fast" } },
					get = function() return ns.db.layout.speed end,
					set = function(value) ns.db.layout.speed = value end,
					default = "normal",
					about = "How fast {lstick} slides a piece at a full push. {dpad} still nudges one step at a time." },
				{ label = "Window Size", kind = "slider", min = 0.8, max = 1.3, step = 0.05,
					get = function() return ns.db.layout.window end,
					set = function(value)
						ns.db.layout.window = value
						UI.FitToScreen()
					end,
					default = 1, format = function(value) return value and ("%d%%"):format(math.floor(value * 100 + 0.5)) or "" end,
					about = "How big this window is. It never grows past the screen: on a small screen it stays as big as fits." },
			} },
			{ "FamiliarPad's Pieces", PieceRows(false) },
		}
		local columns = { first }
		local game = PieceRows(true)
		if #game > 0 then
			table.insert(columns, { { "The Game's Pieces", game } })
		end
		UI.StandardPage(page, frame, columns)
	end,
})

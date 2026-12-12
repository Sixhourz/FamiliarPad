-- Interface › Immersion: Immersion Mode's switch and what it fades (Core/Immersion.lua; spec doc
-- "Immersion Mode", board ImmersionMode). The game's parts are its Edit Mode pieces, other add-ons
-- are found by the windows they put on the screen, each a switch. Live Preview fades the parts set
-- On while it shows, so each row's change is seen on the screen.

local _, ns = ...
local UI = ns.UI
local Im = ns.Immersion

local function Settings()
	return ns.db.immersion
end

local function Changed()
	Im.Apply()
end

-- A switch in the settings table (or a table inside it), applied at once.
local function Switch(label, read, write, default, about, extra)
	local row = { label = label, kind = "toggle", default = default, about = about, get = read,
		set = function(value)
			write(value)
			Changed()
		end }
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

local function Shown(frame)
	return frame and frame:IsShown() and frame or nil
end

local NOT_LIVE = "a game setting: it changes when Immersion Mode starts, not in Live Preview."

local function GameRows()
	local rows = {
		Switch("Chat", function() return Settings().chat end, function(value) Settings().chat = value end, true,
			"Hides the game's chat through Hide Chat while Immersion Mode is on: whispers and invites still glow the Chat Button and toast, by Chat Rules. Chat hidden before stays hidden when it ends.",
			{ noPreview = "chat hides through Hide Chat when Immersion Mode starts; Live Preview leaves it." }),
	}
	for _, part in ipairs(Im.GameParts()) do
		local key, frame = part.key, part.frame
		table.insert(rows, Switch(part.name, function() return Settings().parts[key] == true end,
			function(value) Settings().parts[key] = value end, ns.defaults.immersion.parts[key] == true,
			"Fades the game's " .. part.name .. " while Immersion Mode is on. Nothing of the game's is closed or hidden: it is only see-through, and comes back as it was.",
			{ watch = function() return Shown(frame), part.name end }))
	end
	return rows
end

local function AddonRows()
	local by, order = Im.AddonFrames()
	local meters = {}
	local rows = {}
	for _, addon in ipairs(order) do
		if Im.IsMeter(addon) then
			table.insert(meters, by[addon][1])
		else
			local first = by[addon][1]
			local title = Im.AddonTitle(addon)
			table.insert(rows, Switch(title, function() return Settings().addons[addon] == true end,
				function(value) Settings().addons[addon] = value end, false,
				"Fades " .. title .. "'s windows while Immersion Mode is on.",
				{ watch = function() return Shown(first), title end }))
		end
	end
	table.insert(rows, 1, Switch("Damage Meters", function() return Settings().meters end, function(value) Settings().meters = value end, true,
		"Details!, Recount and Skada, when one of them is on: their windows fade while Immersion Mode is on.",
		{ watch = function() return Shown(meters[1]), "Damage Meters" end,
			noPreviewWhenEmpty = "no damage meter add-on has a window on the screen." }))
	if #order == #meters then
		table.insert(rows, { label = "Others", kind = "text", get = function() return "None" end,
			about = "No other add-on has a window on the screen.", noPreview = "no other add-on has a window on the screen." })
	end
	return rows
end

UI.ImmersionPage = UI.AddPage({
	section = "Interface",
	tab = "Immersion",
	title = "Immersion",
	sub = "One switch that fades chat, damage meters and other parts, for questing.",
	live = {
		side = "left",
		note = "Live: the parts set On fade while you look, Immersion Mode on or not.",
		Start = function() Im.Preview(true) end,
		Stop = function() Im.Preview(false) end,
		Watch = function(row)
			if row and row.watch then
				return row.watch()
			end
		end,
		noPreview = function(row)
			if not row then
				return nil
			end
			if row.watch then
				local frame = row.watch()
				if frame then
					return nil
				end
				return row.noPreviewWhenEmpty or "that part isn't on the screen now."
			end
			return row.noPreview
		end,
	},
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "Immersion Mode", {
					{ label = "Immersion Mode", kind = "toggle", get = function() return Im.On() end,
						set = function(value) Im.Set(value) end,
						about = "Fades the parts set On below, and brings them back as they were when it is turned off. The Main Menu's Start Immersion and the special action Toggle Immersion Mode do the same. A fight changes nothing.",
						noPreview = "the switch itself: Live Preview already shows what it fades." },
				} },
				{ "The Game's", GameRows() },
				{ "Other Add-ons", AddonRows() },
				{ "Game Settings", {
					Switch("Floating Combat Text", function() return Settings().combatText end, function(value) Settings().combatText = value end, false,
						"Turns off the game's damage numbers over targets while Immersion Mode is on, and puts them back when it ends.",
						{ noPreview = NOT_LIVE }),
					Switch("Friendly Player Names", function() return Settings().friendlyNames end, function(value) Settings().friendlyNames = value end, false,
						"Turns off friendly players' names while Immersion Mode is on, and puts them back when it ends.",
						{ noPreview = NOT_LIVE }),
				} },
				{ "When", {
					Switch("Pause in Dungeons and Raids", function() return Settings().pause end, function(value) Settings().pause = value end, true,
						"Inside a dungeon or raid nothing is faded; leaving it fades again while the switch is on.",
						{ noPreview = "it changes what happens inside a dungeon or raid." }),
					{ label = "Show While the Pointer Is Up", kind = "text", get = function() return "Always" end,
						about = "While the game's pointer is up or one of its windows is open (bags, map, Character), every faded part shows, so the pointer never lands on something unseen. It fades again 0.3 s after.",
						noPreview = "it can't be changed: faded parts always show while the game's pointer is up." },
				} },
			},
		})
	end,
})

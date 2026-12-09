-- Interface › Cast Bar: your cast bar (Padline's, the game's or none; where, how wide, what it
-- says) and the target's (the game's own on the Target Frame, with an orange edge when its
-- spell can be interrupted). The bar itself is UI/CastBar.lua.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local function Row(kind, label, key, about, extra)
	local row = {
		label = label, kind = kind, default = ns.defaults.cast[key], about = about,
		get = function() return ns.db.cast[key] end,
		set = function(value)
			ns.db.cast[key] = value
			ns.Log("ui", "cast %s = %s", key, tostring(value))
			UI.CastBar.Apply()
		end,
	}
	for name, value in pairs(extra or {}) do
		row[name] = value
	end
	return row
end

-- The preview: a small screen with the bar where it goes, your cast bar filling and the
-- target's with its edge.
local function Preview(preview)
	if not preview.castBar then
		local p = {}
		preview.castBar = p
		p.bar = UI.Fill(preview:CreateTexture(nil, "ARTWORK"), C.selected)
		p.bar:SetSize(100, 16)
		p.bar:SetPoint("BOTTOM", 0, 10)
		p.cast = UI.Fill(preview:CreateTexture(nil, "ARTWORK"), C.line)
		p.cast:SetHeight(8)
		p.fill = UI.Fill(preview:CreateTexture(nil, "OVERLAY"), C.gold)
		p.fill:SetPoint("TOPLEFT", p.cast, "TOPLEFT")
		p.fill:SetPoint("BOTTOMLEFT", p.cast, "BOTTOMLEFT")
		p.name = UI.Text(preview, "GameFontHighlightSmall", C.text)
		p.name:SetPoint("BOTTOMLEFT", p.cast, "TOPLEFT", 0, 2)
		p.name:SetText("Heroic Strike")
		p.time = UI.Text(preview, "GameFontHighlightSmall", C.muted)
		p.time:SetPoint("TOPRIGHT", p.cast, "BOTTOMRIGHT", 0, -2)
		p.target = UI.Fill(preview:CreateTexture(nil, "ARTWORK"), C.selected)
		p.target:SetSize(62, 22)
		p.target:SetPoint("TOPRIGHT", -10, -10)
		p.targetCast = UI.Fill(preview:CreateTexture(nil, "ARTWORK"), { 1, 0.604, 0.235, 1 })
		p.targetCast:SetSize(62, 6)
		p.targetCast:SetPoint("TOP", p.target, "BOTTOM", 0, -3)
	end
	local p, cast = preview.castBar, ns.db.cast
	local shows = cast.show == "padline"
	p.cast:SetShown(shows)
	p.fill:SetShown(shows)
	p.name:SetShown(shows and cast.name)
	p.time:SetShown(shows and cast.time ~= "off")
	p.time:SetText(cast.time == "total" and "1.2 / 3.0 s" or "1.2 s")
	local width = math.floor((cast.width or 300) / 3)
	p.cast:SetWidth(width)
	p.cast:SetHeight(math.floor((cast.height or 18) * 0.45 + 0.5))
	p.fill:SetWidth(width * 0.6)
	p.cast:ClearAllPoints()
	if cast.where == "centre" then
		p.cast:SetPoint("CENTER", 0, -10)
	elseif cast.where == "game" then
		p.cast:SetPoint("BOTTOM", 0, 44)
	else
		p.cast:SetPoint("BOTTOM", p.bar, "TOP", 0, 18)
	end
	p.targetCast:SetShown(cast.target ~= "off")
	UI.Fill(p.targetCast, cast.interrupt == "edge" and { 1, 0.604, 0.235, 1 } or C.gold)
end

UI.AddPage({
	section = "Interface",
	tab = "Cast Bar",
	title = "Interface",
	sub = "Your cast bar and the target's.",
	Build = function(page, frame)
		local P = { preview = Preview }
		UI.StandardPage(page, frame, {
			{
				{ "Your Cast Bar", {
					Row("choice", "Show", "show", "Padline's cast bar, the game's own, or none. Padline's follows where you put it below.", {
						preview = Preview, choices = { { "padline", "Padline Cast Bar" }, { "game", "Game's Cast Bar" }, { "none", "None" } } }),
					Row("choice", "Position", "where", "Above Padline's bar; where the game's Cast Bar is (Edit Mode moves it there); or below the middle of the screen.", {
						preview = Preview, width = 160, choices = { { "bar", "Above the bar" }, { "game", "Where Edit Mode puts it" }, { "centre", "Screen centre" } } }),
					Row("slider", "Width", "width", "How wide Padline's cast bar is.", {
						preview = Preview, min = 150, max = 600, step = 10, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("slider", "Height", "height", "How tall Padline's cast bar is.", {
						preview = Preview, min = 12, max = 32, step = 2, format = function(value) return value and ("%d px"):format(value) or "" end }),
					Row("toggle", "Show Spell Name", "name", "The spell's name above the bar.", P),
					Row("choice", "Show Time Left", "time", "The time left above the bar, with or without the cast's whole time.", {
						preview = Preview, choices = { { "left", "1.2 s" }, { "total", "1.2 / 3.0 s" }, { "off", "Off" } } }),
				} },
			},
			{
				{ "Target Cast Bar", {
					Row("choice", "Show", "target", "The game's own cast bar on the Target Frame, or none.", {
						preview = Preview, choices = { { "game", "On target frame" }, { "off", "Off" } } }),
					Row("choice", "Interruptible Spells", "interrupt", "An orange edge round the target's cast bar while its spell can be interrupted.", {
						preview = Preview, choices = { { "edge", "Orange edge" }, { "game", "Game's look" } } }),
				} },
				{ "Advanced", {
					Row("toggle", "Hide Game Cast Bar", "hideGame", "The game's own cast bar is made see-through while Padline's shows. It is never moved or hidden, so nothing is blocked in a fight.", P),
					Row("toggle", "Latency Shading", "latency", "The end of the bar is shaded by your latency: a button pressed in the shade still starts the next spell in time.", P),
				}, advanced = true },
			},
		})
	end,
})

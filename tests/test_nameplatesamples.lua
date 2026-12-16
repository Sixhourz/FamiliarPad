-- Sample nameplates in Live Preview (UI/NameplateSamples.lua, board NameplateSamples; the author picked
-- "Build as drawn" 12 Dec 5:23 PM CT, and 6:10 PM CT: "it doesn't draw it on a real unit, it just draws
-- it regularly ... like a 2D thing"). Two flat samples in the middle of the free screen, drawn from the
-- game's nameplate art with made-up values: no unit, and none of the game's nameplate code (the author's
-- game, 6:09 PM CT: that code run from FamiliarPad on "player" stopped at a secret health value).

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
	for _, name in ipairs({ "UI-HUD-CoolDownManager-Bar", "ui-castingbar-filling-standard" }) do
		MOCK.atlasInfo[name] = { file = 1, width = 128, height = 16, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
	end
end

function Run(ns)
	local UI = ns.UI
	local Samples = UI.NameplateSamples
	local problems, log = {}, ns.Log
	ns.Log = function(layer, text, ...)
		if tostring(text):find("nameplate samples", 1, true) then
			table.insert(problems, tostring((...)))
		end
		return log(layer, text, ...)
	end
	ns.db.welcomed = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	local function Open(tab)
		UI.Open("Interface", tab or "Nameplates")
		MOCK.Pad("PADRSTICK")
		return UI.CurrentPage()
	end
	local function Pick(page, label, nth)
		local seen = 0
		for index, row in ipairs(page.rows) do
			if row.label == label then
				seen = seen + 1
				if seen == (nth or 1) then
					UI.Select(page, index)
					return row
				end
			end
		end
		error("no row " .. label)
	end

	local page = Open()
	check(page.live and UI.Live.Showing() == page, "Nameplates opens in Live Preview")
	local enemyRow = Pick(page, "Enemy Unit Nameplate")
	local frame = Samples.Frame()
	check(frame and frame:IsShown(), "a nameplate row picked: the samples show")
	equal(#MOCK.namePlateDriverCalls, 0, "the game's nameplate unit code is never run from FamiliarPad (no SetUnit on a real unit)")
	local top, bottom = frame.top, frame.bottom
	check(not top.UnitFrame and not top.unit, "flat: no unit frame, no unit")

	-- The game's art and its colours.
	equal(top.back.atlas, "UI-HUD-CoolDownManager-Bar-BG", "the game's health bar background")
	equal(top.fill.atlasName, "UI-HUD-CoolDownManager-Bar", "the game's health bar")
	local r, g, b = top.fill:GetVertexColor()
	check(r == 1 and g == 0 and b == 0, "the enemy's bar is red")
	r, g, b = bottom.fill:GetVertexColor()
	if GetCVar("nameplateShowFriendlyClassColor") == "1" then
		local colour = RAID_CLASS_COLORS.PALADIN
		check(r == colour.r and g == colour.g and b == colour.b, "a friendly player's bar: the class colour while the game's Class Color is on")
	else
		check(r == 0 and g == 0 and b == 1, "a friendly player's bar is blue")
	end
	-- What every real plate has (the game's own layout code): the level box right of the bar with the
	-- level, the darkening of a plate that isn't your target, the bar's background around it.
	check(top.level:IsShown() and top.level.atlas == "ui-hud-nameplates-levelindicator", "the game's level box beside the bar")
	equal(top.levelText:GetText(), tostring(UnitLevel("player")), "with the level in it")
	check(top.deselected:IsShown() and top.deselected.atlas == "ui-hud-nameplates-deselected-overlay", "not the target: the game's deselected overlay")
	equal(math.floor(top.hb:GetWidth() + 0.5), math.floor((190 - 24) * 1.25 - (28 * 1.25 + 5) + 0.5), "the bar gives the level box its width and 5")
	equal(top.caption:GetText(), "Previewing - Enemy NPC", "the game's own line under the enemy sample")
	equal(bottom.caption:GetText(), "Previewing - Friendly Player · Off: the game hides these",
		"and under the friendly one (FamiliarPad's start values turn friendly player nameplates off: it says so)")
	check(bottom:GetAlpha() < 0.5, "so it is dimmed")
	equal(top.name:GetText(), "Target Name", "the game's preview name")
	check(top.picked and not bottom.picked, "the row changes the enemy sample: its line is gold")
	contains(select(2, Samples.Watch(enemyRow)), "the enemy sample", "Watch names it")
	local watch = UI.Live.WatchFrame()
	check(watch and watch:IsShown(), "the Watch line shows")
	check(watch.text:GetTop() <= top.caption:GetBottom() and watch.text:GetTop() <= top.castBox:GetBottom(),
		"the Watch line sits under the enemy sample's line, clear of its cast bar (the author's game, 13 Dec)")
	check(watch.text:GetBottom() >= bottom.plate:GetTop() - 1 or watch.text:GetBottom() >= bottom.whole:GetTop() - 1,
		"and above the friendly sample")
	check(not UI.Live.TurnsOn(page, enemyRow), "nameplate rows don't take turns: a picture shows its change at once (the author, 13 Dec)")
	contains(page.liveNote:GetText(), "sample nameplates in the middle", "the gold line points at the samples")
	equal(UI.Live.NoPreview(page, enemyRow), nil, "a row the samples show has no 'why'")

	-- At the game's size: Size 3 (FamiliarPad's start) is Large, 1.25 across: (190 - 24) x 1.25.
	equal(GetCVar("nameplateSize"), "3", "FamiliarPad's start Size")
	equal(math.floor(top:GetWidth() + 0.5), math.floor((190 - 24) * 1.25 + 0.5), "the game's width at that Size")
	local size = Pick(page, "Size")
	MOCK.Pad("PADDRIGHT")
	MOCK.Pad("PADDRIGHT")
	equal(GetCVar("nameplateSize"), "5", "(Size changed with the pad, as a player does)")
	equal(math.floor(top:GetWidth() + 0.5), math.floor((190 - 24) * 1.6 + 0.5),
		"Size 5 (Huge): 1.6 across, drawn again at the change (the author's game, 13 Dec)")
	size.set(3)

	-- Style: Default (1) has the thin bar with the name above; Large (0) the tall bar, name inside.
	local style = Pick(page, "Style")
	style.set("1")
	Samples.Update()
	MOCK.Pad("PADDRIGHT")
	check(GetCVar("nameplateStyle") ~= "1", "(Style changed with the pad)")
	equal(math.floor(top:GetHeight() + 0.5), math.floor((GetCVar("nameplateStyle") == "4" and 13 or 20) * 1.25 + 0.5),
		"Style changed with the pad: the samples are drawn again at once")
	style.set("1")
	Samples.Update()
	equal(math.floor(top:GetHeight() + 0.5), math.floor(13 * 1.25 + 0.5), "Default: the game's 13 tall bar")
	check(top.name.points.BOTTOMLEFT and not top.name.points.LEFT, "and the name above it")
	equal(top.name.justify, "CENTER", "centred (Forever's own nameplate setup)")
	style.set("0")
	Samples.Update()
	equal(math.floor(top:GetHeight() + 0.5), 25, "Large: the game's 20 tall bar")
	check(top.name.points.LEFT and not top.name.points.BOTTOMLEFT, "and the name inside it")
	style.set("1")
	Samples.Update()
	UI.Live.Row(page, style)
	check(watch.text:GetTop() <= bottom.caption:GetBottom(), "a row that changes both: the Watch line goes under both samples")

	-- Clear of the docked window.
	Samples.Update()
	local dock = UI.DockBox and UI.DockBox()
	if dock then
		check(frame:GetLeft() >= dock.right or frame:GetRight() <= dock.left, "the samples sit clear of the docked window")
	end

	-- A kind turned off dims its sample and says so.
	enemyRow = Pick(page, "Enemy Unit Nameplate")
	enemyRow.set(false)
	Samples.Update()
	check(top:GetAlpha() < 0.5, "Enemy Unit Nameplate Off: the enemy sample dims")
	contains(top.caption:GetText(), "Off: the game hides these", "and says so")
	enemyRow.set(true)
	Samples.Update()
	equal(top:GetAlpha(), 1, "On again: full")

	-- Health text: Nameplate Information.
	local percent = Pick(page, "Health Percentage")
	percent.set(true)
	Samples.Update()
	contains(top.health:GetText(), "75%", "Health Percentage: 75% on the bar")
	percent.set(false)
	Samples.Update()
	check(not top.health:IsShown(), "off: no health text")

	-- Friendly rows act on the friendly sample.
	Pick(page, "Friendly NPC Nameplates")
	check(bottom.caption:GetText():find("^Previewing %- Friendly NPC") ~= nil, "Friendly NPC row: the bottom acts as a friendly NPC")
	r, g, b = bottom.fill:GetVertexColor()
	check(r == 0 and g == 1 and b == 0, "a friendly NPC's bar is green")
	check(bottom.picked and not top.picked, "and its line is gold")
	local only = Pick(page, "Only Show Names")
	only.set(true)
	Samples.Update()
	check(not bottom.fill:IsShown() and bottom.name:IsShown(), "Only Show Names: the friendly player sample is its name alone")
	only.set(false)

	-- Quest marks beside the enemy sample.
	Pick(page, "Show Quest Marks")
	local holder = ns.QuestMarksHolder(top.plate)
	check(holder and holder:IsShown(), "Show Quest Marks: sample marks beside the enemy sample")
	equal(holder.marks[1].text:GetText(), "5/12", "a kill count")

	-- Names are names in the world: said, not drawn.
	contains(UI.Live.NoPreview(page, Pick(page, "My Name")), "over your character", "My Name: watch your own name")
	contains(UI.Live.NoPreview(page, Pick(page, "Always Show Nameplates")), "the samples always show", "Always Show: why")

	-- Nameplate details: the cast bar's parts, aggro, enemy players.
	ns.db.advanced = true
	local details = Open("Nameplate Details")
	local spellName = Pick(details, "Spell Name")
	spellName.set(true)
	Samples.Update()
	check(top.castBack:IsShown() and top.spell:IsShown(), "Spell Name: the cast bar shows the spell's name")
	equal(top.spell:GetText(), "Spell Name", "the game's preview spell name")
	spellName.set(false)
	Samples.Update()
	check(not top.spell:IsShown(), "off: no spell name")
	local flash = Pick(details, "Flash")
	flash.set(true)
	Samples.Update()
	check(top.aggro:IsShown(), "an aggro row: the game's aggro flare over the enemy sample")
	Pick(details, "Enemy Buffs")
	equal(top.caption:GetText(), "Previewing - Enemy Player", "enemy player rows: an enemy player")

	-- Every live row either shows on a sample or says why.
	for _, which in ipairs({ page, details }) do
		for _, row in ipairs(which.rows) do
			check(row.noSample or row.sample, "row " .. row.label .. ": a sample or a why")
		end
	end

	-- Leaving hides them.
	UI.Open("Interface", "Bar")
	check(not frame:IsShown(), "another page: the samples go")
	Open()
	Pick(page, "Enemy Unit Nameplate")
	check(frame:IsShown(), "back: they show again")
	UI.window:Hide()
	check(not frame:IsShown(), "window closed: gone")
	equal(#MOCK.namePlateDriverCalls, 0, "still none of the game's nameplate code run")
	equal(#problems, 0, "every drawing ran without an error " .. (problems[1] or ""))
	ns.Log = log
end

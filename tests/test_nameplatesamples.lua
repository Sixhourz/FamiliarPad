-- Sample nameplates in Live Preview (UI/NameplateSamples.lua, board NameplateSamples, the author picked
-- "Build as drawn" 12 Dec 5:23 PM CT): on Interface › Nameplates and Nameplate details, two samples in
-- the middle of the free screen, made the way the game's Options preview makes its own (the game's base
-- mixin and unit frame template on frames of FamiliarPad's own, explicit values), never through the
-- game's nameplate driver or its pool. Each row says what they act as; the Watch mark rings the one it
-- changes; a kind turned off dims; Names rows say why they can't show; leaving hides them; without the
-- game's nameplate code the rows say where to look, as before.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

function Run(ns)
	local UI = ns.UI
	local Samples = UI.NameplateSamples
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
	check(frame.top.UnitFrame and frame.bottom.UnitFrame, "each sample has the game's unit frame")
	equal(frame.top.unitFrameTemplate, "NamePlateUnitFrameTemplate", "made with the game's own unit frame template")
	equal(frame.top.unitToken, "player", "shown for the player, as the game's preview")
	equal(#MOCK.namePlateDriverCalls, 0, "the game's nameplate driver is never written to: no RegisterScriptNamePlate, no pool")
	equal(frame.top.UnitFrame:GetParent(), frame.top, "the unit frame is FamiliarPad's own, under its sample")

	-- Enemy above friendly, as the game's preview names them.
	check(not frame.top.UnitFrame:IsFriend() and not frame.top.UnitFrame:IsPlayer(), "top: an enemy NPC")
	check(frame.bottom.UnitFrame:IsFriend() and frame.bottom.UnitFrame:IsPlayer(), "bottom: a friendly player")
	equal(frame.top.caption:GetText(), "Previewing - Enemy NPC", "the game's own line under the enemy sample")
	equal(frame.bottom.caption:GetText(), "Previewing - Friendly Player · Off: the game hides these",
		"and under the friendly one (FamiliarPad's start values turn friendly player nameplates off: it says so)")
	equal(frame.top.UnitFrame.name:GetText(), "Target Name", "the game's preview name")
	equal(frame.top.UnitFrame.frameOptions, "enemy", "the enemy sample takes the game's enemy options")
	equal(frame.bottom.UnitFrame.frameOptions, "friendly", "the friendly one its friendly options")
	check(frame.top.UnitFrame.AurasFrame.refreshed, "sample buffs and debuffs, as the game's preview")
	equal(frame.top.UnitFrame.AurasFrame.active, false, "and the player's own auras don't reach them")

	-- The Watch mark and the gold line.
	local _, words = Samples.Watch(enemyRow)
	contains(words, "the enemy sample", "the row's part is the enemy sample")
	check(frame.top.picked and not frame.bottom.picked, "the enemy sample's line is gold, the friendly one's white")
	contains(page.liveNote:GetText(), "sample nameplates in the middle", "the gold line points at the samples")
	equal(UI.Live.NoPreview(page, enemyRow), nil, "a row the samples show has no 'why'")

	-- In the middle of the screen the docked window leaves free, at the game's size.
	local dock = UI.DockBox and UI.DockBox()
	if dock then
		local left = frame:GetLeft()
		check(left >= dock.right or frame:GetRight() <= dock.left, "the samples sit clear of the docked window")
	end
	equal(GetCVar("nameplateSize"), "3", "FamiliarPad's start Size")
	equal(math.floor(frame.top:GetWidth() + 0.5), 121, "the game's nameplate width at that Size (the stand-in's)")

	-- A kind turned off dims its sample and says so.
	enemyRow.set(false)
	Samples.Update()
	check(frame.top:GetAlpha() < 0.5, "Enemy Unit Nameplate Off: the enemy sample dims")
	contains(frame.top.caption:GetText(), "Off: the game hides these", "and says so")
	enemyRow.set(true)
	Samples.Update()
	equal(frame.top:GetAlpha(), 1, "On again: full")

	-- Friendly rows ring the friendly sample and say what it acts as.
	Pick(page, "Friendly NPC Nameplates")
	check(frame.bottom.UnitFrame:IsFriend() and not frame.bottom.UnitFrame:IsPlayer(), "Friendly NPC row: the bottom acts as a friendly NPC")
	equal(frame.bottom.caption:GetText():match("^[^·]+"):gsub("%s+$", ""), "Previewing - Friendly NPC", "its line says so")
	contains(select(2, Samples.Watch(page.rows[page.selected])), "the friendly sample", "the row's part moves to it")
	check(frame.bottom.picked and not frame.top.picked, "and the gold line with it")
	Pick(page, "Minions")
	equal(frame.top.UnitFrame.explicitIsMinion, true, "Minions under Enemy: the enemy sample acts as a minion")

	-- Size: the samples follow the game's size.
	local size = Pick(page, "Size")
	size.set(4)
	Samples.Update()
	check(frame.top:GetWidth() > 115, "Size 4: the samples grow, as the real ones")

	-- Quest marks: sample marks beside the enemy sample.
	Pick(page, "Show Quest Marks")
	local holder = ns.QuestMarksHolder(frame.top)
	check(holder and holder:IsShown(), "Show Quest Marks: sample marks beside the enemy sample")
	equal(holder.marks[1].text:GetText(), "5/12", "a kill count")
	ns.db.questMarks.show = false
	Samples.Update()
	check(not holder:IsShown(), "Show Quest Marks Off: they go")
	ns.db.questMarks.show = true

	-- Names are names in the world: said, not drawn.
	local own = Pick(page, "My Name")
	contains(UI.Live.NoPreview(page, own), "over your character", "My Name: watch your own name")
	local always = Pick(page, "Always Show Nameplates")
	contains(UI.Live.NoPreview(page, always), "the samples always show", "Always Show: why the samples can't show it")

	-- Nameplate details: cast bar rows play a sample cast; aggro rows act as aggro.
	ns.db.advanced = true
	local details = Open("Nameplate details")
	Pick(details, "Spell Name")
	local castBar = frame.top.UnitFrame.CastBarsContainer.castBar
	check(castBar.simulated and castBar.simulated.spellName == "Spell Name", "a cast bar row plays a sample cast")
	Pick(details, "Flash")
	equal(frame.top.UnitFrame.explicitThreatSituation, 3, "an aggro row: the enemy sample has aggro")
	Pick(details, "Enemy Buffs")
	check(frame.top.UnitFrame:IsPlayer() and not frame.top.UnitFrame:IsFriend(), "enemy player rows: an enemy player")

	-- Every live row either shows on a sample or says why.
	for _, which in ipairs({ page, details }) do
		for _, row in ipairs(which.rows) do
			check(row.noSample or row.sample, "row " .. row.label .. ": a sample or a why")
		end
	end

	-- Leaving hides them.
	UI.Open("Interface", "Bar")
	check(not frame:IsShown(), "another page: the samples go")
	equal(frame.top.unitToken, nil, "and let their unit go, as the game's preview on hide")
	Open()
	Pick(page, "Enemy Unit Nameplate")
	check(frame:IsShown(), "back: they show again")
	equal(frame.top.unitToken, "player", "with their unit again")
	UI.window:Hide()
	check(not frame:IsShown(), "window closed: gone")

	-- Without the game's nameplate code: the rows say where to look, as before.
	MOCK.HideNamePlateCode()
	check(not Samples.CanDraw(), "no game nameplate code: no samples")
	page = Open()
	local row = Pick(page, "Enemy Unit Nameplate")
	contains(UI.Live.NoPreview(page, row), "Stand by someone", "the row says where to look instead")
end

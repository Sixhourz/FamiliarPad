-- Every row of every page with a Live Preview shows its own change, or says plainly why it can't
-- (the author, 12 Dec: "These also have no effect for live preview. Nothing happens", on Show Global
-- Cooldown, Cast Effects, Spell Alerts and Show Numbers for Cooldowns). A row shows its change when
-- the Watch mark rings the part it changes; else the gold line under About says why, in words. A
-- new row on a live page with neither fails here. Each page is checked in the states that change
-- what can show (the cast bar shown or not, the crosshair the game's or ours, the prompt On or Off).

function BeforeLoad()
	MOCK.geometry = true
	MOCK.class = "PALADIN"
end

function Run(ns)
	local UI, Live = ns.UI, ns.UI.Live
	ns.db.welcomed = true
	ns.db.advanced = true
	MOCK.Fire("PLAYER_ENTERING_WORLD", false, false)
	MOCK.uiParentSize = { 1920, 1080 }

	local function OpenLive(section, tab)
		UI.Open(section, tab)
		MOCK.Pad("PADRSTICK")
		return UI.CurrentPage()
	end

	-- Each row shown on the live view: picked, it rings a part or its gold line says why.
	local function EveryRow(section, tab, state)
		local view = OpenLive(section, tab)
		check(view and view.docking and Live.Showing() == view, ("%s › %s: the live view"):format(section, tab))
		local seen = 0
		for index, row in ipairs(view.rows) do
			if row.frame and row.frame:IsShown() then
				seen = seen + 1
				UI.Select(view, index)
				local where = ("%s › %s%s, %s"):format(section, tab, state and (" (" .. state .. ")") or "", row.label)
				check(Live.Current() and Live.Current().row == row, where .. ": Live follows the row picked")
				local watch = Live.WatchFrame()
				local why = Live.NoPreview(view, row)
				if watch and watch:IsShown() then
					contains(watch.text:GetText(), "Watch: ", where .. ": the Watch mark names what changes")
					check((watch.text:GetText() or ""):len() > ("Watch: "):len() + 2, where .. ": in words")
				else
					check(type(why) == "string" and why ~= "", where .. ": shows nothing, so its gold line must say why")
				end
				if why then
					contains(view.liveNote:GetText(), why, where .. ": the gold line says why")
				end
			end
		end
		check(seen > 0, ("%s › %s: rows to check"):format(section, tab))
		MOCK.Pad("PAD2")
		UI.window:Hide()
		return view
	end

	-- (The game's Stance Bar Override and Possess Bar Override, shown where the game has them.)
	SetCVar("GamepadStanceBarOverride", "1")
	SetCVar("GamepadPossessBarOverride", "1")

	-- Interface › Bar: the slot samples play, each as its setting says.
	EveryRow("Interface", "Bar")
	-- Stance Bar Override and Possess Bar Override: the game's settings, its words, its values.
	UI.Open("Interface", "Bar")
	local barPage = UI.CurrentPage()
	local stance, possess
	for _, row in ipairs(barPage.rows) do
		if row.label == "Stance Bar Override" then
			stance = row
		elseif row.label == "Possess Bar Override" then
			possess = row
		end
	end
	check(stance and possess, "Interface › Bar has Stance Bar Override and Possess Bar Override")
	equal(stance.frame.value:GetText(), "None", "None, in the game's word")
	equal(possess.frame.value:GetText(), "Special Page", "Special Page, in the game's word")
	stance.set(2)
	equal(GetCVar("GamepadStanceBarOverride"), "2", "Page 1 Left Bar writes the game's own value")
	UI.RefreshRow(stance)
	equal(stance.frame.value:GetText(), "Page 1 Left Bar", "and reads it back")
	MOCK.EnterCombat()
	stance.set(4)
	equal(GetCVar("GamepadStanceBarOverride"), "2", "never in a fight")
	MOCK.LeaveCombat()
	stance.set(1)
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		for index = 1, #barPage.rows do
			if barPage.rows[index].frame and barPage.rows[index].frame:IsShown() then
				UI.ShowPage(barPage)
				UI.Select(barPage, index)
				MOCK.Flush()
				MOCK.ResolveLayout()
				for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
					check(false, ("Interface › Bar at %dx%d, row %d: %s"):format(size[1], size[2], index, problem.text))
				end
			end
		end
	end
	MOCK.uiParentSize = { 1920, 1080 }
	UI.FitToScreen()
	UI.window:Hide()
	local view = OpenLive("Interface", "Bar")
	local function Pick(label)
		for index, row in ipairs(view.rows) do
			if row.label == label then
				UI.Select(view, index)
				return row
			end
		end
	end
	local gcd = Pick("Show Global Cooldown")
	local slot = UI.Bar.LiveSlot()
	check(slot ~= nil, "a slot of the bar for the samples")
	ns.db.bar.globalCooldown = true
	UI.Bar.LiveSample("gcd")
	equal(slot.cooldown.cooldownDuration, 1.5, "Show Global Cooldown On: the 1.5 s sweep plays on a slot")
	contains(Live.WatchFrame().text:GetText(), "global cooldown", "ringed and named")
	contains(view.liveNote:GetText(), "sample plays", "the gold line says a sample plays")
	MOCK.Pad("PADDRIGHT")
	equal(ns.db.bar.globalCooldown, false, "Off")
	check(not slot.cooldown.cooldownDuration or slot.cooldown.cooldownDuration == 0, "Off: no sweep")
	MOCK.Advance(1.5)
	equal(slot.cooldown.cooldownDuration, 1.5, "Before (On): the sweep again")
	MOCK.Advance(1.5)
	check(not slot.cooldown.cooldownDuration or slot.cooldown.cooldownDuration == 0, "Now (Off): none")
	MOCK.Pad("PADDLEFT")
	local _ = gcd
	Pick("Cast Effects")
	ns.db.bar.castEffects = true
	UI.Bar.LiveSample("cast")
	equal(slot.casting, "cast", "Cast Effects On: a cast crosses the slot")
	MOCK.Advance(1.3)
	equal(slot.casting, nil, "and lands")
	MOCK.Pad("PADDRIGHT")
	UI.Bar.LiveSample("cast")
	equal(slot.casting, nil, "Cast Effects Off: nothing")
	MOCK.Pad("PADDLEFT")
	Pick("Spell Alerts")
	UI.Bar.LiveSample("alert")
	equal(slot.alerting, true, "Spell Alerts On: the slot glows")
	MOCK.Pad("PADDRIGHT")
	UI.Bar.LiveSample("alert")
	equal(slot.alerting, nil, "Off: no glow")
	MOCK.Pad("PADDLEFT")
	local numbers
	for _, row in ipairs(view.rows) do
		if row.sample == "numbers" then
			numbers = row
		end
	end
	if numbers then
		Pick(numbers.label)
		UI.Bar.LiveSample("numbers")
		equal(slot.cooldown.cooldownDuration, 9, "Show Numbers for Cooldowns: a 9 s cooldown to count down")
	end
	Pick("Show Bar")
	check(not slot.alerting and not slot.casting, "another row: the samples go")
	MOCK.Pad("PAD2")
	UI.window:Hide()

	EveryRow("Interface", "Set change")

	-- Interface › Cast Bar, with each Show and the ring On and Off.
	for _, show in ipairs({ "padline", "game", "none" }) do
		for _, ring in ipairs({ true, false }) do
			ns.db.cast.show, ns.db.cast.ring = show, ring
			UI.CastBar.Apply()
			UI.CastRing.Apply()
			EveryRow("Interface", "Cast Bar", ("Show %s, ring %s"):format(show, tostring(ring)))
		end
	end
	ns.db.cast.target = "off"
	EveryRow("Interface", "Cast Bar", "Target Cast Bar Off")
	ns.db.cast.show, ns.db.cast.ring, ns.db.cast.target = "padline", true, "game"
	UI.CastBar.Apply()
	UI.CastRing.Apply()

	-- Interface › Crosshair, the game's dot and FamiliarPad's.
	ns.db.crosshair.look = "game"
	EveryRow("Interface", "Crosshair", "Game's Dot")
	ns.db.crosshair.look = ns.db.crosshair.look == "game" and "cross" or ns.db.crosshair.look
	EveryRow("Interface", "Crosshair", "FamiliarPad's")
	ns.db.crosshair.look = "game"

	EveryRow("Interface", "Rings look")
	EveryRow("Interface", "Immersion")
	EveryRow("Interface", "Nameplates")
	EveryRow("Interface", "Nameplate details")
	EveryRow("Camera and feel", "Camera")
	EveryRow("Targeting", "Target Tooltip")
	ns.db.targetTooltip = false
	EveryRow("Targeting", "Target Tooltip", "Off")
	ns.db.targetTooltip = true

	-- Targeting › Interact: Off, then On.
	ns.SetPrompt(false)
	EveryRow("Targeting", "Interact", "prompt Off")
	ns.SetPrompt(true)
	EveryRow("Targeting", "Interact", "prompt On")
	ns.SetPrompt(false)

	-- Every page with a Live Preview is checked above (a new one must be added here).
	local checked = { ["Bar"] = true, ["Set change"] = true, ["Cast Bar"] = true, ["Crosshair"] = true,
		["Rings look"] = true, ["Nameplates"] = true, ["Nameplate details"] = true, ["Camera"] = true,
		["Target Tooltip"] = true, ["Interact"] = true, ["Immersion"] = true }
	for _, page in ipairs(UI.pages) do
		if page.live and not page.docking then
			check(checked[page.tab or page.title], ("%s › %s has a Live Preview: add it to this test"):format(page.section,
				tostring(page.tab or page.title)))
		end
	end
	ns.db.advanced = false
end

-- Search: View on a settings page opens it; the pad's keys type, a real keyboard types too;
-- results come from every page (Advanced ones too); D-pad changes a result in place, Y puts it
-- back, A goes to the setting on its page, B goes back to the page it came from; it fits.

function BeforeLoad()
	MOCK.geometry = true
end

local SIZES = MOCK.SCREENS

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true
	UI.Open("Camera and feel", "Camera")
	local from = UI.CurrentPage()
	MOCK.Pad("PADBACK")
	local search = UI.Search.Page()
	equal(UI.CurrentPage(), search, "View opens the search")
	equal(search.section, "Camera and feel", "the rail stays on the section it came from")

	-- Pad keys: the same keyboard as chat's (UI.Keyboard); the D-pad walks to each letter.
	local function Type(word)
		for letter in word:gmatch(".") do
			for r, line in ipairs(UI.KEYBOARD_KEYS) do
				for k, key in ipairs(line) do
					if key == letter then
						search.zone = "keys"
						while search.key[1] > r do MOCK.Pad("PADDUP") end
						while search.key[1] < r do MOCK.Pad("PADDDOWN") end
						while search.key[2] > k do MOCK.Pad("PADDLEFT") end
						while search.key[2] < k do MOCK.Pad("PADDRIGHT") end
					end
				end
			end
			MOCK.Pad("PAD1")
		end
	end
	Type("l3")
	equal(search.query, "l3", "A types the key under the cursor")
	-- One focus look (group 5): the key with focus has the gold outline, never a gold fill.
	local keyOn = search.keys[search.key[1]][search.key[2]]
	check(keyOn.focus:IsShown(), "the key with focus has the gold outline")
	check(keyOn.back.colorTexture[1] < 0.5, "and keeps the plain key fill")
	MOCK.Pad("PAD4")
	equal(search.query, "l3 ", "Y types a space")
	Type("r3")
	check(#search.results >= 1, "Hold L3 + R3 to Open is found")
	equal(search.results[1].row.label, "Hold {l3} + {r3} to Open", "first result is the setting")
	equal(search.results[1].page.section, "Keybindings", "from Keybindings › Config")

	-- Results: down from the last key row; D-pad changes it here; Y puts it back.
	search.key = { #UI.KEYBOARD_KEYS, 1 }
	MOCK.Pad("PADDDOWN")
	equal(search.zone, "results", "down from the last key row reaches the results")
	check(ns.db.holdToOpen, "starts On")
	MOCK.Pad("PADDRIGHT")
	check(not ns.db.holdToOpen, "D-pad changes it in place")
	MOCK.Pad("PAD4")
	check(ns.db.holdToOpen, "Y puts it back to the default")
	MOCK.Pad("PADDUP")
	equal(search.zone, "keys", "up from the first result goes back to the keys")

	-- X deletes; a real keyboard types; Backspace deletes.
	MOCK.Pad("PAD3")
	equal(search.query, "l3 r", "X deletes a letter")
	local key = UI.window:GetScript("OnKeyDown")
	key(UI.window, "BACKSPACE")
	key(UI.window, "BACKSPACE")
	key(UI.window, "BACKSPACE")
	key(UI.window, "BACKSPACE")
	equal(search.query, "", "Backspace deletes")
	for _, letter in ipairs({ "Z", "Z", "Q", "X" }) do
		key(UI.window, letter)
	end
	equal(search.query, "zzqx", "a real keyboard types")
	equal(#search.results, 0, "nothing matches nonsense")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	MOCK.Pad("PADDDOWN")
	equal(search.zone, "keys", "no results: down stays on the keys")

	-- Advanced pages are searched in Simple view too.
	ns.db.advanced = false
	UI.Search.SetQuery("")
	local advanced
	for _, page in ipairs(UI.pages) do
		if page.advanced and not page.hidden then advanced = page end
	end
	if advanced then
		local found = false
		for _, row in ipairs(advanced.rows or {}) do
			if row.label then
				UI.Search.SetQuery(row.label:lower():match("%a+"))
				for _, result in ipairs(search.results) do
					if result.page == advanced then found = true end
				end
				break
			end
		end
		check(found, "an Advanced page's setting is found in Simple view")
	end

	-- Fits on every screen, with a full list.
	UI.Search.SetQuery("o")
	check(#search.results > 9, "a one-letter search fills the list")
	for _, size in ipairs(SIZES) do
		MOCK.uiParentSize = { size[1], size[2] }
		UI.FitToScreen()
		search:Show()
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(UI.window))) do
			check(false, ("search at %dx%d: %s"):format(size[1], size[2], problem.text))
		end
	end
	for _ = 1, 12 do MOCK.Pad("PADDDOWN") end
	check(search.top > 1, "the list scrolls with the selection")

	-- A goes to the setting on its page; B (from a fresh search) goes back.
	UI.Search.SetQuery("l3 r3")
	search.zone, search.at = "results", 1
	MOCK.Pad("PAD1")
	local help = UI.CurrentPage()
	equal(help.section, "Keybindings", "A goes to the setting's page")
	equal(help.rows[help.selected].label, "Hold {l3} + {r3} to Open", "with the setting selected")
	UI.ShowPage(from)
	MOCK.Pad("PADBACK")
	MOCK.Pad("PAD2")
	equal(UI.CurrentPage(), from, "B goes back to the page it was opened from")
	MOCK.Pad("PADBACK")
	key(UI.window, "ESCAPE")
	equal(UI.CurrentPage(), from, "Escape closes the search, not the window")
	check(UI.window:IsShown(), "the window stays open")
end

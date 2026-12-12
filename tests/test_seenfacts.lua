-- Facts seen in the author's game that had no test of their own (restructure A2, promise 5). Each check here
-- fails with its fix taken out; the fact in docs/facts/ names it as its Twin.

function BeforeLoad()
	MOCK.geometry = true
end

function Run(ns)
	local UI = ns.UI
	ns.db.welcomed = true

	-- docs/facts/look.md: anchor what follows a picture to the picture itself, 8 clear, never a fixed x (the
	-- rail's first tab at x 52 was 3.2 from L1 at 3440x1440, UI scale 0.64; the author's layout report, 10 Dec).
	UI.Open("Interface")
	local window = UI.window
	local point, relative, _, x = window.tabs[1]:GetPoint(1)
	check(point == "LEFT" and relative == window.prevGlyph and x == 8,
		"the rail's first tab sits 8 clear of the L1 picture, anchored to the picture")

	-- docs/facts/look.md: a box holding pictures sizes from GetStringHeight, never a fixed height (the Live
	-- Preview card's second line hung off its 86; the author, 10 Dec).
	UI.Open("Interface", "Bar")
	local page = UI.CurrentPage()
	local card = page.liveCard
	page.liveHint:SetText("{r3} Live Preview, a title long enough to take two lines in its card")
	card:Hide()
	card:Show()
	local wanted = math.ceil(12 + page.liveHint:GetStringHeight() + 8 + card.sub:GetStringHeight() + 12)
	equal(math.floor(card:GetHeight() + 0.5), wanted, "the Live Preview card is as tall as what it holds, not a fixed 86")
end

-- The Quick Chat ring shows each phrase's words in its slice, not a picture (the in-game ring
-- of 18 Dec was eight look-alike letter icons). The words sit where the slot was, with no round
-- border, fit between neighbours, and turn gold when pointed at; the middle still names the
-- pick. A spell in the same ring keeps its icon. The Rings page draws the ring the same way.
-- On the screen and clean at every size.

function BeforeLoad()
	MOCK.geometry = true
	MOCK.cvarValues.GamePadStickAxisButtons = "0"
end

function Run(ns)
	local UI = ns.UI
	local ring = ns.rings.quickchat
	check(ring ~= nil, "the Quick Chat ring is made at login")

	ns.SetBind("LT", "top", "combat", { kind = "ring", name = "quickchat" })
	MOCK.Stick(0, 0)
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	local display = ring.display
	check(display and display:IsShown(), "LT + Y opens Quick Chat")
	local slot = display.slots[1]
	check(slot.words and slot.words:IsShown(), "a phrase shows words")
	equal(slot.words:GetText(), "On my way", "the phrase's own words")
	check(not slot.icon:IsShown(), "and no picture")
	check(not slot.border:IsShown(), "and no round border")
	equal(display.slots[8].words:GetText(), "Reply", "Reply too")
	MOCK.Flush()
	MOCK.ResolveLayout()
	for index = 1, 8 do
		local words = display.slots[index].words
		check(words:GetStringHeight() <= 2 * 16, ("slice %d's words take two lines at most"):format(index))
	end
	local _, gap = nil, 2 * UI.RingRadius(8) * math.sin(math.pi / 8)
	check(slot.words:GetWidth() < gap, "narrower than the gap to a neighbour")

	-- Point up: slice 1 is lit, its words gold, the middle names it.
	MOCK.Stick(0, 0.95)
	display:GetScript("OnUpdate")(display, 0.02)
	local r, g, b = slot.words:GetTextColor()
	check(r > 0.9 and g > 0.7 and b < 0.3, "the pointed phrase turns gold")
	contains(display.name:GetText(), "On my way", "the middle names it")
	MOCK.Stick(0.95, 0)
	display:GetScript("OnUpdate")(display, 0.02)
	r, g, b = slot.words:GetTextColor()
	check(r > 0.9 and g > 0.9 and b > 0.9, "and back to white when the stick moves on")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)

	-- A spell in the ring keeps its picture; a phrase beside it shows words.
	MOCK.spells[10290] = { "Devotion Aura", 135893 }
	ns.SetRingSlice("quickchat", 9, { kind = "spell", id = 10290, name = "Devotion Aura" })
	MOCK.Triggers(true, false)
	MOCK.Press("PAD4")
	local spell
	for index, action in ipairs(display.used) do
		if action.kind == "spell" then spell = display.slots[index] end
	end
	check(spell and spell.icon:IsShown() and spell.border:IsShown(), "a spell keeps its icon and border")
	check(not (spell.words and spell.words:IsShown()), "and shows no words")
	MOCK.Stick(0, 0)
	MOCK.Press("PAD4", true)
	ns.RemoveRingSlice("quickchat", 9)

	-- The Rings page draws it the same way.
	ns.db.welcomed = true
	UI.Open("Rings", "Rings")
	equal(UI.RingEdit.id, "quickchat", "Quick Chat is the first card")
	MOCK.Pad("PAD1")
	equal(UI.CurrentPage(), UI.RingsPage, "Cross opens it in the editor")
	local drawn = UI.RingsPage.drawing.slots[1]
	check(drawn.words and drawn.words:IsShown(), "the Rings page shows the phrase's words")
	equal(drawn.words:GetText(), "On my way", "the same words")
	check(not drawn.icon:IsShown() and not drawn.plus:IsShown(), "no picture, no +")
	UI.Toggle() -- (closes the window)

	-- On the screen and clean at every size.
	for _, size in ipairs(MOCK.SCREENS) do
		MOCK.uiParentSize = { size[1], size[2] }
		MOCK.Triggers(true, false)
		MOCK.Press("PAD4")
		MOCK.Flush()
		MOCK.ResolveLayout()
		for _, problem in ipairs(LayoutFailures(UI.CheckOnScreen({ display }))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
		for _, problem in ipairs(LayoutFailures(UI.CheckLayout(display))) do
			check(false, ("%dx%d: %s"):format(size[1], size[2], problem.text))
		end
		MOCK.Stick(0, 0)
		MOCK.Press("PAD4", true)
	end
	ns.SetBind("LT", "top", "combat", nil)
end

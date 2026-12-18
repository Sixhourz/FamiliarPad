-- Interact Prompt is On out of the box (the author, 18 Dec), but a player who saved it Off keeps Off.

function BeforeLoad()
	FamiliarPadDB = { prompt = { on = false } }
end

function Run(ns)
	equal(ns.PromptOn(), false, "saved Off: still Off")
	equal(ns.db.prompt.spot, "left", "and the rest of its settings filled in")
end

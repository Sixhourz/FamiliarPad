-- Keybindings › Config: how the buttons behave, and this spec's buttons as a whole (the author,
-- 9 Dec: "they're 2 tabs. Config + Binds"). Board D3. What is on each button is Your Buttons and All Actions.
--   Hold Time: how long a press is before it is a Hold (it was under Your Controller).
--   Out of Combat Buttons: off, no button uses its Out of Combat action; they stay saved.
--   Copy From Another Spec: this spec gets the other spec's buttons, as FamiliarPad saved them.
--   Double Tap {lt} / {rt}, Double Tap Speed: Core/DoubleTap.lua (both Off at first).
--   Reset Keybindings: every bind off this spec (it was under Profiles; renamed in redesign
--   group 2 so it no longer shares Triangle's word, Reset To Default).
-- The last two change every button at once. There is no question first (the author's pick, 10 Dec):
-- an Undo row shows under them while Undo works (10 minutes, this spec, until the game
-- restarts), with the time left. Focus stays where it was, so a second press of A doesn't
-- undo at once; Undo is one Down away. Board G2Config.

local _, ns = ...
local UI = ns.UI

local pick -- the spec Copy From Another Spec points at

-- The other specs that have a button saved: { group, name }.
local function Others()
	local list = {}
	for group, binds in pairs(ns.char.binds or {}) do
		if group ~= ns.TalentGroup() and type(binds) == "table" then
			local some = false
			for _, spots in pairs(binds) do
				some = some or (type(spots) == "table" and next(spots) ~= nil)
			end
			if some then
				table.insert(list, { group, ns.SpecName(group) })
			end
		end
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end
local function Choices()
	local list = Others()
	if #list == 0 then
		list[1] = { 0, "No Other Spec Yet" }
	end
	return list
end

-- This spec's buttons become the other spec's. Returns true if they did.
function ns.CopySpec(group)
	local binds = group ~= ns.TalentGroup() and ns.char.binds and ns.char.binds[group]
	if type(binds) ~= "table" then
		return false
	end
	return ns.ApplyProfile({ binds = ns.CopyTable(binds) }, "copied spec " .. tostring(group))
end

-- What a reset leaves: every button as FamiliarPad starts, the game's own and FamiliarPad's targeting.
local RESET_SAID = "Every button is back to how FamiliarPad starts: the game's own, and FamiliarPad's targeting on {lb} and {rb} while FamiliarPad's Targeting is on."

local function RefreshAll(page)
	if page.items and UI.ArrangeDocked then
		UI.ArrangeDocked(page)
	end
	for _, row in ipairs(page.rows) do
		if row.choicesFn then
			row.choices = row.choicesFn()
		end
		if row.frame then
			UI.RefreshRow(row)
		end
	end
end

UI.AddPage({
	section = "Keybindings",
	tab = "Config",
	title = "Config",
	sub = "How the buttons behave. What is on them: Your Buttons and All Actions.",
	Show = function(page)
		RefreshAll(page)
	end,
	Build = function(page, frame)
		UI.StandardPage(page, frame, {
			{
				{ "How Buttons Behave", {
					{ label = "Hold Time", kind = "choice", default = 3,
						choices = { { 2, "0.4 s" }, { 3, "0.6 s" }, { 4, "0.8 s" }, { 5, "1.0 s" } },
						get = function() return ns.db.holdTicks end,
						set = function(value) ns.SetHoldTicks(value) end,
						about = "How long a button is held before its Hold action fires in place of its press. Shorter: Hold actions come sooner. Longer: fewer by mistake. Changed in a fight, it takes effect once the fight ends." },
					{ label = "Hold Timer", kind = "choice", default = "both",
						choices = UI.HoldTimer.MODES,
						get = function() return UI.HoldTimer.Mode() end,
						set = function(value)
							UI.HoldTimer.SetMode(value)
							ns.SyncHoldClock()
						end,
						about = "A ring fills round a held button on the bar; full, letting go does the Hold.\nBar and Crosshair: a small copy under the crosshair too.\nOff: no ring." },
					{ label = "Hold Timer Delay", kind = "choice", default = 2,
						choices = UI.HoldTimer.DELAYS,
						get = function() return UI.HoldTimer.Delay() end,
						set = function(value)
							ns.db.holdTimerDelay = value
							ns.SyncHoldClock()
						end,
						about = "How long a button is held before the hold timer shows, so a quick tap never shows it. As long as the Hold Time or longer: the ring shows only once it is full." },
					{ label = "Crosshair Hold Ring Size", kind = "choice", default = UI.HoldTimer.CROSS_DEFAULT,
						choices = UI.HoldTimer.CROSS_SIZES,
						dim = function() return UI.HoldTimer.Mode() ~= "both" end,
						get = function() return UI.HoldTimer.CrossSize() end,
						set = function(value) ns.db.holdTimerCrossSize = value end,
						about = "How big the hold timer's copy on the crosshair is, with the Hold's picture in its middle. Small is the game's own swing timer's size. Only with Hold Timer: Bar and Crosshair." },
					{ label = "Out of Combat Buttons", kind = "toggle", default = true,
						get = function() return ns.db.idleButtons end,
						set = function(value) ns.SetIdleButtons(value) end,
						about = "On: a button can do something else out of a fight (a mount, food), its Out of Combat action. Off: every button does its In Combat action all the time; the Out of Combat actions stay saved." },
					{ label = "{menu} Opens FamiliarPad's Main Menu", kind = "toggle", default = true,
						get = function() return ns.db.mainMenu.start end,
						set = function(value)
							ns.MainMenu.SetStart(value)
							RefreshAll(page) -- ({menu} Goes Back First greys with it)
						end,
						about = "On: {menu} opens FamiliarPad's Main Menu, with everything on the game's own menu wheel, with FamiliarPad's own on its first page. Off: {menu} opens the game's own wheel again. Turning FamiliarPad off gives it back too." },
					{ label = "{menu} Goes Back First", kind = "toggle", default = false,
						get = function() return ns.MainMenu.BackFirst() end,
						set = function(value) ns.MainMenu.SetBackFirst(value) end,
						dim = function() return not ns.db.mainMenu.start end,
						about = "On: {menu} closes what is open first (a window, a pop-up, a spell waiting for its target), then clears your target, then opens the Main Menu.\nIn a fight: clears the target, then the Main Menu.\nOff: {menu} opens the Main Menu at once.\nNeeds: {menu} Opens FamiliarPad's Main Menu." },
					{ label = "Spellbook Opens Quick Bind", kind = "toggle", default = true,
						get = function() return ns.db.spellbookQuickBind end,
						set = function(value)
							ns.db.spellbookQuickBind = value
							if UI.GameBind then UI.GameBind.Refresh() end
						end,
						about = "On: in the spellbook, {left} (Bind) opens Quick Bind with that spell; {top} (Edit Action Bar) opens Quick Bind.\nOff: the game's own Bind and Edit Action Bar.\nBag items: Quick Bind is on the Item Menu either way." },
					{ label = "Flyouts Open as Rings", kind = "toggle", default = true,
						get = function() return ns.db.flyoutRings end,
						set = function(value)
							ns.db.flyoutRings = value
							ns.ApplyBinds("Flyouts Open as Rings " .. (value and "On" or "Off"))
						end,
						about = "On: a spellbook flyout (Blessings, Portals) on a button opens as a ring: hold, point the stick, let go. Quick Bind can put one on any button.\nOff: the game's pop-up, only on {dpad} or with {lt} or {rt} held." },
				} },
			},
			{
				-- (Double Tap, Core/DoubleTap.lua. Board DoubleTap, 1: a group of its own, each
				-- trigger its own switch, both Off at first.)
				{ "Double Tap", {
					{ label = "Double Tap {lt}", kind = "toggle", default = false,
						get = function() return ns.DoubleTapOn("LT") end,
						set = function(value) ns.SetDoubleTap("LT", value) end,
						about = "Tap {lt}, then hold it: a set of its own.\nBind it in Quick Bind or All Actions. Off: {lt} is the game's, as before; the set's binds stay saved." },
					{ label = "Double Tap {rt}", kind = "toggle", default = false,
						get = function() return ns.DoubleTapOn("RT") end,
						set = function(value) ns.SetDoubleTap("RT", value) end,
						about = "Tap {rt}, then hold it: a set of its own.\nBind it in Quick Bind or All Actions. Off: {rt} is the game's, as before; the set's binds stay saved." },
					{ label = "Double Tap Speed", kind = "choice", default = "fast", choices = ns.DOUBLE_TAP_SPEEDS,
						get = function() return ns.DoubleTapSpeed() end,
						set = function(value) ns.SetDoubleTapSpeed(value) end,
						about = "How soon the second press must follow the tap.\nFast: about 0.3 s, so a trigger pressed again soon after never opens it by mistake.\nNormal: about 0.5 s.\nSlow: about 0.9 s." },
				} },
			},
			{
				-- (How the window itself opens and moves: from Help and Your Controller, the review of
				-- 15 Dec, so every setting of how FamiliarPad behaves is on one page.)
				{ "FamiliarPad's Window", {
					{ label = "Hold {l3} + {r3} to Open", kind = "toggle", default = ns.defaults.holdToOpen,
						get = function() return ns.db.holdToOpen end,
						set = function(value) ns.db.holdToOpen = value end,
						about = "Hold both sticks in for a second: FamiliarPad opens or closes, from anywhere, in a fight too." },
					-- (The look pass, 11 Dec: the one setting for its motion and sound. Off keeps the art.)
					{ label = "Motion and Sound", kind = "toggle", default = true,
						get = function() return ns.db.motion ~= false end,
						set = function(value) ns.db.motion = value and true or false end,
						about = "On: the focus glides, pages fade in, and the game's interface sounds play.\nOff: still and quiet.\nIn a fight: never." },
				} },
			},
			{
				-- (Shared binds, Core/Shared.lua; docs/SPEC.md "Shared binds", promise 5. The game's own words.)
				{ "Every Character", {
					{ label = ns.GameText("CHARACTER_SPECIFIC_KEYBINDINGS", "Character Specific Keybindings"), kind = "toggle", default = false,
						get = function() return ns.char.ownBinds end,
						set = function(value)
							if value then
								ns.SetOwnBinds(true)
								RefreshAll(page)
								UI.ShowResult(page, "This character keeps its binds as its own now. Nothing it binds goes to other characters.")
								return
							end
							UI.Confirm("Share Binds Again?", "This character's own binds that aren't spells go, and every character's shared binds and Button Layout come in. Spells stay.", "Share", function()
								ns.SetOwnBinds(false)
								RefreshAll(page)
								UI.ShowResult(page, "This character shares binds with every character again.")
							end, { yesFirst = true })
							RefreshAll(page)
						end,
						about = "Off: binds that aren't spells (Mount, menus, targeting, items, quick chat) and the Button Layout are the same on every character, as the game's key bindings are; spells are each character's own, as its action bars are.\nOn: this character keeps its own binds, and nothing it binds reaches other characters." },
				} },
				{ "This Spec's Buttons", {
					{ label = "Copy From Another Spec", kind = "choice", choicesFn = Choices, choices = Choices(),
						get = function()
							local list = Others()
							local found = false
							for _, choice in ipairs(list) do
								found = found or choice[1] == pick
							end
							if not found then
								pick = list[1] and list[1][1] or 0
							end
							return pick
						end,
						set = function(value) pick = value end,
						openLabel = "Copy",
						-- (The box lists each button that changes, from and to, before anything does: spec
						-- part F, the from-to box of the Reset mockup.)
						open = function()
							local from = pick
							if not (from and from ~= 0 and ns.char.binds[from]) then
								return
							end
							local changes = UI.BindChanges(ns.char.binds[from])
							if #changes == 0 then
								UI.ShowResult(page, ("%s has the same buttons as this spec: nothing changes."):format(ns.SpecName(from)))
								return
							end
							UI.Confirm(("Copy From %s?"):format(ns.SpecName(from)), "These buttons change on this spec:", "Copy", function()
								if ns.CopySpec(from) then
									RefreshAll(page)
									UI.ShowResult(page, ("This spec has the buttons of %s now. Undo is under Reset Keybindings, for 10 minutes."):format(ns.SpecName(from)))
								end
							end, { changes = changes, after = ns.SharedBindsOn() and "Shared binds (not spells) change for every character too. Undo puts them back, for 10 minutes." or "Nothing else changes. Undo puts them back, for 10 minutes.", yesFirst = true })
						end,
						about = "Each spec keeps its own buttons.\n{dpadlr}: pick another spec.\n{bottom}: list what would change; {bottom} again copies its buttons here.\nUndo: under Reset Keybindings, for 10 minutes.\nNot copied: spells bound there with the spellbook's own Bind." },
					{ label = "Reset Keybindings", kind = "text", get = function() return "As FamiliarPad starts" end,
						openLabel = "Reset",
						open = function()
							if ns.ResetProfile() then
								RefreshAll(page)
								UI.ShowResult(page, RESET_SAID)
							end
						end,
						about = "Takes every bind off this spec, and shared binds (not spells) off every character unless Character Specific Keybindings is On. " .. RESET_SAID .. " It happens at once, with no question: an Undo row shows under this one for 10 minutes." },
					{ label = "Undo", kind = "text",
						follows = true, -- (in view with Reset Keybindings: Undo is one Down away)
						shown = function() return ns.CanUndo() end,
						get = function()
							local left = ns.UndoLeft()
							return left and ("%d:%02d left"):format(math.floor(left / 60), math.floor(left % 60)) or ""
						end,
						openLabel = "Undo",
						open = function()
							local _, why = ns.UndoLeft()
							if ns.UndoProfile() then
								UI.Select(page, page.selected - 1)
								RefreshAll(page)
								UI.ShowResult(page, why == "reset" and "Your binds are back, as they were before the reset." or "This spec's own buttons are back.")
							end
						end,
						about = "Puts back this spec's buttons, rings and bar from before the last Reset Keybindings, Copy From Another Spec or profile copy. Anything bound since then goes.\nFor: 10 minutes, this spec, until the game restarts." },
				} },
			},
		})
	end,
})

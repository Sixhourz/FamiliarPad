-- Live preview (the author picked, 8 Dec): a setting whose change shows on the screen itself is
-- shown there, on the real bar, ring, cast bar or nameplates, and not as a drawing in a box. A
-- page with such settings says so with page.live, and opens docked: the window as one column
-- down a side of the screen (UI/Shell.lua, UI/Rows.lua), for the whole page, so nothing jumps
-- about as the rows are walked.
--
--   page.live = {
--     side = "left" or "right",     where the window docks: the side away from what changes
--     note = "text",                the line under About this setting
--     Start = fn(page),             the page shows: get the real thing on screen (a test cast,
--     Stop = fn(page),              a ring held open, the bar playing its layer change); undo it
--     Target = fn() frame or nil,   the frame to mark as Live (nil: nothing to mark, the
--   }                               nameplates around the player or the feel of the camera)
--
-- The mark is a light edge round the real thing and a tag over it, "Live · Layout: Row", that
-- follows the row picked. It is the text colour, never gold (redesign group 1: gold is only
-- where you are, so two gold edges would read as two focuses). It belongs to the thing it marks, so it hides and moves with it.
-- Nothing here runs in a fight: the window closes when one starts.

local _, ns = ...
local UI = ns.UI
local C = UI.COLOR

local Live = {}
UI.Live = Live

local mark -- the edge and its tag
local showing -- the page whose live preview runs

local function Try(what, fn, ...)
	local ok, problem = pcall(fn, ...)
	if not ok then
		ns.Log("error", "live %s: %s", what, tostring(problem))
	end
end

local function MakeMark()
	mark = CreateFrame("Frame", nil, UIParent)
	UI.Name(mark, "live.mark", "overhang")
	mark:SetFrameStrata("HIGH")
	mark.lines = { UI.Line(mark, "TOP"), UI.Line(mark, "BOTTOM"), UI.Line(mark, "LEFT"), UI.Line(mark, "RIGHT") }
	for _, line in ipairs(mark.lines) do
		UI.Fill(line, C.text)
		if line:GetHeight() == 1 then line:SetHeight(2) else line:SetWidth(2) end
	end
	mark.tag = CreateFrame("Frame", nil, mark)
	UI.Name(mark.tag, "live.tag", "overhang")
	mark.tag:SetHeight(20)
	mark.tag:SetPoint("BOTTOMLEFT", mark, "TOPLEFT", 0, 2)
	UI.Background(mark.tag, C.box)
	UI.Outline(mark.tag, 1, C.text)
	mark.text = UI.Text(mark.tag, "GameFontNormalSmall", C.text)
	mark.text:SetPoint("LEFT", 8, 0)
	mark.text:SetWordWrap(false)
	mark:Hide()
	UI.AddRoot(mark, true)
end

-- Puts the mark round a frame (nil takes it away). The mark is the frame's own child, so it
-- shows only while the frame does.
function Live.Mark(target, text)
	if not mark then
		if not target then
			return
		end
		MakeMark()
	end
	mark.target = target
	if not target then
		mark:Hide()
		mark:SetParent(UIParent)
		return
	end
	mark:SetParent(target)
	mark:SetFrameStrata(text and "FULLSCREEN" or "HIGH") -- (Quick Bind's is over the lit bar)
	mark:ClearAllPoints()
	mark:SetPoint("TOPLEFT", target, "TOPLEFT", -8, 8)
	mark:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 8, -8)
	mark:Show()
	-- (With its own words: the same mark for something that isn't a live setting, as Quick
	-- Bind's button picked.)
	if text then
		mark.text:SetText(text)
		mark.tag:SetWidth(math.floor((mark.text:GetStringWidth() or 60) + 16))
	end
end

-- What the tag says: "Live", then the row picked and its value.
function Live.Label(page, text)
	if page ~= showing then
		return
	end
	-- (A change may have made the thing to mark, or swapped it: ask again.)
	local target = page.live.Target and page.live.Target() or nil
	if target ~= (mark and mark.target) then
		Live.Mark(target)
	end
	if UI.FitDocked then
		UI.FitDocked(page) -- (the piece may have moved or grown: the docked window keeps clear)
	end
	if not mark then
		return
	end
	text = "Live" .. (text and (" · " .. text) or "")
	mark.text:SetText(text)
	mark.tag:SetWidth(math.floor((mark.text:GetStringWidth() or 60) + 16))
end

function Live.Start(page)
	if showing == page or not page.live then
		return
	end
	Live.Stop()
	showing = page
	if page.live.Start then
		Try("start", page.live.Start, page)
	end
	local row = page.rows and page.rows[page.selected or 1]
	Live.Label(page, row and (row.label .. ": " .. UI.RowValue(row)) or nil)
	ns.Log("ui", "live: %s%s", page.section, page.tab and (" › " .. page.tab) or "")
end

function Live.Stop()
	local page = showing
	if not page then
		return
	end
	showing = nil
	Live.Mark(nil)
	if page.live.Stop then
		Try("stop", page.live.Stop, page)
	end
end

function Live.Showing()
	return showing
end

function Live.MarkFrame()
	return mark
end

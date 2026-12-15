-- Checking the layout without looking at it, taken from Hitlist (the author's own addon,
-- UI/Debug.lua there). UI.CheckLayout(root) measures every shown part under root and says
-- where something is wrong: OUT (a part reaching out of its parent), OVER (two pieces of text
-- or buttons on top of each other), CUT (text cut short), TIGHT (neighbours closer than the
-- spacing allows), ZERO (a part with no size), OFFGRID (a row of a height the theme doesn't
-- have), RAWKEY (a button's token, "{lt}", showing as text instead of the button's picture),
-- OVERFIT and TINY (a piece breaking the one sizing rule, UI/Fit.lua). UI.CheckOnScreen adds
-- OFFSCREEN for pieces on the screen itself. /fpad debug
-- layout runs both on what is showing and writes the report to the debug log. The tests run
-- the same check on their stand-in for the game (tests/test_layout.lua).
--
-- It asks the game only where things are and what they say (GetLeft, GetTop, GetWidth,
-- GetHeight, IsShown, GetStringWidth, GetStringHeight, IsTruncated, GetText, GetJustifyH,
-- GetParent, GetChildren, GetRegions, GetObjectType), so it reads the same in both.
--
-- UI.Name(frame, "keybindings.row") names a part for the report. UI.Name(frame, name,
-- "overhang") is for a part meant to reach out of its parent (a badge), and "overlay" for one
-- meant to lie over its neighbours: those aren't reported.

local _, ns = ...
local UI = ns.UI
UI.SIZES = UI.SIZES or { row = 34, smallRow = 28, header = 22 }

-- How far apart is too close, and how much out of line counts: a pixel either way is
-- rounding, not a mistake.
local SLACK = 1
local TIGHT_GAP = 4
-- (A page's column, which reaches its aside: the BAND check.)
local COLUMNS = { ["page.body"] = true, ["rules.box"] = true }
local SCROLL_GAP = 8 -- (between a list's rows, focus outline included, and its scroll bar)
-- Neighbours that share an edge (a switch's choices, each 1 over the last) overlap by a unit,
-- a little more once the game rounds them to whole pixels: that's not on top of each other.
local SHARED_EDGE = 1.5
local ROUNDING = 0.5 -- a part narrower or shorter than this has no size

-- Names a part (a frame or one of its textures or font strings) for the layout report; how is
-- "overhang" or "overlay", or nil (see above).
function UI.Name(object, name, how)
	object.padlineName = name
	object.padlineOverhang = how == "overhang" or nil
	object.padlineOverlay = how == "overlay" or nil
	object.padlineScroll = name == "scrollbar" or nil
	-- (The window's tabs sit 1 apart on purpose, as Blizzard's own do: not too close.)
	object.padlineTab = name == "rail.tab" or name == "tabs.tab" or nil
	return object
end

-- The heights a row may be: every number in UI.SIZES.
local function RowHeights()
	local heights = {}
	for _, value in pairs(UI.SIZES) do
		if type(value) == "number" then
			heights[value] = true
		end
	end
	return heights
end

-- A part's rectangle, { left, top, right, bottom } in the game's units (y grows upward), or
-- nil if nothing places it.
-- (A part drawn at a scale of its own, UI.Fit's, measures in its own units: the check turns them into
-- the root's, boxUnit being the root's scale on the screen.)
local boxUnit
local function Box(object)
	local left, top = object:GetLeft(), object:GetTop()
	if not left or not top then
		return nil
	end
	local width, height = object:GetWidth() or 0, object:GetHeight() or 0
	local ratio = boxUnit and object.GetEffectiveScale and (object:GetEffectiveScale() or boxUnit) / boxUnit or 1
	if ratio ~= 1 then
		left, top, width, height = left * ratio, top * ratio, width * ratio, height * ratio
	end
	return { left = left, top = top, right = left + width, bottom = top - height, width = width, height = height }
end

-- Where a font string's letters are: as wide as its text (or the room it has, if less), set
-- left, right or in the middle as it's justified, and as tall as its lines.
local function Ink(object, box)
	local ratio = boxUnit and object.GetEffectiveScale and (object:GetEffectiveScale() or boxUnit) / boxUnit or 1
	local width = math.min(box.width, (object:GetStringWidth() or box.width) * ratio)
	local height = math.min(box.height, object.GetStringHeight and object:GetStringHeight() * ratio or box.height)
	local justify = object.GetJustifyH and object:GetJustifyH() or "LEFT"
	local left = box.left
	if justify == "RIGHT" then
		left = box.right - width
	elseif justify == "CENTER" then
		left = box.left + (box.width - width) / 2
	end
	local top = box.top - (box.height - height) / 2
	return { left = left, top = top, right = left + width, bottom = top - height, width = width, height = height }
end

local function Inside(box, clip)
	return box.left >= clip.left - SLACK and box.right <= clip.right + SLACK
		and box.top <= clip.top + SLACK and box.bottom >= clip.bottom - SLACK
end

local function IsText(object)
	return object:GetObjectType() == "FontString"
end

local function IsButton(object)
	local kind = object:GetObjectType()
	return kind == "Button" or kind == "CheckButton"
end

-- Whether a part is FamiliarPad's own, for OUT: one it named, or text on a frame it named. The
-- art and pieces of Blizzard's templates (a window's frame, a close button, a checkbox's
-- label beside it, a scroll bar's arrows) often reach out of their frames on purpose.
local function OurPart(object)
	if object.padlineName then
		return true
	end
	local parent = object:GetParent()
	return IsText(object) and parent ~= nil and parent.padlineName ~= nil and parent:GetObjectType() ~= "CheckButton"
end

local function Round(value)
	return math.floor(value * 10 + 0.5) / 10
end

-- How the report names a piece: the nearest named part, then the piece's kind and its text.
local function Label(object, owner)
	local name = object.padlineName or owner or "?"
	if not object.padlineName then
		name = name .. "/" .. object:GetObjectType()
	end
	local text = object.GetText and object:GetText()
	if (type(text) == "string" or type(text) == "number") and text ~= "" then
		text = tostring(text)
		text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A:([^:|]*).-|a", "<%1>")
			:gsub("\n", " ")
		if #text > 48 then
			text = text:sub(1, 45) .. "..."
		end
		name = ("%s %q"):format(name, text)
	end
	return name
end

-- Checks the layout under root (the window, by default). Returns the problems, each
-- { flag, text }, and the named parts' places, each a line of text, relative to root's top
-- left. Flags: OUT (reaches out of its parent by more than a pixel), OVER (two pieces of text
-- or buttons side by side overlap), CUT (text cut short, with "..."), TIGHT (neighbours on a
-- row closer than 4, but for the window's tabs), ZERO (no width or height, or shown with no place at all), OFFGRID (a row of a height UI.SIZES lacks).
function UI.CheckLayout(root)
	root = root or ns.UI.window
	local problems, parts = {}, {}
	boxUnit = root and root.GetEffectiveScale and root:GetEffectiveScale() or nil
	local rootBox = root and root:IsShown() and Box(root)
	if not rootBox then
		boxUnit = nil
		return problems, parts
	end
	local heights = RowHeights()

	local function Report(flag, object, owner, box, detail)
		table.insert(problems, {
			flag = flag, name = object.padlineName or owner,
			text = ("%-7s %s  %s,%s %sx%s%s"):format(flag, Label(object, owner), Round(box.left - rootBox.left),
				Round(rootBox.top - box.top), Round(box.width), Round(box.height), detail and "  " .. detail or ""),
		})
	end

	-- Text and buttons side by side under one parent: on top of each other, or too close.
	local function Siblings(pieces)
		for i = 1, #pieces do
			local a = pieces[i]
			for j = i + 1, #pieces do
				local b = pieces[j]
				-- (A row's control is checked against its label only: the value inside its box is
				-- meant to be there.)
				local control = a.object.padlineControl or b.object.padlineControl
				local skip = control and not (a.object.padlineLabel or b.object.padlineLabel)
				local across = math.min(a.ink.right, b.ink.right) - math.max(a.ink.left, b.ink.left)
				local down = math.min(a.ink.top, b.ink.top) - math.max(a.ink.bottom, b.ink.bottom)
				if skip then
					-- (two parts of one control, or a control and its value)
				elseif across > SHARED_EDGE and down > SLACK then
					Report("OVER", a.object, a.owner, a.box, "under " .. Label(b.object, b.owner))
				elseif down > SLACK and across <= 0 and -across < ((a.object.padlineScroll or b.object.padlineScroll) and SCROLL_GAP or TIGHT_GAP)
					and not (a.object.padlineTab and b.object.padlineTab) then
					Report("TIGHT", a.object, a.owner, a.box, ("%s from %s"):format(Round(-across), Label(b.object, b.owner)))
				end
			end
		end
	end

	-- One part: measured, checked against its parent's rectangle (clip: the scroll frame's view,
	-- for what's in a scroll frame; parts not wholly in view are skipped).
	local function Check(object, owner, parentBox, clip, isScrollChild)
		local box = Box(object)
		if not box then
			-- Shown but nowhere: a named part or a button the game can't place (one anchor and
			-- no size, or anchored to such a frame) isn't drawn at all.
			if object.padlineName or IsButton(object) then
				Report("ZERO", object, owner, { left = rootBox.left, top = rootBox.top, width = 0, height = 0 },
					"shown, but has no place (no size, or anchored to a frame with none)")
			end
			return nil
		end
		if clip and not isScrollChild and not Inside(box, clip) then
			return nil
		end
		if object.padlineName then
			table.insert(parts, ("%s  %s,%s %sx%s"):format(object.padlineName, Round(box.left - rootBox.left),
				Round(rootBox.top - box.top), Round(box.width), Round(box.height)))
		end
		local text = IsText(object) and object:GetText()
		if ns.Secret(text) then
			text = "?" -- (a count on the bar the game keeps secret: it is there, that's all we may know)
		end
		local empty = IsText(object) and (text == nil or text == "")
		-- (A line drawn straight up or straight across has a box with no width or no height: it
		-- is drawn all the same. The author's report, 9 Dec: "ZERO ring/Line 0x88.8" on a ring of four.)
		local line = object:GetObjectType() == "Line"
		if not empty and not line and (box.width < ROUNDING or box.height < ROUNDING) then
			Report("ZERO", object, owner, box)
		end
		-- A button named as a token must have been drawn as its picture (UI.Text does it).
		if type(text) == "string" and ns.HasKeys(text) and ns.Keys(text) ~= text then
			Report("RAWKEY", object, owner, box, "a button's token shows as text, not as its picture")
		end
		-- A title in a frame's band (UI.BandTitle): nothing in it, its button pictures included,
		-- taller than the band's room.
		if object.padlineBand and not empty and IsText(object) then
			local tall = box.height -- (one line: a title in a band has no width to wrap at)
			if tall > object.padlineBand + ROUNDING then
				Report("TITLE", object, owner, box, ("%s tall in a band with room for %s"):format(Round(tall), Round(object.padlineBand)))
			end
		end
		if parentBox and not isScrollChild and not object.padlineOverhang and not empty and OurPart(object) then
			local past = math.max(parentBox.left - box.left, box.right - parentBox.right,
				box.top - parentBox.top, parentBox.bottom - box.bottom)
			if past > SLACK then
				Report("OUT", object, owner, box, ("%s past its parent"):format(Round(past)))
			end
		end
		if IsText(object) and not empty and object:IsTruncated() and not object.padlineMayCut then
			Report("CUT", object, owner, box)
		end
		local name = object.padlineName
		if object.padlineOverhang then
			name = nil -- (and its pieces, which hang out with it)
		end
		if name and name:match("row$") and not heights[math.floor(box.height + 0.5)] then
			Report("OFFGRID", object, owner, box, "not a height in UI.SIZES")
		end
		return box
	end

	local function Walk(frame, owner, parentBox, clip, isScrollChild)
		if not frame:IsShown() then
			return
		end
		owner = frame.padlineName or owner
		local box = Check(frame, owner, parentBox, clip, isScrollChild)
		if not box then
			return
		end
		local pieces = {}
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:IsShown() then
				local regionBox = Check(region, owner, box, clip)
				if regionBox and (IsText(region) and (region:GetText() or "") ~= "" or region.padlineControl) then
					table.insert(pieces, { object = region, owner = owner, box = regionBox,
						ink = IsText(region) and Ink(region, regionBox) or regionBox })
				end
			end
		end
		local scrolls = frame:GetObjectType() == "ScrollFrame"
		for _, child in ipairs({ frame:GetChildren() }) do
			if scrolls then
				-- A scroll frame's child is as tall as what it holds: only what's in view counts.
				Walk(child, owner, box, box, true)
			else
				-- (A list's scroll bar has a lane of its own: rows may not reach it. The author, 10 Dec.)
				if child:IsShown() and (IsButton(child) or child.padlineScroll or child.padlineControl)
					and (child.padlineControl or not child.padlineOverlay) then
					local childBox = Box(child)
					if childBox and childBox.width >= ROUNDING and (not clip or Inside(childBox, clip)) then
						table.insert(pieces, { object = child, owner = child.padlineName or owner, box = childBox, ink = childBox })
					end
				end
				Walk(child, owner, box, clip)
			end
		end
		Siblings(pieces)
		-- A picture beside its words shares their centre line, within 2; a row's picture is no
		-- taller than its row (overseer, the page layout batch, 11 Dec).
		local pictures, words = {}, {}
		for _, region in ipairs({ frame:GetRegions() }) do
			if region:IsShown() then
				local regionBox = Box(region)
				if regionBox and IsText(region) and (region:GetText() or "") ~= "" then
					table.insert(words, { object = region, box = regionBox, ink = Ink(region, regionBox) })
				elseif regionBox and region:GetObjectType() == "Texture" and not region.padlineOverhang
					and regionBox.width >= 10 and regionBox.width <= 48 and math.abs(regionBox.width - regionBox.height) <= 2 then
					table.insert(pictures, { object = region, box = regionBox })
				end
			end
		end
		for _, picture in ipairs(pictures) do
			local p = picture.box
			if owner and owner:match("row$") and p.height > box.height + SLACK then
				Report("TALL", picture.object, owner, p, ("%s taller than its row"):format(Round(p.height - box.height)))
			end
			-- (How near and how far off in the picture's own units: a box drawn smaller, UI.Fit's, keeps its spacing.)
			local own = boxUnit and picture.object.GetEffectiveScale and (picture.object:GetEffectiveScale() or boxUnit) / boxUnit or 1
			for _, word in ipairs(words) do
				local w = word.ink
				local beside = math.max(w.left - p.right, p.left - w.right) / own
				local down = math.min(p.top, w.top) - math.max(p.bottom, w.bottom)
				if beside >= -SLACK and beside <= 16 and down > 0 then
					local off = ((p.top + p.bottom) / 2 - (w.top + w.bottom) / 2) / own
					if math.abs(off) > 2 then
						Report("ALIGN", picture.object, owner, p, ("%s off the centre of %s"):format(Round(off), Label(word.object, owner)))
					end
				end
			end
		end
		-- A page's column reaches its aside: between them only the scroll bar's lane and one gap,
		-- never an empty band. (the author's screenshot of Edit Mode, 11 Dec.)
		local column, aside
		for _, child in ipairs({ frame:GetChildren() }) do
			if child:IsShown() and COLUMNS[child.padlineName or ""] then
				column = child
			elseif child:IsShown() and child.padlineName == "aside" then
				aside = child
			end
		end
		local columnBox, asideBox = column and Box(column), aside and Box(aside)
		if columnBox and asideBox and asideBox.left > columnBox.right then
			local band = asideBox.left - columnBox.right - ns.UI.SCROLL_LANE
			if band > ns.UI.SIZES.gap + SLACK then
				Report("BAND", column, owner, columnBox, ("%s empty before the aside"):format(Round(band)))
			end
		end
	end

	Walk(root, nil, nil, nil)
	boxUnit = nil
	-- OVERFIT / TINY: a piece under root that breaks the one sizing rule (UI/Fit.lua).
	for _, problem in ipairs(UI.FitProblems and UI.FitProblems(root) or {}) do
		table.insert(problems, problem)
	end
	return problems, parts
end

-- Pieces on the screen itself (the bar, a ring, a moved Edit Mode piece) must stay on it:
-- OFFSCREEN for any named part reaching past UIParent by more than a pixel.
function UI.CheckOnScreen(frames)
	local problems = {}
	local screen = { left = UIParent:GetLeft() or 0, top = UIParent:GetTop() or 0 }
	screen.right = screen.left + UIParent:GetWidth()
	screen.bottom = screen.top - UIParent:GetHeight()
	for _, frame in ipairs(frames) do
		if frame:IsShown() then
			local box = Box(frame)
			if box then
				-- (A scaled frame measures in its own units: turn them into the screen's.)
				local ratio = (frame:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
				for key, value in pairs(box) do
					box[key] = value * ratio
				end
				local past = math.max(screen.left - box.left, box.right - screen.right, box.top - screen.top,
					screen.bottom - box.bottom)
				if past > SLACK then
					table.insert(problems, { flag = "OFFSCREEN", name = frame.padlineName,
						text = ("OFFSCREEN %s  %s past the screen's edge"):format(frame.padlineName or "?", Round(past)) })
				end
			end
			for _, problem in ipairs(UI.FitProblems and UI.FitProblems(frame) or {}) do
				table.insert(problems, problem)
			end
		end
	end
	return problems
end

-- Every root FamiliarPad has shown: the window, and its on-screen pieces (UI.Roots, filled by each
-- file that makes one).
UI.roots = UI.roots or {}
function UI.AddRoot(frame, onScreen)
	table.insert(UI.roots, { frame = frame, onScreen = onScreen })
end

-- /fpad debug layout: the check on everything FamiliarPad shows now, written to the debug log
-- (and shown in a box when there is one). Returns the report's lines and how many problems.
function UI.LayoutReport()
	local width, height = GetPhysicalScreenSize()
	local lines = { ("layout · screen %dx%d · UI scale %.2f"):format(width, height,
		UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1) }
	local total, screenPieces = 0, {}
	for _, root in ipairs(UI.roots) do
		local frame = root.frame
		if frame:IsShown() then
			if root.onScreen then
				table.insert(screenPieces, frame)
			end
			local problems = UI.CheckLayout(frame)
			table.insert(lines, ("%s: %d problems"):format(frame.padlineName or "?", #problems))
			for _, problem in ipairs(problems) do
				table.insert(lines, "  " .. problem.text)
			end
			total = total + #problems
		end
	end
	for _, problem in ipairs(UI.CheckOnScreen(screenPieces)) do
		table.insert(lines, "  " .. problem.text)
		total = total + 1
	end
	return lines, total
end

function UI.DebugLayout()
	local lines, total = UI.LayoutReport()
	for _, line in ipairs(lines) do
		ns.Log("layout", line)
	end
	ns.Print("layout: %d problems%s", total, ns.DebugOn() and " (details in the debug log)" or "; turn debug on for details")
	if UI.ShowText then
		UI.ShowText("FamiliarPad layout", table.concat(lines, "\n"))
	end
end

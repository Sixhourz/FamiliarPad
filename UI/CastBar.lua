-- The cast bar (Interface › Cast Bar): FamiliarPad's own bar for your casts, or the game's, or none;
-- and the target's cast bar, the game's own on the Target Frame, with an orange edge when its
-- spell can be interrupted.
--
-- FamiliarPad's bar sits above FamiliarPad's bar, where the game's Cast Bar is (so Edit Mode's Cast Bar
-- piece moves it), or below the middle of the screen. It reads the game's cast functions
-- (UnitCastingInfo, UnitChannelInfo) on the spell cast events and runs only while a cast does.
-- The game's own cast bar is made see-through, never hidden or moved, so nothing taints, the
-- way the game's crossbar is (UI/Bar.lua). Latency Shading shades the end of the bar by your
-- latency (GetNetStats): a key pressed in the shade still queues the next spell in time.

local _, ns = ...
-- (The lifecycle: on with Gamepad mode.)
local part = ns.Part("CastBar")
local UI = ns.UI
local C = UI.COLOR

ns.defaults.cast = {
	show = "padline", -- "padline", "game" or "none"
	where = "bar", -- "bar" (above FamiliarPad's bar), "game" (where the game's Cast Bar is), "centre",
	-- or "edit" (where FamiliarPad Edit Mode put it: at)
	at = nil, -- { x, y }: its middle from the screen's middle, set in FamiliarPad Edit Mode
	width = 300,
	height = 18,
	name = true,
	time = "left", -- "left" (1.2 s), "total" (1.2 / 3.0 s) or "off"
	target = "game", -- "game" (on the Target Frame) or "off"
	interrupt = "edge", -- "edge" (orange edge when it can be interrupted) or "game"
	hideGame = true, -- the game's cast bar see-through while FamiliarPad's shows
	latency = true,
}

local CastBar = {}
UI.CastBar = CastBar

local ORANGE = { 1, 0.604, 0.235, 1 }
local FAILED = { 1, 0.341, 0.278, 1 }

local frame
local cast -- { name, start, finish (seconds), channel } while casting

-- (With the game's Gamepad mode off, FamiliarPad is off: the cast bars are the game's own.)
local ASLEEP = { show = "game", target = "game", interrupt = "game" }
local function Set(key)
	if ASLEEP[key] and not part.on then
		return ASLEEP[key]
	end
	return ns.db and ns.db.cast and ns.db.cast[key]
end

local function Try(what, fn)
	local ok, problem = pcall(fn)
	if not ok then
		ns.Log("error", "cast bar %s: %s", what, tostring(problem))
	end
end

local function Seconds(value)
	return ("%.1f s"):format(math.max(0, value))
end

local function TimeText(now)
	local when = Set("time")
	if not cast or when == "off" then
		return ""
	end
	local left = cast.finish - now
	if when == "total" then
		return ("%.1f / %s"):format(math.max(0, left), Seconds(cast.finish - cast.start))
	end
	return Seconds(left)
end

-- The game's cast bar art (the atlas tables, file 4505194): the fill for each kind of cast, and the
-- full bar a finished or stopped cast shows.
local FILL = { cast = "ui-castingbar-filling-standard", channel = "ui-castingbar-filling-channel",
	steel = "ui-castingbar-uninterruptable", failed = "ui-castingbar-interrupted" }
local FULL = { cast = "ui-castingbar-full-standard", channel = "ui-castingbar-full-channel",
	steel = "ui-castingbar-uninterruptable" }
local GLOW = { cast = "ui-castingbar-full-glow-standard", channel = "ui-castingbar-full-glow-channel",
	steel = "ui-castingbar-full-glow-standard" }

-- The ring's times (UI/CastRing.lua): pushback trail, red after a stop, fade.
local function Times()
	local ring = UI.CastRing
	return ring and ring.TIMES or { ghost = 0.5, stop = 0.5, fade = 0.3, ghostAlpha = 0.35 }
end

local after -- { kind = "done"/"failed"/"gone", at } while a stopped cast fades
local ghost -- { from (share), at } for half a second after pushback

local function Kind(of)
	return of.locked and "steel" or (of.channel and "channel" or "cast")
end

-- An atlas drawn only from its left end to share of it, cut, not squashed: the game's StatusBar way.
-- (Its place on its file from C_Texture.GetAtlasInfo; without that, the whole picture, stretched.)
-- (One way for every bar in the game's art, rule 9: the progress bars use it too, UI/ProgressBars.lua.)
function UI.CropAtlas(texture, parent, atlas, share, from)
	from = from or 0
	local width = parent:GetWidth()
	texture.atlasName = atlas
	if share - from <= 0.0005 then
		texture:Hide()
		return
	end
	local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
	if info and info.file then
		local left, right = info.leftTexCoord, info.rightTexCoord
		texture:SetTexture(info.file)
		texture:SetTexCoord(left + (right - left) * from, left + (right - left) * share, info.topTexCoord, info.bottomTexCoord)
	else
		texture:SetAtlas(atlas)
	end
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", parent, "TOPLEFT", width * from, 0)
	texture:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", width * from, 0)
	texture:SetWidth(math.max(1, width * (share - from)))
	texture:Show()
end
local function Crop(texture, atlas, share, from)
	UI.CropAtlas(texture, frame, atlas, share, from)
end

local function Share(now)
	local span = math.max(cast.finish - cast.start, 0.001)
	local share = math.max(0, math.min(1, (now - cast.start) / span))
	return cast.channel and (1 - share) or share
end

local function Draw(now)
	if not frame or not cast then
		return
	end
	local share = Share(now)
	local kind = Kind(cast)
	Crop(frame.fill, FILL[kind], share)
	-- The bright moving edge: the game's pip at the fill's front.
	frame.pip:SetShown(share > 0.002 and share < 0.998)
	frame.pip:ClearAllPoints()
	frame.pip:SetPoint("CENTER", frame, "LEFT", frame:GetWidth() * share, 0)
	-- Pushback: a faint trail from where the fill was, for half a second.
	local times = Times()
	if ghost and now - ghost.at < times.ghost then
		local a, b = math.min(share, ghost.from), math.max(share, ghost.from)
		Crop(frame.trail, FILL[kind], b, a)
		frame.trail:SetAlpha(times.ghostAlpha * (1 - (now - ghost.at) / times.ghost))
	else
		ghost = nil
		frame.trail:Hide()
	end
	frame.shield:SetShown(cast.locked and true or false)
	frame.time:SetText(TimeText(now))
end

local function Gone()
	cast, after, ghost = nil, nil, nil
	frame:SetScript("OnUpdate", nil)
	frame:SetAlpha(1)
	frame:Hide()
end

local function OnUpdate(_, elapsed)
	local now = GetTime()
	if after then
		local times = Times()
		local hold = after.kind == "failed" and times.stop or 0
		local gone = now - after.at
		if gone >= hold + times.fade then
			Gone()
			return
		end
		local fade = gone <= hold and 1 or (1 - (gone - hold) / times.fade)
		frame:SetAlpha(fade)
		if after.kind == "done" then
			frame.glow:SetAlpha(math.max(0, 1 - gone / times.fade)) -- (it flashes once, then goes)
		end
		return
	end
	if not cast then
		frame:SetScript("OnUpdate", nil)
		return
	end
	Draw(now)
	if now >= cast.finish then
		if cast.test and CastBar.testing then
			cast.start, cast.finish = now, now + 2 -- (the test cast runs over and over)
			return
		end
		CastBar.Stop(false)
	end
end

-- The game's own cast bar: see-through while FamiliarPad's shows (or when None is picked).
-- (the author, 12 Dec: both bars showed. The game sets its bar's alpha back to 1 at every cast start:
-- castingbarframe.lua, file 7197130, CastingBarMixin:ApplyAlpha(1.0), l.430. So after each of its
-- ApplyAlpha calls the alpha FamiliarPad wants is put back; its fade-out only plays from an alpha
-- above 0, l.765. Alpha only: never hidden or moved.)
local function GameAlpha()
	local show = Set("show")
	return (show == "none" or (show == "padline" and Set("hideGame"))) and 0 or 1
end

local function TargetAlpha()
	return Set("target") == "off" and 0 or 1
end

-- The game's bar fades by its own alpha animations (castingbarframetemplates.xml 7938754 l.5-15):
-- FadeOutAnim (1 to 0) after a finished cast, and HoldFadeOutAnim (1 for 1.0 s, then 1 to 0), which
-- PlayInterruptAnims plays on every interrupted or failed cast whatever the bar's alpha
-- (castingbarframe.lua 7197130 l.541-571, l.719-723). An alpha animation sets the frame's alpha each
-- frame while it plays, so SetAlpha(0) can't hold it: the bar showed for 1.3 s on each interrupt (the author,
-- 12 Dec). So while the bar should be see-through, those two animations fade from 0 to 0 instead;
-- their timing and the game's OnFinished stay as they are. Wanted 1 puts the game's numbers back.
local fadeNumbers = setmetatable({}, { __mode = "k" })
local FADE_ANIMS = { "FadeOutAnim", "HoldFadeOutAnim" }
local function MuteFades(bar, alpha)
	for _, key in ipairs(FADE_ANIMS) do
		local group = bar[key]
		if type(group) == "table" and group.GetAnimations then
			for _, anim in ipairs({ group:GetAnimations() }) do
				local target = anim.GetTarget and anim:GetTarget()
				if anim.SetFromAlpha and anim.GetFromAlpha and (target == nil or target == bar) then
					local numbers = fadeNumbers[anim]
					if not numbers then
						numbers = { anim:GetFromAlpha(), anim:GetToAlpha() }
						fadeNumbers[anim] = numbers
					end
					local from, to = numbers[1] * alpha, numbers[2] * alpha
					if anim:GetFromAlpha() ~= from or anim:GetToAlpha() ~= to then
						anim:SetFromAlpha(from)
						anim:SetToAlpha(to)
					end
				end
			end
		end
	end
end
CastBar.MuteFades = MuteFades

local hookedAlpha = {}
local function KeepAlpha(bar, wanted, what)
	if not bar or hookedAlpha[bar] or type(bar.ApplyAlpha) ~= "function" then
		return
	end
	hookedAlpha[bar] = true
	part.Hook(bar, "ApplyAlpha", function(self)
		-- (In the game's Edit Mode its bar shows, so its Cast Bar piece can be seen and moved.)
		if wanted() == 0 and not self.isInEditMode then
			if self:GetAlpha() ~= 0 then
				self:SetAlpha(0)
			end
			-- (ApplyAlpha also sets the widgets the game fades with the bar.)
			for widget in pairs(type(self.additionalFadeWidgets) == "table" and self.additionalFadeWidgets or {}) do
				if widget.GetAlpha and widget:GetAlpha() ~= 0 then
					widget:SetAlpha(0)
				end
			end
		end
	end, what)
end

function CastBar.GameBar()
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	if not game then
		return
	end
	KeepAlpha(game, GameAlpha, "game cast bar alpha")
	local alpha = GameAlpha()
	Try("game fades", function() MuteFades(game, alpha) end)
	local was = game:GetAlpha()
	if was ~= alpha and not (alpha == 1 and InCombatLockdown()) then
		Try("game alpha", function() game:SetAlpha(alpha) end)
	end
	-- (Logged on every load, Show change and preview end, changed or not: the overseer's ask.)
	ns.Log("ui", "game's cast bar alpha %.2f (wanted %d, Show %s)", game:GetAlpha(), alpha, tostring(Set("show")))
end

-- The target's cast bar: the game's own, see-through when Off; the orange edge on top of it.
local function TargetBar()
	return _G.TargetFrameSpellBar or (_G.TargetFrame and _G.TargetFrame.spellbar)
end

function CastBar.Target()
	local bar = TargetBar()
	if not bar then
		return
	end
	KeepAlpha(bar, TargetAlpha, "target cast bar alpha")
	local alpha = TargetAlpha()
	Try("target fades", function() MuteFades(bar, alpha) end)
	if bar:GetAlpha() ~= alpha then
		Try("target alpha", function() bar:SetAlpha(alpha) end)
	end
	if not CastBar.edge then
		local edge = CreateFrame("Frame", nil, ns.Layer)
		UI.Name(edge, "castbar.edge")
		edge:SetPoint("TOPLEFT", bar, "TOPLEFT", -2, 2)
		edge:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 2, -2)
		edge.lines = { UI.Line(edge, "TOP"), UI.Line(edge, "BOTTOM"), UI.Line(edge, "LEFT"), UI.Line(edge, "RIGHT") }
		for _, line in ipairs(edge.lines) do
			UI.Fill(line, ORANGE)
		end
		edge:Hide()
		CastBar.edge = edge
	end
	-- (In a fight the game hands these back as secret values: they can be passed on but never
	-- tested. The author, 9 Dec, got "boolean test on a secret boolean" on entering combat. A secret
	-- answer is an answer, so something is being cast; whether it can be interrupted goes
	-- straight into the edge's alpha, which takes a secret.)
	local secret = _G.issecretvalue
	local function There(value)
		return (secret and secret(value)) or value ~= nil
	end
	local name, _, _, _, _, _, _, locked = UnitCastingInfo("target")
	local casting = There(name)
	if not casting then
		local channel, _, _, _, _, _, channelLocked = UnitChannelInfo("target")
		casting, locked = There(channel), channelLocked
	end
	local edge = CastBar.edge
	local wanted = casting and Set("target") ~= "off" and Set("interrupt") == "edge"
	if not wanted then
		edge:Hide()
	elseif secret and secret(locked) then
		if edge.SetAlphaFromBoolean then
			edge:SetAlphaFromBoolean(locked, 0, 1)
			edge:Show()
		else
			edge:Hide()
		end
	else
		edge:SetAlpha(1)
		edge:SetShown(not locked)
	end
end

-- Where FamiliarPad's bar sits.
function CastBar.Place()
	if not frame then
		return
	end
	frame:ClearAllPoints()
	frame:SetWidth(Set("width") or 300)
	frame:SetHeight(Set("height") or 18)
	local where = Set("where")
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	local bar = UI.Bar and UI.Bar.root
	local at = Set("at")
	if where == "edit" and at then
		frame:SetPoint("CENTER", UIParent, "CENTER", at.x or 0, at.y or 0)
	elseif where == "game" and game then
		frame:SetPoint("CENTER", game, "CENTER")
	elseif where == "centre" then
		frame:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
	elseif bar and bar:IsShown() then
		frame:SetPoint("BOTTOM", bar, "TOP", 0, 64)
	else
		frame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 260)
	end
	frame.name:SetShown(Set("name"))
	-- The picture is the bar's height and 8 more (26 at the default 18), the pip and shield by it.
	local height = Set("height") or 18
	local picture = height + 8
	frame.icon:SetSize(picture, picture)
	frame.pip:SetSize(6, math.floor(height * 1.5 + 0.5))
	frame.shield:SetSize(math.floor(picture * 0.62 + 0.5), math.floor(picture * 0.74 + 0.5))
end

-- The bar, in the game's cast bar art (castingbarframe.xml's layers): background, fill, latency
-- shade, frame, then the pip and the finished glow on top; the spell's picture at its left end, a
-- little taller than the bar, with the game's shield on it when the cast can't be interrupted.
local function Make()
	frame = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(frame, "castbar")
	frame:SetHeight(18)
	frame:SetFrameStrata("MEDIUM")
	local function Art(layer, sub, atlas)
		local texture = frame:CreateTexture(nil, layer, nil, sub)
		if atlas then
			texture:SetAtlas(atlas)
		end
		return texture
	end
	frame.back = Art("BACKGROUND", 2, "ui-castingbar-background")
	frame.back:SetPoint("TOPLEFT", -1, 1)
	frame.back:SetPoint("BOTTOMRIGHT", 1, -1)
	frame.trail = Art("ARTWORK", 0)
	frame.trail:Hide()
	frame.fill = Art("ARTWORK", 1)
	frame.latency = UI.Fill(Art("ARTWORK", 2), { 1, 0.2, 0.2, 0.45 })
	frame.latency:SetPoint("TOPRIGHT")
	frame.latency:SetPoint("BOTTOMRIGHT")
	frame.border = Art("ARTWORK", 4, "ui-castingbar-frame")
	frame.border:SetPoint("TOPLEFT", -2, 2)
	frame.border:SetPoint("BOTTOMRIGHT", 2, -2)
	frame.glow = Art("OVERLAY", 0)
	frame.glow:SetPoint("TOPLEFT", -2, 2)
	frame.glow:SetPoint("BOTTOMRIGHT", 2, -2)
	frame.glow:Hide()
	frame.pip = Art("OVERLAY", 1, "ui-castingbar-pip")
	frame.pip:Hide()
	-- (No dark square behind the picture: the game's own cast bar Icon has none, castingbarframe.xml
	-- 5612742 l.247. The author, 12 Dec 9:28 AM CT, asked for it gone; tests/test_castbar.lua keeps it so.)
	frame.icon = Art("BACKGROUND", 1)
	frame.icon:SetPoint("RIGHT", frame, "LEFT", -4, 0) -- (4 units, as the board draws it)
	frame.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- (the game's own spell-picture edge trimmed)
	frame.shield = Art("OVERLAY", 2, "ui-castingbar-shield")
	frame.shield:SetPoint("CENTER", frame.icon, "BOTTOMRIGHT", -2, 4)
	frame.shield:Hide()
	frame.name = UI.Text(frame, "GameFontHighlightSmall", C.text)
	frame.name:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 2, 3)
	frame.time = UI.Text(frame, "GameFontHighlightSmall", C.muted)
	frame.time:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -2, 3)
	frame:Hide()
	UI.AddRoot(frame)
end

-- Your latency in seconds (GetNetStats: the larger of home and world). The cast ring uses it too.
function CastBar.LatencySeconds()
	local _, _, home, world = GetNetStats()
	return math.max(home or 0, world or 0) / 1000
end

-- The player's cast now, read from the game: { name, icon, start, finish (seconds), channel, locked
-- (can't be interrupted) }, or nil. The bar and the cast ring on the crosshair (UI/CastRing.lua)
-- both read it, so they never disagree. (A secret answer in a fight is passed on, never tested:
-- locked is then treated as interruptible.)
function CastBar.Read()
	local name, _, icon, startMS, endMS, _, _, locked = UnitCastingInfo("player")
	local channel = false
	if not name then
		local channelLocked
		name, _, icon, startMS, endMS, _, channelLocked = UnitChannelInfo("player")
		channel, locked = name ~= nil, channelLocked
	end
	if not name or not startMS or not endMS then
		return nil
	end
	local secret = _G.issecretvalue
	if secret and secret(locked) then
		locked = false
	end
	return { name = name, icon = icon, start = startMS / 1000, finish = endMS / 1000, channel = channel, locked = locked and true or false }
end

local function Latency()
	if not Set("latency") or not cast then
		frame.latency:Hide()
		return
	end
	local seconds = CastBar.LatencySeconds()
	local share = math.min(1, seconds / math.max(cast.finish - cast.start, 0.001))
	local width = frame:GetWidth() * share
	if width < 1 then
		frame.latency:Hide()
		return
	end
	frame.latency:SetWidth(width)
	frame.latency:ClearAllPoints()
	if cast.channel then -- (a channel ends at the left)
		frame.latency:SetPoint("TOPLEFT")
		frame.latency:SetPoint("BOTTOMLEFT")
	else
		frame.latency:SetPoint("TOPRIGHT")
		frame.latency:SetPoint("BOTTOMRIGHT")
	end
	frame.latency:Show()
end

-- Shows a cast (read, or the test cast) from its start: the fill, the picture, the name.
local function Show(read)
	cast, after, ghost = read, nil, nil
	CastBar.Place()
	frame:SetAlpha(1)
	frame.glow:Hide()
	frame.icon:SetTexture(read.icon or 136243) -- (the game's question mark when it gives none)
	frame.icon:SetDesaturated(false)
	frame.name:SetText(read.name)
	frame.name:SetTextColor(unpack(C.text))
	Latency()
	Draw(GetTime())
	frame:Show()
	frame:SetScript("OnUpdate", ns.Metered("CastBar", OnUpdate))
end

-- A cast starts or changes (pushback, or whether it can be interrupted): read it from the game.
function CastBar.Start()
	if Set("show") ~= "padline" then
		cast, after, ghost = nil, nil, nil
		if frame then frame:Hide() end
		return
	end
	if not frame then
		Make()
	end
	local read = CastBar.Read()
	if not read then
		return
	end
	local now = GetTime()
	if cast and not cast.test and not after and cast.name == read.name and cast.channel == read.channel then
		-- (The same cast, its end moved: pushback. Where the fill was is kept for the trail.)
		local before = Share(now)
		cast.start, cast.finish, cast.locked = read.start, read.finish, read.locked
		if math.abs(before - Share(now)) > 0.005 then
			ghost = { from = before, at = now }
		end
		Latency()
		Draw(now)
		return
	end
	Show(read)
	ns.Log("ui", "cast bar: %s %.1f s%s%s", read.name, read.finish - read.start, read.channel and " (channel)" or "",
		read.locked and " (can't be interrupted)" or "")
end

-- A cast ends, as the ring does (UI/CastRing.lua): kind "done" (it went off: the bar fills, flashes
-- once and fades), "failed" (interrupted or failed: red with the game's word in place of the name
-- for half a second, then fades), or nil (done if it ran to its end, else it only fades).
function CastBar.Stop(kind, word)
	if kind == true then
		kind = "failed"
	elseif kind == false then
		kind = nil
	end
	if not frame or not cast or after then
		return
	end
	local now = GetTime()
	if kind == nil then
		kind = now >= cast.finish - 0.15 and "done" or "gone"
	end
	local was = cast
	cast, ghost = nil, nil
	after = { kind = kind, at = now }
	frame.pip:Hide()
	frame.trail:Hide()
	frame.latency:Hide()
	frame.time:SetText("")
	if kind == "done" then
		local of = Kind(was)
		Crop(frame.fill, FULL[of], 1)
		frame.glow:SetAtlas(GLOW[of])
		frame.glow:SetAlpha(1)
		frame.glow:Show()
	elseif kind == "failed" then
		Crop(frame.fill, FILL.failed, 1)
		frame.shield:Hide()
		frame.icon:SetDesaturated(true)
		frame.name:SetText(word or _G.INTERRUPTED or "Interrupted")
		frame.name:SetTextColor(unpack(FAILED))
	end
	frame:SetScript("OnUpdate", ns.Metered("CastBar", OnUpdate))
	if not frame:IsShown() then
		Gone()
	end
end

function CastBar.Apply()
	CastBar.GameBar()
	CastBar.Target()
	CastBar.Ghost()
	if Set("show") ~= "padline" then
		if frame then Gone() end -- (picked away: it goes at once, no fade)
	else
		CastBar.Place()
		if CastBar.testing and not cast then
			CastBar.Test(true)
		end
	end
end

-- Live preview with the game's own cast bars (the author, 9 Dec: "cast bar shows nothing in live
-- preview"; 12 Dec, Target Cast Bar: "It would be nice to have it with the actual game's castbar").
-- The game draws its bars only during a real cast, and their frames are the game's to run, so
-- nothing is cast on them: a sample cast of FamiliarPad's, drawn with the game's own cast bar art
-- (castingbarframe.xml, file 5612742: CastingBarFrameBaseTemplate and SmallCastingBarFrameTemplate)
-- at the game's bar's place and size, fills over 2 seconds, again and again. Your Cast Bar: over
-- the game's (where Edit Mode put it). Target Cast Bar: where the Target Frame draws its own, with
-- the orange edge when Interruptible Spells says so. None or Off: nothing shows.
local samples = {}
local SAMPLE_TIME = 2
local function SampleTick(sample, elapsed)
	sample.at = (sample.at + elapsed) % SAMPLE_TIME
	local share = sample.at / SAMPLE_TIME
	sample.fill:SetWidth(math.max(1, (sample:GetWidth() or 0) * share))
	sample.spark:ClearAllPoints()
	sample.spark:SetPoint("CENTER", sample, "LEFT", (sample:GetWidth() or 0) * share, 0)
end
local function Sample(key)
	local sample = samples[key]
	if sample then
		return sample
	end
	sample = CreateFrame("Frame", nil, ns.Layer)
	UI.Name(sample, "castbar.sample", "overlay")
	sample:SetFrameStrata("HIGH")
	local function Art(layer, sub, atlas)
		local texture = sample:CreateTexture(nil, layer, nil, sub)
		texture:SetAtlas(atlas)
		return texture
	end
	sample.textBox = Art("BACKGROUND", 0, "ui-castingbar-textbox")
	sample.textBox:SetPoint("TOPLEFT")
	sample.textBox:SetPoint("BOTTOMRIGHT", 0, -12)
	sample.back = Art("BACKGROUND", 2, "ui-castingbar-background")
	sample.back:SetPoint("TOPLEFT", -1, 1)
	sample.back:SetPoint("BOTTOMRIGHT", 1, -1)
	sample.fill = Art("ARTWORK", 0, "ui-castingbar-filling-standard")
	sample.fill:SetPoint("TOPLEFT")
	sample.fill:SetPoint("BOTTOMLEFT")
	sample.border = Art("ARTWORK", 4, "ui-castingbar-frame")
	sample.border:SetPoint("TOPLEFT", -2, 2)
	sample.border:SetPoint("BOTTOMRIGHT", 2, -2)
	sample.spark = Art("OVERLAY", 0, "ui-castingbar-pip")
	sample.spark:SetSize(6, 16)
	sample.text = sample:CreateFontString(nil, "OVERLAY", _G.SystemFont_Shadow_Small and "SystemFont_Shadow_Small" or "GameFontHighlightSmall")
	sample.text:SetPoint("TOP", sample, "BOTTOM", 0, -1)
	sample.text:SetText("Test Cast")
	-- (Interruptible Spells, Orange edge: as CastBar.Target draws it on the game's own.)
	sample.edge = CreateFrame("Frame", nil, sample)
	sample.edge:SetPoint("TOPLEFT", -2, 2)
	sample.edge:SetPoint("BOTTOMRIGHT", 2, -2)
	for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		UI.Fill(UI.Line(sample.edge, edge), ORANGE)
	end
	sample.at = 0
	sample:SetScript("OnUpdate", ns.Metered("CastBar", SampleTick))
	sample:Hide()
	UI.AddRoot(sample, true)
	samples[key] = sample
	return sample
end

-- Lays the sample over a game frame, its size; else at a fallback place. Returns it shown.
local function SampleOn(key, game, fallback)
	local sample = Sample(key)
	sample:ClearAllPoints()
	local width, height = game and game:GetWidth() or 0, game and game:GetHeight() or 0
	if game and game:GetCenter() and width > 0 and height > 0 then
		sample:SetScale((game:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1))
		sample:SetPoint("CENTER", game, "CENTER")
		sample:SetSize(width, height)
	else
		sample:SetScale(1)
		fallback(sample)
	end
	sample.at = 0
	sample:Show()
	return sample
end

function CastBar.Ghost()
	local game = _G.PlayerCastingBarFrame or _G.CastingBarFrame
	if not (CastBar.testing and game and Set("show") == "game") then
		if samples.player then
			samples.player:Hide()
		end
		return nil
	end
	local sample = SampleOn("player", game, function(bar)
		bar:SetSize(208, 11)
		bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)
	end)
	sample.edge:Hide()
	return sample
end

-- Target Cast Bar's sample: where the Target Frame draws its cast bar, whether or not something
-- is targeted (with nothing targeted, under where the Target Frame sits).
function CastBar.TargetSample(on)
	if not (on and CastBar.testing and Set("target") ~= "off") then
		if samples.target then
			samples.target:Hide()
		end
		return nil
	end
	local target = _G.TargetFrame
	local sample = SampleOn("target", TargetBar(), function(bar)
		bar:SetSize(150, 10)
		if target and target:GetCenter() then
			bar:SetPoint("TOPLEFT", target, "BOTTOMLEFT", 25, -10)
		else
			bar:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 270, -130)
		end
	end)
	sample.edge:SetShown(Set("interrupt") == "edge")
	return sample
end

-- Live preview (UI/Live.lua): a test cast of 2 seconds, over and over, while Interface › Cast
-- Bar shows. A real cast takes the bar over; the test comes back when the page next asks.
function CastBar.Test(on)
	CastBar.testing = on or nil
	CastBar.GameBar()
	CastBar.Ghost()
	if UI.CastRing then
		UI.CastRing.Test(on) -- (the ring on the crosshair runs its own test cast beside it)
	end
	if not on then
		CastBar.TargetSample(false)
	end
	if not on then
		if frame and cast and cast.test then
			Gone()
		end
		return
	end
	if Set("show") ~= "padline" or (cast and not cast.test) then
		return
	end
	if not frame then
		Make()
	end
	local now = GetTime()
	Show({ name = "Test Cast", icon = 136243, start = now, finish = now + 2, channel = false, test = true })
	frame.latency:Hide()
end

function CastBar.Frame()
	return frame
end

function CastBar.Casting()
	return cast
end

local function Player(fn)
	return function(_, unit, ...)
		if unit == "player" then fn(...) end
	end
end
for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE" }) do
	part.On(event, Player(CastBar.Start))
end
part.On("UNIT_SPELLCAST_STOP", Player(function() CastBar.Stop() end))
part.On("UNIT_SPELLCAST_CHANNEL_STOP", Player(function() CastBar.Stop() end))
part.On("UNIT_SPELLCAST_INTERRUPTED", Player(function() CastBar.Stop("failed", _G.INTERRUPTED or "Interrupted") end))
part.On("UNIT_SPELLCAST_FAILED", Player(function()
	if not UnitCastingInfo("player") and not UnitChannelInfo("player") then
		CastBar.Stop("failed", _G.FAILED or "Failed")
	end
end))
for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_START",
	"UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
	"UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
	part.On(event, function(_, unit)
		if unit == "target" then CastBar.Target() end
	end)
end
part.On("PLAYER_TARGET_CHANGED", function() CastBar.Target() end)
part.On("PLAYER_REGEN_ENABLED", function() CastBar.GameBar() end)
part.On("PLAYER_ENTERING_WORLD", function() CastBar.Apply() end)
-- (Off: the game's cast bars as the game has them; a game bar's alpha that may not change in a fight
-- waits for its end, as the PLAYER_REGEN_ENABLED above isn't heard with it off.)
function part.Enable()
	CastBar.Apply()
end
function part.Disable()
	CastBar.Apply()
	if InCombatLockdown() then
		ns.WhenSafe("cast bar: the game's back", function()
			if not part.on then
				CastBar.GameBar()
			end
		end)
	end
end

-- FamiliarPad Edit Mode's piece (the author, 12 Dec: "I don't see fpad's castbar in edit mode"): its middle,
-- from the middle of the screen. Moving it sets Position to Where Edit Mode puts it; Reset To Default puts it
-- back above the bar. While picked, the test cast runs on it.
ns.OwnPiece({
	id = "castbar", name = "FamiliarPad Cast Bar",
	InUse = function() return Set("show") == "padline" end,
	Frame = function() return frame end,
	Size = function()
		return Set("width") or 300, (Set("height") or 18) + 8
	end,
	Preview = function(on) CastBar.Test(on) end,
	Get = function()
		if not frame then
			Make()
		end
		CastBar.Place()
		return ns.MiddleOf(frame)
	end,
	Set = function(_, x, y)
		ns.db.cast.at = { x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
		ns.db.cast.where = "edit"
		CastBar.Place()
	end,
	Reset = function()
		ns.db.cast.at, ns.db.cast.where = nil, ns.defaults.cast.where
		CastBar.Place()
	end,
	Remember = function()
		return { at = ns.db.cast.at, where = ns.db.cast.where, width = ns.db.cast.width, height = ns.db.cast.height }
	end,
	Restore = function(before)
		ns.db.cast.at, ns.db.cast.where = before.at, before.where
		ns.db.cast.width, ns.db.cast.height = before.width, before.height
		CastBar.Place()
	end,
	-- LT and RT size it while it's held, as the other pieces (the author, 14 Dec: "I use L2 and R2 to change
	-- the size"; it had no size here, so they did nothing). Options has Width and Height apart. The same
	-- range and steps as the Cast Bar page's Width and Height.
	dims = {
		step = 2,
		Forget = function() end, -- (its size is FamiliarPad's own: nothing read from the game's layout)
		{ label = "Width", step = 10, get = function() return Set("width") or 300 end,
			set = function(value)
				ns.db.cast.width = math.max(150, math.min(600, math.floor(value / 10 + 0.5) * 10))
				CastBar.Place()
			end },
		{ label = "Height", step = 2, get = function() return Set("height") or 18 end,
			set = function(value)
				ns.db.cast.height = math.max(12, math.min(32, math.floor(value / 2 + 0.5) * 2))
				CastBar.Place()
			end },
	},
})

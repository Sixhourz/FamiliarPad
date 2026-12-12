local _, ns = ...; ns.ChatHide = ns.ChatHide or {}; local NS = ns.ChatHide -- Forever Chat Toggle 0.13.1 (the author's own), copied: only the namespace, hooks and frame names changed
-- Weapon skill and profession increases ("Your skill in Swords has increased to
-- 45."). Increases in one skill update one row with the new rank.
local FALLBACK = 'Interface\\Icons\\INV_Misc_Book_11'
-- Skill line IDs to icons; other skills get the book.
local ICONS = {
    [43]='INV_Sword_04', [44]='INV_Axe_01', [45]='INV_Weapon_Bow_02', [46]='INV_Weapon_Rifle_01',
    [54]='INV_Mace_01', [55]='INV_Sword_06', [95]='Ability_Defend', [136]='INV_Staff_08',
    [160]='INV_Hammer_04', [162]='INV_Gauntlets_04', [172]='INV_Axe_09', [173]='INV_Weapon_ShortBlade_05',
    [176]='INV_ThrowingKnife_02', [226]='INV_Weapon_Crossbow_01', [228]='INV_Wand_01', [229]='INV_Spear_06',
    [473]='INV_Weapon_Hand_01',
    [129]='Spell_Holy_SealOfSacrifice', [164]='Trade_BlackSmithing', [165]='Trade_LeatherWorking',
    [171]='Trade_Alchemy', [182]='Trade_Herbalism', [185]='INV_Misc_Food_15', [186]='Trade_Mining',
    [197]='Trade_Tailoring', [202]='Trade_Engineering', [333]='Trade_Engraving', [356]='Trade_Fishing',
    [393]='INV_Misc_Pelt_Wolf_01',
}

-- Returns the skill name and its new rank.
function NS.ParseSkill(message)
    local _, a, b = NS.Feed.Match(message, {'SKILL_RANK_UP'})
    if not a then return end
    if tonumber(a) and not tonumber(b) then return b, tonumber(a) end
    return a, tonumber(b)
end
local function FindSkill(name)
    if not (C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo) then return end
    for i = 1, C_SkillInfo.GetNumSkillLines() do
        local info = C_SkillInfo.GetSkillLineInfo(i)
        if info and not info.isHeader and info.name == name then return info end
    end
end
local function Entry(name, rank)
    local info = FindSkill(name)
    local icon = info and ICONS[info.skillID]
    local color = ChatTypeInfo and ChatTypeInfo.SKILL
    return {key=name, skill=name, rank=rank, icon=icon and 'Interface\\Icons\\' .. icon or FALLBACK,
        r=color and color.r or .33, g=color and color.g or .33, b=color and color.b or 1}
end

local skills = NS.Feed.AddSource({
    id='skills', label='Skill increases',
    tip='Weapon skills, professions, first aid, cooking and fishing. Increases in one skill update one row with the new rank.',
    events={'CHAT_MSG_SKILL'},
})
function skills:OnEvent(_, message)
    if not self:Active() then return end
    local name, rank = NS.ParseSkill(message)
    if name and rank then self:Push(Entry(name, rank)) end
end
-- "Swords 46 (+2)": the latest rank, and how many increases this row has seen.
function skills:Text(row) return row.skill .. ' ' .. row.rank, row.count > 1 and '(+' .. row.count .. ')' or nil end
function skills:Tooltip(row, tip)
    tip:SetText(row.skill)
    local info = FindSkill(row.skill)
    if info and (info.maxRank or 0) > 0 then tip:AddLine(info.rank .. ' / ' .. info.maxRank, 1, 1, 1) end
end
function skills:Sample()
    if not (C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo) then return end
    for i = 1, C_SkillInfo.GetNumSkillLines() do
        local info = C_SkillInfo.GetSkillLineInfo(i)
        if info and not info.isHeader and ICONS[info.skillID] and (info.rank or 0) > 0 then return {Entry(info.name, info.rank)} end
    end
end

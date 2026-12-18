## Totems, for a shaman (Core/Totems.lua)

- **File.** Forever's shaman totems, one spell each with every rank under one name
  (SkillLineAbility x SpellName, wago.tools 1.60.1.71309): Earth: Strength of Earth, Stoneskin,
  Stoneclaw, Earthbind, Tremor, Decoy; Fire: Searing, Flametongue, Magma, Frost Resistance; Water:
  Mana Spring, Healing Stream, Mana Tide, Poison Cleansing, Disease Cleansing, Fire Resistance; Air:
  Windfury, Grace of Air, Grounding, Nature Resistance, Windwall, Sentry. Tranquil Air is not in the
  data; Fire Nova is a spell on Forever, not a totem (CF 3.9.75, TotemRange.lua). The shaman has no
  spellbook flyout for totems (SpellFlyout, no ClassMask 64), so the flyout rings never make one.
- **File.** The game's own totem bar is there (`MultiCastActionBarFrame`, Edit Mode's
  `HUD_EDIT_MODE_TOTEM_ACTION_BAR_LABEL`; `SetMultiCastSpell`, `GetMultiCastTotemSpells`,
  `C_ActionBar.GetMultiCastBarIndex` in Ketho `forever` GlobalAPI), and Call of the Elements /
  Ancestors / Spirits (66842-66844) and Totemic Recall (36936) are in the shaman's skill line. CF
  says a player used Call of the Elements in a fight (CHANGELOG 3.9.x). FamiliarPad doesn't touch
  that bar yet.
- **CF.** In a fight `GetTotemInfo` is secret (`SecretWhenTotemSlotSecret`, TotemDocumentation.lua),
  so a totem's time left or whether it is down can't be read then; your own casts can
  (`UNIT_SPELLCAST_SUCCEEDED`). FamiliarPad reads neither: Drop Next Totem goes by order alone.
- **CF.** Controller Forever drops the next totem with `/castsequence reset=combat/15 <totems>` in a
  real macro of its own (its binds `/click` an add-on button, and macro text run that way casts
  nothing). The game keeps where a sequence stands by its text (CastSequenceManager.lua), so a new
  text starts at its first step. FamiliarPad's own buttons run macro text from a key bind, as its
  Ground Spells and Start Attack do. **Unseen** for a /castsequence.

local ADDON_NAME, NS = ...

local T = NS.Templates

local function FindWidgetByLabel(cfg, label)
  for _, w in ipairs(cfg.widgets or {}) do
    if w.label == label then return w end
  end
  return nil
end

local function SetSpell(w, idx, spellName, fallbackSpellId, specId, opts)
  if not w then return end
  local resolvedName, _, sid = NS.GetSpellInfoSafe(fallbackSpellId or spellName)
  if not resolvedName then
    resolvedName, _, sid = NS.GetSpellInfoSafe(spellName)
  end
  T.SetAbilityVariant(w, idx, {
    spellInput = spellName,
    spellName  = resolvedName or spellName,
    spellId    = sid or fallbackSpellId,
    formId     = (opts and opts.formId) or "any",
    specId     = specId or "any",
  })
  if opts then
    if opts.readyGlow ~= nil then w.readyGlow = opts.readyGlow end
    if opts.rangeCheck ~= nil then w.rangeCheck = opts.rangeCheck end
  end
end

local function SetAlert(cfg, y, label, buffsCSV, iconSpellId)
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "missing_buff" and w.y == y then
      w.label = label
      w.buffsInput = buffsCSV
      w.iconSpellId = iconSpellId
      w.glow = true
      w.warnSeconds = 60
      return w
    end
  end
  return nil
end

local function BuildWarlockAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Warlock - All Specs"
  cfg.classToken = "WARLOCK"
  cfg.previewSpec = "auto"

  -- Left 3x2: Rotational Fillers, DoTs & Spec Cooldowns
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Primary Filler
  SetSpell(lt1, 1, "Shadow Bolt", 686,    "WARLOCK_AFFLICTION")
  SetSpell(lt1, 2, "Shadow Bolt", 686,    "WARLOCK_DEMONOLOGY")
  SetSpell(lt1, 3, "Incinerate",  412758, "WARLOCK_DESTRUCTION")

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Signature Spec Spell
  SetSpell(lt2, 1, "Unstable Affliction", 427717, "WARLOCK_AFFLICTION")
  SetSpell(lt2, 2, "Soul Fire",           6353,   "WARLOCK_DEMONOLOGY")
  SetSpell(lt2, 3, "Chaos Bolt",          403629, "WARLOCK_DESTRUCTION", { readyGlow = true })

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Core DoT / Proc Consumer
  SetSpell(lt3, 1, "Corruption",  172,   "WARLOCK_AFFLICTION")
  SetSpell(lt3, 2, "Immolate",    348,   "WARLOCK_DEMONOLOGY")
  SetSpell(lt3, 3, "Conflagrate", 17962, "WARLOCK_DESTRUCTION", { readyGlow = true })

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Spec Cooldown / Talent
  SetSpell(lb1, 1, "Siphon Life",   18265,  "WARLOCK_AFFLICTION")
  SetSpell(lb1, 2, "Metamorphosis", 403789, "WARLOCK_DEMONOLOGY", { readyGlow = true })
  SetSpell(lb1, 3, "Shadowburn",    17877,  "WARLOCK_DESTRUCTION")

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Shared Mana Tool
  SetSpell(lb2, 1, "Life Tap", 1454, "any")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Shared Execute / Shard Drain
  SetSpell(lb3, 1, "Drain Soul", 1120, "any")

  -- Right 3x2: Control, AoE & Defensives
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Death Coil",     6789, "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Fear",           5782, "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Howl of Terror", 5484, "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Shadow Ward",    6229, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Rain of Fire",   5740, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Banish",         710,  "any")

  -- Center Ring: Core Warlock Procs & Buffs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Nightfall",     spellName = "Nightfall",     spellId = 18094,  color = { 0.78, 0.42, 1.00, 1 } },
        { spellInput = "Soul Link",     spellName = "Soul Link",     spellId = 19028,  color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Demonic Pact",  spellName = "Demonic Pact",  spellId = 425464, color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Shadow Ward",   spellName = "Shadow Ward",   spellId = 6229,   color = { 0.95, 0.95, 1.00, 1 } },
        { spellInput = "Metamorphosis", spellName = "Metamorphosis", spellId = 403789, color = { 1.00, 0.35, 0.25, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = false
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = 0 -- Mana
      w.barColor = { 0.00, 0.75, 1.00, 1 }
      w.barTextMode = "percent"
    end
  end

  -- 3 Right-Side Missing Buff Alerts
  SetAlert(cfg, 108, "Armor",        "Demon Armor, Demon Skin", 706)
  SetAlert(cfg, 38,  "Soul Link",    "Soul Link",               19028)
  SetAlert(cfg, -32, "Demonic Pact", "Demonic Pact",            425464)

  -- Left-margin Target DoT trackers
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 66, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Corruption",
    buffsInput = "Corruption",
    iconSpellId = 172,
    unit = "target",
    debuffType = "HARMFUL",
    ownOnly = true,
    showStacks = false,
    showTimer = true,
    glow = false,
  }))
  seq = seq + 1

  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 8, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Immolate",
    buffsInput = "Immolate",
    iconSpellId = 348,
    unit = "target",
    debuffType = "HARMFUL",
    ownOnly = true,
    showStacks = false,
    showTimer = true,
    glow = false,
  }))
  cfg.nextWidgetSeq = seq + 1

  return cfg
end

NS.RegisterBuiltinPreset({
  id = "warlock_all_specs",
  classToken = "WARLOCK",
  name = "Warlock - All Specs",
  specScope = "ALL",
  description = "Affliction, Demonology, and Destruction in one HUD with DoT target trackers, procs ring, Mana bar, and Warlock buff alerts.",
  sourceUrl = "",
  build = BuildWarlockAllSpecs,
})

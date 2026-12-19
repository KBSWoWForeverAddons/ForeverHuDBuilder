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

local function BuildPriestAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Priest - All Specs"
  cfg.classToken = "PRIEST"
  cfg.previewSpec = "auto"

  -- Left 3x2: Spec Heals, Damage & Cooldowns
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Signature Spec Spell
  SetSpell(lt1, 1, "Penance",           402174, "PRIEST_DISCIPLINE", { readyGlow = true })
  SetSpell(lt1, 2, "Prayer of Mending", 401859, "PRIEST_HOLY",       { readyGlow = true })
  SetSpell(lt1, 3, "Mind Blast",        8092,   "PRIEST_SHADOW",     { readyGlow = true })

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Primary Rotational Spell
  SetSpell(lt2, 1, "Power Word: Shield", 17,     "PRIEST_DISCIPLINE")
  SetSpell(lt2, 2, "Circle of Healing",  401946, "PRIEST_HOLY",   { readyGlow = true })
  SetSpell(lt2, 3, "Shadow Word: Pain",  589,    "PRIEST_SHADOW")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Core Heal / Channel
  SetSpell(lt3, 1, "Flash Heal", 2061,  "PRIEST_DISCIPLINE")
  SetSpell(lt3, 2, "Flash Heal", 2061,  "PRIEST_HOLY")
  SetSpell(lt3, 3, "Mind Flay",  15407, "PRIEST_SHADOW")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec Cooldown / Execute
  SetSpell(lb1, 1, "Power Infusion",     10060,  "PRIEST_DISCIPLINE", { readyGlow = true })
  SetSpell(lb1, 2, "Inner Focus",        14751,  "PRIEST_HOLY",       { readyGlow = true })
  SetSpell(lb1, 3, "Shadow Word: Death", 401955, "PRIEST_SHADOW",     { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Secondary Spec Tool
  SetSpell(lb2, 1, "Pain Suppression", 402004, "PRIEST_DISCIPLINE", { readyGlow = true })
  SetSpell(lb2, 2, "Renew",            139,    "PRIEST_HOLY")
  SetSpell(lb2, 3, "Vampiric Embrace", 15286,  "PRIEST_SHADOW")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Big Heal / AoE / Defensive
  SetSpell(lb3, 1, "Greater Heal",      2060,   "PRIEST_DISCIPLINE")
  SetSpell(lb3, 2, "Prayer of Healing", 596,    "PRIEST_HOLY")
  SetSpell(lb3, 3, "Dispersion",        425294, "PRIEST_SHADOW", { readyGlow = true })

  -- Right 3x2: Dispel, Utility & Control
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Dispel Magic", 527, "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Abolish Disease", 552, "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Psychic Scream", 8122, "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Fade", 586, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Fear Ward", 6346, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Shackle Undead", 9484, "any")

  -- Center Ring: Core Priest Active Buffs & Procs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Inner Fire",     spellName = "Inner Fire",     spellId = 588,    color = { 0.95, 0.95, 1.00, 1 } },
        { spellInput = "Power Infusion", spellName = "Power Infusion", spellId = 10060,  color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Surge of Light", spellName = "Surge of Light", spellId = 431664, color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Serendipity",    spellName = "Serendipity",    spellId = 413247, color = { 0.30, 1.00, 0.45, 1 } },
        { spellInput = "Shadowform",     spellName = "Shadowform",     spellId = 15473,  color = { 0.78, 0.42, 1.00, 1 } },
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
  SetAlert(cfg, 108, "Inner Fire", "Inner Fire", 588)
  SetAlert(cfg, 38,  "Fortitude",  "Power Word: Fortitude, Prayer of Fortitude", 1243)
  SetAlert(cfg, -32, "Spirit",     "Divine Spirit, Prayer of Spirit", 14752)

  -- Left-margin Target Debuff trackers
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 66, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "SW: Pain",
    buffsInput = "Shadow Word: Pain",
    iconSpellId = 589,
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
    label = "Vamp Embrace",
    buffsInput = "Vampiric Embrace",
    iconSpellId = 15286,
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
  id = "priest_all_specs",
  classToken = "PRIEST",
  name = "Priest - All Specs",
  specScope = "ALL",
  description = "Discipline, Holy, and Shadow in one HUD with Inner Fire/Fortitude/Spirit alerts, procs ring, Mana bar, and target DoT trackers.",
  sourceUrl = "",
  build = BuildPriestAllSpecs,
})

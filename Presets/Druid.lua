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

local function BuildDruidAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Druid - All Specs"
  cfg.classToken = "DRUID"
  cfg.previewSpec = "auto"

  -- Left 3x2: Up to 4 variants per slot (Balance / Cat DPS / Bear Tank / Restoration)
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Primary Builder
  SetSpell(lt1, 1, "Wrath",         5176,   "DRUID_BALANCE")
  SetSpell(lt1, 2, "Primal Bite",   407995, "DRUID_FERAL_CAT",   { formId = "cat",  readyGlow = true })
  SetSpell(lt1, 3, "Primal Bite",   407995, "DRUID_FERAL_BEAR",  { formId = "bear", readyGlow = true })
  SetSpell(lt1, 4, "Healing Touch", 5185,   "DRUID_RESTORATION")

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Secondary Builder / DoT / HoT
  SetSpell(lt2, 1, "Starfire",     2912,   "DRUID_BALANCE")
  SetSpell(lt2, 2, "Rake",         1822,   "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lt2, 3, "Lacerate",     414644, "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lt2, 4, "Rejuvenation", 774,    "DRUID_RESTORATION")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Finisher / AoE / DoT
  SetSpell(lt3, 1, "Moonfire", 8921, "DRUID_BALANCE")
  SetSpell(lt3, 2, "Rip",      1079, "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lt3, 3, "Swipe",    779,  "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lt3, 4, "Regrowth", 8936, "DRUID_RESTORATION")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec CD
  SetSpell(lb1, 1, "Starsurge",   417157, "DRUID_BALANCE",     { readyGlow = true })
  SetSpell(lb1, 2, "Berserk",     417141, "DRUID_FERAL_CAT",   { readyGlow = true })
  SetSpell(lb1, 3, "Berserk",     417141, "DRUID_FERAL_BEAR",  { readyGlow = true })
  SetSpell(lb1, 4, "Wild Growth", 408120, "DRUID_RESTORATION", { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Resource / Buff / Utility
  SetSpell(lb2, 1, "Insect Swarm", 5570,  "DRUID_BALANCE")
  SetSpell(lb2, 2, "Tiger's Fury", 5217,  "DRUID_FERAL_CAT",   { formId = "cat",  readyGlow = true })
  SetSpell(lb2, 3, "Enrage",       5229,  "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lb2, 4, "Innervate",    29166, "DRUID_RESTORATION")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Finisher / Rage Dump / HoT
  SetSpell(lb3, 1, "Hurricane",      16914,  "DRUID_BALANCE")
  SetSpell(lb3, 2, "Ferocious Bite", 22568,  "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lb3, 3, "Maul",           6807,   "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lb3, 4, "Lifebloom",      408124, "DRUID_RESTORATION")

  -- Right 3x2: Mobility, Control, Defensives & Utility
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Feral Charge", 19675, "DRUID_FERAL_CAT",   { rangeCheck = true })
  SetSpell(rt1, 2, "Feral Charge", 19675, "DRUID_FERAL_BEAR",  { rangeCheck = true })
  SetSpell(rt1, 3, "Tranquility",  740,   "DRUID_RESTORATION")
  SetSpell(rt1, 4, "Force of Nature", 6913, "DRUID_BALANCE")

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Entangling Roots",   339,   "DRUID_BALANCE")
  SetSpell(rt2, 2, "Shred",              5221,  "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(rt2, 3, "Bash",               5211,  "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(rt2, 4, "Nature's Swiftness", 16188, "DRUID_RESTORATION")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Faerie Fire",       770, "DRUID_BALANCE")
  SetSpell(rt3, 2, "Dash",              1850,"DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(rt3, 3, "Growl",             6795,"DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(rt3, 4, "Abolish Poison",    2893,"DRUID_RESTORATION")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Barkskin", 22812, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Innervate",             29166, "DRUID_BALANCE")
  SetSpell(rb2, 2, "Frenzied Regeneration", 22842, "DRUID_FERAL_CAT")
  SetSpell(rb2, 3, "Frenzied Regeneration", 22842, "DRUID_FERAL_BEAR")
  SetSpell(rb2, 4, "Remove Curse",          2782,  "DRUID_RESTORATION")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Rebirth", 20484, "any")

  -- Center Ring: Core Druid Procs & Active Buffs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Clearcasting",          spellName = "Clearcasting",          spellId = 16870,  color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Tiger's Fury",          spellName = "Tiger's Fury",          spellId = 5217,   color = { 1.00, 0.55, 0.15, 1 } },
        { spellInput = "Berserk",               spellName = "Berserk",               spellId = 417141, color = { 1.00, 0.35, 0.25, 1 } },
        { spellInput = "Barkskin",              spellName = "Barkskin",              spellId = 22812,  color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Frenzied Regeneration", spellName = "Frenzied Regeneration", spellId = 22842,  color = { 0.30, 1.00, 0.45, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = false
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = "auto" -- Auto (Form / Druid): Mana / Energy / Rage!
      w.barColor = { 0.00, 0.75, 1.00, 1 }
      w.barTextMode = "auto"
    end
  end

  -- 3 Right-Side Missing Buff Alerts
  SetAlert(cfg, 108, "Mark",   "Mark of the Wild, Gift of the Wild", 1126)
  SetAlert(cfg, 38,  "Thorns", "Thorns",                             467)
  SetAlert(cfg, -32, "Omen",   "Omen of Clarity",                    16870)

  -- Combo Points (Cat Form only!) + Target Debuff trackers in left margin
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("combo", 0, -68, {
    id = "w_" .. seq,
    width = 152,
    height = 20,
    pipShape = "circle",
    spacing = 8,
    activeColor = { 1.00, 0.80, 0.12, 1 },
    finisherColor = { 0.95, 0.22, 0.18, 1 },
    useFinisherColor = true,
    catOnly = true,
    hideWhenZero = false,
  }))
  seq = seq + 1

  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 66, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Faerie Fire",
    buffsInput = "Faerie Fire",
    iconSpellId = 770,
    unit = "target",
    debuffType = "HARMFUL",
    ownOnly = false,
    showStacks = false,
    showTimer = true,
    glow = false,
  }))
  seq = seq + 1

  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 8, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Bleeds / DoTs",
    buffsInput = "Rip, Rake, Lacerate, Moonfire",
    iconSpellId = 1079,
    unit = "target",
    debuffType = "HARMFUL",
    ownOnly = true,
    showStacks = true,
    showTimer = true,
    glow = false,
  }))
  cfg.nextWidgetSeq = seq + 1

  return cfg
end

NS.RegisterBuiltinPreset({
  id = "druid_all_specs",
  classToken = "DRUID",
  name = "Druid - All Specs",
  specScope = "ALL",
  description = "One unified Druid HUD with Balance, Cat DPS, Bear Tank, and Restoration in the Spec dropdown (up to 4 variants per slot).",
  sourceUrl = "",
  build = BuildDruidAllSpecs,
})

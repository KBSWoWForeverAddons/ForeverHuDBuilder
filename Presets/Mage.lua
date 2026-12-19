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

local function BuildMageAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Mage - All Specs"
  cfg.classToken = "MAGE"
  cfg.previewSpec = "auto"

  -- Left 3x2: Rotational & Offensive Cooldowns (swaps automatically per spec!)
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Primary Filler
  SetSpell(lt1, 1, "Arcane Blast",     30451, "MAGE_ARCANE")
  SetSpell(lt1, 2, "Fireball",         133,   "MAGE_FIRE")
  SetSpell(lt1, 3, "Frostbolt",        116,   "MAGE_FROST")

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Core Instant / Spender
  SetSpell(lt2, 1, "Arcane Barrage",   44425, "MAGE_ARCANE")
  SetSpell(lt2, 2, "Fire Blast",       2136,  "MAGE_FIRE")
  SetSpell(lt2, 3, "Ice Lance",        30455, "MAGE_FROST")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Secondary / Proc Consumer
  SetSpell(lt3, 1, "Arcane Missiles",  5143,  "MAGE_ARCANE")
  SetSpell(lt3, 2, "Pyroblast",        11366, "MAGE_FIRE")
  SetSpell(lt3, 3, "Cone of Cold",     120,   "MAGE_FROST")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec CD
  SetSpell(lb1, 1, "Arcane Power",     12042, "MAGE_ARCANE", { readyGlow = true })
  SetSpell(lb1, 2, "Combustion",       11129, "MAGE_FIRE",   { readyGlow = true })
  SetSpell(lb1, 3, "Cold Snap",        11958, "MAGE_FROST",  { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Shared Mana CD
  SetSpell(lb2, 1, "Evocation",        12051, "any")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Spec Burst / AoE CD
  SetSpell(lb3, 1, "Presence of Mind", 12043, "MAGE_ARCANE", { readyGlow = true })
  SetSpell(lb3, 2, "Blast Wave",       11113, "MAGE_FIRE")
  SetSpell(lb3, 3, "Icy Veins",        12472, "MAGE_FROST",  { readyGlow = true })

  -- Right 3x2: Interrupt, Mobility, Defensives & Utility
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Counterspell",     2139,  "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Blink",            1953,  "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Frost Nova",       122,   "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Ice Block",        45438, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2") -- Spec Barrier / Shield
  SetSpell(rb2, 1, "Mana Shield",      1463,  "MAGE_ARCANE")
  SetSpell(rb2, 2, "Fire Ward",        543,   "MAGE_FIRE")
  SetSpell(rb2, 3, "Ice Barrier",      11426, "MAGE_FROST", { readyGlow = true })

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Remove Curse",     475,   "any")

  -- Center Ring: Core Mage Procs (inspired by AnoUI)
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Clearcasting",     spellName = "Clearcasting",     spellId = 12536, color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Missile Barrage",  spellName = "Missile Barrage",  spellId = 44401, color = { 0.78, 0.42, 1.00, 1 } },
        { spellInput = "Heating Up",       spellName = "Heating Up",       spellId = 48107, color = { 1.00, 0.55, 0.15, 1 } },
        { spellInput = "Hot Streak",       spellName = "Hot Streak",       spellId = 48108, color = { 1.00, 0.35, 0.25, 1 } },
        { spellInput = "Fingers of Frost", spellName = "Fingers of Frost", spellId = 44544, color = { 0.95, 0.95, 1.00, 1 } },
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
  SetAlert(cfg, 108, "Armor",          "Mage Armor, Molten Armor, Ice Armor, Frost Armor", 6117)
  SetAlert(cfg, 38,  "Intellect",      "Arcane Intellect, Arcane Brilliance",              1459)
  SetAlert(cfg, -32, "Dampen/Amplify", "Dampen Magic, Amplify Magic",                      604)

  -- Left-margin Arcane Charge / stack tracker (matching AnoUI's Arcane Charges tracking)
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 38, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Arcane Charge",
    buffsInput = "Arcane Blast",
    iconSpellId = 36032,
    unit = "player",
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
  id = "mage_all_specs_anoui",
  classToken = "MAGE",
  name = "Mage - All Specs",
  specScope = "ALL",
  description = "Arcane, Fire, and Frost combined into one HUD using spec-gated button variants, core procs ring, defensives, and buff alerts.",
  sourceUrl = "https://wago.io/pwOSUQD5O",
  build = BuildMageAllSpecs,
})

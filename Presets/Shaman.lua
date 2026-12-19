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

local function BuildShamanAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Shaman - All Specs"
  cfg.classToken = "SHAMAN"
  cfg.previewSpec = "auto"

  -- Left 3x2: Elemental / Enhancement / Tank / Restoration
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Signature Rotational Spell
  SetSpell(lt1, 1, "Lava Burst",   408490, "SHAMAN_ELEMENTAL",   { readyGlow = true })
  SetSpell(lt1, 2, "Stormstrike",  17364,  "SHAMAN_ENHANCEMENT", { readyGlow = true })
  SetSpell(lt1, 3, "Stormstrike",  17364,  "SHAMAN_TANK",        { readyGlow = true })
  SetSpell(lt1, 4, "Riptide",      408521, "SHAMAN_RESTORATION", { readyGlow = true })

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Primary Filler / Threat Shock
  SetSpell(lt2, 1, "Lightning Bolt", 403,  "SHAMAN_ELEMENTAL")
  SetSpell(lt2, 2, "Earth Shock",    8042, "SHAMAN_ENHANCEMENT", { rangeCheck = true })
  SetSpell(lt2, 3, "Earth Shock",    8042, "SHAMAN_TANK",        { rangeCheck = true })
  SetSpell(lt2, 4, "Chain Heal",     1064, "SHAMAN_RESTORATION")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- DoT / AoE / Healing Wave
  SetSpell(lt3, 1, "Flame Shock",         8050, "SHAMAN_ELEMENTAL")
  SetSpell(lt3, 2, "Flame Shock",         8050, "SHAMAN_ENHANCEMENT")
  SetSpell(lt3, 3, "Stoneclaw Totem",     5730, "SHAMAN_TANK")
  SetSpell(lt3, 4, "Lesser Healing Wave", 8004, "SHAMAN_RESTORATION")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- AoE / Burst / Major CD
  SetSpell(lb1, 1, "Chain Lightning",    421,   "SHAMAN_ELEMENTAL")
  SetSpell(lb1, 2, "Fire Nova",          8349,  "SHAMAN_ENHANCEMENT")
  SetSpell(lb1, 3, "Fire Nova",          8349,  "SHAMAN_TANK")
  SetSpell(lb1, 4, "Nature's Swiftness", 16188, "SHAMAN_RESTORATION", { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Secondary Shock / Shield / Totem
  SetSpell(lb2, 1, "Frost Shock",    8056,  "SHAMAN_ELEMENTAL")
  SetSpell(lb2, 2, "Frost Shock",    8056,  "SHAMAN_ENHANCEMENT")
  SetSpell(lb2, 3, "Earth Shield",   974,   "SHAMAN_TANK")
  SetSpell(lb2, 4, "Mana Tide Totem",16190, "SHAMAN_RESTORATION")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Shared AoE / Weapon / Heal
  SetSpell(lb3, 1, "Magma Totem",  8187, "SHAMAN_ELEMENTAL")
  SetSpell(lb3, 2, "Searing Totem",3599, "SHAMAN_ENHANCEMENT")
  SetSpell(lb3, 3, "Magma Totem",  8187, "SHAMAN_TANK")
  SetSpell(lb3, 4, "Healing Wave", 331,  "SHAMAN_RESTORATION")

  -- Right 3x2: Utility, Totems & Mobility
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Purge", 370, "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Grounding Totem", 8177, "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Tremor Totem", 8143, "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Ghost Wolf", 2645, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Disease Cleansing Totem", 8170, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Reincarnation", 20608, "any")

  -- Center Ring: Core Shaman Active Buffs & Procs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Maelstrom Weapon", spellName = "Maelstrom Weapon", spellId = 408498, color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Clearcasting",     spellName = "Clearcasting",     spellId = 16246,  color = { 0.78, 0.42, 1.00, 1 } },
        { spellInput = "Lightning Shield", spellName = "Lightning Shield", spellId = 324,    color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Water Shield",     spellName = "Water Shield",     spellId = 408510, color = { 0.30, 1.00, 0.45, 1 } },
        { spellInput = "Earth Shield",     spellName = "Earth Shield",     spellId = 974,    color = { 1.00, 0.55, 0.15, 1 } },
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
  SetAlert(cfg, 108, "Shield",     "Lightning Shield, Water Shield, Earth Shield", 324)
  local wp = SetAlert(cfg, 38, "Weapon", "Rockbiter Weapon, Windfury Weapon, Flametongue Weapon, Frostbrand Weapon", 8017)
  if wp then
    wp.triggerMode = "weapon_enchant"
    wp.weaponSlot = "main"
    wp.enchantKind = "imbue"
  end
  SetAlert(cfg, -32, "Earth Shld", "Earth Shield", 974)

  -- Left-margin Target Flame Shock DoT tracker
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 38, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Flame Shock",
    buffsInput = "Flame Shock",
    iconSpellId = 8050,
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
  id = "shaman_all_specs",
  classToken = "SHAMAN",
  name = "Shaman - All Specs",
  specScope = "ALL",
  description = "Elemental, Enhancement, Tank (Rockbiter/Earth Shock threat/Stoneclaw/Earth Shield), and Restoration in one unified HUD.",
  sourceUrl = "",
  build = BuildShamanAllSpecs,
})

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

local function BuildWarriorAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Warrior - All Specs"
  cfg.classToken = "WARRIOR"
  cfg.previewSpec = "auto"

  -- Left 3x2: Signature Strikes, Reactive Attacks & Spec CDs
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Signature Spec Strike
  SetSpell(lt1, 1, "Mortal Strike", 12294, "WARRIOR_ARMS",       { readyGlow = true })
  SetSpell(lt1, 2, "Bloodthirst",   23881, "WARRIOR_FURY",       { readyGlow = true })
  SetSpell(lt1, 3, "Shield Slam",   23922, "WARRIOR_PROTECTION", { readyGlow = true })

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Reactive / Rotational Strike
  SetSpell(lt2, 1, "Overpower",     7384,  "WARRIOR_ARMS",       { readyGlow = true })
  SetSpell(lt2, 2, "Whirlwind",     1680,  "WARRIOR_FURY",       { readyGlow = true })
  SetSpell(lt2, 3, "Revenge",       6572,  "WARRIOR_PROTECTION", { readyGlow = true })

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Shared Execute
  SetSpell(lt3, 1, "Execute",       5308,  "any", { readyGlow = true })

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec CD
  SetSpell(lb1, 1, "Sweeping Strikes", 12292, "WARRIOR_ARMS")
  SetSpell(lb1, 2, "Recklessness",     1719,  "WARRIOR_FURY")
  SetSpell(lb1, 3, "Last Stand",       12975, "WARRIOR_PROTECTION")

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Shared Rage Generator
  SetSpell(lb2, 1, "Bloodrage",        2687,  "any")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Spec Debuff / AoE
  SetSpell(lb3, 1, "Rend",             772,   "WARRIOR_ARMS")
  SetSpell(lb3, 2, "Cleave",           845,   "WARRIOR_FURY")
  SetSpell(lb3, 3, "Thunder Clap",     6343,  "WARRIOR_PROTECTION")

  -- Right 3x2: Mobility, Interrupt, Taunt & Defensives
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Charge",           100,   "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Intercept",        20252, "any", { rangeCheck = true })

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3") -- Spec Interrupt
  SetSpell(rt3, 1, "Pummel",           6552,  "WARRIOR_ARMS")
  SetSpell(rt3, 2, "Pummel",           6552,  "WARRIOR_FURY")
  SetSpell(rt3, 3, "Shield Bash",      72,    "WARRIOR_PROTECTION")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Shield Wall",      871,   "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Retaliation",      20230, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Taunt",            355,   "any")

  -- Center Ring: Core Warrior Active Buffs / CDs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Shield Block",     spellName = "Shield Block",     spellId = 2565,  color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Shield Wall",      spellName = "Shield Wall",      spellId = 871,   color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Recklessness",     spellName = "Recklessness",     spellId = 1719,  color = { 1.00, 0.35, 0.25, 1 } },
        { spellInput = "Sweeping Strikes", spellName = "Sweeping Strikes", spellId = 12292, color = { 1.00, 0.55, 0.15, 1 } },
        { spellInput = "Retaliation",      spellName = "Retaliation",      spellId = 20230, color = { 0.95, 0.95, 1.00, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = true
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = 1 -- Rage
      w.barColor = { 0.85, 0.15, 0.15, 1 }
      w.barTextMode = "value"
    end
  end

  -- Right-Side Missing Buff Alert
  SetAlert(cfg, 108, "Shout",        "Battle Shout, Commanding Shout", 6673)
  for i = #(cfg.widgets or {}), 1, -1 do
    local w = cfg.widgets[i]
    if w.type == "missing_buff" and (w.y == 38 or w.y == -32) then
      table.remove(cfg.widgets, i)
    end
  end

  -- Left-margin Target Debuff trackers
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 66, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Sunder Armor",
    buffsInput = "Sunder Armor",
    iconSpellId = 7386,
    unit = "target",
    debuffType = "HARMFUL",
    ownOnly = false,
    showStacks = true,
    showTimer = true,
    glow = false,
  }))
  seq = seq + 1

  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 8, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Rend",
    buffsInput = "Rend",
    iconSpellId = 772,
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
  id = "warrior_all_specs",
  classToken = "WARRIOR",
  name = "Warrior - All Specs",
  specScope = "ALL",
  description = "Arms, Fury, and Protection in one HUD with Rage bar, Sunder/Rend target trackers, interrupt swapping, and shout alerts.",
  sourceUrl = "",
  build = BuildWarriorAllSpecs,
})

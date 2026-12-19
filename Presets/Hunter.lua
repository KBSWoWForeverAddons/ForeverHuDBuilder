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

local function BuildHunterAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Hunter - All Specs"
  cfg.classToken = "HUNTER"
  cfg.previewSpec = "auto"

  -- Left 3x2: Rotational Shots, Melee & Spec Cooldowns
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Signature Spec Ability
  SetSpell(lt1, 1, "Kill Command",       409379,  "HUNTER_BEAST_MASTERY", { readyGlow = true })
  SetSpell(lt1, 2, "Sniper Shot",        1310687, "HUNTER_MARKSMANSHIP",  { readyGlow = true })
  SetSpell(lt1, 3, "Lacerating Strikes", 1310533, "HUNTER_SURVIVAL",      { readyGlow = true })

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Primary Rotational Ability
  SetSpell(lt2, 1, "Aimed Shot",    19434, "HUNTER_BEAST_MASTERY")
  SetSpell(lt2, 2, "Aimed Shot",    19434, "HUNTER_MARKSMANSHIP")
  SetSpell(lt2, 3, "Raptor Strike", 2973,  "HUNTER_SURVIVAL")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Multi-Shot / Reactive Melee
  SetSpell(lt3, 1, "Multi-Shot",    2643, "HUNTER_BEAST_MASTERY")
  SetSpell(lt3, 2, "Multi-Shot",    2643, "HUNTER_MARKSMANSHIP")
  SetSpell(lt3, 3, "Mongoose Bite", 1495, "HUNTER_SURVIVAL", { readyGlow = true })

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec Cooldown
  SetSpell(lb1, 1, "Bestial Wrath",  19574, "HUNTER_BEAST_MASTERY", { readyGlow = true })
  SetSpell(lb1, 2, "Rapid Fire",     3045,  "HUNTER_MARKSMANSHIP",  { readyGlow = true })
  SetSpell(lb1, 3, "Explosive Trap", 13813, "HUNTER_SURVIVAL",      { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- DoT / AoE
  SetSpell(lb2, 1, "Serpent Sting", 1978,   "HUNTER_BEAST_MASTERY")
  SetSpell(lb2, 2, "Serpent Sting", 1978,   "HUNTER_MARKSMANSHIP")
  SetSpell(lb2, 3, "Carve",         425711, "HUNTER_SURVIVAL")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Spec Utility / Shot
  SetSpell(lb3, 1, "Intimidation", 19577, "HUNTER_BEAST_MASTERY")
  SetSpell(lb3, 2, "Arcane Shot",  3044,  "HUNTER_MARKSMANSHIP")
  SetSpell(lb3, 3, "Wing Clip",    2974,  "HUNTER_SURVIVAL")

  -- Right 3x2: Mark, Control, Traps & Defensives
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Hunter's Mark", 1130, "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Concussive Shot", 5116, "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Scatter Shot", 19503, "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Feign Death", 5384, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Deterrence", 19263, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Freezing Trap", 1499, "any")

  -- Center Ring: Core Hunter Active Buffs & Procs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Rapid Fire",      spellName = "Rapid Fire",      spellId = 3045,   color = { 1.00, 0.55, 0.15, 1 } },
        { spellInput = "Bestial Wrath",   spellName = "Bestial Wrath",   spellId = 19574,  color = { 1.00, 0.35, 0.25, 1 } },
        { spellInput = "Lock and Load",   spellName = "Lock and Load",   spellId = 415413, color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Sniper Training", spellName = "Sniper Training", spellId = 415399, color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Deterrence",      spellName = "Deterrence",      spellId = 19263,  color = { 0.95, 0.95, 1.00, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = true
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = 0 -- Mana
      w.barColor = { 0.00, 0.75, 1.00, 1 }
      w.barTextMode = "percent"
    end
  end

  -- 2 Right-Side Missing Buff Alerts (Sniper Training is tracked in the Center Ring)
  SetAlert(cfg, 108, "Aspect",          "Aspect of the Hawk, Aspect of the Viper, Aspect of the Monkey, Aspect of the Cheetah, Aspect of the Pack, Aspect of the Wild, Aspect of the Beast", 13165)
  SetAlert(cfg, 38,  "Trueshot",        "Trueshot Aura", 19506)
  for i = #(cfg.widgets or {}), 1, -1 do
    local w = cfg.widgets[i]
    if w.type == "missing_buff" and w.y == -32 then
      table.remove(cfg.widgets, i)
    end
  end

  -- Left-margin Target Debuff trackers
  local seq = cfg.nextWidgetSeq or 20
  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 66, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Hunter's Mark",
    buffsInput = "Hunter's Mark",
    iconSpellId = 1130,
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
    label = "Serpent Sting",
    buffsInput = "Serpent Sting",
    iconSpellId = 1978,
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
  id = "hunter_all_specs",
  classToken = "HUNTER",
  name = "Hunter - All Specs",
  specScope = "ALL",
  description = "Beast Mastery, Marksmanship, and Survival in one HUD with Aspect/Trueshot alerts, procs ring, Mana bar, and Hunter's Mark / Serpent Sting trackers.",
  sourceUrl = "",
  build = BuildHunterAllSpecs,
})

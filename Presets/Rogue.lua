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

local function BuildRogueAllSpecs()
  local cfg = NS.CreateBlankConfig(false)
  cfg.hudName = "Rogue - All Specs"
  cfg.classToken = "ROGUE"
  cfg.previewSpec = "auto"

  -- Left 3x2: Rotational Builders, Finishers & Spec Cooldowns
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1") -- Primary Builder
  SetSpell(lt1, 1, "Mutilate",        1329, "ROGUE_ASSASSINATION")
  SetSpell(lt1, 2, "Sinister Strike", 1752, "ROGUE_COMBAT")
  SetSpell(lt1, 3, "Backstab",        53,   "ROGUE_SUBTLETY")

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2") -- Core Finisher
  SetSpell(lt2, 1, "Eviscerate",      2098, "any")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3") -- Bleed Finisher
  SetSpell(lt3, 1, "Rupture",         1943, "any")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1") -- Major Spec CD
  SetSpell(lb1, 1, "Blade Flurry",    13877,   "ROGUE_ASSASSINATION", { readyGlow = true })
  SetSpell(lb1, 2, "Adrenaline Rush", 13750,   "ROGUE_COMBAT",        { readyGlow = true })
  SetSpell(lb1, 3, "Thousand Cuts",   1310721, "ROGUE_SUBTLETY",      { readyGlow = true })

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2") -- Spec Utility / Mobility
  SetSpell(lb2, 1, "Garrote",         703,    "ROGUE_ASSASSINATION")
  SetSpell(lb2, 2, "Riposte",         14251,  "ROGUE_COMBAT", { readyGlow = true })
  SetSpell(lb2, 3, "Shadowstep",      400029, "ROGUE_SUBTLETY")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3") -- Opener / Control
  SetSpell(lb3, 1, "Ambush",          8676,   "any")

  -- Right 3x2: Interrupt, Control & Defensives
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Kick",            1766, "any", { rangeCheck = true })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Kidney Shot",     408,  "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Gouge",           1776, "any")

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Evasion",         5277, "any")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Vanish",          1856, "any")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Sprint",          2983,  "any")
  SetSpell(rb3, 2, "Preparation",     14185, "ROGUE_SUBTLETY")

  -- Center Ring: Core Rogue Active Buffs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Slice and Dice",  spellName = "Slice and Dice",  spellId = 5171,  color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Blade Flurry",    spellName = "Blade Flurry",    spellId = 13877, color = { 1.00, 0.55, 0.15, 1 } },
        { spellInput = "Adrenaline Rush", spellName = "Adrenaline Rush", spellId = 13750, color = { 1.00, 0.35, 0.25, 1 } },
        { spellInput = "Evasion",         spellName = "Evasion",         spellId = 5277,  color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Stealth",         spellName = "Stealth",         spellId = 1784,  color = { 0.78, 0.42, 1.00, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = true
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = 3 -- Energy
      w.barColor = { 1.00, 0.85, 0.10, 1 }
      w.barTextMode = "value"
    end
  end

  -- 2 Right-Side Missing Buff Alerts (MH/OH use Weapon Enchant triggers for any poison/oil/stone)
  for i = #(cfg.widgets or {}), 1, -1 do
    local w = cfg.widgets[i]
    if w.type == "missing_buff" and w.y == 108 then
      table.remove(cfg.widgets, i)
    end
  end
  local mh = SetAlert(cfg, 38,  "MH Poison", "Instant Poison, Deadly Poison, Wound Poison, Crippling Poison, Mind-numbing Poison", 8679)
  if mh then
    mh.triggerMode = "weapon_enchant"
    mh.weaponSlot = "main"
    mh.enchantKind = "temporary"
  end
  local oh = SetAlert(cfg, -32, "OH Poison", "Deadly Poison, Instant Poison, Wound Poison, Crippling Poison, Mind-numbing Poison", 2823)
  if oh then
    oh.triggerMode = "weapon_enchant"
    oh.weaponSlot = "off"
    oh.enchantKind = "temporary"
  end

  -- Combo Points above Energy Bar + Target Rupture DoT in left margin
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
    catOnly = false,
    hideWhenZero = false,
  }))
  seq = seq + 1

  table.insert(cfg.widgets, T.CreateWidget("active_aura", -268, 38, {
    id = "w_" .. seq,
    width = 48,
    height = 48,
    label = "Rupture",
    buffsInput = "Rupture",
    iconSpellId = 1943,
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
  id = "rogue_all_specs",
  classToken = "ROGUE",
  name = "Rogue - All Specs",
  specScope = "ALL",
  description = "Assassination, Combat, and Subtlety in one HUD with Energy bar, Combo Points, Rupture target DoT, and poison/SnD alerts.",
  sourceUrl = "",
  build = BuildRogueAllSpecs,
})

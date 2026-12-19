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
  local lt1 = FindWidgetByLabel(cfg, "Left Top 1")
  SetSpell(lt1, 1, "Entangling Roots", 339,    "DRUID_BALANCE")
  SetSpell(lt1, 2, "Shred",            5221,   "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lt1, 3, "Bash",             5211,   "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lt1, 4, "Wild Growth",      408120, "DRUID_RESTORATION", { readyGlow = true })

  local lt2 = FindWidgetByLabel(cfg, "Left Top 2")
  SetSpell(lt2, 1, "Hurricane",          16914, "DRUID_BALANCE")
  SetSpell(lt2, 2, "Claw",               1082,  "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lt2, 3, "Maul",               6807,  "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lt2, 4, "Nature's Swiftness", 16188, "DRUID_RESTORATION")

  local lt3 = FindWidgetByLabel(cfg, "Left Top 3")
  SetSpell(lt3, 2, "Ferocious Bite", 22568, "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lt3, 3, "Swipe",          779,   "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lt3, 4, "Healing Touch",  5185,  "DRUID_RESTORATION")

  local lb1 = FindWidgetByLabel(cfg, "Left Bottom 1")
  SetSpell(lb1, 1, "Moonfire",     8921,  "DRUID_BALANCE")
  SetSpell(lb1, 2, "Feral Charge", 49376, "DRUID_FERAL_CAT",   { formId = "cat",  rangeCheck = true })
  SetSpell(lb1, 3, "Feral Charge", 16979, "DRUID_FERAL_BEAR",  { formId = "bear", rangeCheck = true })
  SetSpell(lb1, 4, "Rejuvenation", 774,   "DRUID_RESTORATION")

  local lb2 = FindWidgetByLabel(cfg, "Left Bottom 2")
  SetSpell(lb2, 1, "Wrath",    5176,   "DRUID_BALANCE")
  SetSpell(lb2, 2, "Rake",     1822,   "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lb2, 3, "Lacerate", 414644, "DRUID_FERAL_BEAR",  { formId = "bear" })
  SetSpell(lb2, 4, "Regrowth", 8936,   "DRUID_RESTORATION")

  local lb3 = FindWidgetByLabel(cfg, "Left Bottom 3")
  SetSpell(lb3, 1, "Starfire",    2912,   "DRUID_BALANCE")
  SetSpell(lb3, 2, "Rip",         1079,   "DRUID_FERAL_CAT",   { formId = "cat" })
  SetSpell(lb3, 3, "Primal Bite", 407995, "DRUID_FERAL_BEAR",  { formId = "bear", readyGlow = true })
  SetSpell(lb3, 4, "Swiftmend",   18562,  "DRUID_RESTORATION")

  -- Right 3x2: Mobility, Control, Defensives & Utility
  local rt1 = FindWidgetByLabel(cfg, "Right Top 1")
  SetSpell(rt1, 1, "Prowl",                 5215,  "DRUID_FERAL_CAT",  { formId = "cat" })
  SetSpell(rt1, 2, "Frenzied Regeneration", 22842, "DRUID_FERAL_BEAR", { formId = "bear" })

  local rt2 = FindWidgetByLabel(cfg, "Right Top 2")
  SetSpell(rt2, 1, "Barkskin", 22812, "any")

  local rt3 = FindWidgetByLabel(cfg, "Right Top 3")
  SetSpell(rt3, 1, "Tranquility", 740,  "DRUID_BALANCE")
  SetSpell(rt3, 2, "Growl",       6795, "DRUID_FERAL_BEAR", { formId = "bear" })

  local rb1 = FindWidgetByLabel(cfg, "Right Bottom 1")
  SetSpell(rb1, 1, "Faerie Fire",         770,   "DRUID_BALANCE")
  SetSpell(rb1, 2, "Faerie Fire (Feral)", 16857, "DRUID_FERAL_CAT",  { formId = "cat" })
  SetSpell(rb1, 3, "Faerie Fire (Feral)", 16857, "DRUID_FERAL_BEAR", { formId = "bear" })
  SetSpell(rb1, 4, "Faerie Fire",         770,   "DRUID_RESTORATION")

  local rb2 = FindWidgetByLabel(cfg, "Right Bottom 2")
  SetSpell(rb2, 1, "Innervate",         29166,   "DRUID_BALANCE")
  SetSpell(rb2, 2, "Shifting Power",    1322605, "DRUID_FERAL_CAT",  { formId = "cat",  readyGlow = true })
  SetSpell(rb2, 3, "Demoralizing Roar", 99,      "DRUID_FERAL_BEAR", { formId = "bear" })
  SetSpell(rb2, 4, "Innervate",         29166,   "DRUID_RESTORATION")

  local rb3 = FindWidgetByLabel(cfg, "Right Bottom 3")
  SetSpell(rb3, 1, "Insect Swarm", 5570,  "DRUID_BALANCE")
  SetSpell(rb3, 2, "Dash",         1850,  "DRUID_FERAL_CAT",  { formId = "cat" })
  SetSpell(rb3, 3, "Enrage",       5229,  "DRUID_FERAL_BEAR", { formId = "bear" })
  SetSpell(rb3, 4, "Rebirth",      20484, "DRUID_RESTORATION")

  -- Extra Feral Top Row on the Right (above Right Top 1-3)
  local seq = cfg.nextWidgetSeq or 20
  local feralTop1 = T.CreateWidget("ability", 80, 124, { id = "w_" .. seq, label = "Feral Top 1" })
  seq = seq + 1
  SetSpell(feralTop1, 1, "Challenging Roar", 5209, "DRUID_FERAL_BEAR", { formId = "bear" })
  table.insert(cfg.widgets, feralTop1)

  local feralTop2 = T.CreateWidget("ability", 138, 124, { id = "w_" .. seq, label = "Feral Top 2" })
  seq = seq + 1
  SetSpell(feralTop2, 1, "Innervate", 29166, "DRUID_FERAL_BEAR")
  table.insert(cfg.widgets, feralTop2)

  local feralTop3 = T.CreateWidget("ability", 196, 124, { id = "w_" .. seq, label = "Feral Top 3" })
  seq = seq + 1
  SetSpell(feralTop3, 1, "Rebirth", 20484, "DRUID_FERAL_BEAR")
  table.insert(cfg.widgets, feralTop3)

  -- Center Ring: Core Druid Procs & Active Buffs
  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ring" then
      w.entries = {
        { spellInput = "Clearcasting",          spellName = "Clearcasting",          spellId = 16870,  color = { 0.05, 0.87, 1.00, 1 } },
        { spellInput = "Barkskin",              spellName = "Barkskin",              spellId = 22812,  color = { 1.00, 0.82, 0.15, 1 } },
        { spellInput = "Frenzied Regeneration", spellName = "Frenzied Regeneration", spellId = 22842,  color = { 0.30, 1.00, 0.45, 1 } },
        { spellInput = "Nature's Grace",        spellName = "Nature's Grace",        spellId = 16886,  color = { 0.55, 1.00, 0.55, 1 } },
        { spellInput = "Eclipse",               spellName = "Eclipse",               spellId = 408248, color = { 0.78, 0.45, 1.00, 1 } },
      }
      w.showCenterIcon = true
      w.onlyWhenActive = true
      w.procGlow = true
    elseif w.type == "bar" then
      w.resourceId = "auto" -- Auto (Form / Druid): Mana / Energy / Rage!
      w.barColor = { 0.00, 0.75, 1.00, 1 }
      w.barTextMode = "auto"
    end
  end

  -- 2 Right-Side Missing Buff Alerts (Omen of Clarity is passive in WoW Forever; Clearcasting is in the Center Ring)
  SetAlert(cfg, 108, "Mark",   "Mark of the Wild, Gift of the Wild", 1126)
  SetAlert(cfg, 38,  "Thorns", "Thorns",                             467)
  for i = #(cfg.widgets or {}), 1, -1 do
    local w = cfg.widgets[i]
    if w.type == "missing_buff" and w.y == -32 then
      table.remove(cfg.widgets, i)
    end
  end

  -- Combo Points (Cat Form only!) + Target Debuff trackers in left margin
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

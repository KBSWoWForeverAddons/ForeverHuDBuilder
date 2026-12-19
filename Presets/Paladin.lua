local ADDON_NAME, NS = ...

local T = NS.Templates

local function MakeAbility(id, x, y, v1, v2, v3, opts)
  opts = opts or {}
  local w = T.CreateWidget("ability", x, y, {
    id = id,
    width = opts.width or 48,
    height = opts.height or 48,
    label = "",
    dimOnCooldown = true,
    showCooldownText = true,
    readyGlow = opts.readyGlow and true or false,
    readyGlowType = opts.readyGlowType or "buttonOverlay",
    readyGlowColor = opts.readyGlowColor or { 1, 0.85, 0.2, 1 },
    useReadyGlowColor = false,
    rangeCheck = false,
    rangeStyle = "buttonOverlay",
    rangeColor = { 0, 0.42, 1, 1 },
    borderStyle = "None",
    borderColor = { 0, 0, 0, 1 },
    lowResourceTint = false,
    lowResourceColor = { 0.35, 0.45, 1, 1 },
    hideUntilUsable = false,
    combatOnly = false,
    useExactSpellId = false,
  })

  local function apply(idx, data)
    if not data then return end
    local spellInput, spellName, spellId, specId = data[1], data[2], data[3], data[4] or "any"
    local resolvedName, _, sid = NS.GetSpellInfoSafe(spellId or spellInput)
    T.SetAbilityVariant(w, idx, {
      spellInput = spellInput,
      spellName  = resolvedName or spellName or spellInput,
      spellId    = sid or spellId,
      formId     = "any",
      specId     = specId,
    })
  end

  apply(1, v1)
  apply(2, v2)
  apply(3, v3)
  return w
end

local function BuildPaladinAllSpecs()
  local widgets = {
    -- Center Seal Ring (exact Kath's Template geometry & colors)
    T.CreateWidget("ring", 0, -24, {
      id = "w_1",
      width = 110,
      height = 110,
      iconSize = 49,
      showCenterIcon = false,
      onlyWhenActive = false,
      procGlow = false,
      minStacks = 0,
      combatOnly = false,
      entries = {
        { spellInput = "Seal of Fury",          spellName = "Seal of Fury",          spellId = 20154, color = { 1, 0.074509806931019, 0.070588238537312, 1 } },
        { spellInput = "Seal of the Crusader",  spellName = "Seal of the Crusader",  spellId = 21082, color = { 1, 1, 1, 1 } },
        { spellInput = "Seal of Justice",       spellName = "Seal of Justice",       spellId = 20164, color = { 0.88, 0.54, 0.22, 1 } },
        { spellInput = "Seal of Righteousness", spellName = "Seal of Righteousness", spellId = 21084, color = { 0.054901961237192, 0.87058824300766, 1, 1 } },
        { spellInput = "Seal of Wisdom",        spellName = "Seal of Wisdom",        spellId = 20166, color = { 0.45, 0.82, 1.0, 1 } },
        { spellInput = "Seal of Light",         spellName = "Seal of Light",         spellId = 20165, color = { 1, 0.97254902124405, 0.070588238537312, 1 } },
        { spellInput = "Seal of Command",       spellName = "Seal of Command",       spellId = 20375, color = { 1, 0.42745101451874, 0.14901961386204, 1 } },
      },
    }),

    -- Bottom Row Abilities (y = -48) — Prot matches Kath's Template exactly; Ret & Holy swap in on spec slots
    MakeAbility("w_15", -182, -48,
      { "Swift Judgement", "Swift Judgement", 1310994, "PALADIN_PROTECTION" },
      { "Crusader Strike", "Crusader Strike", 1234893, "PALADIN_RETRIBUTION" },
      { "Holy Shock",      "Holy Shock",      20473,   "PALADIN_HOLY" },
      { readyGlow = true, readyGlowType = "Pixel", readyGlowColor = { 1, 1, 1, 1 } }
    ),
    MakeAbility("w_2", -128, -48,
      { "20271", "Judgement", 20271, "any" },
      nil, nil,
      { readyGlow = true, readyGlowType = "Pixel", readyGlowColor = { 1, 1, 1, 1 } }
    ),
    MakeAbility("w_5", -74, -48,
      { "26573", "Consecration", 26573, "any" },
      nil, nil,
      { readyGlow = false }
    ),
    MakeAbility("w_4", 74, -48,
      { "879", "Exorcism", 879, "any" },
      nil, nil,
      { readyGlow = false, readyGlowColor = { 1, 1, 1, 1 } }
    ),
    MakeAbility("w_3", 126, -48,
      { "1866",         "Holy Strike",  1866,  "PALADIN_PROTECTION" },
      { "Divine Storm", "Divine Storm", 407778, "PALADIN_RETRIBUTION" },
      { "Holy Light",   "Holy Light",   635,   "PALADIN_HOLY" },
      { readyGlow = true, readyGlowType = "Pixel", readyGlowColor = { 1, 1, 1, 1 } }
    ),
    MakeAbility("w_10", 182, -48,
      { "20925",          "Holy Shield",    20925,   "PALADIN_PROTECTION" },
      { "Twist of Light", "Twist of Light", 1310735, "PALADIN_RETRIBUTION" },
      { "Flash of Light", "Flash of Light", 19750,   "PALADIN_HOLY" },
      { readyGlow = false }
    ),

    -- Top Row Abilities (y = 7) — Prot matches Kath's Template exactly; Ret & Holy swap in on spec slots
    MakeAbility("w_9", -184, 7,
      { "853", "Hammer of Justice", 853, "any" },
      nil, nil
    ),
    MakeAbility("w_7", -130, 7,
      { "Blessing of Protection", "Blessing of Protection", 10278, "any" },
      nil, nil
    ),
    MakeAbility("w_13", -76, 7,
      { "642", "Divine Shield", 642, "any" },
      nil, nil
    ),
    MakeAbility("w_6", 72, 7,
      { "Hammer of Wrath", "Hammer of Wrath", 24275, "PALADIN_PROTECTION" },
      { "Avenging Wrath",  "Avenging Wrath",  407788, "PALADIN_RETRIBUTION" },
      { "Divine Favor",    "Divine Favor",    20216, "PALADIN_HOLY" },
      { readyGlow = true, readyGlowType = "Pixel" }
    ),
    MakeAbility("w_16", -246, 0,
      { "Holy Wrath", "Holy Wrath", 2812, "any" },
      nil, nil,
      { width = 60, height = 60, readyGlow = true, readyGlowType = "Pixel" }
    ),
    MakeAbility("w_11", 126, 7,
      { "1311015",       "Templar's Bulwark", 1311015, "PALADIN_PROTECTION" },
      { "Repentance",    "Repentance",        20066,   "PALADIN_RETRIBUTION" },
      { "Light's Vigil", "Light's Vigil",     1310911, "PALADIN_HOLY" }
    ),
    MakeAbility("w_12", 180, 7,
      { "Lay on Hands", "Lay on Hands", 2800, "any" },
      nil, nil
    ),

    -- Right-Side Missing Buff Alerts (click-to-cast, exact positions)
    T.CreateWidget("missing_buff", 246, 0, {
      id = "w_18",
      width = 60,
      height = 60,
      label = "",
      buffsInput = "Blessing of Kings, Blessing of Might, Blessing of Wisdom",
      iconSpellId = 20217,
      warnSeconds = 60,
      glow = true,
      glowType = "buttonOverlay",
      glowColor = { 1, 0.85, 0.2, 1 },
      useGlowColor = false,
      borderStyle = "None",
      borderColor = { 0, 0, 0, 1 },
      clickToCast = true,
      combatOnly = false,
    }),
    T.CreateWidget("missing_buff", 246, -67, {
      id = "w_20",
      width = 60,
      height = 60,
      label = "",
      buffsInput = "Righteous Fury",
      iconSpellId = 25780,
      warnSeconds = 60,
      glow = true,
      glowType = "buttonOverlay",
      glowColor = { 1, 0.85, 0.2, 1 },
      useGlowColor = false,
      borderStyle = "None",
      borderColor = { 0, 0, 0, 1 },
      clickToCast = true,
      combatOnly = false,
    }),

    -- Active Seal Icon inside Center Ring (combat & OOC pair from Kath's Template)
    T.CreateWidget("active_aura", 0, -24, {
      id = "w_21",
      width = 52,
      height = 52,
      label = "",
      buffsInput = "21082, 20154, 20375, 20164, 20165, 20166, 20163",
      iconSpellId = 21082,
      unit = "player",
      debuffType = "HELPFUL",
      ownOnly = true,
      minStacks = 0,
      showStacks = true,
      showTimer = true,
      glow = false,
      glowType = "buttonOverlay",
      glowColor = { 1, 0.85, 0.2, 1 },
      useGlowColor = false,
      borderStyle = "None",
      borderColor = { 0, 0, 0, 1 },
      combatOnly = true,
    }),
    T.CreateWidget("active_aura", 0, -24, {
      id = "w_22",
      width = 52,
      height = 52,
      label = "",
      buffsInput = "21082, 20154, 20375, 20164, 20165, 20166, 20163",
      iconSpellId = 21082,
      unit = "player",
      debuffType = "HELPFUL",
      ownOnly = true,
      minStacks = 0,
      showStacks = true,
      showTimer = true,
      glow = false,
      glowType = "buttonOverlay",
      glowColor = { 1, 0.85, 0.2, 1 },
      useGlowColor = false,
      borderStyle = "None",
      borderColor = { 0, 0, 0, 1 },
      combatOnly = false,
    }),

    -- Mana Bar (exact Kath's Template dimensions, border, and color)
    T.CreateWidget("bar", 0, -89, {
      id = "w_24",
      width = 414,
      height = 30,
      resourceId = 0,
      barColor = { 0, 0.75294125080109, 1, 1 },
      barTextMode = "percent",
      borderStyle = "Blizzard Dialog",
      borderColor = { 0.50980395078659, 0.50980395078659, 0.50980395078659, 1 },
      alwaysShowOOC = true,
      hideInCasterForm = false,
    }),

    -- Active Aura Icon below Mana Bar
    T.CreateWidget("active_aura", 0, -156, {
      id = "w_8",
      width = 80,
      height = 80,
      label = "",
      buffsInput = "Devotion Aura, Frost Resistance Aura, Shadow Resistance Aura, Retribution Aura, Fire Resistance Aura, Concentration Aura",
      iconSpellId = 465,
      unit = "player",
      debuffType = "HELPFUL",
      ownOnly = true,
      minStacks = 0,
      showStacks = false,
      showTimer = false,
      glow = false,
      glowType = "buttonOverlay",
      glowColor = { 1, 0.85, 0.2, 1 },
      useGlowColor = false,
      borderStyle = "None",
      borderColor = { 0.2, 0.85, 1, 1 },
      combatOnly = false,
    }),
  }

  return {
    schemaVersion = 2,
    hudName = "Paladin - All Specs",
    classToken = "PALADIN",
    scale = 0.7,
    hudX = -13,
    hudY = -146,
    alwaysShowOOC = true,
    hideWhileMounted = false,
    previewSpec = "auto",
    snapToGrid = true,
    gridSize = 6,
    nextWidgetSeq = 26,
    widgets = widgets,
  }
end

NS.RegisterBuiltinPreset({
  id = "paladin_all_specs_libram",
  classToken = "PALADIN",
  name = "Paladin - All Specs",
  specScope = "ALL",
  description = "Exact copy of Kath's Prot Paladin layout (based on Alc's Libram of the Light), extended with Retribution and Holy spec variants.",
  sourceUrl = "https://wago.io/VcaHHMPzp",
  build = BuildPaladinAllSpecs,
})

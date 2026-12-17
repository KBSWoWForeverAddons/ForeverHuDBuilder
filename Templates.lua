local ADDON_NAME, NS = ...

local Templates = {}
NS.Templates = Templates

-- Exact layout coordinates verified from the finalized HUD template
-- Two rows of 3 ability slots on each side of the center ring (12 total)
Templates.ABILITY_SLOTS = {
  { key = "left_top_1",  label = "Left Top 1",     x = -244.62, y = 74.82, previewX = 14,  previewY = 18 },
  { key = "left_top_2",  label = "Left Top 2",     x = -186.02, y = 74.82, previewX = 64,  previewY = 18 },
  { key = "left_top_3",  label = "Left Top 3",     x = -129.35, y = 74.82, previewX = 114, previewY = 18 },
  { key = "left_bot_1",  label = "Left Bottom 1",  x = -244.62, y = 17.60, previewX = 14,  previewY = 72 },
  { key = "left_bot_2",  label = "Left Bottom 2",  x = -186.02, y = 17.60, previewX = 64,  previewY = 72 },
  { key = "left_bot_3",  label = "Left Bottom 3",  x = -129.35, y = 17.60, previewX = 114, previewY = 72 },
  { key = "right_top_1", label = "Right Top 1",    x = 41.20,   y = 74.82, previewX = 274, previewY = 18 },
  { key = "right_top_2", label = "Right Top 2",    x = 98.98,   y = 74.82, previewX = 324, previewY = 18 },
  { key = "right_top_3", label = "Right Top 3",    x = 156.76,  y = 74.82, previewX = 374, previewY = 18 },
  { key = "right_bot_1", label = "Right Bottom 1", x = 41.20,   y = 17.60, previewX = 274, previewY = 72 },
  { key = "right_bot_2", label = "Right Bottom 2", x = 98.98,   y = 17.60, previewX = 324, previewY = 72 },
  { key = "right_bot_3", label = "Right Bottom 3", x = 156.76,  y = 17.60, previewX = 374, previewY = 72 },
}

-- 3 right-side missing-buff alert slots (60x60, 12.5px gap outside right edge of HUD)
Templates.ALERT_SLOTS = {
  { key = "alert_top", label = "Missing Buff Top",    x = 223.4, y = 217.09, previewX = 446, previewY = 6 },
  { key = "alert_mid", label = "Missing Buff Middle", x = 223.4, y = 148.93, previewX = 446, previewY = 62 },
  { key = "alert_bot", label = "Missing Buff Bottom", x = 223.4, y = 78.93,  previewX = 446, previewY = 118 },
}

Templates.POWER_TYPES = {
  { id = 0, name = "Mana",        color = { 0.00, 0.75, 1.00, 1 }, defaultText = "percent" },
  { id = 1, name = "Rage",        color = { 0.85, 0.15, 0.15, 1 }, defaultText = "value"   },
  { id = 2, name = "Focus",       color = { 1.00, 0.50, 0.20, 1 }, defaultText = "value"   },
  { id = 3, name = "Energy",      color = { 1.00, 0.85, 0.10, 1 }, defaultText = "value"   },
  { id = 6, name = "Runic Power", color = { 0.00, 0.82, 1.00, 1 }, defaultText = "value"   },
}

Templates.CLASSES = {
  { token = "ANY",     label = "Any Class" },
  { token = "WARRIOR", label = "Warrior" },
  { token = "PALADIN", label = "Paladin" },
  { token = "HUNTER",  label = "Hunter" },
  { token = "ROGUE",   label = "Rogue" },
  { token = "PRIEST",  label = "Priest" },
  { token = "SHAMAN",  label = "Shaman" },
  { token = "MAGE",    label = "Mage" },
  { token = "WARLOCK", label = "Warlock" },
  { token = "DRUID",   label = "Druid" },
}

Templates.RING_COLOR_PRESETS = {
  { 0.05, 0.87, 1.00, 1 }, -- Cyan
  { 1.00, 0.82, 0.15, 1 }, -- Gold
  { 1.00, 0.35, 0.25, 1 }, -- Crimson
  { 0.30, 1.00, 0.45, 1 }, -- Emerald
  { 0.78, 0.42, 1.00, 1 }, -- Violet
  { 1.00, 0.55, 0.15, 1 }, -- Orange
  { 0.95, 0.95, 1.00, 1 }, -- White
}

-- Safe spell info lookup across WoW Forever / Classic / Modern APIs
function NS.GetSpellInfoSafe(spell)
  if spell == nil or spell == "" then return nil, nil, nil end
  local query = tonumber(spell) or spell
  if C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, query)
    if ok and info and info.name then
      return info.name, info.iconID, info.spellID
    end
  end
  if GetSpellInfo then
    local ok, name, _, icon, _, _, _, spellID = pcall(GetSpellInfo, query)
    if ok and name then
      return name, icon, spellID
    end
  end
  return nil, nil, nil
end

function NS.Trim(s)
  if type(s) ~= "string" then return "" end
  return (s:gsub("^%s*(.-)%s*$", "%1"))
end

function NS.SplitCSV(s)
  local out = {}
  if type(s) ~= "string" then return out end
  for part in s:gmatch("[^,]+") do
    local trimmed = NS.Trim(part)
    if trimmed ~= "" then
      table.insert(out, trimmed)
    end
  end
  return out
end

function NS.CreateBlankConfig()
  local _, playerClass = UnitClass("player")
  local powerTypeId = UnitPowerType("player") or 0
  local powerPreset = Templates.POWER_TYPES[1]
  for _, p in ipairs(Templates.POWER_TYPES) do
    if p.id == powerTypeId then
      powerPreset = p
      break
    end
  end

  local abilities = {}
  for _, slot in ipairs(Templates.ABILITY_SLOTS) do
    abilities[slot.key] = {
      spellInput = "",
      spellName = "",
      spellId = nil,
      readyGlow = false,
      rangeCheck = false,
      dimOnCooldown = true,
      combatOnly = false,
      useExactSpellId = false,
    }
  end

  local alerts = {}
  for _, slot in ipairs(Templates.ALERT_SLOTS) do
    alerts[slot.key] = {
      label = "",
      buffsInput = "",
      warnSeconds = 0,
      glow = true,
      combatOnly = false,
    }
  end

  return {
    hudName = "",
    classToken = playerClass or "ANY",
    scale = 0.7,
    showResourceBar = true,
    showHealthText = true,
    powerType = powerPreset.id,
    barColor = { powerPreset.color[1], powerPreset.color[2], powerPreset.color[3], 1 },
    barTextMode = powerPreset.defaultText,
    alwaysShowOOC = true,
    hideWhileMounted = false,
    abilities = abilities,
    alerts = alerts,
    ringEntries = {},
  }
end

-- Generate a unique 11-char Base64 UID matching WeakAuras/ForeverAuras format
local B64_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789()"
local function NewUID(used)
  local uid
  repeat
    if WeakAuras and type(WeakAuras.GenerateUniqueID) == "function" then
      uid = WeakAuras.GenerateUniqueID()
    else
      local t = {}
      for i = 1, 11 do
        local idx = math.random(1, #B64_CHARS)
        t[i] = B64_CHARS:sub(idx, idx)
      end
      uid = table.concat(t)
    end
  until not used[uid]
  used[uid] = true
  return uid
end

local function BaseAnimation()
  return {
    main   = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
    start  = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
    finish = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
  }
end

local function BaseGroupLoad()
  return {
    talent = { multi = {} },
    class  = { multi = {} },
    size   = { multi = {} },
    spec   = { multi = {} },
  }
end

local function BuildChildLoad(cfg, combatMode, spellKnown)
  local load = {
    use_never = false,
    size = { multi = {} },
    class = { multi = {} },
    talent = { multi = {} },
    spec = { multi = {} },
    use_class_and_spec = false,
  }
  if cfg.classToken and cfg.classToken ~= "ANY" then
    load.use_class = true
    load.class.single = cfg.classToken
  else
    load.use_class = false
  end
  if combatMode == "combat" then
    load.use_combat = true
  elseif combatMode == "ooc" then
    load.use_combat = false
  end
  if cfg.hideWhileMounted then
    load.use_mounted = false
  end
  if spellKnown and spellKnown ~= "" then
    load.use_spellknown = true
    load.spellknown = spellKnown
  end
  return load
end

local function MakeGroup(id, parentId, x, y, scale, groupIcon, controlledChildren, usedUids)
  local g = {
    id = id,
    uid = NewUID(usedUids),
    regionType = "group",
    xOffset = x,
    yOffset = y,
    scale = scale or 1,
    alpha = 1,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 1,
    controlledChildren = controlledChildren or {},
    border = false,
    borderColor = { 0, 0, 0, 1 },
    borderEdge = "Square Full White",
    borderBackdrop = "Blizzard Tooltip",
    borderSize = 2,
    borderOffset = 4,
    borderInset = 1,
    backdropColor = { 1, 1, 1, 0.5 },
    groupIcon = groupIcon or 134400,
    internalVersion = 91,
    tocversion = 16001,
    information = { showNilIsFalse = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    conditions = {},
    subRegions = {},
    load = BaseGroupLoad(),
    triggers = {
      {
        untrigger = {},
        trigger = {
          spellIds = {},
          type = "aura2",
          unit = "player",
          event = "Health",
          debuffType = "HELPFUL",
          subeventSuffix = "_CAST_START",
          subeventPrefix = "SPELL",
          names = {},
        },
      },
    },
  }
  if parentId then
    g.parent = parentId
  end
  return g
end

local function MakeSubGlow(r, g, b, useColor, activeByDefault)
  return {
    type = "subglow",
    glow = activeByDefault and true or false,
    glowType = "buttonOverlay",
    useGlowColor = useColor and true or false,
    glowColor = { r or 1, g or 1, b or 1, 1 },
    glowLines = 8,
    glowThickness = 1,
    glowLength = 10,
    glowBorder = false,
    glowScale = 1,
    glowXOffset = 0,
    glowYOffset = 0,
    glowDuration = 1,
    glowFrequency = 0.25,
  }
end

local function MakeCooldownTextSubRegion(timeFormat)
  return {
    type = "subtext",
    text_visible = true,
    text_text = "%p",
    text_font = "Friz Quadrata TT",
    text_fontSize = 22,
    text_fontType = "OUTLINE",
    text_color = { 1, 1, 1, 1 },
    text_alpha = 1,
    text_automaticWidth = "Auto",
    text_fixedWidth = 64,
    text_wordWrap = "WordWrap",
    text_justify = "CENTER",
    text_selfPoint = "AUTO",
    rotateText = "NONE",
    anchor_point = "CENTER",
    anchorXOffset = 0,
    anchorYOffset = 0,
    text_shadowColor = { 0, 0, 0, 1 },
    text_shadowXOffset = 0,
    text_shadowYOffset = 0,
    text_text_format_p_format = "timed",
    text_text_format_p_time_format = timeFormat or 0,
    text_text_format_p_time_precision = 1,
    text_text_format_p_time_dynamic_threshold = 0,
    text_text_format_p_time_legacy_floor = false,
    text_text_format_p_time_mod_rate = true,
  }
end

-- Resolve user spell input into the best trigger value (name for multi-rank safety, or exact numeric ID if requested)
local function ResolveSpellValue(slotCfg)
  local raw = NS.Trim(slotCfg.spellInput or "")
  if raw == "" then return nil, nil, nil end
  local num = tonumber(raw)
  local resolvedName, icon, resolvedId = NS.GetSpellInfoSafe(num or raw)
  local displayName = resolvedName or (slotCfg.spellName ~= "" and slotCfg.spellName) or raw
  local triggerVal
  if slotCfg.useExactSpellId and (resolvedId or num) then
    triggerVal = resolvedId or num
  elseif resolvedName then
    triggerVal = resolvedName
  else
    triggerVal = num or raw
  end
  return triggerVal, displayName, icon
end

local function MakeAbilityIcon(cfg, slotDef, slotCfg, parentGroupId, prefix, usedUids)
  local triggerVal, displayName = ResolveSpellValue(slotCfg)
  if not triggerVal then return nil end

  local id = prefix .. " - " .. displayName .. " (" .. slotDef.label .. ")"

  -- Trigger 1: Cooldown Progress (Spell) - always visible so icons never disappear when flying/mounted
  local triggers = {
    [1] = {
      untrigger = {},
      trigger = {
        type = "spell",
        event = "Cooldown Progress (Spell)",
        unit = "player",
        use_unit = true,
        debuffType = "HELPFUL",
        spellName = triggerVal,
        use_spellName = true,
        use_exact_spellName = slotCfg.useExactSpellId and true or false,
        genericShowOn = "showAlways",
        use_genericShowOn = true,
        use_inverse = false,
        track = "auto",
        use_track = true,
        remaining = "3",
        remaining_operator = "<=",
        use_remaining = false,
        names = {},
        spellIds = {},
        subeventPrefix = "SPELL",
        subeventSuffix = "_CAST_START",
      },
    },
    disjunctive = "any",
    activeTriggerMode = -10,
  }

  local subRegions = {
    { type = "subbackground" },
    MakeCooldownTextSubRegion(0),
  }

  local conditions = {}
  local nextTrig = 2
  local usableTrigIdx, rangeTrigIdx
  local readyGlowSubIdx, rangeGlowSubIdx

  -- Dim on cooldown (verified reliable on WoW Forever)
  if slotCfg.dimOnCooldown ~= false then
    table.insert(conditions, {
      check = { trigger = 1, variable = "onCooldown", value = 1 },
      changes = { { property = "desaturate", value = true } },
    })
  end

  -- Optional Action Usable trigger (for ready glow)
  if slotCfg.readyGlow then
    usableTrigIdx = nextTrig
    nextTrig = nextTrig + 1
    triggers[usableTrigIdx] = {
      untrigger = {},
      trigger = {
        type = "spell",
        event = "Action Usable",
        unit = "player",
        use_unit = true,
        debuffType = "HELPFUL",
        spellName = triggerVal,
        use_spellName = true,
        genericShowOn = "showAlways",
        use_genericShowOn = true,
        use_inverse = false,
        track = "auto",
        use_track = true,
        names = {},
        spellIds = {},
        subeventPrefix = "SPELL",
        subeventSuffix = "_CAST_START",
      },
    }
    table.insert(subRegions, MakeSubGlow(1, 1, 1, false, false))
    readyGlowSubIdx = #subRegions
  end

  -- Optional Spell in Range trigger (blue border when target is out of range)
  if slotCfg.rangeCheck then
    rangeTrigIdx = nextTrig
    nextTrig = nextTrig + 1
    triggers[rangeTrigIdx] = {
      untrigger = {},
      trigger = {
        type = "spell",
        event = "Spell in Range",
        unit = "target",
        use_unit = true,
        debuffType = "HELPFUL",
        spellName = triggerVal,
        use_spellName = true,
        use_exact_spellName = slotCfg.useExactSpellId and true or false,
        genericShowOn = "showOnCooldown",
        use_genericShowOn = true,
        use_track = true,
      },
    }
    table.insert(subRegions, MakeSubGlow(0, 0.39, 1, true, false))
    rangeGlowSubIdx = #subRegions
  end

  -- Wire ready glow condition
  if readyGlowSubIdx and usableTrigIdx then
    if rangeTrigIdx then
      table.insert(conditions, {
        check = {
          trigger = -2,
          variable = "AND",
          checks = {
            { trigger = 1,             variable = "onCooldown", value = 0 },
            { trigger = usableTrigIdx, variable = "show",       value = 1 },
            { trigger = rangeTrigIdx,  variable = "show",       value = 1 },
          },
        },
        changes = { { property = "sub." .. readyGlowSubIdx .. ".glow", value = true } },
      })
    else
      table.insert(conditions, {
        check = {
          trigger = -2,
          variable = "AND",
          checks = {
            { trigger = 1,             variable = "onCooldown", value = 0 },
            { trigger = usableTrigIdx, variable = "show",       value = 1 },
          },
        },
        changes = { { property = "sub." .. readyGlowSubIdx .. ".glow", value = true } },
      })
    end
  end

  -- Wire out-of-range blue glow condition (glow only; never dim unless on cooldown)
  if rangeGlowSubIdx and rangeTrigIdx then
    table.insert(conditions, {
      check = { trigger = rangeTrigIdx, variable = "show", value = 0 },
      changes = {
        { property = "sub." .. rangeGlowSubIdx .. ".glow", value = true },
      },
    })
  end

  local combatMode = nil
  if slotCfg.combatOnly or not cfg.alwaysShowOOC then
    combatMode = "combat"
  end

  return {
    id = id,
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "icon",
    width = 48,
    height = 48,
    xOffset = slotDef.x,
    yOffset = slotDef.y,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 1,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    keepAspectRatio = true,
    desaturate = false,
    inverse = false,
    cooldown = false,
    cooldownSwipe = false,
    cooldownEdge = false,
    cooldownTextDisabled = false,
    useCooldownModRate = true,
    color = { 1, 1, 1, 1 },
    adjustedMin = "",
    adjustedMax = "",
    useAdjustededMin = false,
    useAdjustededMax = false,
    progressSource = { -1, "" },
    internalVersion = 91,
    tocversion = 16001,
    information = { showNilIsFalse = true, forceEvents = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = subRegions,
    triggers = triggers,
    conditions = conditions,
    load = BuildChildLoad(cfg, combatMode, nil),
  }
end

-- Parse comma-separated buffs into auraRankSpellIDs & auranames arrays (exact ForeverAuras secretAura native format)
local function ParseBuffList(csv)
  local entries = NS.SplitCSV(csv)
  local names, rankIds = {}, {}
  local firstName = nil
  for _, raw in ipairs(entries) do
    local num = tonumber(raw)
    local resolvedName, _, resolvedId = NS.GetSpellInfoSafe(num or raw)
    local display = resolvedName or raw
    if not firstName then firstName = display end
    table.insert(names, display)
    -- Using spell name in auraRankSpellIDs matches all ranks in ForeverAuras (verified on Aura Missing Alert & Seals)
    if num and not resolvedName then
      table.insert(rankIds, tostring(num))
    else
      table.insert(rankIds, display)
    end
  end
  return names, rankIds, firstName
end

local function MakeMissingBuffAlert(cfg, slotDef, alertCfg, parentGroupId, prefix, usedUids)
  local names, rankIds, firstName = ParseBuffList(alertCfg.buffsInput or "")
  if #names == 0 then return nil end

  local label = NS.Trim(alertCfg.label or "")
  if label == "" then label = firstName end
  local id = prefix .. " - " .. label .. " Missing"

  local warnSec = tonumber(alertCfg.warnSeconds) or 0
  local useRem = warnSec > 0

  local trigger = {
    type = "secretAura",
    auraTracking = "native",
    unit = "player",
    debuffType = "HELPFUL",
    auraReadableSettings = { debuffType = "HELPFUL" },
    secretShowOn = "showOnMissing",
    secretUseSpellIDs = false,
    secretUseRankSpellIDs = true,
    auraRankSpellIDs = rankIds,
    auranames = names,
    auraspellids = {},
    useName = true,
    useExactSpellId = false,
    matchesShowOn = "showOnActive",
    names = {},
    spellIds = {},
    event = "Health",
    subeventPrefix = "SPELL",
    subeventSuffix = "_CAST_START",
    useRem = useRem,
    rem = tostring(useRem and warnSec or 300),
    remOperator = "<=",
    secretUseRem = useRem,
    secretRem = tostring(useRem and warnSec or 300),
    secretRemOperator = "<",
  }

  local subRegions = {
    { type = "subbackground" },
    MakeSubGlow(1, 1, 1, false, alertCfg.glow ~= false),
  }
  if useRem then
    table.insert(subRegions, MakeCooldownTextSubRegion(1))
  end

  local combatMode = alertCfg.combatOnly and "combat" or nil

  return {
    id = id,
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "icon",
    width = 60,
    height = 60,
    xOffset = slotDef.x,
    yOffset = slotDef.y,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 1,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    keepAspectRatio = false,
    desaturate = false,
    inverse = true,
    cooldown = true,
    cooldownSwipe = true,
    cooldownEdge = false,
    cooldownTextDisabled = false,
    useCooldownModRate = true,
    color = { 1, 1, 1, 1 },
    adjustedMin = "",
    adjustedMax = "",
    useAdjustededMin = false,
    useAdjustededMax = false,
    progressSource = { -1, "" },
    blizzardAuraDisplay = { actionSounds = true, sharedDisplay = true },
    internalVersion = 91,
    tocversion = 16001,
    information = {},
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = subRegions,
    triggers = {
      [1] = { untrigger = {}, trigger = trigger },
      secretFallback = "none",
      disjunctive = "any",
      activeTriggerMode = 1,
    },
    conditions = {},
    load = BuildChildLoad(cfg, combatMode, nil),
  }
end

local function MakeCenterRingAura(cfg, entry, idx, parentGroupId, prefix, usedUids)
  local raw = NS.Trim(entry.spellInput or "")
  if raw == "" then return nil end
  local num = tonumber(raw)
  local resolvedName = select(1, NS.GetSpellInfoSafe(num or raw))
  local displayName = resolvedName or (entry.spellName ~= "" and entry.spellName) or raw
  local matchKey = resolvedName or tostring(num or raw)

  local col = entry.color or { 0.05, 0.87, 1.0, 1 }
  local id = prefix .. " - Ring " .. idx .. " (" .. displayName .. ")"

  local combatMode = (not cfg.alwaysShowOOC) and "combat" or nil

  return {
    id = id,
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "progresstexture",
    width = 120,
    height = 120,
    xOffset = 250.32,
    yOffset = 120.38,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    anchorFrameParent = false,
    frameStrata = 1,
    alpha = 1,
    zoom = 0,
    crop_x = 0.41,
    crop_y = 0.41,
    startAngle = 0,
    endAngle = 360,
    rotation = 0,
    auraRotation = 0,
    mirror = false,
    inverse = false,
    orientation = "ANTICLOCKWISE",
    slantMode = "INSIDE",
    compress = false,
    smoothProgress = false,
    sameTexture = true,
    foregroundTexture = "166750",
    backgroundTexture = "Interface\\Addons\\WeakAuras\\PowerAurasMedia\\Auras\\Aura3",
    foregroundColor = { col[1], col[2], col[3], col[4] or 1 },
    backgroundColor = { 1, 0.97, 1, 0 },
    blendMode = "ADD",
    textureWrapMode = "CLAMPTOBLACKADDITIVE",
    desaturate = false,
    desaturateForeground = false,
    desaturateBackground = false,
    user_x = 0,
    user_y = 0,
    adjustedMin = "0",
    adjustedMax = "10",
    useAdjustededMin = false,
    useAdjustededMax = false,
    progressSource = { -1, "" },
    blizzardAuraDisplay = { actionSounds = true, sharedDisplay = true },
    internalVersion = 91,
    tocversion = 16001,
    information = { ignoreOptionsEventErrors = true, forceEvents = true, showNilIsFalse = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    conditions = {},
    subRegions = { { type = "subbackground" } },
    triggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "secretAura",
          auraTracking = "native",
          unit = "player",
          use_unit = true,
          debuffType = "HELPFUL",
          auraReadableSettings = { debuffType = "HELPFUL" },
          secretUseSpellIDs = false,
          secretUseRankSpellIDs = true,
          auraRankSpellIDs = { matchKey },
          auranames = { displayName },
          auraspellids = {},
          useName = true,
          useExactSpellId = false,
          showOn = "showOnActive",
          use_showOn = true,
          names = {},
          spellIds = {},
          event = "Conditions",
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_SUCCESS",
          unevent = "auto",
        },
      },
      disjunctive = "any",
      activeTriggerMode = 1,
    },
    load = BuildChildLoad(cfg, combatMode, nil),
  }
end

local function MakeCenterRingIcon(cfg, entries, parentGroupId, prefix, usedUids)
  local matchKeys, displayNames = {}, {}
  for _, entry in ipairs(entries) do
    local raw = NS.Trim(entry.spellInput or "")
    if raw ~= "" then
      local num = tonumber(raw)
      local resolvedName = select(1, NS.GetSpellInfoSafe(num or raw))
      local displayName = resolvedName or (entry.spellName ~= "" and entry.spellName) or raw
      table.insert(matchKeys, resolvedName or tostring(num or raw))
      table.insert(displayNames, displayName)
    end
  end
  if #matchKeys == 0 then return nil end

  local combatMode = (not cfg.alwaysShowOOC) and "combat" or nil

  return {
    id = prefix .. " - Center Ring Icon",
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "icon",
    width = 52,
    height = 52,
    xOffset = 250.55,
    yOffset = 120,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 1,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    keepAspectRatio = false,
    desaturate = false,
    inverse = true,
    cooldown = false,
    cooldownSwipe = false,
    cooldownEdge = false,
    cooldownTextDisabled = true,
    useCooldownModRate = true,
    useTooltip = true,
    color = { 1, 1, 1, 1 },
    adjustedMin = "",
    adjustedMax = "",
    useAdjustededMin = false,
    useAdjustededMax = false,
    progressSource = { -1, "" },
    blizzardAuraDisplay = { maxIcons = 1, actionSounds = true, sharedDisplay = true },
    internalVersion = 91,
    tocversion = 16001,
    information = { showNilIsFalse = true, forceEvents = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = { do_sound = false }, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = {
      { type = "subbackground" },
      MakeSubGlow(0.56, 0, 0.01, false, false),
    },
    triggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "secretAura",
          auraTracking = "native",
          processedAuraType = "any",
          unit = "player",
          debuffType = "HELPFUL",
          nativeFilters = { PLAYER = true },
          auraReadableSettings = { debuffType = "HELPFUL" },
          secretUseSpellIDs = false,
          secretUseRankSpellIDs = true,
          secretShowOn = "showAlways",
          auraRankSpellIDs = matchKeys,
          auranames = displayNames,
          auraspellids = {},
          ownOnly = true,
          useExactSpellId = false,
          matchesShowOn = "showOnActive",
          useMatch_count = true,
          match_count = "0",
          match_countOperator = ">",
          names = {},
          spellIds = {},
          event = "Health",
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_START",
        },
      },
      disjunctive = "any",
      activeTriggerMode = 1,
    },
    conditions = {
      {
        linked = false,
        check = { trigger = 1, variable = "faAuraActive", value = 0 },
        changes = { { property = "desaturate", value = true } },
      },
    },
    load = BuildChildLoad(cfg, combatMode, nil),
  }
end

local function MakeHealthText(cfg, parentGroupId, prefix, usedUids)
  local combatMode = (not cfg.alwaysShowOOC) and "combat" or nil
  return {
    id = prefix .. " - Health %",
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "text",
    xOffset = 164.50,
    yOffset = -220.21,
    anchorPoint = "CENTER",
    selfPoint = "BOTTOM",
    anchorFrameType = "SCREEN",
    frameStrata = 4,
    alpha = 1,
    font = "Friz Quadrata TT",
    fontSize = 20,
    outline = "OUTLINE",
    justify = "LEFT",
    automaticWidth = "Auto",
    fixedWidth = 200,
    wordWrap = "WordWrap",
    color = { 1, 1, 1, 1 },
    shadowColor = { 0, 0, 0, 1 },
    shadowXOffset = 1,
    shadowYOffset = -1,
    displayText = "%t \226\128\162 %1.percenthealth%",
    customTextUpdate = "event",
    ["displayText_format_1.health_format"] = "BigNumber",
    ["displayText_format_1.health_big_number_format"] = "AbbreviateNumbers",
    ["displayText_format_1.health_decimal_precision"] = 1,
    ["displayText_format_1.health_pad"] = false,
    ["displayText_format_1.health_pad_mode"] = "left",
    ["displayText_format_1.health_pad_max"] = 8,
    ["displayText_format_1.percenthealth_format"] = "Number",
    ["displayText_format_1.percenthealth_big_number_format"] = "AbbreviateNumbers",
    ["displayText_format_1.percenthealth_decimal_precision"] = 0,
    ["displayText_format_1.percenthealth_round_type"] = "floor",
    ["displayText_format_1.percenthealth_pad"] = false,
    ["displayText_format_1.percenthealth_pad_mode"] = "left",
    ["displayText_format_1.percenthealth_pad_max"] = 8,
    internalVersion = 91,
    tocversion = 16001,
    information = { showNilIsFalse = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = { { type = "subbackground" } },
    triggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "unit",
          event = "Health",
          unit = "player",
          use_unit = true,
          debuffType = "HELPFUL",
          use_health = false,
          use_percenthealth = false,
          use_absorbMode = true,
          use_absorbHealMode = true,
          names = {},
          spellIds = {},
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_START",
        },
      },
      activeTriggerMode = -10,
    },
    conditions = {
      {
        check = { trigger = 1, variable = "percenthealth", op = ">", value = "70" },
        changes = { { property = "color", value = { 0.14, 1, 0, 1 } } },
      },
      {
        check = {
          trigger = -2,
          variable = "AND",
          op = "<=",
          checks = {
            { trigger = 1, variable = "percenthealth", op = "<=", value = "70" },
            { trigger = 1, variable = "percenthealth", op = ">=", value = "35" },
          },
        },
        changes = { { property = "color", value = { 1, 0.92, 0.18, 1 } } },
      },
      {
        check = { trigger = 1, variable = "percenthealth", op = "<=", value = "34" },
        changes = { { property = "color", value = { 1, 0.03, 0, 1 } } },
      },
    },
    load = BuildChildLoad(cfg, combatMode, nil),
  }
end

local function MakeResourceBar(cfg, parentGroupId, prefix, isCombatVariant, usedUids)
  local col = cfg.barColor or { 0, 0.75, 1, 1 }
  local labelSuffix = isCombatVariant and "Resource Bar (Combat)" or "Resource Bar (Out of Combat)"
  local id = prefix .. " - " .. labelSuffix

  local textStr = (cfg.barTextMode == "value") and "%1.power" or "%1.percentpower%%"

  local load = BuildChildLoad(cfg, isCombatVariant and "combat" or "ooc", nil)
  load.use_alive = true
  load.use_petbattle = false

  local alphaVal = (isCombatVariant or cfg.alwaysShowOOC) and 1 or 0
  local conditions = {}
  if not isCombatVariant and not cfg.alwaysShowOOC then
    table.insert(conditions, {
      check = { trigger = 1, variable = "percentpower", op = "<", value = "100" },
      changes = { { property = "alpha", value = 1 } },
    })
  end

  return {
    id = id,
    uid = NewUID(usedUids),
    parent = parentGroupId,
    regionType = "aurabar",
    width = 397,
    height = 25,
    xOffset = 45.20,
    yOffset = -196.95,
    anchorPoint = "CENTER",
    selfPoint = "TOP",
    anchorFrameType = "SCREEN",
    frameStrata = 3,
    alpha = alphaVal,
    orientation = "HORIZONTAL",
    texture = "Blizzard",
    textureSource = "LSM",
    barColor = { col[1], col[2], col[3], col[4] or 1 },
    barColor2 = { 1, 1, 0, 1 },
    backgroundColor = { 0, 0, 0, 0.70 },
    enableGradient = false,
    gradientOrientation = "HORIZONTAL",
    smoothProgress = true,
    overlayclip = true,
    icon = false,
    icon_side = "RIGHT",
    icon_color = { 1, 1, 1, 1 },
    iconSource = -1,
    auto = true,
    desaturate = false,
    inverse = false,
    zoom = 0,
    spark = false,
    sparkTexture = "Interface\\CastingBar\\UI-CastingBar-Spark",
    sparkColor = { 1, 1, 1, 1 },
    sparkBlendMode = "ADD",
    sparkHidden = "NEVER",
    sparkRotation = 0,
    sparkRotationMode = "AUTO",
    sparkHeight = 30,
    sparkWidth = 10,
    sparkOffsetX = 0,
    sparkOffsetY = 0,
    adjustedMin = "",
    adjustedMax = "",
    useAdjustededMin = false,
    useAdjustededMax = false,
    progressSource = { -1, "" },
    internalVersion = 91,
    tocversion = 16001,
    information = { ignoreOptionsEventErrors = true, forceEvents = true, showNilIsFalse = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = {
      { type = "subbackground" },
      { type = "subforeground" },
      {
        type = "subtext",
        text_visible = true,
        text_text = textStr,
        text_font = "Friz Quadrata TT",
        text_fontSize = 22,
        text_fontType = "OUTLINE",
        text_color = { 1, 1, 1, 1 },
        text_alpha = 1,
        text_automaticWidth = "Auto",
        text_fixedWidth = 64,
        text_wordWrap = "WordWrap",
        text_justify = "CENTER",
        text_selfPoint = "LEFT",
        rotateText = "NONE",
        anchor_point = "INNER_LEFT",
        anchorXOffset = 0,
        anchorYOffset = 0,
        text_anchorXOffset = 10,
        text_shadowColor = { 0, 0, 0, 1 },
        text_shadowXOffset = 1,
        text_shadowYOffset = 1,
        ["text_text_format_1.percentpower_format"] = "Number",
        ["text_text_format_1.percentpower_decimal_precision"] = 0,
        ["text_text_format_1.percentpower_round_type"] = "floor",
        ["text_text_format_1.percentpower_pad"] = false,
        ["text_text_format_1.percentpower_pad_mode"] = "left",
        ["text_text_format_1.percentpower_pad_max"] = 8,
        ["text_text_format_1.power_format"] = "Number",
        ["text_text_format_1.power_decimal_precision"] = 0,
      },
      {
        type = "subborder",
        border_visible = true,
        border_edge = "Blizzard Dialog",
        border_size = 17,
        border_offset = 5,
        border_alpha = 1,
        border_color = { 0.51, 0.51, 0.51, 1 },
        anchor_area = "bar",
      },
    },
    triggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "unit",
          event = "Power",
          unit = "player",
          use_unit = true,
          debuffType = "HELPFUL",
          powertype = cfg.powerType or 0,
          use_powertype = true,
          use_requirePowerType = false,
          use_power = false,
          use_percentpower = false,
          use_absorbMode = true,
          use_showCost = false,
          power = { "100" },
          power_operator = { "<" },
          percentpower = { "100" },
          percentpower_operator = { "<=" },
          duration = "1",
          unevent = "auto",
          names = {},
          spellIds = {},
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_START",
        },
      },
      disjunctive = "any",
      activeTriggerMode = 1,
    },
    conditions = conditions,
    load = load,
  }
end

-- Build the complete ForeverAuras transmit table from user config
function Templates.BuildTransmitTable(cfg)
  local hudName = NS.Trim(cfg.hudName or "")
  if hudName == "" then
    return nil, "Please enter a HUD Name before generating the import string."
  end

  local usedUids = {}
  local topChildren = {}
  local allChildren = {}

  -- 1. Core Abilities Group (only included if at least one ability slot is configured)
  local coreGroupId = hudName .. " - Core Abilities"
  local coreChildIds = {}
  local coreChildTables = {}
  for _, slotDef in ipairs(Templates.ABILITY_SLOTS) do
    local slotCfg = cfg.abilities and cfg.abilities[slotDef.key]
    if slotCfg and NS.Trim(slotCfg.spellInput or "") ~= "" then
      local aura = MakeAbilityIcon(cfg, slotDef, slotCfg, coreGroupId, hudName, usedUids)
      if aura then
        table.insert(coreChildIds, aura.id)
        table.insert(coreChildTables, aura)
      end
    end
  end
  if #coreChildTables > 0 then
    table.insert(topChildren, coreGroupId)
    table.insert(allChildren, MakeGroup(coreGroupId, hudName, 32.73, 102.94, 1, 132325, coreChildIds, usedUids))
    for _, aura in ipairs(coreChildTables) do
      table.insert(allChildren, aura)
    end
  end

  -- 2. Right-Side Missing Buff Alerts Group
  local alertsGroupId = hudName .. " - Alerts & Trackers"
  local alertChildIds = {}
  local alertChildTables = {}
  for _, slotDef in ipairs(Templates.ALERT_SLOTS) do
    local alertCfg = cfg.alerts and cfg.alerts[slotDef.key]
    if alertCfg and NS.Trim(alertCfg.buffsInput or "") ~= "" then
      local aura = MakeMissingBuffAlert(cfg, slotDef, alertCfg, alertsGroupId, hudName, usedUids)
      if aura then
        table.insert(alertChildIds, aura.id)
        table.insert(alertChildTables, aura)
      end
    end
  end
  if #alertChildTables > 0 then
    table.insert(topChildren, alertsGroupId)
    table.insert(allChildren, MakeGroup(alertsGroupId, hudName, 32.60, 52.84, 1, 236248, alertChildIds, usedUids))
    for _, aura in ipairs(alertChildTables) do
      table.insert(allChildren, aura)
    end
  end

  -- 3. Center Buff / Stance / Seal Ring Group
  local validRingEntries = {}
  for _, entry in ipairs(cfg.ringEntries or {}) do
    if NS.Trim(entry.spellInput or "") ~= "" then
      table.insert(validRingEntries, entry)
    end
  end
  if #validRingEntries > 0 then
    local ringOuterId = hudName .. " - Center Ring Auras"
    local ringInnerId = hudName .. " - Glowing Ring"
    local ringChildIds = {}
    local ringChildTables = {}

    for idx, entry in ipairs(validRingEntries) do
      local ringAura = MakeCenterRingAura(cfg, entry, idx, ringInnerId, hudName, usedUids)
      if ringAura then
        table.insert(ringChildIds, ringAura.id)
        table.insert(ringChildTables, ringAura)
      end
    end
    local centerIcon = MakeCenterRingIcon(cfg, validRingEntries, ringInnerId, hudName, usedUids)
    if centerIcon then
      table.insert(ringChildIds, centerIcon.id)
      table.insert(ringChildTables, centerIcon)
    end

    table.insert(topChildren, ringOuterId)
    table.insert(allChildren, MakeGroup(ringOuterId, hudName, -13.58, -71.62, 1, 135922, { ringInnerId }, usedUids))
    table.insert(allChildren, MakeGroup(ringInnerId, ringOuterId, -260.61, 80.56, 1.05, 135917, ringChildIds, usedUids))
    for _, aura in ipairs(ringChildTables) do
      table.insert(allChildren, aura)
    end
  end

  -- 4. Resource Bar & Health % Group
  if cfg.showResourceBar or cfg.showHealthText then
    local barGroupId = hudName .. " - Resource Bar Group"
    local barChildIds = {}
    local barChildTables = {}

    if cfg.showHealthText then
      local hp = MakeHealthText(cfg, barGroupId, hudName, usedUids)
      table.insert(barChildIds, hp.id)
      table.insert(barChildTables, hp)
    end
    if cfg.showResourceBar then
      local barOOC = MakeResourceBar(cfg, barGroupId, hudName, false, usedUids)
      local barCombat = MakeResourceBar(cfg, barGroupId, hudName, true, usedUids)
      table.insert(barChildIds, barOOC.id)
      table.insert(barChildTables, barOOC)
      table.insert(barChildIds, barCombat.id)
      table.insert(barChildTables, barCombat)
    end

    table.insert(topChildren, barGroupId)
    table.insert(allChildren, MakeGroup(barGroupId, hudName, -57.62, 276.80, 1.1, 1380369, barChildIds, usedUids))
    for _, aura in ipairs(barChildTables) do
      table.insert(allChildren, aura)
    end
  end

  if #topChildren == 0 then
    return nil, "Add at least one ability, buff alert, ring entry, or resource bar before exporting."
  end

  local rootGroup = MakeGroup(hudName, nil, 9.73, -386.69, cfg.scale or 0.7, 135923, topChildren, usedUids)
  local versionString = (WeakAuras and WeakAuras.versionString) or "1.4.71"

  return {
    m = "d",
    d = rootGroup,
    c = allChildren,
    v = 2000,
    s = versionString,
  }
end

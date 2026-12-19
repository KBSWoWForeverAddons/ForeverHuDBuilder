local ADDON_NAME, NS = ...

local Templates = {}
NS.Templates = Templates

-- Form coordinate space (in HUD pixels, 1:1 with ForeverAuras xOffset/yOffset from group CENTER)
-- Expanded canvas gives plenty of room around the default layout on all 4 sides
Templates.FORM_HUD_WIDTH  = 880  -- -440 .. +440
Templates.FORM_HUD_HEIGHT = 420  -- -210 .. +210

Templates.TOOLBOX_ITEMS = {
  { type = "ability",      label = "Ability Icon",    short = "CD",   desc = "Spell cooldown icon with optional ready glow, range indicator, and custom border." },
  { type = "item",         label = "Item Cooldown",   short = "ITEM", desc = "Tracks an item cooldown (by Item ID, Item Name, drag-and-drop from Bags, or Equipped Trinket/Gear slot) with optional bag count." },
  { type = "missing_buff", label = "Missing Buff",    short = "MISS", desc = "Alert icon that appears when a self-buff (or group of buffs) is missing or expiring." },
  { type = "active_aura",  label = "Active Buff/DoT", short = "AURA", desc = "Tracks an active buff/proc on Player or debuff/DoT on Target, with stacks & timer." },
  { type = "ring",         label = "Proc / Ring",     short = "RING", desc = "Glowing circular progress ring + optional center icon for seals, stances, or procs." },
  { type = "bar",          label = "Resource Bar",    short = "BAR",  desc = "Resizable Mana, Rage, Energy, Focus, Runic Power, or Health bar." },
  { type = "combo",        label = "Combo Points",    short = "CP",   desc = "5-pip Combo Points tracker for Rogues and Feral Druids (Cat Form)." },
  { type = "text",         label = "Text Readout",    short = "TXT",  desc = "Live Health %, Power %, Current Value, or Target Health % text readout." },
}

Templates.EQUIP_SLOTS = {
  { id = "item", label = "Specific Item (ID / Name)" },
  { id = 13,     label = "Trinket 1 (Top Slot 13)" },
  { id = 14,     label = "Trinket 2 (Bottom Slot 14)" },
  { id = 10,     label = "Hands / Gloves (Slot 10)" },
  { id = 6,      label = "Waist / Belt (Slot 6)" },
  { id = 15,     label = "Back / Cloak (Slot 15)" },
  { id = 8,      label = "Feet / Boots (Slot 8)" },
  { id = 1,      label = "Head / Helm (Slot 1)" },
}

Templates.FORM_FILTERS = {
  { id = "any",      label = "Any Form / Stance",        single = nil },
  { id = "bear",     label = "Druid: Bear Form",         single = 5   },
  { id = "cat",      label = "Druid: Cat Form",          single = 1   },
  { id = "bear_cat", label = "Druid: Bear or Cat",       multi  = { [5] = true, [1] = true } },
  { id = "humanoid", label = "Humanoid / Caster (No Form)", single = 0 },
  { id = "moonkin",  label = "Druid: Moonkin Form",      single = 31  },
  { id = "tree",     label = "Druid: Tree of Life",      single = 2   },
  { id = "travel",   label = "Druid: Travel Form",       single = 3   },
  { id = "aquatic",  label = "Druid: Aquatic Form",      single = 4   },
  { id = "battle",   label = "Warrior: Battle Stance",   single = 17  },
  { id = "defensive",label = "Warrior: Defensive Stance",single = 18  },
  { id = "berserker",label = "Warrior: Berserker Stance",single = 19  },
  { id = "stealth",  label = "Rogue: Stealth",           single = 30  },
  { id = "shadow",   label = "Priest: Shadowform",       single = 28  },
  { id = "wolf",     label = "Shaman: Ghost Wolf",       single = 16  },
}

-- ForeverAuras 1.4.71 native `forever_spec` keys (matching PlayerSpecialization.lua)
Templates.SPEC_FILTERS_BY_CLASS = {
  WARRIOR = {
    { id = "WARRIOR_ARMS",        label = "Arms",         short = "ARMS" },
    { id = "WARRIOR_FURY",        label = "Fury",         short = "FURY" },
    { id = "WARRIOR_PROTECTION",  label = "Protection",   short = "PROT" },
  },
  PALADIN = {
    { id = "PALADIN_HOLY",        label = "Holy",         short = "HOLY" },
    { id = "PALADIN_PROTECTION",  label = "Protection",   short = "PROT" },
    { id = "PALADIN_RETRIBUTION", label = "Retribution",  short = "RET"  },
  },
  HUNTER = {
    { id = "HUNTER_BEAST_MASTERY", label = "Beast Mastery", short = "BM"  },
    { id = "HUNTER_MARKSMANSHIP",  label = "Marksmanship",  short = "MM"  },
    { id = "HUNTER_SURVIVAL",      label = "Survival",      short = "SV"  },
  },
  ROGUE = {
    { id = "ROGUE_ASSASSINATION", label = "Assassination", short = "ASSA" },
    { id = "ROGUE_COMBAT",        label = "Combat",        short = "CMBT" },
    { id = "ROGUE_SUBTLETY",      label = "Subtlety",      short = "SUB"  },
  },
  PRIEST = {
    { id = "PRIEST_DISCIPLINE",   label = "Discipline",   short = "DISC" },
    { id = "PRIEST_HOLY",         label = "Holy",         short = "HOLY" },
    { id = "PRIEST_SHADOW",       label = "Shadow",       short = "SHAD" },
  },
  SHAMAN = {
    { id = "SHAMAN_ELEMENTAL",    label = "Elemental",    short = "ELE",   treeIdx = 1 },
    { id = "SHAMAN_ENHANCEMENT",  label = "Enhancement",  short = "ENH",   treeIdx = 2 },
    { id = "SHAMAN_TANK",         label = "Tank",         short = "TANK",  exportSpecId = "SHAMAN_ENHANCEMENT" },
    { id = "SHAMAN_RESTORATION",  label = "Restoration",  short = "RESTO", treeIdx = 3 },
  },
  MAGE = {
    { id = "MAGE_ARCANE",         label = "Arcane",       short = "ARC"  },
    { id = "MAGE_FIRE",           label = "Fire",         short = "FIRE" },
    { id = "MAGE_FROST",          label = "Frost",        short = "FRST" },
  },
  WARLOCK = {
    { id = "WARLOCK_AFFLICTION",  label = "Affliction",   short = "AFF"  },
    { id = "WARLOCK_DEMONOLOGY",  label = "Demonology",   short = "DEMO" },
    { id = "WARLOCK_DESTRUCTION", label = "Destruction",  short = "DEST" },
  },
  DRUID = {
    { id = "DRUID_BALANCE",       label = "Balance",      short = "BAL",   treeIdx = 1 },
    { id = "DRUID_FERAL_CAT",     label = "Cat DPS",      short = "CAT",   treeIdx = 2 },
    { id = "DRUID_FERAL_BEAR",    label = "Bear Tank",    short = "BEAR" },
    { id = "DRUID_RESTORATION",   label = "Restoration",  short = "RESTO", treeIdx = 3 },
  },
}

Templates.SPEC_BY_ID = {}
for _, list in pairs(Templates.SPEC_FILTERS_BY_CLASS) do
  for idx, entry in ipairs(list) do
    entry.index = idx
    Templates.SPEC_BY_ID[entry.id] = entry
  end
end

function Templates.GetSpecChoices(classToken)
  local out = {
    { id = "any", label = "All Specs", short = "ALL" },
  }
  local list = Templates.SPEC_FILTERS_BY_CLASS[classToken]
  if list then
    for _, s in ipairs(list) do
      table.insert(out, s)
    end
  end
  return out
end

function Templates.GetSpecLabel(specId, includeShort)
  if not specId or specId == "any" then
    return includeShort and "ALL" or "All Specs"
  end
  local entry = Templates.SPEC_BY_ID[specId]
  if entry then
    return includeShort and entry.short or entry.label
  end
  return tostring(specId)
end

-- Returns true if a widget/variant specId should be shown under activeSpecId
function Templates.MatchesSpec(entrySpecId, activeSpecId)
  if not activeSpecId or activeSpecId == "any" then
    return true
  end
  if not entrySpecId or entrySpecId == "any" then
    return true
  end
  return entrySpecId == activeSpecId
end

-- Safely detect player's current Forever spec key (e.g. "MAGE_FROST") or nil if undecided
local function IsReadableValue(v)
  return v ~= nil and not (issecretvalue and issecretvalue(v))
end

local function GetTraitBandPoints()
  if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo
    and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo) then
    return nil
  end
  local okCfg, configID = pcall(C_ClassTalents.GetActiveConfigID)
  if not okCfg or not IsReadableValue(configID) or type(configID) ~= "number" then return nil end
  local okInfo, info = pcall(C_Traits.GetConfigInfo, configID)
  local treeID = okInfo and type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
  if not IsReadableValue(treeID) or type(treeID) ~= "number" then return nil end
  local okNodes, nodes = pcall(C_Traits.GetTreeNodes, treeID)
  if not okNodes or type(nodes) ~= "table" or #nodes == 0 then return nil end

  local columns, xs = {}, {}
  for _, nodeID in ipairs(nodes) do
    local okNode, node = pcall(C_Traits.GetNodeInfo, configID, nodeID)
    if okNode and type(node) == "table" and IsReadableValue(node.posX) and type(node.posX) == "number" then
      local ranks = IsReadableValue(node.ranksPurchased) and tonumber(node.ranksPurchased) or 0
      if not columns[node.posX] then
        columns[node.posX] = 0
        table.insert(xs, node.posX)
      end
      columns[node.posX] = columns[node.posX] + ranks
    end
  end
  if #xs < 3 then return nil end
  table.sort(xs)

  local step
  for i = 2, #xs do
    local gap = xs[i] - xs[i - 1]
    if gap > 0 and (not step or gap < step) then
      step = gap
    end
  end
  if not step then return nil end

  local bands = { columns[xs[1]] }
  for i = 2, #xs do
    if xs[i] - xs[i - 1] > step * 2 then
      table.insert(bands, 0)
    end
    bands[#bands] = bands[#bands] + columns[xs[i]]
  end
  if #bands ~= 3 then return nil end
  return bands
end

function NS.GetPlayerSpecKey()
  local _, classToken = UnitClass("player")
  local classSpecs = classToken and Templates.SPEC_FILTERS_BY_CLASS[classToken]
  if not classSpecs then return nil end

  local function ResolveTreeSpec(tabIdx)
    if not tabIdx then return nil end
    for i, entry in ipairs(classSpecs) do
      if (entry.treeIdx and entry.treeIdx == tabIdx) then
        return entry.id
      end
    end
    return classSpecs[tabIdx] and classSpecs[tabIdx].id or nil
  end

  -- 1. Try Forever 1.60 Traits tree (3 column bands matching talent tab order)
  local bands = GetTraitBandPoints()
  if bands then
    local bestIdx, bestPts = nil, 0
    for i = 1, 3 do
      local pts = bands[i] or 0
      if pts > bestPts then
        bestPts = pts
        bestIdx = i
      end
    end
    if bestIdx and bestPts > 0 then
      return ResolveTreeSpec(bestIdx)
    end
  end

  -- 2. Try Classic/TBC GetNumTalentTabs / GetTalentTabInfo
  local getNumTabs = (C_SpecializationInfo and C_SpecializationInfo.GetNumTalentTabs) or GetNumTalentTabs
  if getNumTabs then
    local okCount, count = pcall(getNumTabs)
    if okCount and IsReadableValue(count) and type(count) == "number" and count >= 2 then
      local bestIdx, bestPts = nil, 0
      for tab = 1, math.min(count, 3) do
        local spent
        if C_SpecializationInfo and C_SpecializationInfo.GetTalentTabInfo then
          local ok, info = pcall(C_SpecializationInfo.GetTalentTabInfo, tab)
          if ok and type(info) == "table" and IsReadableValue(info.pointsSpent) then
            spent = tonumber(info.pointsSpent) or 0
          end
        elseif GetTalentTabInfo then
          local ok, a, _, c, _, e = pcall(GetTalentTabInfo, tab)
          if ok then
            local raw = (type(a) == "string") and c or e
            if IsReadableValue(raw) then spent = tonumber(raw) or 0 end
          end
        end
        if spent and spent > bestPts then
          bestPts = spent
          bestIdx = tab
        end
      end
      if bestIdx and bestPts > 0 then
        return ResolveTreeSpec(bestIdx)
      end
    end
  end

  -- 3. Try Retail/Modern GetSpecialization
  local getSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
  if getSpec then
    local ok, specIdx = pcall(getSpec)
    if ok and IsReadableValue(specIdx) and type(specIdx) == "number" and classSpecs[specIdx] then
      return classSpecs[specIdx].id
    end
  end

  return nil
end

function Templates.GetEffectivePreviewSpec(cfg)
  if not cfg then return "any" end
  local mode = cfg.previewSpec or "auto"
  if mode == "auto" then
    local _, pClass = UnitClass("player")
    if cfg.classToken and cfg.classToken ~= "ANY" and cfg.classToken ~= pClass then
      return "any"
    end
    return NS.GetPlayerSpecKey() or "any"
  end
  return mode
end

Templates.GLOW_TYPES = {
  { id = "buttonOverlay", label = "Button Overlay" },
  { id = "Pixel",         label = "Pixel Glow" },
  { id = "ACShine",       label = "Autocast Shine" },
  { id = "Proc",          label = "Proc Glow" },
}

Templates.RANGE_STYLES = {
  { id = "buttonOverlay", label = "Button Overlay" },
  { id = "Pixel",         label = "Pixel Border" },
  { id = "solidBorder",   label = "Solid Border" },
  { id = "ACShine",       label = "Autocast Shine" },
}

Templates.BORDER_STYLES = {
  { id = "None",              label = "None",             size = 0,  offset = 0 },
  { id = "1 Pixel",           label = "1 Pixel",          size = 2,  offset = 0 },
  { id = "Square Full White", label = "Square White",     size = 2,  offset = 0 },
  { id = "Blizzard Tooltip",  label = "Blizzard Tooltip", size = 12, offset = 3 },
  { id = "Blizzard Dialog",   label = "Blizzard Dialog",  size = 17, offset = 5 },
}

Templates.MISSING_BUFF_MODES = {
  { id = "aura",           label = "Player Buff" },
  { id = "weapon_enchant", label = "Weapon Enchant" },
}

Templates.WEAPON_ENCHANT_SLOTS = {
  { id = "main", label = "Main Hand" },
  { id = "off",  label = "Off Hand" },
}

Templates.WEAPON_ENCHANT_KINDS = {
  { id = "any",       label = "Any" },
  { id = "imbue",     label = "Imbue (Shaman/Firestone/Scroll)" },
  { id = "temporary", label = "Oil, Stone or Poison" },
}

Templates.BAR_RESOURCES = {
  { id = "auto", kind = "auto_power", name = "Auto (Form / Druid)", color = { 0.00, 0.75, 1.00, 1 }, defaultText = "auto"    },
  { id = 0,      kind = "power",      name = "Mana",                color = { 0.00, 0.75, 1.00, 1 }, defaultText = "percent" },
  { id = 1,      kind = "power",      name = "Rage",                color = { 0.85, 0.15, 0.15, 1 }, defaultText = "value"   },
  { id = 2,      kind = "power",      name = "Focus",               color = { 1.00, 0.50, 0.20, 1 }, defaultText = "value"   },
  { id = 3,      kind = "power",      name = "Energy",              color = { 1.00, 0.85, 0.10, 1 }, defaultText = "value"   },
  { id = 6,      kind = "power",      name = "Runic Power",         color = { 0.00, 0.82, 1.00, 1 }, defaultText = "value"   },
  { id = "hp",   kind = "health",     name = "Health",              color = { 0.16, 0.82, 0.24, 1 }, defaultText = "percent" },
}

Templates.BAR_TEXT_MODES = {
  { id = "auto",    label = "Auto (% Mana / Val Others)" },
  { id = "percent", label = "Percent (%)" },
  { id = "value",   label = "Current Value" },
  { id = "both",    label = "Value + %" },
  { id = "none",    label = "Hidden" },
}

Templates.TEXT_READOUT_MODES = {
  { id = "hp_both",    label = "Health + % (3600 \226\128\162 100%)" },
  { id = "hp_pct",     label = "Health % Only" },
  { id = "power_pct",  label = "Power %" },
  { id = "power_val",  label = "Current Power" },
  { id = "target_pct", label = "Target Health %" },
}

Templates.COMBO_SHAPES = {
  { id = "circle",  label = "Circle / Orb",  texture = "Interface\\AddOns\\ForeverAuras\\Media\\Icons\\Assets\\dot.tga" },
  { id = "diamond", label = "Diamond",       texture = "Interface\\AddOns\\ForeverAuras\\Media\\Icons\\Assets\\diamond.tga" },
  { id = "bar",     label = "Bar / Segment", texture = "Interface\\Buttons\\WHITE8X8" },
}

Templates.CLASSES = {
  { token = "ANY",     label = "Any Class", icon = "Interface\\Icons\\INV_Misc_Gear_01" },
  { token = "WARRIOR", label = "Warrior",   icon = "Interface\\Icons\\ClassIcon_Warrior" },
  { token = "PALADIN", label = "Paladin",   icon = "Interface\\Icons\\ClassIcon_Paladin" },
  { token = "HUNTER",  label = "Hunter",    icon = "Interface\\Icons\\ClassIcon_Hunter" },
  { token = "ROGUE",   label = "Rogue",     icon = "Interface\\Icons\\ClassIcon_Rogue" },
  { token = "PRIEST",  label = "Priest",    icon = "Interface\\Icons\\ClassIcon_Priest" },
  { token = "SHAMAN",  label = "Shaman",    icon = "Interface\\Icons\\ClassIcon_Shaman" },
  { token = "MAGE",    label = "Mage",      icon = "Interface\\Icons\\ClassIcon_Mage" },
  { token = "WARLOCK", label = "Warlock",   icon = "Interface\\Icons\\ClassIcon_Warlock" },
  { token = "DRUID",   label = "Druid",     icon = "Interface\\Icons\\ClassIcon_Druid" },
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

-- Safe item info lookup across ItemID, ItemLink, ItemName, Bags, and Equipped Slots
function NS.GetItemInfoSafe(item)
  if item == nil or item == "" then return nil, nil, nil end
  local s = NS.Trim(tostring(item))
  if s == "" then return nil, nil, nil end

  local linkId = tonumber(s:match("item:(%d+)"))
  s = s:match("^%[(.-)%]$") or s
  local num = linkId or tonumber(s)

  local instId, instIcon
  local getInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if getInstant then
    local ok, id, _, _, _, ic = pcall(getInstant, num or s)
    if ok and id then
      instId, instIcon = id, ic
    end
  end

  local infoName, infoIcon
  local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  if getInfo then
    local ok, nm, _, _, _, _, _, _, _, _, ic = pcall(getInfo, num or instId or s)
    if ok and nm then
      infoName, infoIcon = nm, ic
    end
  end

  local resolvedId = instId or num
  if not infoName and resolvedId and C_Item and C_Item.GetItemNameByID then
    local ok, nm = pcall(C_Item.GetItemNameByID, resolvedId)
    if ok and nm then infoName = nm end
  end
  if not infoName and resolvedId and C_Item and C_Item.RequestLoadItemDataByID then
    pcall(C_Item.RequestLoadItemDataByID, resolvedId)
  end

  -- Fallback: scan equipped gear & bags for uncached item names
  if not instId and not num and s ~= "" then
    local needle = s:lower()
    if GetInventoryItemID and getInfo then
      for slot = 1, 19 do
        local invId = GetInventoryItemID("player", slot)
        if invId then
          local ok, nm, _, _, _, _, _, _, _, _, ic = pcall(getInfo, invId)
          if ok and nm and nm:lower() == needle then
            return nm, ic or (GetInventoryItemTexture and GetInventoryItemTexture("player", slot)), invId
          end
        end
      end
    end
    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo and getInfo then
      for bag = 0, 4 do
        local numSlots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, numSlots do
          local cinfo = C_Container.GetContainerItemInfo(bag, slot)
          if cinfo and cinfo.itemID then
            local ok, nm, _, _, _, _, _, _, _, _, ic = pcall(getInfo, cinfo.itemID)
            if ok and nm and nm:lower() == needle then
              return nm, cinfo.iconFileID or ic, cinfo.itemID
            end
          end
        end
      end
    end
  end

  if instId or infoName then
    return infoName, infoIcon or instIcon, resolvedId
  end
  return nil, nil, nil
end

function NS.GetEquippedSlotPreview(slotId)
  if type(slotId) ~= "number" then return nil, nil, nil end
  local invId = GetInventoryItemID and GetInventoryItemID("player", slotId)
  local tex = GetInventoryItemTexture and GetInventoryItemTexture("player", slotId)
  if invId then
    local nm, ic = NS.GetItemInfoSafe(invId)
    return nm, ic or tex, invId
  end
  return nil, tex, nil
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

-- Factory for individual movable Form widgets
function Templates.CreateWidget(widgetType, x, y, extra)
  extra = extra or {}
  local w = {
    id = extra.id or ("w_" .. tostring(math.random(100000, 999999))),
    type = widgetType,
    x = math.floor((x or 0) + 0.5),
    y = math.floor((y or 0) + 0.5),
  }

  if widgetType == "ability" then
    w.width = extra.width or 48
    w.height = extra.height or 48
    w.label = extra.label or ""
    w.spellInput = extra.spellInput or ""
    w.spellName = extra.spellName or ""
    w.spellId = extra.spellId or nil
    w.formId = extra.formId or "any"
    w.specId = extra.specId or "any"
    w.altSpells = extra.altSpells or {}
    w.dimOnCooldown = (extra.dimOnCooldown ~= false)
    w.dimUntilUsable = extra.dimUntilUsable and true or false
    w.hideUntilUsable = extra.hideUntilUsable and true or false
    w.hideIfNotKnown = extra.hideIfNotKnown and true or false
    w.showCooldownText = (extra.showCooldownText ~= false)
    w.readyGlow = extra.readyGlow and true or false
    w.readyGlowType = extra.readyGlowType or "buttonOverlay"
    w.readyGlowColor = extra.readyGlowColor or { 1.00, 0.85, 0.20, 1 }
    w.useReadyGlowColor = extra.useReadyGlowColor and true or false
    w.rangeCheck = extra.rangeCheck and true or false
    w.rangeStyle = extra.rangeStyle or "buttonOverlay"
    w.rangeColor = extra.rangeColor or { 0.00, 0.42, 1.00, 1 }
    w.borderStyle = extra.borderStyle or "None"
    w.borderColor = extra.borderColor or { 0.00, 0.00, 0.00, 1 }
    w.lowResourceTint = extra.lowResourceTint and true or false
    w.lowResourceColor = extra.lowResourceColor or { 0.35, 0.45, 1.00, 1 }
    w.combatOnly = extra.combatOnly and true or false
    w.useExactSpellId = extra.useExactSpellId and true or false

  elseif widgetType == "item" then
    w.width = extra.width or 48
    w.height = extra.height or 48
    w.slotMode = (extra.slotMode ~= nil) and extra.slotMode or "item"
    w.itemInput = extra.itemInput or ""
    w.itemName = extra.itemName or ""
    w.itemId = extra.itemId or nil
    w.dimOnCooldown = (extra.dimOnCooldown ~= false)
    w.hideUntilReady = extra.hideUntilReady and true or false
    w.showCooldownText = (extra.showCooldownText ~= false)
    w.showItemCount = extra.showItemCount and true or false
    w.dimWhenZero = extra.dimWhenZero and true or false
    w.readyGlow = extra.readyGlow and true or false
    w.readyGlowType = extra.readyGlowType or "buttonOverlay"
    w.readyGlowColor = extra.readyGlowColor or { 1.00, 0.85, 0.20, 1 }
    w.useReadyGlowColor = extra.useReadyGlowColor and true or false
    w.borderStyle = extra.borderStyle or "None"
    w.borderColor = extra.borderColor or { 0.00, 0.00, 0.00, 1 }
    w.combatOnly = extra.combatOnly and true or false

  elseif widgetType == "missing_buff" then
    w.width = extra.width or 60
    w.height = extra.height or 60
    w.label = extra.label or ""
    w.buffsInput = extra.buffsInput or ""
    w.iconSpellId = extra.iconSpellId
    w.warnSeconds = (extra.warnSeconds ~= nil) and (tonumber(extra.warnSeconds) or 0) or 60
    w.glow = (extra.glow ~= false)
    w.glowType = extra.glowType or "buttonOverlay"
    w.glowColor = extra.glowColor or { 1.00, 0.85, 0.20, 1 }
    w.useGlowColor = extra.useGlowColor and true or false
    w.borderStyle = extra.borderStyle or "None"
    w.borderColor = extra.borderColor or { 1.00, 0.82, 0.20, 1 }
    w.clickToCast = (extra.clickToCast ~= false)
    w.rememberLastCast = (extra.rememberLastCast ~= false)
    w.triggerMode = extra.triggerMode or "aura" -- "aura" or "weapon_enchant"
    w.weaponSlot = extra.weaponSlot or "main"   -- "main" or "off"
    w.enchantKind = extra.enchantKind or "any"  -- "any", "imbue", or "temporary"
    w.combatOnly = extra.combatOnly and true or false

  elseif widgetType == "active_aura" then
    w.width = extra.width or 48
    w.height = extra.height or 48
    w.label = extra.label or ""
    w.buffsInput = extra.buffsInput or ""
    w.iconSpellId = extra.iconSpellId
    w.unit = extra.unit or "player"          -- "player" or "target"
    w.debuffType = extra.debuffType or "HELPFUL" -- "HELPFUL" or "HARMFUL"
    w.ownOnly = (extra.ownOnly ~= false)
    w.minStacks = tonumber(extra.minStacks) or 0
    w.showStacks = (extra.showStacks ~= false)
    w.showTimer = (extra.showTimer ~= false)
    w.glow = extra.glow and true or false
    w.glowType = extra.glowType or "buttonOverlay"
    w.glowColor = extra.glowColor or { 1.00, 0.85, 0.20, 1 }
    w.useGlowColor = extra.useGlowColor and true or false
    w.borderStyle = extra.borderStyle or "None"
    w.borderColor = extra.borderColor or { 0.20, 0.85, 1.00, 1 }
    w.combatOnly = extra.combatOnly and true or false

  elseif widgetType == "ring" then
    w.width = extra.width or 126
    w.height = extra.height or 126
    w.iconSize = extra.iconSize or 54
    w.showCenterIcon = (extra.showCenterIcon ~= false)
    w.onlyWhenActive = extra.onlyWhenActive and true or false
    w.minStacks = tonumber(extra.minStacks) or 0
    w.procGlow = extra.procGlow and true or false
    w.entries = extra.entries or {}
    w.combatOnly = extra.combatOnly and true or false

  elseif widgetType == "bar" then
    local _, pClass = UnitClass("player")
    local powerTypeId = (UnitPowerType and UnitPowerType("player")) or 0
    local preset = Templates.BAR_RESOURCES[2]
    if pClass == "DRUID" then
      preset = Templates.BAR_RESOURCES[1] -- Auto (Form / Druid)
    else
      for _, p in ipairs(Templates.BAR_RESOURCES) do
        if p.id == powerTypeId then preset = p; break end
      end
    end
    w.width = extra.width or 440
    w.height = extra.height or 28
    w.resourceId = (extra.resourceId ~= nil) and extra.resourceId or preset.id
    w.barColor = extra.barColor or { preset.color[1], preset.color[2], preset.color[3], 1 }
    w.barTextMode = extra.barTextMode or preset.defaultText
    w.borderStyle = extra.borderStyle or "Blizzard Dialog"
    w.borderColor = extra.borderColor or { 0.51, 0.51, 0.51, 1 }
    w.alwaysShowOOC = (extra.alwaysShowOOC ~= false)
    w.hideInCasterForm = extra.hideInCasterForm and true or false

  elseif widgetType == "combo" then
    w.width = extra.width or 152
    w.height = extra.height or 24
    w.pipShape = extra.pipShape or "circle"
    w.spacing = tonumber(extra.spacing) or 8
    w.activeColor = extra.activeColor or { 1.00, 0.80, 0.12, 1 }
    w.finisherColor = extra.finisherColor or { 0.95, 0.22, 0.18, 1 }
    w.useFinisherColor = (extra.useFinisherColor ~= false)
    w.emptyColor = extra.emptyColor or { 0.16, 0.16, 0.20, 0.80 }
    w.catOnly = (extra.catOnly ~= false)
    w.hideWhenZero = extra.hideWhenZero and true or false
    w.combatOnly = extra.combatOnly and true or false

  elseif widgetType == "text" then
    w.width = extra.width or 136
    w.height = extra.height or 26
    w.readoutMode = extra.readoutMode or "hp_both"
    w.fontSize = extra.fontSize or 20
    w.color = extra.color or { 1.00, 1.00, 1.00, 1 }
    w.colorCodeHealth = (extra.colorCodeHealth ~= false)
    w.combatOnly = extra.combatOnly and true or false
    w.specId = extra.specId or "any"
  end

  return w
end

-- Create the default HUD layout (matching the exact symmetrical 3x2 + Center Ring + 3x2 + Bar + 3 Right Alerts layout)
function NS.CreateBlankConfig(emptyCanvasOnly)
  local _, playerClass = UnitClass("player")
  local widgets = {}
  local seq = 0
  local function nextId()
    seq = seq + 1
    return "w_" .. seq
  end

  if not emptyCanvasOnly then
    -- Left 3x2 ability slots
    local leftCols = { -196, -138, -80 }
    for colIdx, cx in ipairs(leftCols) do
      table.insert(widgets, Templates.CreateWidget("ability", cx, 66, { id = nextId(), label = "Left Top " .. colIdx }))
    end
    for colIdx, cx in ipairs(leftCols) do
      table.insert(widgets, Templates.CreateWidget("ability", cx, 8, { id = nextId(), label = "Left Bottom " .. colIdx }))
    end

    -- Center Ring
    table.insert(widgets, Templates.CreateWidget("ring", 0, 37, { id = nextId() }))

    -- Right 3x2 ability slots
    local rightCols = { 80, 138, 196 }
    for colIdx, cx in ipairs(rightCols) do
      table.insert(widgets, Templates.CreateWidget("ability", cx, 66, { id = nextId(), label = "Right Top " .. colIdx }))
    end
    for colIdx, cx in ipairs(rightCols) do
      table.insert(widgets, Templates.CreateWidget("ability", cx, 8, { id = nextId(), label = "Right Bottom " .. colIdx }))
    end

    -- Resource Bar + Health % Text Readout on right end of bar
    table.insert(widgets, Templates.CreateWidget("bar", 0, -40, { id = nextId(), width = 440, height = 28 }))
    table.insert(widgets, Templates.CreateWidget("text", 142, -40, { id = nextId(), readoutMode = "hp_both", fontSize = 20 }))

    -- 3 Right-Side Missing Buff Alerts
    local alertYs = { 108, 38, -32 }
    for i, ay in ipairs(alertYs) do
      table.insert(widgets, Templates.CreateWidget("missing_buff", 268, ay, { id = nextId(), label = "" }))
    end
  end

  return {
    schemaVersion = 2,
    hudName = "",
    classToken = playerClass or "ANY",
    scale = 0.70,
    hudX = 0,
    hudY = -105,
    alwaysShowOOC = true,
    hideWhileMounted = false,
    previewSpec = "auto",
    snapToGrid = true,
    gridSize = 6,
    nextWidgetSeq = seq + 1,
    widgets = widgets,
  }
end

-- Migrate v1 fixed-slot configs seamlessly into v2 movable widgets
function Templates.MigrateV1Config(old)
  if type(old) ~= "table" then return NS.CreateBlankConfig(false) end
  if old.schemaVersion == 2 and type(old.widgets) == "table" then
    return old
  end

  local cfg = NS.CreateBlankConfig(true)
  cfg.hudName = old.hudName or ""
  cfg.classToken = old.classToken or cfg.classToken
  cfg.scale = old.scale or 0.70
  cfg.alwaysShowOOC = (old.alwaysShowOOC ~= false)
  cfg.hideWhileMounted = old.hideWhileMounted and true or false

  local seq = 0
  local function nextId()
    seq = seq + 1
    return "w_" .. seq
  end

  local v1SlotCoords = {
    { key = "left_top_1",  x = -196, y = 66, label = "Left Top 1" },
    { key = "left_top_2",  x = -138, y = 66, label = "Left Top 2" },
    { key = "left_top_3",  x = -80,  y = 66, label = "Left Top 3" },
    { key = "left_bot_1",  x = -196, y = 8,  label = "Left Bottom 1" },
    { key = "left_bot_2",  x = -138, y = 8,  label = "Left Bottom 2" },
    { key = "left_bot_3",  x = -80,  y = 8,  label = "Left Bottom 3" },
    { key = "right_top_1", x = 80,   y = 66, label = "Right Top 1" },
    { key = "right_top_2", x = 138,  y = 66, label = "Right Top 2" },
    { key = "right_top_3", x = 196,  y = 66, label = "Right Top 3" },
    { key = "right_bot_1", x = 80,   y = 8,  label = "Right Bottom 1" },
    { key = "right_bot_2", x = 138,  y = 8,  label = "Right Bottom 2" },
    { key = "right_bot_3", x = 196,  y = 8,  label = "Right Bottom 3" },
  }
  for _, s in ipairs(v1SlotCoords) do
    local sc = old.abilities and old.abilities[s.key]
    table.insert(cfg.widgets, Templates.CreateWidget("ability", s.x, s.y, {
      id = nextId(),
      label = s.label,
      spellInput = sc and sc.spellInput or "",
      spellName = sc and sc.spellName or "",
      spellId = sc and sc.spellId or nil,
      readyGlow = sc and sc.readyGlow or false,
      rangeCheck = sc and sc.rangeCheck or false,
      dimOnCooldown = (not sc) or (sc.dimOnCooldown ~= false),
      combatOnly = sc and sc.combatOnly or false,
      useExactSpellId = sc and sc.useExactSpellId or false,
    }))
  end

  local ringEntries = {}
  for _, e in ipairs(old.ringEntries or {}) do
    table.insert(ringEntries, {
      spellInput = e.spellInput or "",
      spellName = e.spellName or "",
      spellId = e.spellId,
      color = e.color or { 0.05, 0.87, 1, 1 },
    })
  end
  table.insert(cfg.widgets, Templates.CreateWidget("ring", 0, 37, {
    id = nextId(),
    entries = ringEntries,
  }))

  if old.showResourceBar ~= false then
    table.insert(cfg.widgets, Templates.CreateWidget("bar", 0, -40, {
      id = nextId(),
      width = 440,
      height = 28,
      resourceId = old.powerType or 0,
      barColor = old.barColor,
      barTextMode = old.barTextMode or "percent",
      alwaysShowOOC = cfg.alwaysShowOOC,
    }))
  end
  if old.showHealthText ~= false then
    table.insert(cfg.widgets, Templates.CreateWidget("text", 142, -40, {
      id = nextId(),
      readoutMode = "hp_both",
      fontSize = 20,
    }))
  end

  local v1Alerts = {
    { key = "alert_top", y = 108 },
    { key = "alert_mid", y = 38  },
    { key = "alert_bot", y = -32 },
  }
  for _, a in ipairs(v1Alerts) do
    local ac = old.alerts and old.alerts[a.key]
    table.insert(cfg.widgets, Templates.CreateWidget("missing_buff", 268, a.y, {
      id = nextId(),
      label = ac and ac.label or "",
      buffsInput = ac and ac.buffsInput or "",
      warnSeconds = ac and ac.warnSeconds or 0,
      glow = (not ac) or (ac.glow ~= false),
      combatOnly = ac and ac.combatOnly or false,
    }))
  end

  cfg.nextWidgetSeq = seq + 1
  return cfg
end

----------------------------------------------------------------------
-- ForeverAuras 1.4.71 Export Builders (1:1 unified Form coordinates)
----------------------------------------------------------------------
local B64_CHARS = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789()"
local function NewUID(used, seed)
  if type(seed) == "string" and seed ~= "" then
    local M = 2147483647
    local h1, h2 = 5381, 216613626
    for i = 1, #seed do
      local b = seed:byte(i)
      h1 = (h1 * 33 + b + i) % M
      h2 = (h2 * 131 + b * 17 + i) % M
    end
    for attempt = 0, 100 do
      local s1 = ((h1 + attempt * 7919) % (M - 1)) + 1
      local s2 = ((h2 + attempt * 104729) % (M - 1)) + 1
      local t = {}
      for i = 1, 11 do
        local v
        if i <= 6 then
          s1 = (s1 * 48271) % M
          v = (math.floor(s1 / 65536) % 64) + 1
        else
          s2 = (s2 * 69621) % M
          v = (math.floor(s2 / 65536) % 64) + 1
        end
        t[i] = B64_CHARS:sub(v, v)
      end
      local uid = table.concat(t)
      if not used[uid] then
        used[uid] = true
        return uid
      end
    end
  end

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

local function UniqueChildId(baseId, usedIds)
  if not usedIds[baseId] then
    usedIds[baseId] = true
    return baseId
  end
  local n = 2
  while usedIds[baseId .. " " .. n] do
    n = n + 1
  end
  local finalId = baseId .. " " .. n
  usedIds[finalId] = true
  return finalId
end

local function BaseAnimation()
  return {
    main   = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
    start  = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
    finish = { type = "none", duration_type = "seconds", easeType = "none", easeStrength = 3 },
  }
end

local function GetClassForSpecId(specId)
  if not specId or specId == "any" then return nil end
  for cls, list in pairs(Templates.SPEC_FILTERS_BY_CLASS) do
    for _, entry in ipairs(list) do
      if entry.id == specId then return cls end
    end
  end
  return nil
end

local function ResolveExportClass(cfg, specId)
  local cls = cfg and cfg.classToken
  if cls and cls ~= "ANY" then return cls end
  local specCls = GetClassForSpecId(specId)
  if specCls then return specCls end
  if cfg and cfg.widgets then
    for _, w in ipairs(cfg.widgets) do
      specCls = GetClassForSpecId(w.specId)
      if specCls then return specCls end
      for _, alt in ipairs(w.altSpells or {}) do
        specCls = GetClassForSpecId(alt.specId)
        if specCls then return specCls end
      end
    end
  end
  local _, pClass = UnitClass("player")
  return pClass
end

local function PopulateClassAndSpecLoad(load, exportClass)
  if not exportClass or exportClass == "ANY" then return end
  load.use_class = true
  load.class.single = exportClass
  load.class.multi[exportClass] = true

  local classID = WeakAuras and WeakAuras.class_ids and WeakAuras.class_ids[exportClass]
  if not classID and GetNumClasses and GetClassInfo then
    for cid = 1, GetNumClasses() do
      local _, file = GetClassInfo(cid)
      if file == exportClass then
        classID = cid
        break
      end
    end
  end
  if classID then
    local multi = {}
    local firstSpec = nil
    local getNum = (C_SpecializationInfo and C_SpecializationInfo.GetNumSpecializationsForClassID) or GetNumSpecializationsForClassID
    local getInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfoForClassID) or GetSpecializationInfoForClassID
    local n = (getNum and getNum(classID)) or 0
    if n > 0 and getInfo then
      for i = 1, n do
        local sid = getInfo(classID, i)
        if sid then
          multi[sid] = true
          if not firstSpec then firstSpec = sid end
        end
      end
    end
    if not firstSpec then
      multi[classID] = true
      firstSpec = classID
    end
    load.use_class_and_spec = false
    load.class_and_spec = {
      single = firstSpec,
      multi = multi,
    }
  end
end

local function BaseGroupLoad(cfg)
  local load = {
    talent = { multi = {} },
    class  = { multi = {} },
    size   = { multi = {} },
    spec   = { multi = {} },
  }
  local exportClass = ResolveExportClass(cfg)
  PopulateClassAndSpecLoad(load, exportClass)
  return load
end

local function BuildChildLoad(cfg, combatMode, specId)
  local load = {
    use_never = false,
    size = { multi = {} },
    class = { multi = {} },
    talent = { multi = {} },
    spec = { multi = {} },
  }
  local exportClass = ResolveExportClass(cfg, specId)
  if exportClass and exportClass ~= "ANY" then
    PopulateClassAndSpecLoad(load, exportClass)
  else
    load.use_class = nil
  end
  if specId and specId ~= "any" and Templates.SPEC_BY_ID[specId] then
    if specId == "DRUID_FERAL_CAT" or specId == "DRUID_FERAL_BEAR" then
      load.use_forever_spec = false
      load.forever_spec = {
        single = specId,
        multi = { DRUID_FERAL_CAT = true, DRUID_FERAL_BEAR = true, DRUID_FERAL_COMBAT = true },
      }
    else
      local exportKey = Templates.SPEC_BY_ID[specId].exportSpecId or specId
      load.use_forever_spec = true
      load.forever_spec = { single = exportKey, multi = { [exportKey] = true } }
    end
  end
  if combatMode == "combat" then
    load.use_combat = true
  elseif combatMode == "ooc" then
    load.use_combat = false
  end
  if cfg.hideWhileMounted then
    load.use_mounted = false
  end
  return load
end

local function MakeGroup(id, parentId, x, y, scale, groupIcon, controlledChildren, usedUids, cfg)
  local g = {
    id = id,
    uid = NewUID(usedUids, id),
    regionType = "group",
    xOffset = x or 0,
    yOffset = y or 0,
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
    actions = actionsTable,
    authorOptions = {},
    config = {},
    conditions = {},
    subRegions = {},
    load = BaseGroupLoad(cfg),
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

local function MakeSubGlow(glowType, color, useColor, activeByDefault)
  local c = color or { 1, 1, 1, 1 }
  return {
    type = "subglow",
    glow = activeByDefault and true or false,
    glowType = glowType or "buttonOverlay",
    useGlowColor = useColor and true or false,
    glowColor = { c[1] or 1, c[2] or 1, c[3] or 1, c[4] or 1 },
    glowLines = 8,
    glowThickness = 2,
    glowLength = 10,
    glowBorder = false,
    glowScale = 1,
    glowXOffset = 0,
    glowYOffset = 0,
    glowDuration = 1,
    glowFrequency = 0.25,
  }
end

local function MakeSubBorder(styleId, color, visibleByDefault, isBar)
  if not styleId or styleId == "None" then return nil end
  local size, offset = 2, 0
  for _, b in ipairs(Templates.BORDER_STYLES) do
    if b.id == styleId then
      size = b.size
      offset = b.offset
      break
    end
  end
  local c = color or { 0, 0, 0, 1 }
  local sub = {
    type = "subborder",
    border_visible = (visibleByDefault ~= false),
    border_edge = styleId,
    border_size = size,
    border_offset = offset,
    border_alpha = 1,
    border_color = { c[1] or 0, c[2] or 0, c[3] or 0, c[4] or 1 },
  }
  if isBar then
    sub.anchor_area = "bar"
  end
  return sub
end

local function MakeSubText(textStr, fontSize, anchorPoint, timeFormat)
  return {
    type = "subtext",
    text_visible = true,
    text_text = textStr or "%p",
    text_font = "Friz Quadrata TT",
    text_fontSize = fontSize or 20,
    text_fontType = "OUTLINE",
    text_color = { 1, 1, 1, 1 },
    text_alpha = 1,
    text_automaticWidth = "Auto",
    text_fixedWidth = 64,
    text_wordWrap = "WordWrap",
    text_justify = "CENTER",
    text_selfPoint = "AUTO",
    rotateText = "NONE",
    anchor_point = anchorPoint or "CENTER",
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

local function ParseBuffList(csv)
  local entries = NS.SplitCSV(csv)
  local names, rankIds = {}, {}
  local firstName = nil
  for _, raw in ipairs(entries) do
    local num = tonumber(raw)
    local resolvedName = select(1, NS.GetSpellInfoSafe(num or raw))
    local display = resolvedName or raw
    if not firstName then firstName = display end
    table.insert(names, display)
    if num and not resolvedName then
      table.insert(rankIds, tostring(num))
    else
      table.insert(rankIds, display)
    end
  end
  return names, rankIds, firstName
end

-- Helper to read/write ability variant 1..3 cleanly while preserving backward compatibility
function Templates.GetAbilityVariant(w, idx)
  idx = idx or 1
  if idx == 1 then
    return {
      spellInput = w.spellInput or "",
      spellName  = w.spellName or "",
      spellId    = w.spellId,
      formId     = w.formId or "any",
      specId     = w.specId or "any",
    }
  end
  w.altSpells = w.altSpells or {}
  if type(w.altSpells[idx]) ~= "table" then
    w.altSpells[idx] = { spellInput = "", spellName = "", spellId = nil, formId = "any", specId = "any" }
  elseif not w.altSpells[idx].specId then
    w.altSpells[idx].specId = "any"
  end
  return w.altSpells[idx]
end

function Templates.SetAbilityVariant(w, idx, fields)
  idx = idx or 1
  if idx == 1 then
    if fields.spellInput ~= nil then w.spellInput = fields.spellInput end
    if fields.spellName  ~= nil then w.spellName  = fields.spellName  end
    if fields.spellId    ~= nil or fields.clearSpellId then w.spellId = fields.spellId end
    if fields.formId     ~= nil then w.formId     = fields.formId     end
    if fields.specId     ~= nil then w.specId     = fields.specId     end
    return
  end
  w.altSpells = w.altSpells or {}
  local entry = w.altSpells[idx]
  if type(entry) ~= "table" then
    entry = { spellInput = "", spellName = "", spellId = nil, formId = "any", specId = "any" }
    w.altSpells[idx] = entry
  end
  if fields.spellInput ~= nil then entry.spellInput = fields.spellInput end
  if fields.spellName  ~= nil then entry.spellName  = fields.spellName  end
  if fields.spellId    ~= nil or fields.clearSpellId then entry.spellId = fields.spellId end
  if fields.formId     ~= nil then entry.formId     = fields.formId     end
  if fields.specId     ~= nil then entry.specId     = fields.specId     end
end

function Templates.CountAbilityVariants(w)
  local n = 0
  for idx = 1, 4 do
    local v = Templates.GetAbilityVariant(w, idx)
    if NS.Trim(v.spellInput or "") ~= "" then
      n = n + 1
    end
  end
  return n
end

-- 1. Ability Cooldown Icon (supports up to 4 Spec/Form-specific skills sharing one icon slot!)
local function BuildSingleAbilityVariantAura(cfg, w, variant, parentId, prefix, usedUids, usedIds)
  local raw = NS.Trim(variant.spellInput or "")
  if raw == "" then return nil end
  local num = tonumber(raw)
  local resolvedName, resolvedIcon, resolvedId = NS.GetSpellInfoSafe(num or raw)
  local fallbackId = tonumber(variant.spellId)
  if (not resolvedId or not resolvedIcon) and fallbackId then
    local fn, fi, fid = NS.GetSpellInfoSafe(fallbackId)
    resolvedName = resolvedName or fn
    resolvedIcon = resolvedIcon or fi
    resolvedId = resolvedId or fid or fallbackId
  end
  local displayName = resolvedName or (variant.spellName ~= "" and variant.spellName) or raw
  local triggerVal = resolvedId or num or fallbackId or resolvedName or raw
  local exactSpell = (w.useExactSpellId and true or false) or (type(triggerVal) == "number" and Templates.CountAbilityVariants(w) > 1)

  local formSpec = nil
  if variant.formId and variant.formId ~= "any" then
    for _, ff in ipairs(Templates.FORM_FILTERS) do
      if ff.id == variant.formId then
        formSpec = ff
        break
      end
    end
  end

  local baseName = prefix .. " - " .. displayName
  if variant.specId and variant.specId ~= "any" then
    baseName = baseName .. " [" .. Templates.GetSpecLabel(variant.specId, false) .. "]"
  end
  if formSpec then
    baseName = baseName .. " [" .. formSpec.label .. "]"
  end
  local id = UniqueChildId(baseName, usedIds)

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
        use_exact_spellName = exactSpell,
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
    activeTriggerMode = 1,
  }

  local subRegions = { { type = "subbackground" } }
  if w.showCooldownText ~= false then
    table.insert(subRegions, MakeSubText("%p", math.max(14, math.floor((w.height or 48) * 0.45)), "CENTER", 0))
  end
  local staticBorder = MakeSubBorder(w.borderStyle, w.borderColor, true, false)
  local staticBorderIdx = nil
  if staticBorder then
    table.insert(subRegions, staticBorder)
    staticBorderIdx = #subRegions
  end

  local function BuildHideChanges()
    local ch = { { property = "alpha", value = 0 } }
    if staticBorderIdx then
      table.insert(ch, { property = "sub." .. staticBorderIdx .. ".border_visible", value = false })
    end
    return ch
  end

  local conditions = {}
  -- Never dim unless actually on cooldown (walking/riding/flying safe!)
  if w.dimOnCooldown ~= false then
    table.insert(conditions, {
      check = { trigger = 1, variable = "onCooldown", value = 1 },
      changes = { { property = "desaturate", value = true } },
    })
  end

  if w.dimUntilUsable then
    if w.lowResourceTint then
      table.insert(conditions, {
        check = {
          trigger = -2,
          variable = "AND",
          checks = {
            { trigger = 1, variable = "spellUsable",           value = 0 },
            { trigger = 1, variable = "insufficientResources", value = 0 },
          },
        },
        changes = { { property = "desaturate", value = true } },
      })
    else
      table.insert(conditions, {
        check = { trigger = 1, variable = "spellUsable", value = 0 },
        changes = { { property = "desaturate", value = true } },
      })
    end
  end

  if w.lowResourceTint then
    local lrc = w.lowResourceColor or { 0.35, 0.45, 1.00, 1 }
    table.insert(conditions, {
      check = {
        trigger = -2,
        variable = "AND",
        checks = {
          { trigger = 1, variable = "onCooldown",            value = 0 },
          { trigger = 1, variable = "insufficientResources", value = 1 },
        },
      },
      changes = {
        { property = "color", value = { lrc[1] or 0.35, lrc[2] or 0.45, lrc[3] or 1.0, 1 } },
      },
    })
  end

  local nextTrig = 2
  local formTrigIdx, usableTrigIdx, rangeTrigIdx
  local readySubIdx, rangeSubIdx
  local rangeIsSolidBorder = (w.rangeStyle == "solidBorder")

  -- Optional Form / Stance gate (swaps skills in-place immediately on shapeshift, even in combat!)
  if formSpec then
    formTrigIdx = nextTrig
    nextTrig = nextTrig + 1
    local formTrig = {
      type = "unit",
      event = "Stance/Form/Aura",
      unit = "player",
      use_inverse = false,
    }
    if formSpec.multi then
      formTrig.use_formID = false
      formTrig.formID = { multi = formSpec.multi }
    else
      formTrig.use_formID = true
      formTrig.formID = { single = formSpec.single, multi = {} }
    end
    triggers[formTrigIdx] = { untrigger = {}, trigger = formTrig }

    table.insert(conditions, {
      check = { trigger = formTrigIdx, variable = "show", value = 0 },
      changes = BuildHideChanges(),
    })
  end

  if w.readyGlow or w.hideUntilUsable then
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
        use_exact_spellName = exactSpell,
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
    if w.readyGlow then
      table.insert(subRegions, MakeSubGlow(w.readyGlowType or "buttonOverlay", w.readyGlowColor, w.useReadyGlowColor, false))
      readySubIdx = #subRegions
    end
  end

  if w.rangeCheck then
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
        use_exact_spellName = exactSpell,
        genericShowOn = "showOnCooldown",
        use_genericShowOn = true,
        use_track = true,
      },
    }
    if rangeIsSolidBorder then
      table.insert(subRegions, MakeSubBorder("Square Full White", w.rangeColor or { 0, 0.42, 1, 1 }, false, false))
    else
      table.insert(subRegions, MakeSubGlow(w.rangeStyle or "buttonOverlay", w.rangeColor or { 0, 0.42, 1, 1 }, true, false))
    end
    rangeSubIdx = #subRegions
  end

  if readySubIdx and usableTrigIdx then
    local checks = {
      { trigger = 1,             variable = "onCooldown", value = 0 },
      { trigger = usableTrigIdx, variable = "show",       value = 1 },
    }
    if formTrigIdx then
      table.insert(checks, { trigger = formTrigIdx, variable = "show", value = 1 })
    end
    if rangeTrigIdx then
      table.insert(checks, { trigger = rangeTrigIdx, variable = "show", value = 1 })
    end
    table.insert(conditions, {
      check = { trigger = -2, variable = "AND", checks = checks },
      changes = { { property = "sub." .. readySubIdx .. ".glow", value = true } },
    })
  end

  if rangeSubIdx and rangeTrigIdx then
    local prop = rangeIsSolidBorder and ("sub." .. rangeSubIdx .. ".border_visible") or ("sub." .. rangeSubIdx .. ".glow")
    local rangeChecks = {}
    if formTrigIdx then
      table.insert(rangeChecks, { trigger = formTrigIdx, variable = "show", value = 1 })
    end
    if w.hideUntilUsable and usableTrigIdx then
      table.insert(rangeChecks, { trigger = 1, variable = "onCooldown", value = 0 })
      table.insert(rangeChecks, { trigger = usableTrigIdx, variable = "show", value = 1 })
    end
    table.insert(rangeChecks, { trigger = rangeTrigIdx, variable = "show", value = 0 })

    if #rangeChecks == 1 then
      table.insert(conditions, {
        check = rangeChecks[1],
        changes = { { property = prop, value = true } },
      })
    else
      table.insert(conditions, {
        check = { trigger = -2, variable = "AND", checks = rangeChecks },
        changes = { { property = prop, value = true } },
      })
    end
  end

  if w.hideUntilUsable and usableTrigIdx then
    table.insert(conditions, {
      check = { trigger = usableTrigIdx, variable = "show", value = 0 },
      changes = BuildHideChanges(),
    })
    table.insert(conditions, {
      check = { trigger = 1, variable = "onCooldown", value = 1 },
      changes = BuildHideChanges(),
    })
  end

  local combatMode = (w.combatOnly or not cfg.alwaysShowOOC) and "combat" or nil
  local childLoad = BuildChildLoad(cfg, combatMode, variant.specId)
  if w.hideIfNotKnown then
    childLoad.use_spellknown = true
    childLoad.spellknown = tostring(triggerVal)
    if exactSpell then
      childLoad.use_exact_spellknown = true
    end
  end

  return {
    id = id,
    uid = NewUID(usedUids, id),
    parent = parentId,
    regionType = "icon",
    width = w.width or 48,
    height = w.height or 48,
    xOffset = w.x or 0,
    yOffset = w.y or 0,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 2,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    displayIcon = resolvedIcon,
    keepAspectRatio = true,
    desaturate = false,
    inverse = false,
    cooldown = false,
    cooldownSwipe = false,
    cooldownEdge = false,
    cooldownTextDisabled = true,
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
    actions = actionsTable,
    authorOptions = {},
    config = {},
    subRegions = subRegions,
    triggers = triggers,
    conditions = conditions,
    load = childLoad,
  }
end

local function ExportAbilityWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local list = {}
  for idx = 1, 4 do
    local variant = Templates.GetAbilityVariant(w, idx)
    local aura = BuildSingleAbilityVariantAura(cfg, w, variant, parentId, prefix, usedUids, usedIds)
    if aura then
      table.insert(list, aura)
    end
  end
  return (#list > 0) and list or nil
end

-- 1b. Item / Equipment Slot Cooldown Icon
local function ExportItemWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local isEquipSlot = (type(w.slotMode) == "number")
  local triggers = {
    disjunctive = "any",
    activeTriggerMode = 1,
  }
  local id
  local hasCountTrigger = false
  local resolvedIcon = nil

  if isEquipSlot then
    local slotNum = w.slotMode
    local slotLabel = "Slot " .. tostring(slotNum)
    for _, es in ipairs(Templates.EQUIP_SLOTS) do
      if es.id == slotNum then
        slotLabel = es.label
        break
      end
    end
    _, resolvedIcon = NS.GetEquippedSlotPreview(slotNum)
    id = UniqueChildId(prefix .. " - " .. slotLabel, usedIds)
    triggers[1] = {
      untrigger = {},
      trigger = {
        type = "item",
        event = "Cooldown Progress (Equipment Slot)",
        itemSlot = slotNum,
        use_itemSlot = true,
        genericShowOn = "showAlways",
        use_genericShowOn = true,
        use_showgcd = false,
        remaining = "3",
        remaining_operator = "<=",
        use_remaining = false,
      },
    }
  else
    local raw = NS.Trim(w.itemInput or "")
    if raw == "" and not w.itemId then return nil end
    local resolvedName, itemIcon, resolvedId = NS.GetItemInfoSafe(w.itemId or tonumber(raw) or raw)
    resolvedIcon = itemIcon
    local itemIdNum = tonumber(resolvedId) or tonumber(w.itemId) or tonumber(raw:match("item:(%d+)")) or tonumber(raw)
    local itemKey = itemIdNum or resolvedName or raw
    local displayName = resolvedName or (w.itemName ~= "" and w.itemName) or ("Item " .. tostring(itemKey))
    id = UniqueChildId(prefix .. " - " .. displayName, usedIds)

    triggers[1] = {
      untrigger = {},
      trigger = {
        type = "item",
        event = "Cooldown Progress (Item)",
        itemName = itemKey,
        use_itemName = true,
        genericShowOn = "showAlways",
        use_genericShowOn = true,
        use_showgcd = false,
        remaining = "3",
        remaining_operator = "<=",
        use_remaining = false,
      },
    }

    if w.showItemCount or w.dimWhenZero or w.hideUntilReady then
      hasCountTrigger = true
      triggers[2] = {
        untrigger = {},
        trigger = {
          type = "item",
          event = "Item Count",
          itemName = itemKey,
          use_itemName = true,
          use_includeCharges = true,
          use_count = false,
          count = "0",
          count_operator = ">=",
        },
      }
    end
  end

  local subRegions = { { type = "subbackground" } }
  if w.showCooldownText ~= false then
    table.insert(subRegions, MakeSubText("%p", math.max(14, math.floor((w.height or 48) * 0.45)), "CENTER", 0))
  end
  if w.showItemCount and hasCountTrigger then
    table.insert(subRegions, MakeSubText("%2.s", math.max(12, math.floor((w.height or 48) * 0.34)), "INNER_BOTTOMRIGHT", 0))
  end
  local staticBorder = MakeSubBorder(w.borderStyle, w.borderColor, true, false)
  local staticBorderIdx = nil
  if staticBorder then
    table.insert(subRegions, staticBorder)
    staticBorderIdx = #subRegions
  end

  local readySubIdx = nil
  if w.readyGlow then
    table.insert(subRegions, MakeSubGlow(w.readyGlowType or "buttonOverlay", w.readyGlowColor, w.useReadyGlowColor, false))
    readySubIdx = #subRegions
  end

  local conditions = {}
  if w.dimOnCooldown ~= false then
    table.insert(conditions, {
      check = { trigger = 1, variable = "onCooldown", value = 1 },
      changes = { { property = "desaturate", value = true } },
    })
  end
  if w.dimWhenZero and hasCountTrigger then
    table.insert(conditions, {
      check = { trigger = 2, variable = "stacks", op = "==", value = "0" },
      changes = { { property = "desaturate", value = true } },
    })
  end
  if readySubIdx then
    if hasCountTrigger and (w.dimWhenZero or w.hideUntilReady) then
      table.insert(conditions, {
        check = {
          trigger = -2,
          variable = "AND",
          checks = {
            { trigger = 1, variable = "onCooldown", value = 0 },
            { trigger = 2, variable = "stacks", op = ">", value = "0" },
          },
        },
        changes = { { property = "sub." .. readySubIdx .. ".glow", value = true } },
      })
    else
      table.insert(conditions, {
        check = { trigger = 1, variable = "onCooldown", value = 0 },
        changes = { { property = "sub." .. readySubIdx .. ".glow", value = true } },
      })
    end
  end

  if w.hideUntilReady then
    local function BuildItemHideChanges()
      local ch = { { property = "alpha", value = 0 } }
      if staticBorderIdx then
        table.insert(ch, { property = "sub." .. staticBorderIdx .. ".border_visible", value = false })
      end
      return ch
    end
    table.insert(conditions, {
      check = { trigger = 1, variable = "onCooldown", value = 1 },
      changes = BuildItemHideChanges(),
    })
    if hasCountTrigger then
      table.insert(conditions, {
        check = { trigger = 2, variable = "stacks", op = "==", value = "0" },
        changes = BuildItemHideChanges(),
      })
    end
  end

  local combatMode = (w.combatOnly or not cfg.alwaysShowOOC) and "combat" or nil

  return {
    id = id,
    uid = NewUID(usedUids, id),
    parent = parentId,
    regionType = "icon",
    width = w.width or 48,
    height = w.height or 48,
    xOffset = w.x or 0,
    yOffset = w.y or 0,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 2,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    displayIcon = resolvedIcon,
    keepAspectRatio = true,
    desaturate = false,
    inverse = false,
    cooldown = false,
    cooldownSwipe = false,
    cooldownEdge = false,
    cooldownTextDisabled = true,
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
    actions = actionsTable,
    authorOptions = {},
    config = {},
    subRegions = subRegions,
    triggers = triggers,
    conditions = conditions,
    load = BuildChildLoad(cfg, combatMode, variant.specId),
  }
end

-- Shared click-to-cast overlay initializer for Missing Buff & Active Aura icons
local function BuildClickToCastInitCode(names, firstName, rememberLast)
  local escapedEntries = {}
  for _, nm in ipairs(names) do
    local clean = tostring(nm or "")
    if clean ~= "" then
      table.insert(escapedEntries, string.format("[%q] = %q", string.lower(clean), clean))
    end
  end
  local rememberFlag = (rememberLast ~= false) and "true" or "false"
  return string.format([[
local env = aura_env
if not env then return end
local region = WeakAuras.GetRegion(env.id)
if not region then return end
local defaultSpell = %q
local rememberLast = %s
local validSpells = { %s }
env.lastSpell = env.lastSpell or defaultSpell

local btn = env._clickBtn
if not btn then
  btn = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
  btn:RegisterForClicks("AnyUp", "AnyDown")
  btn:SetAttribute("type", "spell")
  btn:SetAttribute("unit", "player")
  btn:SetAttribute("spell", env.lastSpell)
  btn:SetFrameStrata("MEDIUM")
  btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(env.lastSpell or defaultSpell, 1, 1, 1)
    GameTooltip:AddLine("Click to cast (out of combat)", 0.4, 0.9, 1.0)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
  btn:Hide()
  env._clickBtn = btn

  local syncingIcon = false
  local pendingIconSync = false
  local function ResolveSpellTexture(query)
    if env._lastTexQuery == query and env._lastTex then
      return env._lastTex
    end
    local tex = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(query))
      or (GetSpellTexture and GetSpellTexture(query))
    if not tex and C_Spell and C_Spell.GetSpellInfo then
      local info = C_Spell.GetSpellInfo(query)
      tex = info and info.iconID
    end
    if tex then
      env._lastTexQuery = query
      env._lastTex = tex
    end
    return tex
  end

  local function ResolveSpellName(spellId)
    if GetSpellInfo then
      local sName = GetSpellInfo(spellId)
      if sName then return sName end
    end
    if C_Spell and C_Spell.GetSpellInfo then
      local info = C_Spell.GetSpellInfo(spellId)
      if info and info.name then return info.name end
    end
    return nil
  end

  local hookedTex = setmetatable({}, { __mode = "k" })
  local function SyncIcon()
    if not rememberLast or not env.lastSpell or syncingIcon then return end
    local r = WeakAuras.GetRegion(env.id)
    if not r then return end
    local tex = (env.lastSpellId and ResolveSpellTexture(env.lastSpellId)) or ResolveSpellTexture(env.lastSpell)
    if not tex then return end
    syncingIcon = true
    if r.state and r.state.icon ~= tex then
      r.state.icon = tex
    end
    if r.displayIcon ~= tex then
      r.displayIcon = tex
    end
    local function apply(t)
      if not t or type(t) ~= "table" or not t.SetTexture then return end
      if not hookedTex[t] then
        hookedTex[t] = true
        hooksecurefunc(t, "SetTexture", function()
          SyncIcon()
        end)
      end
      if not t.GetTexture or t:GetTexture() ~= tex then
        t:SetTexture(tex)
      end
    end
    apply(r.icon)
    local bad = r.blizzardAuraDisplay
    if bad then
      apply(bad.icon)
      if bad.single and bad.single.missing and bad.single.missing.native then
        apply(bad.single.missing.native.icon)
      end
      if bad.instances then
        for _, inst in pairs(bad.instances) do
          if inst then
            if inst.native then apply(inst.native.icon) end
            if inst.single then
              apply(inst.single.icon)
              if inst.single.missing and inst.single.missing.native then
                apply(inst.single.missing.native.icon)
              end
            end
          end
        end
      end
    end
    syncingIcon = false
  end
  env._syncIcon = SyncIcon

  local function ScheduleIconSync()
    if not rememberLast or pendingIconSync then return end
    pendingIconSync = true
    C_Timer.After(0, function()
      pendingIconSync = false
      SyncIcon()
    end)
  end

  local function SyncBtn()
    if rememberLast then SyncIcon() end
    if InCombatLockdown() then
      env._pendingSync = true
      return
    end
    env._pendingSync = false
    if env._pendingSpell then
      btn:SetAttribute("spell", env._pendingSpell)
      env._pendingSpell = nil
    end
    local r = WeakAuras.GetRegion(env.id)
    if r and r:IsVisible() then
      local x, y = r:GetCenter()
      if not x then
        btn:Hide()
        return
      end
      local k = r:GetEffectiveScale() / UIParent:GetEffectiveScale()
      btn:ClearAllPoints()
      btn:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * k, y * k)
      btn:SetSize(r:GetWidth() * k, r:GetHeight() * k)
      btn:Show()
    else
      btn:Hide()
    end
  end
  env._syncBtn = SyncBtn
  env._scheduleIconSync = ScheduleIconSync

  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_REGEN_ENABLED")
  if rememberLast then
    f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
  end
  f:SetScript("OnEvent", function(_, event, _, _, spellId)
    if event == "PLAYER_REGEN_ENABLED" then
      if env._pendingSync or env._pendingSpell then
        SyncBtn()
      end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" and spellId then
      local sName = ResolveSpellName(spellId)
      if sName then
        local matched = validSpells[string.lower(sName)]
        if matched then
          env.lastSpell = matched
          env.lastSpellId = spellId
          env._lastTexQuery = nil
          env._lastTex = nil
          SyncIcon()
          if InCombatLockdown() then
            env._pendingSpell = matched
          else
            btn:SetAttribute("spell", matched)
          end
        end
      end
    end
  end)

  C_Timer.After(0, SyncBtn)
  C_Timer.After(0.5, SyncBtn)
end

if not region._fhudClickHooked then
  region._fhudClickHooked = true
  local syncIcon = env._syncIcon
  local scheduleIconSync = env._scheduleIconSync
  local syncBtn = env._syncBtn
  if rememberLast and syncIcon then
    if region.UpdateIcon then
      hooksecurefunc(region, "UpdateIcon", function()
        syncIcon()
        if scheduleIconSync then scheduleIconSync() end
      end)
    end
    if region.SetIcon then
      hooksecurefunc(region, "SetIcon", syncIcon)
    end
  end
  region:HookScript("OnShow", function()
    if rememberLast and syncIcon then syncIcon() end
    if syncBtn then C_Timer.After(0, syncBtn) end
  end)
  region:HookScript("OnHide", function()
    if not InCombatLockdown() then btn:Hide() end
  end)
end
if rememberLast and env._syncIcon then
  env._syncIcon()
end
]], firstName, rememberFlag, table.concat(escapedEntries, ", "))
end

-- 2. Missing Buff Alert Icon (returns array of child auras: Missing + optional Expiring countdown)
local function ExportMissingBuffWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local isWeaponEnchant = (w.triggerMode == "weapon_enchant")
  local names, rankIds, firstName = ParseBuffList(w.buffsInput or "")
  if not isWeaponEnchant and #names == 0 then return nil end

  local label = NS.Trim(w.label or "")
  if label == "" then
    if isWeaponEnchant then
      label = (w.weaponSlot == "off") and "OH Weapon Enchant" or "MH Weapon Enchant"
    else
      label = firstName
    end
  end

  local warnSec = tonumber(w.warnSeconds)
  if warnSec == nil then warnSec = 60 end
  local useRem = warnSec > 0
  local combatMode = w.combatOnly and "combat" or nil

  local function BuildActions()
    if w.clickToCast and firstName and firstName ~= "" then
      return {
        init = {
          do_custom = true,
          custom = BuildClickToCastInitCode(names, firstName, w.rememberLastCast),
        },
        start = {},
        finish = {},
      }
    end
    return { init = {}, start = {}, finish = {} }
  end

  local function BuildSubRegions(withTimer)
    local subRegions = { { type = "subbackground" } }
    local staticBorder = MakeSubBorder(w.borderStyle, w.borderColor, true, false)
    if staticBorder then table.insert(subRegions, staticBorder) end
    if w.glow ~= false then
      table.insert(subRegions, MakeSubGlow(w.glowType or "buttonOverlay", w.glowColor, w.useGlowColor, true))
    end
    if withTimer then
      table.insert(subRegions, MakeSubText("%p", 20, "CENTER", 1))
    end
    return subRegions
  end

  local function BuildAlertAura(auraId, triggers, displayIcon, inverse, withTimer)
    return {
      id = auraId,
      uid = NewUID(usedUids, auraId),
      parent = parentId,
      regionType = "icon",
      width = w.width or 60,
      height = w.height or 60,
      xOffset = w.x or 0,
      yOffset = w.y or 0,
      anchorPoint = "CENTER",
      selfPoint = "CENTER",
      anchorFrameType = "SCREEN",
      frameStrata = 2,
      alpha = 1,
      zoom = 0,
      icon = true,
      iconSource = -1,
      displayIcon = displayIcon,
      keepAspectRatio = false,
      desaturate = false,
      inverse = inverse,
      cooldown = true,
      cooldownSwipe = true,
      cooldownEdge = false,
      cooldownTextDisabled = withTimer and true or false,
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
      actions = BuildActions(),
      authorOptions = {},
      config = {},
      subRegions = BuildSubRegions(withTimer),
      triggers = triggers,
      conditions = {},
      load = BuildChildLoad(cfg, combatMode),
    }
  end

  if isWeaponEnchant then
    local id = UniqueChildId(prefix .. " - " .. label .. " Missing", usedIds)
    local weaponSlot = (w.weaponSlot == "off") and "off" or "main"
    local enchantKind = (w.enchantKind == "imbue" or w.enchantKind == "temporary") and w.enchantKind or "any"
    -- Single name/ID matches that specific enchant; empty or comma-separated list matches any enchant of enchantKind.
    local useExactEnchant = (#names == 1 and firstName and firstName ~= "")
    local enchantMatch = useExactEnchant and firstName or ""

    local displayIcon = nil
    if w.iconSpellId then
      displayIcon = select(2, NS.GetSpellInfoSafe(tonumber(w.iconSpellId)))
    end
    if not displayIcon and firstName and firstName ~= "" then
      displayIcon = select(2, NS.GetSpellInfoSafe(tonumber(firstName) or firstName))
    end
    displayIcon = displayIcon or 134400

    local triggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "item",
          event = "Weapon Enchant",
          weapon = weaponSlot,
          enchantKind = enchantKind,
          use_enchant = useExactEnchant,
          enchant = enchantMatch,
          showOn = "showOnMissing",
        },
      },
      disjunctive = "any",
      activeTriggerMode = 1,
    }
    if useRem then
      triggers[2] = {
        untrigger = {},
        trigger = {
          type = "item",
          event = "Weapon Enchant",
          weapon = weaponSlot,
          enchantKind = enchantKind,
          use_enchant = useExactEnchant,
          enchant = enchantMatch,
          showOn = "showOnActive",
          use_remaining = true,
          remaining_operator = "<=",
          remaining = tostring(warnSec),
        },
      }
    end
    return { BuildAlertAura(id, triggers, displayIcon, false, useRem) }
  end

  -- Player Buff: ForeverAuras only applies Remaining Time filters on showOnActive triggers,
  -- so emit the Missing icon and, when warnSeconds > 0, a companion Expiring icon at the same spot.
  local out = {}
  local missingId = UniqueChildId(prefix .. " - " .. label .. " Missing", usedIds)
  local missingTriggers = {
    [1] = {
      untrigger = {},
      trigger = {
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
        useRem = false,
        rem = "300",
        remOperator = "<=",
        secretUseRem = false,
        secretRem = "300",
        secretRemOperator = "<",
      },
    },
    secretFallback = "none",
    disjunctive = "any",
    activeTriggerMode = 1,
  }
  table.insert(out, BuildAlertAura(missingId, missingTriggers, nil, true, false))

  if useRem then
    local expiringId = UniqueChildId(prefix .. " - " .. label .. " Expiring", usedIds)
    local expiringTriggers = {
      [1] = {
        untrigger = {},
        trigger = {
          type = "secretAura",
          auraTracking = "native",
          unit = "player",
          debuffType = "HELPFUL",
          auraReadableSettings = { debuffType = "HELPFUL" },
          secretShowOn = "showOnActive",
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
          useRem = true,
          rem = tostring(warnSec),
          remOperator = "<",
          secretUseRem = true,
          secretRem = tostring(warnSec),
          secretRemOperator = "<",
        },
      },
      secretFallback = "none",
      disjunctive = "any",
      activeTriggerMode = 1,
    }
    table.insert(out, BuildAlertAura(expiringId, expiringTriggers, nil, true, true))
  end

  return out
end

-- 3. Active Buff / Target Debuff Icon
local function ExportActiveAuraWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local names, rankIds, firstName = ParseBuffList(w.buffsInput or "")
  if #names == 0 then return nil end

  local label = NS.Trim(w.label or "")
  if label == "" then label = firstName end
  local id = UniqueChildId(prefix .. " - " .. label .. " Active", usedIds)

  local unit = (w.unit == "target") and "target" or "player"
  local debuffType = (w.debuffType == "HARMFUL") and "HARMFUL" or "HELPFUL"
  local minStacks = tonumber(w.minStacks) or 0
  local useStacks = minStacks > 0

  local subRegions = { { type = "subbackground" } }
  local staticBorder = MakeSubBorder(w.borderStyle, w.borderColor, true, false)
  if staticBorder then table.insert(subRegions, staticBorder) end
  if w.glow then
    table.insert(subRegions, MakeSubGlow(w.glowType or "buttonOverlay", w.glowColor, w.useGlowColor, true))
  end
  if w.showTimer ~= false then
    table.insert(subRegions, MakeSubText("%p", math.max(13, math.floor((w.height or 48) * 0.40)), "CENTER", 0))
  end
  if w.showStacks ~= false then
    table.insert(subRegions, MakeSubText("%s", math.max(12, math.floor((w.height or 48) * 0.34)), "INNER_BOTTOMRIGHT", 0))
  end

  local trig = {
    type = "secretAura",
    auraTracking = "native",
    unit = unit,
    debuffType = debuffType,
    auraReadableSettings = { debuffType = debuffType },
    secretShowOn = "showOnActive",
    secretUseSpellIDs = false,
    secretUseRankSpellIDs = true,
    auraRankSpellIDs = rankIds,
    auranames = names,
    auraspellids = {},
    useName = true,
    useExactSpellId = false,
    ownOnly = (w.ownOnly ~= false),
    matchesShowOn = "showOnActive",
    names = {},
    spellIds = {},
    event = "Health",
    subeventPrefix = "SPELL",
    subeventSuffix = "_CAST_START",
  }
  if w.ownOnly ~= false then
    trig.nativeFilters = { PLAYER = true }
  end
  if useStacks then
    trig.secretUseStacks = true
    trig.secretStacksOperator = ">="
    trig.secretStacks = tostring(minStacks)
  end

  local combatMode = w.combatOnly and "combat" or nil

  local actionsTable = { init = {}, start = {}, finish = {} }
  if w.clickToCast and firstName and firstName ~= "" then
    actionsTable.init = {
      do_custom = true,
      custom = BuildClickToCastInitCode(names, firstName, w.rememberLastCast),
    }
  end

  return {
    id = id,
    uid = NewUID(usedUids, id),
    parent = parentId,
    regionType = "icon",
    width = w.width or 48,
    height = w.height or 48,
    xOffset = w.x or 0,
    yOffset = w.y or 0,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 2,
    alpha = 1,
    zoom = 0,
    icon = true,
    iconSource = -1,
    displayIcon = resolvedIcon,
    keepAspectRatio = true,
    desaturate = false,
    inverse = true,
    cooldown = true,
    cooldownSwipe = true,
    cooldownEdge = false,
    cooldownTextDisabled = true,
    useCooldownModRate = true,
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
    actions = actionsTable,
    authorOptions = {},
    config = {},
    subRegions = subRegions,
    triggers = {
      [1] = { untrigger = {}, trigger = trig },
      secretFallback = "none",
      disjunctive = "any",
      activeTriggerMode = 1,
    },
    conditions = {},
    load = BuildChildLoad(cfg, combatMode),
  }
end

-- 4. Glowing Center / Proc Ring (returns array of child auras placed directly at w.x, w.y)
local function ExportRingWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local valid = {}
  for _, e in ipairs(w.entries or {}) do
    if NS.Trim(e.spellInput or "") ~= "" then
      table.insert(valid, e)
    end
  end
  if #valid == 0 then return nil end

  local out = {}
  local matchKeys, displayNames = {}, {}
  local minStacks = tonumber(w.minStacks) or 0
  local useStacks = minStacks > 0
  local combatMode = (w.combatOnly or not cfg.alwaysShowOOC) and "combat" or nil

  for idx, entry in ipairs(valid) do
    local raw = NS.Trim(entry.spellInput)
    local num = tonumber(raw)
    local resolvedName = select(1, NS.GetSpellInfoSafe(num or raw))
    local displayName = resolvedName or (entry.spellName ~= "" and entry.spellName) or raw
    local matchKey = resolvedName or tostring(num or raw)
    table.insert(matchKeys, matchKey)
    table.insert(displayNames, displayName)

    local col = entry.color or { 0.05, 0.87, 1, 1 }
    local ringId = UniqueChildId(prefix .. " - Ring " .. idx .. " (" .. displayName .. ")", usedIds)

    local trig = {
      type = "secretAura",
      auraTracking = "native",
      unit = "player",
      use_unit = true,
      debuffType = "HELPFUL",
      auraReadableSettings = { debuffType = "HELPFUL" },
      secretUseSpellIDs = false,
      secretUseRankSpellIDs = true,
      secretShowOn = "showOnActive",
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
    }
    if useStacks then
      trig.secretUseStacks = true
      trig.secretStacksOperator = ">="
      trig.secretStacks = tostring(minStacks)
    end

    table.insert(out, {
      id = ringId,
      uid = NewUID(usedUids, ringId),
      parent = parentId,
      regionType = "progresstexture",
      width = w.width or 126,
      height = w.height or 126,
      xOffset = w.x or 0,
      yOffset = w.y or 0,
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
        [1] = { untrigger = {}, trigger = trig },
        disjunctive = "any",
        activeTriggerMode = 1,
      },
      load = BuildChildLoad(cfg, combatMode),
    })
  end

  if w.showCenterIcon ~= false then
    local iconId = UniqueChildId(prefix .. " - Ring Icon", usedIds)
    local iconSize = w.iconSize or math.max(36, math.floor((w.width or 126) * 0.43))
    local showMode = (w.onlyWhenActive or useStacks) and "showOnActive" or "showAlways"

    local iconTrig = {
      type = "secretAura",
      auraTracking = "native",
      processedAuraType = "any",
      unit = "player",
      debuffType = "HELPFUL",
      nativeFilters = { PLAYER = true },
      auraReadableSettings = { debuffType = "HELPFUL" },
      secretUseSpellIDs = false,
      secretUseRankSpellIDs = true,
      secretShowOn = showMode,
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
    }
    if useStacks then
      iconTrig.secretUseStacks = true
      iconTrig.secretStacksOperator = ">="
      iconTrig.secretStacks = tostring(minStacks)
    end

    local iconConditions = {}
    if showMode == "showAlways" then
      local inactiveChanges = { { property = "desaturate", value = true } }
      if w.procGlow then
        table.insert(inactiveChanges, { property = "sub.2.glow", value = false })
      end
      table.insert(iconConditions, {
        linked = false,
        check = { trigger = 1, variable = "faAuraActive", value = 0 },
        changes = inactiveChanges,
      })
    end

    table.insert(out, {
      id = iconId,
      uid = NewUID(usedUids, iconId),
      parent = parentId,
      regionType = "icon",
      width = iconSize,
      height = iconSize,
      xOffset = w.x or 0,
      yOffset = w.y or 0,
      anchorPoint = "CENTER",
      selfPoint = "CENTER",
      anchorFrameType = "SCREEN",
      frameStrata = 2,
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
        MakeSubGlow("buttonOverlay", { 1, 0.85, 0.2, 1 }, false, w.procGlow and true or false),
      },
      triggers = {
        [1] = { untrigger = {}, trigger = iconTrig },
        disjunctive = "any",
        activeTriggerMode = 1,
      },
      conditions = iconConditions,
      load = BuildChildLoad(cfg, combatMode),
    })
  end

  return out
end

-- 5. Resource / Health Bar (returns OOC + Combat pair)
local function ExportBarWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local isHealth = (w.resourceId == "hp")
  local isAutoPower = (w.resourceId == "auto")
  local resLabel = "Resource Bar"
  for _, p in ipairs(Templates.BAR_RESOURCES) do
    if p.id == w.resourceId then resLabel = p.name .. " Bar"; break end
  end

  local textStr = ""
  if w.barTextMode == "none" then
    textStr = ""
  elseif isHealth then
    if w.barTextMode == "value" then textStr = "%p"
    elseif w.barTextMode == "both" then textStr = "%p \226\128\162 %1.percenthealth%%"
    else textStr = "%1.percenthealth%%" end
  else
    if w.barTextMode == "value" then textStr = "%1.power"
    elseif w.barTextMode == "both" then textStr = "%1.power \226\128\162 %1.percentpower%%"
    else textStr = "%1.percentpower%%" end
  end

  local function BuildVariant(isCombat)
    local suffix = isCombat and " (Combat)" or " (Out of Combat)"
    local id = UniqueChildId(prefix .. " - " .. resLabel .. suffix, usedIds)
    local col = w.barColor or { 0, 0.75, 1, 1 }

    local load = BuildChildLoad(cfg, isCombat and "combat" or "ooc")
    load.use_alive = true
    load.use_petbattle = false

    local showOOC = (w.alwaysShowOOC ~= false) and cfg.alwaysShowOOC
    local alphaVal = (isCombat or showOOC) and 1 or 0
    local conditions = {}
    if not isCombat and not showOOC then
      table.insert(conditions, {
        check = {
          trigger = 1,
          variable = isHealth and "percenthealth" or "percentpower",
          op = "<",
          value = "100",
        },
        changes = { { property = "alpha", value = 1 } },
      })
    end

    local subRegions = {
      { type = "subbackground" },
      { type = "subforeground" },
    }
    local textSubIdx = nil
    if textStr ~= "" then
      table.insert(subRegions, {
        type = "subtext",
        text_visible = true,
        text_text = textStr,
        text_font = "Friz Quadrata TT",
        text_fontSize = math.max(12, math.floor((w.height or 28) * 0.76)),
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
        ["text_text_format_1.power_format"] = "Number",
        ["text_text_format_1.power_decimal_precision"] = 0,
        ["text_text_format_1.percenthealth_format"] = "Number",
        ["text_text_format_1.percenthealth_decimal_precision"] = 0,
        ["text_text_format_1.percenthealth_round_type"] = "floor",
      })
      textSubIdx = #subRegions
    end
    local barBorder = MakeSubBorder(w.borderStyle or "Blizzard Dialog", w.borderColor or { 0.51, 0.51, 0.51, 1 }, true, true)
    if barBorder then table.insert(subRegions, barBorder) end

    -- Dynamic form-switching colors & text format for Druids / multi-resource bars
    if isAutoPower then
      local autoPowerMap = {
        { pt = 0, col = { 0.00, 0.75, 1.00, 1 }, txt = "%1.percentpower%%" }, -- Mana (Caster/Moonkin/Tree)
        { pt = 1, col = { 0.85, 0.15, 0.15, 1 }, txt = "%1.power" },          -- Rage (Bear Form)
        { pt = 2, col = { 1.00, 0.50, 0.20, 1 }, txt = "%1.power" },          -- Focus
        { pt = 3, col = { 1.00, 0.85, 0.10, 1 }, txt = "%1.power" },          -- Energy (Cat Form)
        { pt = 6, col = { 0.00, 0.82, 1.00, 1 }, txt = "%1.power" },          -- Runic Power
      }
      for _, entry in ipairs(autoPowerMap) do
        local chgs = {
          { property = "barColor", value = entry.col },
        }
        if w.barTextMode == "auto" and textSubIdx then
          table.insert(chgs, { property = "sub." .. textSubIdx .. ".text_text", value = entry.txt })
        end
        table.insert(conditions, {
          check = { trigger = 1, variable = "powertype", op = "==", value = entry.pt },
          changes = chgs,
        })
      end
    end

    local trig
    if isHealth then
      trig = {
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
      }
    else
      trig = {
        type = "unit",
        event = "Power",
        unit = "player",
        use_unit = true,
        debuffType = "HELPFUL",
        powertype = (not isAutoPower) and (tonumber(w.resourceId) or 0) or 0,
        use_powertype = (not isAutoPower),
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
      }
    end

    local barTriggers = {
      [1] = { untrigger = {}, trigger = trig },
      disjunctive = "any",
      activeTriggerMode = 1,
    }
    if w.hideInCasterForm then
      barTriggers.disjunctive = "all"
      barTriggers[2] = {
        untrigger = {},
        trigger = {
          type = "unit",
          event = "Stance/Form/Aura",
          unit = "player",
          use_inverse = true,
          use_formID = true,
          formID = { single = 0, multi = {} },
        },
      }
    end

    return {
      id = id,
      uid = NewUID(usedUids, id),
      parent = parentId,
      regionType = "aurabar",
      width = w.width or 440,
      height = w.height or 28,
      xOffset = w.x or 0,
      yOffset = w.y or 0,
      anchorPoint = "CENTER",
      selfPoint = "CENTER",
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
      subRegions = subRegions,
      triggers = barTriggers,
      conditions = conditions,
      load = load,
    }
  end

  return { BuildVariant(false), BuildVariant(true) }
end

-- 5b. Combo Points (returns 5 pip textures)
local function ExportComboWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local spacing = tonumber(w.spacing) or 8
  local totalW = w.width or 152
  local pipW = math.max(6, (totalW - 4 * spacing) / 5)
  local pipH = math.max(6, w.height or 24)
  local shapeTex = Templates.COMBO_SHAPES[1].texture
  for _, sh in ipairs(Templates.COMBO_SHAPES) do
    if sh.id == w.pipShape then
      shapeTex = sh.texture
      break
    end
  end

  local emptyCol = w.emptyColor or { 0.16, 0.16, 0.20, 0.80 }
  local activeCol = w.activeColor or { 1.00, 0.80, 0.12, 1 }
  local finisherCol = w.finisherColor or { 0.95, 0.22, 0.18, 1 }
  local useFinisher = (w.useFinisherColor ~= false)
  local catOnly = (w.catOnly ~= false)

  local out = {}
  for pipIdx = 1, 5 do
    local id = UniqueChildId(prefix .. " - Combo Point " .. pipIdx, usedIds)
    local xOff = (w.x or 0) + (pipIdx - 3) * (pipW + spacing)
    local yOff = w.y or 0

    local load = BuildChildLoad(cfg, w.combatOnly and "combat" or nil)
    load.use_alive = true
    load.use_petbattle = false

    local conditions = {}
    if w.hideWhenZero then
      table.insert(conditions, {
        check = { trigger = 1, variable = "power", op = "==", value = "0" },
        changes = { { property = "alpha", value = 0 } },
      })
    end
    table.insert(conditions, {
      check = { trigger = 1, variable = "power", op = ">=", value = tostring(pipIdx) },
      changes = { { property = "color", value = { activeCol[1], activeCol[2], activeCol[3], activeCol[4] or 1 } } },
    })
    if useFinisher then
      table.insert(conditions, {
        check = { trigger = 1, variable = "power", op = "==", value = "5" },
        changes = { { property = "color", value = { finisherCol[1], finisherCol[2], finisherCol[3], finisherCol[4] or 1 } } },
      })
    end

    local triggers = {
      {
        untrigger = {},
        trigger = {
          type = "unit",
          event = "Power",
          unit = "player",
          use_unit = true,
          debuffType = "HELPFUL",
          powertype = 4,
          use_powertype = true,
          use_requirePowerType = false,
          use_power = false,
          use_percentpower = false,
          duration = "1",
          unevent = "auto",
          names = {},
          spellIds = {},
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_START",
        },
      },
    }
    if catOnly then
      triggers.disjunctive = "all"
      table.insert(triggers, {
        untrigger = {},
        trigger = {
          type = "unit",
          event = "Power",
          unit = "player",
          use_unit = true,
          debuffType = "HELPFUL",
          powertype = 3,
          use_powertype = true,
          use_requirePowerType = true,
          use_power = false,
          use_percentpower = false,
          duration = "1",
          unevent = "auto",
          names = {},
          spellIds = {},
          subeventPrefix = "SPELL",
          subeventSuffix = "_CAST_START",
        },
      })
    end

    table.insert(out, {
      id = id,
      uid = NewUID(usedUids, id),
      parent = parentId,
      regionType = "texture",
      width = pipW,
      height = pipH,
      xOffset = xOff,
      yOffset = yOff,
      anchorPoint = "CENTER",
      selfPoint = "CENTER",
      anchorFrameType = "SCREEN",
      frameStrata = 4,
      alpha = 1,
      texture = shapeTex,
      color = { emptyCol[1], emptyCol[2], emptyCol[3], emptyCol[4] or 0.80 },
      desaturate = false,
      blendMode = "BLEND",
      textureWrapMode = "CLAMPTOBLACKADDITIVE",
      rotation = 0,
      mirror = false,
      rotate = false,
      internalVersion = 91,
      tocversion = 16001,
      information = { showNilIsFalse = true },
      animation = BaseAnimation(),
      actions = { init = {}, start = {}, finish = {} },
      authorOptions = {},
      config = {},
      conditions = conditions,
      subRegions = {},
      triggers = triggers,
      load = load,
    })
  end

  return out
end

-- 6. Text Readout
local function ExportTextWidget(cfg, w, parentId, prefix, usedUids, usedIds)
  local mode = w.readoutMode or "hp_both"
  local isPower = (mode == "power_pct" or mode == "power_val")
  local unit = (mode == "target_pct") and "target" or "player"

  local displayText, label
  if mode == "hp_pct" then
    displayText = "%1.percenthealth%%"
    label = "Health %"
  elseif mode == "power_pct" then
    displayText = "%1.percentpower%%"
    label = "Power %"
  elseif mode == "power_val" then
    displayText = "%1.power"
    label = "Power"
  elseif mode == "target_pct" then
    displayText = "%1.percenthealth%%"
    label = "Target Health %"
  else
    displayText = "%t \226\128\162 %1.percenthealth%"
    label = "Health %"
  end

  local id = UniqueChildId(prefix .. " - " .. label, usedIds)
  local trig
  if isPower then
    trig = {
      type = "unit",
      event = "Power",
      unit = "player",
      use_unit = true,
      debuffType = "HELPFUL",
      use_powertype = false,
      use_power = false,
      use_percentpower = false,
      names = {},
      spellIds = {},
      subeventPrefix = "SPELL",
      subeventSuffix = "_CAST_START",
    }
  else
    trig = {
      type = "unit",
      event = "Health",
      unit = unit,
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
    }
  end

  local conditions = {}
  if not isPower and w.colorCodeHealth ~= false then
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
    }
  end

  local combatMode = (w.combatOnly or not cfg.alwaysShowOOC) and "combat" or nil
  local col = w.color or { 1, 1, 1, 1 }

  return {
    id = id,
    uid = NewUID(usedUids, id),
    parent = parentId,
    regionType = "text",
    xOffset = w.x or 0,
    yOffset = w.y or 0,
    anchorPoint = "CENTER",
    selfPoint = "CENTER",
    anchorFrameType = "SCREEN",
    frameStrata = 4,
    alpha = 1,
    font = "Friz Quadrata TT",
    fontSize = w.fontSize or 20,
    outline = "OUTLINE",
    justify = "CENTER",
    automaticWidth = "Auto",
    fixedWidth = 200,
    wordWrap = "WordWrap",
    color = { col[1], col[2], col[3], col[4] or 1 },
    shadowColor = { 0, 0, 0, 1 },
    shadowXOffset = 1,
    shadowYOffset = -1,
    displayText = displayText,
    customTextUpdate = "event",
    ["displayText_format_1.health_format"] = "BigNumber",
    ["displayText_format_1.health_big_number_format"] = "AbbreviateNumbers",
    ["displayText_format_1.health_decimal_precision"] = 1,
    ["displayText_format_1.percenthealth_format"] = "Number",
    ["displayText_format_1.percenthealth_decimal_precision"] = 0,
    ["displayText_format_1.percenthealth_round_type"] = "floor",
    ["displayText_format_1.percentpower_format"] = "Number",
    ["displayText_format_1.percentpower_decimal_precision"] = 0,
    ["displayText_format_1.percentpower_round_type"] = "floor",
    ["displayText_format_1.power_format"] = "Number",
    ["displayText_format_1.power_decimal_precision"] = 0,
    internalVersion = 91,
    tocversion = 16001,
    information = { showNilIsFalse = true },
    animation = BaseAnimation(),
    actions = { init = {}, start = {}, finish = {} },
    authorOptions = {},
    config = {},
    subRegions = { { type = "subbackground" } },
    triggers = {
      [1] = { untrigger = {}, trigger = trig },
      activeTriggerMode = -10,
    },
    conditions = conditions,
    load = BuildChildLoad(cfg, combatMode, w.specId),
  }
end

-- Build the complete ForeverAuras transmit table from the movable widgets list
function Templates.BuildTransmitTable(cfg)
  cfg = Templates.MigrateV1Config(cfg)
  local hudName = NS.Trim(cfg.hudName or "")
  if hudName == "" then
    return nil, "Please enter a HUD Name before generating the import string."
  end

  local usedUids = {}
  local usedIds = { [hudName] = true }

  local buckets = {
    ability = { title = "Core Abilities",    icon = 132325, children = {} },
    alerts  = { title = "Alerts & Trackers", icon = 236248, children = {} },
    rings   = { title = "Ring & Proc Auras", icon = 135922, children = {} },
    bars    = { title = "Bars & Readouts",   icon = 1380369, children = {} },
  }
  local bucketOrder = { "ability", "alerts", "rings", "bars" }

  for _, key in ipairs(bucketOrder) do
    buckets[key].groupId = UniqueChildId(hudName .. " - " .. buckets[key].title, usedIds)
  end

  for _, w in ipairs(cfg.widgets or {}) do
    if w.type == "ability" then
      local list = ExportAbilityWidget(cfg, w, buckets.ability.groupId, hudName, usedUids, usedIds)
      if list then
        for _, a in ipairs(list) do table.insert(buckets.ability.children, a) end
      end
    elseif w.type == "item" then
      local a = ExportItemWidget(cfg, w, buckets.ability.groupId, hudName, usedUids, usedIds)
      if a then table.insert(buckets.ability.children, a) end
    elseif w.type == "missing_buff" then
      local list = ExportMissingBuffWidget(cfg, w, buckets.alerts.groupId, hudName, usedUids, usedIds)
      if list then
        for _, a in ipairs(list) do table.insert(buckets.alerts.children, a) end
      end
    elseif w.type == "active_aura" then
      local a = ExportActiveAuraWidget(cfg, w, buckets.alerts.groupId, hudName, usedUids, usedIds)
      if a then table.insert(buckets.alerts.children, a) end
    elseif w.type == "ring" then
      local list = ExportRingWidget(cfg, w, buckets.rings.groupId, hudName, usedUids, usedIds)
      if list then
        for _, a in ipairs(list) do table.insert(buckets.rings.children, a) end
      end
    elseif w.type == "bar" then
      local list = ExportBarWidget(cfg, w, buckets.bars.groupId, hudName, usedUids, usedIds)
      if list then
        for _, a in ipairs(list) do table.insert(buckets.bars.children, a) end
      end
    elseif w.type == "combo" then
      local list = ExportComboWidget(cfg, w, buckets.bars.groupId, hudName, usedUids, usedIds)
      if list then
        for _, a in ipairs(list) do table.insert(buckets.bars.children, a) end
      end
    elseif w.type == "text" then
      local a = ExportTextWidget(cfg, w, buckets.bars.groupId, hudName, usedUids, usedIds)
      if a then table.insert(buckets.bars.children, a) end
    end
  end

  local topChildren = {}
  local allChildren = {}
  for _, key in ipairs(bucketOrder) do
    local b = buckets[key]
    if #b.children > 0 then
      local cIds = {}
      for _, ch in ipairs(b.children) do table.insert(cIds, ch.id) end
      table.insert(topChildren, b.groupId)
      -- Subgroup at (0, 0) scale 1 so widget (x, y) maps 1:1 to HUD pixels
      table.insert(allChildren, MakeGroup(b.groupId, hudName, 0, 0, 1, b.icon, cIds, usedUids, cfg))
      for _, ch in ipairs(b.children) do
        table.insert(allChildren, ch)
      end
    end
  end

  if #topChildren == 0 then
    return nil, "Configure at least one spell, buff alert, ring, bar, or text readout on the form before exporting."
  end

  local rootIcon = "Interface\\Icons\\INV_Misc_Gear_01"
  local targetClass = ResolveExportClass(cfg)
  for _, c in ipairs(Templates.CLASSES) do
    if c.token == targetClass and c.icon then
      rootIcon = c.icon
      break
    end
  end

  local rootGroup = MakeGroup(
    hudName,
    nil,
    tonumber(cfg.hudX) or 0,
    tonumber(cfg.hudY) or -105,
    tonumber(cfg.scale) or 0.70,
    rootIcon,
    topChildren,
    usedUids,
    cfg
  )
  local versionString = (WeakAuras and WeakAuras.versionString) or "1.4.71"

  return {
    m = "d",
    d = rootGroup,
    c = allChildren,
    v = 2000,
    s = versionString,
  }
end

-- Reverse-import a decoded WeakAuras/ForeverAuras transmit table into HUD Builder widgets
function Templates.ImportTransmitTable(transmit, targetCfg)
  if type(transmit) ~= "table" or type(transmit.d) ~= "table" then
    return nil, "Invalid WeakAuras/ForeverAuras import data."
  end

  local root = transmit.d
  local children = transmit.c or {}
  local isRootGroup = (root.regionType == "group" or root.regionType == "dynamicgroup")
  local items = isRootGroup and children or { root }

  -- Map groups so nested subgroup offsets resolve relative to root
  local groupById = { [root.id] = root }
  for _, ch in ipairs(items) do
    if ch.regionType == "group" or ch.regionType == "dynamicgroup" then
      groupById[ch.id] = ch
    end
  end

  local function ResolveCoords(a)
    local x = tonumber(a.xOffset) or 0
    local y = tonumber(a.yOffset) or 0
    local cur = a.parent
    local guard = 0
    while cur and cur ~= root.id and groupById[cur] and guard < 8 do
      local g = groupById[cur]
      x = x + (tonumber(g.xOffset) or 0)
      y = y + (tonumber(g.yOffset) or 0)
      cur = g.parent
      guard = guard + 1
    end
    return math.floor(x + 0.5), math.floor(y + 0.5)
  end

  local function ExtractBorder(a)
    for _, sr in ipairs(a.subRegions or {}) do
      if sr.type == "subborder" and sr.border_visible ~= false then
        return sr.border_edge or "1 Pixel", sr.border_color or { 0, 0, 0, 1 }
      end
    end
    return "None", { 0, 0, 0, 1 }
  end

  local function ExtractFormId(a)
    for _, twrap in ipairs(a.triggers or {}) do
      local tr = twrap and twrap.trigger
      if tr and tr.type == "unit" and tr.event == "Stance/Form/Aura" then
        if tr.use_formID and tr.formID and tr.formID.single ~= nil then
          for _, ff in ipairs(Templates.FORM_FILTERS) do
            if ff.single == tonumber(tr.formID.single) then return ff.id end
          end
        elseif tr.use_formID == false and tr.formID and tr.formID.multi then
          if tr.formID.multi[5] and tr.formID.multi[1] then return "bear_cat" end
        end
      end
    end
    return "any"
  end

  local function ExtractSpecId(a)
    local load = a and a.load
    if not load then return "any" end
    if load.use_forever_spec and load.forever_spec and load.forever_spec.single then
      local key = load.forever_spec.single
      if Templates.SPEC_BY_ID[key] then return key end
    elseif load.use_forever_spec == false and load.forever_spec and type(load.forever_spec.multi) == "table" then
      local found, count = nil, 0
      for key, state in pairs(load.forever_spec.multi) do
        if state == true and Templates.SPEC_BY_ID[key] then
          found = key
          count = count + 1
        end
      end
      if count == 1 and found then return found end
      if count == 2 and load.forever_spec.multi.DRUID_FERAL_CAT and load.forever_spec.multi.DRUID_FERAL_BEAR then
        local s = load.forever_spec.single
        if s == "DRUID_FERAL_CAT" or s == "DRUID_FERAL_BEAR" then return s end
      end
    end
    return "any"
  end

  local function ExtractBuffCSV(tr)
    local list = {}
    for _, s in ipairs(tr.auranames or {}) do
      if s and tostring(s) ~= "" then table.insert(list, tostring(s)) end
    end
    if #list == 0 then
      for _, s in ipairs(tr.auraRankSpellIDs or {}) do
        if s and tostring(s) ~= "" then table.insert(list, tostring(s)) end
      end
    end
    if #list == 0 then
      for _, s in ipairs(tr.auraspellids or {}) do
        if s and tostring(s) ~= "" then table.insert(list, tostring(s)) end
      end
    end
    if #list == 0 then
      for _, s in ipairs(tr.names or {}) do
        if s and tostring(s) ~= "" then table.insert(list, tostring(s)) end
      end
    end
    if #list == 0 then
      for _, s in ipairs(tr.spellIds or {}) do
        if s and tostring(s) ~= "" then table.insert(list, tostring(s)) end
      end
    end
    return table.concat(list, ", ")
  end

  local nextNum = 1
  local function GenId()
    local id = "w_" .. tostring(nextNum)
    nextNum = nextNum + 1
    return id
  end

  local widgets = {}
  local ringByPos = {}
  local abilityBySlot = {}
  local barByPos = {}
  local comboByY = {}
  local skipped = 0

  -- Pass 1: Rings (progresstexture) so center icons can attach in Pass 2
  for _, a in ipairs(items) do
    if a.regionType == "progresstexture" then
      local x, y = ResolveCoords(a)
      local key = x .. ":" .. y
      local rw = ringByPos[key]
      if not rw then
        rw = Templates.CreateWidget("ring", x, y, {
          id = GenId(),
          width = math.floor((a.width or 126) + 0.5),
          height = math.floor((a.height or 126) + 0.5),
          showCenterIcon = false,
          entries = {},
        })
        ringByPos[key] = rw
        table.insert(widgets, rw)
      end
      local tr = a.triggers and a.triggers[1] and a.triggers[1].trigger or {}
      local csv = ExtractBuffCSV(tr)
      local firstSpell = NS.SplitCSV(csv)[1] or ""
      if firstSpell ~= "" then
        local sName = NS.GetSpellInfoSafe(tonumber(firstSpell) or firstSpell)
        table.insert(rw.entries, {
          spellInput = firstSpell,
          spellName = sName or firstSpell,
          color = a.foregroundColor or { 0.05, 0.87, 1, 1 },
        })
      end
      if tr.secretUseStacks and tonumber(tr.secretStacks) then
        rw.minStacks = tonumber(tr.secretStacks)
      end
    end
  end

  -- Pass 2: Icons, Bars, Texts, Combo Pips
  for _, a in ipairs(items) do
    local rt = a.regionType
    if rt ~= "group" and rt ~= "dynamicgroup" and rt ~= "progresstexture" then
      local x, y = ResolveCoords(a)
      local w = math.floor((a.width or 48) + 0.5)
      local h = math.floor((a.height or 48) + 0.5)
      local tr = a.triggers and a.triggers[1] and a.triggers[1].trigger or {}

      if rt == "icon" then
        local ringMatch = ringByPos[x .. ":" .. y]
        if ringMatch and tostring(a.id or ""):find("Ring Icon") then
          ringMatch.showCenterIcon = true
          ringMatch.iconSize = w
          ringMatch.onlyWhenActive = (tr.secretShowOn == "showOnActive" or tr.matchesShowOn == "showOnActive")
          for _, sr in ipairs(a.subRegions or {}) do
            if sr.type == "subglow" and sr.glow then ringMatch.procGlow = true end
          end
        elseif tr.type == "item" and tr.event == "Weapon Enchant" then
          local bStyle, bCol = ExtractBorder(a)
          local warnSec = 0
          local t2 = a.triggers and a.triggers[2] and a.triggers[2].trigger
          if t2 and t2.event == "Weapon Enchant" and t2.use_remaining then
            warnSec = tonumber(t2.remaining) or 0
          end
          table.insert(widgets, Templates.CreateWidget("missing_buff", x, y, {
            id = GenId(),
            width = w,
            height = h,
            triggerMode = "weapon_enchant",
            weaponSlot = (tr.weapon == "off") and "off" or "main",
            enchantKind = tr.enchantKind or "any",
            buffsInput = (tr.use_enchant and tr.enchant) and tostring(tr.enchant) or "",
            warnSeconds = warnSec,
            borderStyle = bStyle,
            borderColor = bCol,
            combatOnly = (a.load and a.load.use_combat == true) or false,
          }))
        elseif tr.type == "item" then
          local bStyle, bCol = ExtractBorder(a)
          local rawItem = tostring(tr.itemName or "")
          local iName, _, _, iId = NS.GetItemInfoSafe(tonumber(rawItem) or rawItem)
          table.insert(widgets, Templates.CreateWidget("item", x, y, {
            id = GenId(),
            width = w,
            height = h,
            slotMode = "item",
            itemInput = rawItem,
            itemName = iName or rawItem,
            itemId = iId or tonumber(rawItem),
            borderStyle = bStyle,
            borderColor = bCol,
            combatOnly = (a.load and a.load.use_combat == true) or false,
          }))
        elseif tr.type == "spell" then
          local bStyle, bCol = ExtractBorder(a)
          local rawSpell = tr.spellName
          local sInput = rawSpell and tostring(rawSpell) or ""
          local sName, _, sId = NS.GetSpellInfoSafe(tonumber(sInput) or sInput)
          local formId = ExtractFormId(a)
          local specId = ExtractSpecId(a)
          local slotKey = x .. ":" .. y .. ":" .. w .. ":" .. h
          local existing = abilityBySlot[slotKey]
          if existing and (formId ~= "any" or specId ~= "any") then
            existing.altSpells = existing.altSpells or {}
            table.insert(existing.altSpells, {
              spellInput = sInput,
              spellName = sName or sInput,
              spellId = sId or tonumber(sInput),
              formId = formId,
              specId = specId,
            })
          elseif not existing then
            local hasGlow, glowType, glowCol, useGlowCol = false, "buttonOverlay", { 1, 0.85, 0.2, 1 }, false
            for _, sr in ipairs(a.subRegions or {}) do
              if sr.type == "subglow" then
                hasGlow = true
                glowType = sr.glowType or glowType
                glowCol = sr.glowColor or glowCol
                useGlowCol = sr.useGlowColor and true or false
                break
              end
            end
            local aw = Templates.CreateWidget("ability", x, y, {
              id = GenId(),
              width = w,
              height = h,
              spellInput = sInput,
              spellName = sName or sInput,
              spellId = sId or tonumber(sInput),
              formId = formId,
              specId = specId,
              readyGlow = hasGlow,
              readyGlowType = glowType,
              readyGlowColor = glowCol,
              useReadyGlowColor = useGlowCol,
              borderStyle = bStyle,
              borderColor = bCol,
              useExactSpellId = tr.use_exact_spellName and true or false,
              combatOnly = (a.load and a.load.use_combat == true) or false,
              hideIfNotKnown = (a.load and a.load.use_spellknown == true) or false,
            })
            abilityBySlot[slotKey] = aw
            table.insert(widgets, aw)
          end
        elseif tr.type == "aura2" or tr.type == "secretAura" then
          local bStyle, bCol = ExtractBorder(a)
          local csv = ExtractBuffCSV(tr)
          local isMissing = (tr.matchesShowOn == "showOnMissing" or tr.secretShowOn == "showOnMissing")
          local isExpiringCompanion = (not isMissing) and tr.secretUseRem == true and tostring(a.id or ""):find(" Expiring$")
          if isMissing then
            table.insert(widgets, Templates.CreateWidget("missing_buff", x, y, {
              id = GenId(),
              width = w,
              height = h,
              buffsInput = csv,
              warnSeconds = 0,
              borderStyle = bStyle,
              borderColor = bCol,
              combatOnly = (a.load and a.load.use_combat == true) or false,
              hideIfNotKnown = (a.load and a.load.use_spellknown == true) or false,
            }))
          elseif isExpiringCompanion then
            -- Merge back into the matching Missing Buff widget at the same (x, y)
            local matched
            for _, mw in ipairs(widgets) do
              if mw.type == "missing_buff" and mw.x == x and mw.y == y and mw.buffsInput == csv then
                matched = mw
                break
              end
            end
            if matched then
              matched.warnSeconds = tonumber(tr.secretRem) or 60
            else
              table.insert(widgets, Templates.CreateWidget("missing_buff", x, y, {
                id = GenId(),
                width = w,
                height = h,
                buffsInput = csv,
                warnSeconds = tonumber(tr.secretRem) or 60,
                borderStyle = bStyle,
                borderColor = bCol,
                combatOnly = (a.load and a.load.use_combat == true) or false,
              hideIfNotKnown = (a.load and a.load.use_spellknown == true) or false,
              }))
            end
          else
            table.insert(widgets, Templates.CreateWidget("active_aura", x, y, {
              id = GenId(),
              width = w,
              height = h,
              buffsInput = csv,
              unit = tr.unit or "player",
              debuffType = tr.debuffType or "HELPFUL",
              ownOnly = (tr.ownOnly ~= false),
              borderStyle = bStyle,
              borderColor = bCol,
              combatOnly = (a.load and a.load.use_combat == true) or false,
              hideIfNotKnown = (a.load and a.load.use_spellknown == true) or false,
            }))
          end
        else
          skipped = skipped + 1
        end

      elseif rt == "aurabar" then
        local bKey = x .. ":" .. y .. ":" .. w .. ":" .. h
        if not barByPos[bKey] then
          local bStyle, bCol = ExtractBorder(a)
          local resId = "auto"
          if tr.event == "Health" then
            resId = "hp"
          elseif tr.use_powertype then
            resId = tonumber(tr.powertype) or 0
          end
          local hideCaster = false
          for _, tw in ipairs(a.triggers or {}) do
            local st = tw and tw.trigger
            if st and st.event == "Stance/Form/Aura" and st.use_inverse and st.formID and st.formID.single == 0 then
              hideCaster = true
            end
          end
          local bw = Templates.CreateWidget("bar", x, y, {
            id = GenId(),
            width = w,
            height = h,
            resourceId = resId,
            barColor = a.barColor or { 0, 0.75, 1, 1 },
            borderStyle = bStyle,
            borderColor = bCol,
            hideInCasterForm = hideCaster,
          })
          barByPos[bKey] = bw
          table.insert(widgets, bw)
        end

      elseif rt == "text" then
        local txt = tostring(a.displayText or "")
        local mode = "hp_both"
        if txt:find("percenthealth") and not txt:find("%%p") then mode = "hp_pct"
        elseif txt:find("percentpower") then mode = "power_pct"
        elseif txt:find("power") then mode = "power_val"
        elseif tr.unit == "target" then mode = "target_pct" end
        table.insert(widgets, Templates.CreateWidget("text", x, y, {
          id = GenId(),
          width = w,
          height = h,
          readoutMode = mode,
          fontSize = tonumber(a.fontSize) or 20,
          color = a.color or { 1, 1, 1, 1 },
          combatOnly = (a.load and a.load.use_combat == true) or false,
        }))

      elseif rt == "texture" and tr.type == "unit" and tr.event == "Power" and tr.powertype == 4 then
        local grp = comboByY[y]
        if not grp then
          grp = { pips = {}, y = y, h = h }
          comboByY[y] = grp
        end
        table.insert(grp.pips, { x = x, w = w, h = h, a = a })

      else
        skipped = skipped + 1
      end
    end
  end

  -- Finalize any grouped Combo Point pips
  for _, grp in pairs(comboByY) do
    table.sort(grp.pips, function(a, b) return a.x < b.x end)
    local first = grp.pips[1]
    local last = grp.pips[#grp.pips]
    local totalW = math.max(80, (last.x + last.w / 2) - (first.x - first.w / 2))
    local centerX = math.floor(((first.x + last.x) / 2) + 0.5)
    local sp = (#grp.pips > 1) and math.max(0, math.floor((grp.pips[2].x - first.x) - first.w + 0.5)) or 8
    local shape = "circle"
    local tex = tostring(first.a.texture or "")
    if tex:find("diamond") then shape = "diamond"
    elseif tex:find("WHITE8X8") then shape = "bar" end
    table.insert(widgets, Templates.CreateWidget("combo", centerX, grp.y, {
      id = GenId(),
      width = math.floor(totalW + 0.5),
      height = grp.h,
      pipShape = shape,
      spacing = sp,
      emptyColor = first.a.color,
    }))
  end

  -- Auto-center imported widgets at (0, 0) on the Form while preserving exact on-screen position
  local shiftX, shiftY = 0, 0
  if #widgets > 0 then
    local minL, maxR, minB, maxT = 99999, -99999, 99999, -99999
    for _, sw in ipairs(widgets) do
      local hw = (sw.width or 48) / 2
      local hh = (sw.height or 48) / 2
      minL = math.min(minL, (sw.x or 0) - hw)
      maxR = math.max(maxR, (sw.x or 0) + hw)
      minB = math.min(minB, (sw.y or 0) - hh)
      maxT = math.max(maxT, (sw.y or 0) + hh)
    end
    shiftX = math.floor(((minL + maxR) / 2) + 0.5)
    shiftY = math.floor(((minB + maxT) / 2) + 0.5)
    for _, sw in ipairs(widgets) do
      sw.x = (sw.x or 0) - shiftX
      sw.y = (sw.y or 0) - shiftY
    end
  end

  if targetCfg then
    targetCfg.hudName = root.id or targetCfg.hudName
    local detectedClass = nil
    local function CheckLoadClass(ld)
      if type(ld) ~= "table" then return nil end
      if ld.use_class == true and ld.class and ld.class.single then
        return ld.class.single
      elseif ld.use_class == false and ld.class and ld.class.multi then
        return next(ld.class.multi)
      end
      return nil
    end
    detectedClass = CheckLoadClass(root.load)
    if not detectedClass then
      for _, ch in ipairs(items) do
        detectedClass = CheckLoadClass(ch.load)
        if detectedClass then break end
      end
    end
    if detectedClass then
      targetCfg.classToken = detectedClass
    end
    local sc = (isRootGroup and tonumber(root.scale)) or targetCfg.scale or 0.70
    if isRootGroup then
      targetCfg.scale = sc
      targetCfg.hudX = math.floor((root.xOffset or 0) + shiftX * sc + 0.5)
      targetCfg.hudY = math.floor((root.yOffset or 0) + shiftY * sc + 0.5)
    end
    targetCfg.nextWidgetSeq = nextNum
    targetCfg.widgets = widgets
  end

  return {
    widgets = widgets,
    imported = #widgets,
    skipped = skipped,
  }
end

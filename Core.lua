local ADDON_NAME, NS = ...

local ICON_PATH = "Interface\\AddOns\\ForeverHuDBuilder\\Media\\icon.tga"

local function DeepCopy(tbl)
  if type(tbl) ~= "table" then return tbl end
  local out = {}
  for k, v in pairs(tbl) do
    out[k] = DeepCopy(v)
  end
  return out
end
NS.DeepCopy = DeepCopy

local function EnsureDB()
  if type(ForeverHuDBuilderDB) ~= "table" then
    ForeverHuDBuilderDB = {}
  end
  if type(ForeverHuDBuilderDB.presets) ~= "table" then
    ForeverHuDBuilderDB.presets = {}
  end
  if type(ForeverHuDBuilderDB.minimap) ~= "table" then
    ForeverHuDBuilderDB.minimap = { hide = false }
  end
  if type(ForeverHuDBuilderDB.current) ~= "table" then
    ForeverHuDBuilderDB.current = NS.CreateBlankConfig(false)
  else
    ForeverHuDBuilderDB.current = NS.Templates.MigrateV1Config(ForeverHuDBuilderDB.current)
  end

  local blank = NS.CreateBlankConfig(true)
  local cur = ForeverHuDBuilderDB.current
  for k, v in pairs(blank) do
    if cur[k] == nil then
      cur[k] = DeepCopy(v)
    end
  end
  if type(cur.widgets) ~= "table" then
    cur.widgets = {}
  end
  return ForeverHuDBuilderDB
end

function NS.GetCurrentConfig()
  return EnsureDB().current
end

function NS.ResetCurrentConfig(emptyCanvasOnly)
  local db = EnsureDB()
  local oldName = db.current and db.current.hudName or ""
  local oldClass = db.current and db.current.classToken or nil
  db.current = NS.CreateBlankConfig(emptyCanvasOnly and true or false)
  if emptyCanvasOnly then
    db.current.hudName = oldName
    if oldClass then db.current.classToken = oldClass end
  end
  return db.current
end

function NS.SaveCurrentPreset()
  local db = EnsureDB()
  local name = NS.Trim(db.current.hudName or "")
  if name == "" then
    return false, "Enter a HUD Name before saving a preset."
  end
  db.presets[name] = DeepCopy(db.current)
  return true, "Saved preset: " .. name
end

function NS.ListPresets()
  local db = EnsureDB()
  local names = {}
  for name in pairs(db.presets) do
    table.insert(names, name)
  end
  table.sort(names)
  return names
end

function NS.LoadPreset(name)
  local db = EnsureDB()
  if db.presets[name] then
    db.current = NS.Templates.MigrateV1Config(DeepCopy(db.presets[name]))
    return true
  end
  return false
end

function NS.DeletePreset(name)
  local db = EnsureDB()
  if db.presets[name] then
    db.presets[name] = nil
    return true
  end
  return false
end

local standaloneMinimapBtn

local function UpdateStandaloneMinimapPos(btn, angleDeg)
  local rad = math.rad(angleDeg or 210)
  local radius = (Minimap:GetWidth() / 2) + 8
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(rad) * radius, math.sin(rad) * radius)
end

local function ToggleMinimapIcon()
  local db = EnsureDB()
  db.minimap.hide = not db.minimap.hide
  local LDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
  if LDBIcon and LDBIcon:IsRegistered("ForeverHuDBuilder") then
    if db.minimap.hide then
      LDBIcon:Hide("ForeverHuDBuilder")
    else
      LDBIcon:Show("ForeverHuDBuilder")
    end
  elseif standaloneMinimapBtn then
    standaloneMinimapBtn:SetShown(not db.minimap.hide)
  end
  print("|cff4cc9f0ForeverHuDBuilder:|r Minimap icon " .. (db.minimap.hide and "hidden. Type /fhud minimap to show." or "shown."))
end

local function SetupMinimapAndCompartment()
  local db = EnsureDB()

  if AddonCompartmentFrame and AddonCompartmentFrame.RegisterAddon then
    pcall(AddonCompartmentFrame.RegisterAddon, AddonCompartmentFrame, {
      text = "ForeverHuDBuilder",
      icon = ICON_PATH,
      notCheckable = true,
      func = function()
        NS.UI.Toggle()
      end,
    })
  end

  local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
  local LDBIcon = LibStub and LibStub("LibDBIcon-1.0", true)
  if LDB and LDBIcon then
    local dataObj = LDB:NewDataObject("ForeverHuDBuilder", {
      type = "launcher",
      text = "ForeverHuDBuilder",
      icon = ICON_PATH,
      OnClick = function(_, button)
        if button == "RightButton" then
          if IsShiftKeyDown() then
            ToggleMinimapIcon()
          elseif _G.ForeverAurasAPI and type(_G.ForeverAurasAPI.OpenConfig) == "function" then
            _G.ForeverAurasAPI:OpenConfig()
          end
        else
          NS.UI.Toggle()
        end
      end,
      OnTooltipShow = function(tt)
        tt:AddLine("|cff4cc9f0ForeverHuDBuilder|r")
        tt:AddLine("|cffffffffLeft-Click:|r Open / Close HUD Form Designer", 0.85, 0.85, 0.85)
        tt:AddLine("|cffffffffRight-Click:|r Open ForeverAuras", 0.85, 0.85, 0.85)
        tt:AddLine("|cffffffffShift + Right-Click:|r Hide Minimap Button", 0.70, 0.70, 0.70)
      end,
    })
    LDBIcon:Register("ForeverHuDBuilder", dataObj, db.minimap)
    return
  end

  local btn = CreateFrame("Button", "ForeverHuDBuilderMinimapButton", Minimap)
  btn:SetSize(31, 31)
  btn:SetFrameStrata("MEDIUM")
  btn:SetFrameLevel(8)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  btn:RegisterForDrag("LeftButton")
  btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local bg = btn:CreateTexture(nil, "BACKGROUND")
  bg:SetSize(20, 20)
  bg:SetPoint("CENTER", 0, 0)
  bg:SetColorTexture(0.05, 0.07, 0.11, 1)

  local icon = btn:CreateTexture(nil, "ARTWORK")
  icon:SetSize(20, 20)
  icon:SetPoint("CENTER", 0, 0)
  icon:SetTexture(ICON_PATH)

  local border = btn:CreateTexture(nil, "OVERLAY")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT", 0, 0)
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

  btn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function(b)
      local mx, my = Minimap:GetCenter()
      local cx, cy = GetCursorPosition()
      local scale = Minimap:GetEffectiveScale()
      cx, cy = cx / scale, cy / scale
      local angle = math.deg(math.atan2(cy - my, cx - mx))
      db.minimap.minimapPos = angle
      UpdateStandaloneMinimapPos(b, angle)
    end)
  end)
  btn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
  end)
  btn:SetScript("OnClick", function(_, button)
    if button == "RightButton" then
      if IsShiftKeyDown() then
        ToggleMinimapIcon()
      elseif _G.ForeverAurasAPI and type(_G.ForeverAurasAPI.OpenConfig) == "function" then
        _G.ForeverAurasAPI:OpenConfig()
      end
    else
      NS.UI.Toggle()
    end
  end)
  btn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("|cff4cc9f0ForeverHuDBuilder|r")
    GameTooltip:AddLine("|cffffffffLeft-Click:|r Open / Close HUD Form Designer", 0.85, 0.85, 0.85)
    GameTooltip:AddLine("|cffffffffRight-Click:|r Open ForeverAuras", 0.85, 0.85, 0.85)
    GameTooltip:AddLine("|cffffffffShift + Right-Click:|r Hide Minimap Button", 0.70, 0.70, 0.70)
    GameTooltip:Show()
  end)
  btn:SetScript("OnLeave", function() GameTooltip:Hide() end)

  UpdateStandaloneMinimapPos(btn, db.minimap.minimapPos or 210)
  btn:SetShown(not db.minimap.hide)
  standaloneMinimapBtn = btn
end

-- Event bootstrap
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
local specEvents = {
  "PLAYER_TALENT_UPDATE",
  "ACTIVE_TALENT_GROUP_CHANGED",
  "ACTIVE_COMBAT_CONFIG_CHANGED",
  "TRAIT_CONFIG_UPDATED",
  "PLAYER_SPECIALIZATION_CHANGED",
}
loader:SetScript("OnEvent", function(self, event, addonName)
  if event == "ADDON_LOADED" then
    if addonName ~= ADDON_NAME then return end
    EnsureDB()
    SetupMinimapAndCompartment()
    for _, ev in ipairs(specEvents) do
      pcall(self.RegisterEvent, self, ev)
    end
    print("|cff4cc9f0ForeverHuDBuilder|r loaded. Click the minimap icon or type |cffffff00/fhud|r to open.")
    self:UnregisterEvent("ADDON_LOADED")
    return
  end
  -- Refresh UI when player switches spec/talents in Auto preview mode
  if ForeverHuDBuilderFrame and ForeverHuDBuilderFrame:IsShown() then
    local cfg = NS.GetCurrentConfig()
    if cfg and (cfg.previewSpec == nil or cfg.previewSpec == "auto") then
      NS.UI.Refresh()
    end
  end
end)

-- Slash commands
SLASH_FOREVERHUDBUILDER1 = "/fhud"
SLASH_FOREVERHUDBUILDER2 = "/foreverhud"
SLASH_FOREVERHUDBUILDER3 = "/foreverhudbuilder"
SlashCmdList["FOREVERHUDBUILDER"] = function(msg)
  local cmd = NS.Trim(msg or ""):lower()
  if cmd == "reset" then
    NS.ResetCurrentConfig(false)
    print("|cff4cc9f0ForeverHuDBuilder:|r Restored default HUD form layout.")
    if ForeverHuDBuilderFrame and ForeverHuDBuilderFrame:IsShown() then
      NS.UI.Refresh()
    end
    return
  elseif cmd == "minimap" then
    ToggleMinimapIcon()
    return
  end
  NS.UI.Toggle()
end

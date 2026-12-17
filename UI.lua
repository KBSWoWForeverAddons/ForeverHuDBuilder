local ADDON_NAME, NS = ...

local UI = {}
NS.UI = UI

local mainFrame
local exportPopup
local dropdownMenu
local selectedMode = "global" -- "ability", "alert", "ring", "global"
local selectedKey = nil

-- Pure texture dark panel styling (no BackdropTemplate dependency)
local function StylePanel(frame, bgR, bgG, bgB, bgA, bdR, bdG, bdB, bdA)
  local bg = frame:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(frame)
  bg:SetColorTexture(bgR or 0.08, bgG or 0.09, bgB or 0.12, bgA or 0.96)
  frame._bg = bg

  local br, bgc, bb, ba = bdR or 0.28, bdG or 0.32, bdB or 0.40, bdA or 1
  local top = frame:CreateTexture(nil, "BORDER")
  top:SetHeight(1)
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  top:SetColorTexture(br, bgc, bb, ba)

  local bot = frame:CreateTexture(nil, "BORDER")
  bot:SetHeight(1)
  bot:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  bot:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  bot:SetColorTexture(br, bgc, bb, ba)

  local left = frame:CreateTexture(nil, "BORDER")
  left:SetWidth(1)
  left:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  left:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  left:SetColorTexture(br, bgc, bb, ba)

  local right = frame:CreateTexture(nil, "BORDER")
  right:SetWidth(1)
  right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  right:SetColorTexture(br, bgc, bb, ba)

  frame._borders = { top, bot, left, right }
end

local function SetBorderColor(frame, r, g, b, a)
  if not frame or not frame._borders then return end
  for _, tex in ipairs(frame._borders) do
    tex:SetColorTexture(r, g, b, a or 1)
  end
end

local function CreateStyledButton(parent, width, height, text, r, g, b)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(width, height)
  local baseR, baseG, baseB = r or 0.18, g or 0.22, b or 0.30
  StylePanel(btn, baseR, baseG, baseB, 0.95, 0.38, 0.44, 0.56, 1)

  local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("CENTER", 0, 0)
  fs:SetText(text or "")
  btn._label = fs

  btn:SetScript("OnEnter", function(self)
    self._bg:SetColorTexture(math.min(baseR + 0.10, 1), math.min(baseG + 0.10, 1), math.min(baseB + 0.12, 1), 1)
    SetBorderColor(self, 0.72, 0.80, 0.96, 1)
  end)
  btn:SetScript("OnLeave", function(self)
    self._bg:SetColorTexture(baseR, baseG, baseB, 0.95)
    SetBorderColor(self, 0.38, 0.44, 0.56, 1)
  end)
  return btn
end

local function CreateEditBox(parent, width, height, placeholder)
  local eb = CreateFrame("EditBox", nil, parent)
  eb:SetSize(width, height)
  eb:SetAutoFocus(false)
  eb:SetFontObject(ChatFontNormal)
  eb:SetTextInsets(6, 6, 2, 2)
  StylePanel(eb, 0.04, 0.05, 0.07, 1, 0.30, 0.34, 0.42, 1)

  if placeholder then
    local ph = eb:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    ph:SetPoint("LEFT", eb, "LEFT", 7, 0)
    ph:SetText(placeholder)
    eb._placeholder = ph
    eb:SetScript("OnTextChanged", function(self)
      if self._placeholder then
        self._placeholder:SetShown((self:GetText() or "") == "")
      end
      if self._onChanged then self._onChanged(self) end
    end)
  else
    eb:SetScript("OnTextChanged", function(self)
      if self._onChanged then self._onChanged(self) end
    end)
  end

  eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  eb:SetScript("OnEditFocusGained", function(self) SetBorderColor(self, 0.30, 0.70, 1.0, 1) end)
  eb:SetScript("OnEditFocusLost", function(self) SetBorderColor(self, 0.30, 0.34, 0.42, 1) end)
  return eb
end

local function CreateCheckBox(parent, label, onClick)
  local cb = CreateFrame("Button", nil, parent)
  cb:SetSize(18, 18)
  StylePanel(cb, 0.05, 0.06, 0.09, 1, 0.40, 0.46, 0.56, 1)

  local checkTex = cb:CreateTexture(nil, "OVERLAY")
  checkTex:SetPoint("TOPLEFT", 3, -3)
  checkTex:SetPoint("BOTTOMRIGHT", -3, 3)
  checkTex:SetColorTexture(0.28, 0.80, 0.98, 1)
  checkTex:Hide()
  cb._checkTex = checkTex
  cb._checked = false

  function cb:SetChecked(val)
    self._checked = val and true or false
    self._checkTex:SetShown(self._checked)
    if self._checked then
      SetBorderColor(self, 0.32, 0.82, 1.0, 1)
    else
      SetBorderColor(self, 0.40, 0.46, 0.56, 1)
    end
  end
  function cb:GetChecked()
    return self._checked
  end

  local fs = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  fs:SetPoint("LEFT", cb, "RIGHT", 6, 0)
  fs:SetText(label or "")
  cb._label = fs

  cb:SetHitRectInsets(0, -180, -2, -2)
  cb:SetScript("OnClick", function(self)
    self:SetChecked(not self:GetChecked())
    if onClick then onClick(self:GetChecked()) end
  end)
  return cb
end

-- Resolve dragged spell from Spellbook / Action Bar across Classic & Modern APIs
local function ResolveCursorSpell()
  local kind, a, b, c = GetCursorInfo()
  if kind == "spell" then
    local spellId = c
    if not spellId and a then
      if C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
        local bookBank = (b == "pet") and Enum.SpellBookSpellBank.Pet or Enum.SpellBookSpellBank.Player
        local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, a, bookBank)
        if ok and info then
          spellId = info.spellID or info.actionID
        end
      elseif GetSpellBookItemInfo then
        local ok, _, id = pcall(GetSpellBookItemInfo, a, b or "spell")
        if ok then spellId = id end
      end
    end
    if spellId then
      local name, icon, resolvedId = NS.GetSpellInfoSafe(spellId)
      ClearCursor()
      return name or tostring(spellId), icon, resolvedId or spellId
    end
  end
  return nil, nil, nil
end

-- Cross-version ColorPickerFrame helper
local function OpenColorPicker(r, g, b, onChanged)
  if not ColorPickerFrame then return end
  if ColorPickerFrame.SetupColorPickerAndShow then
    ColorPickerFrame:SetupColorPickerAndShow({
      r = r or 1,
      g = g or 1,
      b = b or 1,
      hasOpacity = false,
      swatchFunc = function()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        onChanged(nr, ng, nb)
      end,
      cancelFunc = function(prev)
        if prev then
          onChanged(prev.r, prev.g, prev.b)
        end
      end,
    })
  else
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame.previousValues = { r or 1, g or 1, b or 1 }
    ColorPickerFrame.func = function()
      local nr, ng, nb = ColorPickerFrame:GetColorRGB()
      onChanged(nr, ng, nb)
    end
    ColorPickerFrame.cancelFunc = function(prev)
      if prev then
        onChanged(prev[1], prev[2], prev[3])
      end
    end
    ColorPickerFrame:SetColorRGB(r or 1, g or 1, b or 1)
    ColorPickerFrame:Hide()
    ColorPickerFrame:Show()
  end
end

-- Simple lightweight dropdown menu (zero UIDropDownMenu taint)
local function ShowMenu(anchor, items)
  if not dropdownMenu then
    dropdownMenu = CreateFrame("Frame", "ForeverHuDBuilderMenu", UIParent)
    dropdownMenu:SetFrameStrata("TOOLTIP")
    StylePanel(dropdownMenu, 0.06, 0.07, 0.10, 0.98, 0.45, 0.55, 0.72, 1)
    dropdownMenu._buttons = {}
    dropdownMenu:EnableMouse(true)
  end

  if dropdownMenu:IsShown() and dropdownMenu._anchor == anchor then
    dropdownMenu:Hide()
    return
  end
  dropdownMenu._anchor = anchor

  for _, b in ipairs(dropdownMenu._buttons) do
    b:Hide()
  end

  local rowH = 22
  local width = 160
  for i, item in ipairs(items) do
    local b = dropdownMenu._buttons[i]
    if not b then
      b = CreateFrame("Button", nil, dropdownMenu)
      b:SetHeight(rowH)
      local hl = b:CreateTexture(nil, "HIGHLIGHT")
      hl:SetAllPoints(b)
      hl:SetColorTexture(0.24, 0.42, 0.68, 0.45)
      local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      fs:SetPoint("LEFT", 8, 0)
      fs:SetJustifyH("LEFT")
      b._text = fs
      dropdownMenu._buttons[i] = b
    end
    b:SetWidth(width - 4)
    b:SetPoint("TOPLEFT", dropdownMenu, "TOPLEFT", 2, -2 - (i - 1) * rowH)
    b._text:SetText(item.label)
    b:SetScript("OnClick", function()
      dropdownMenu:Hide()
      if item.onSelect then item.onSelect() end
    end)
    b:Show()
  end

  dropdownMenu:SetSize(width, #items * rowH + 4)
  dropdownMenu:ClearAllPoints()
  dropdownMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  dropdownMenu:Show()
end

-- Copy Import String popup window
function UI.ShowExportPopup(importString, childCount, headerNote)
  if not exportPopup then
    exportPopup = CreateFrame("Frame", "ForeverHuDBuilderExportPopup", UIParent)
    exportPopup:SetSize(560, 320)
    exportPopup:SetPoint("CENTER")
    exportPopup:SetFrameStrata("DIALOG")
    exportPopup:SetMovable(true)
    exportPopup:EnableMouse(true)
    exportPopup:RegisterForDrag("LeftButton")
    exportPopup:SetScript("OnDragStart", exportPopup.StartMoving)
    exportPopup:SetScript("OnDragStop", exportPopup.StopMovingOrSizing)
    StylePanel(exportPopup, 0.06, 0.07, 0.10, 0.98, 0.45, 0.65, 0.90, 1)
    tinsert(UISpecialFrames, "ForeverHuDBuilderExportPopup")

    local title = exportPopup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("ForeverAuras Import String")
    exportPopup._title = title

    local sub = exportPopup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 14, -34)
    sub:SetText("Press Ctrl+C to copy, then paste into ForeverAuras (/fa -> Import).")
    exportPopup._sub = sub

    local closeBtn = CreateStyledButton(exportPopup, 24, 22, "X", 0.45, 0.14, 0.16)
    closeBtn:SetPoint("TOPRIGHT", -10, -10)
    closeBtn:SetScript("OnClick", function() exportPopup:Hide() end)

    local scrollBg = CreateFrame("Frame", nil, exportPopup)
    scrollBg:SetPoint("TOPLEFT", 14, -56)
    scrollBg:SetPoint("BOTTOMRIGHT", -14, 46)
    StylePanel(scrollBg, 0.03, 0.04, 0.06, 1, 0.25, 0.30, 0.38, 1)

    local sf = CreateFrame("ScrollFrame", "ForeverHuDBuilderExportScroll", scrollBg, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -26, 6)

    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(495)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function() exportPopup:Hide() end)
    sf:SetScrollChild(eb)
    exportPopup._editBox = eb

    local selectBtn = CreateStyledButton(exportPopup, 120, 26, "Select All", 0.18, 0.32, 0.50)
    selectBtn:SetPoint("BOTTOMLEFT", 14, 12)
    selectBtn:SetScript("OnClick", function()
      eb:SetFocus()
      eb:HighlightText()
    end)

    local doneBtn = CreateStyledButton(exportPopup, 100, 26, "Close", 0.22, 0.24, 0.30)
    doneBtn:SetPoint("BOTTOMRIGHT", -14, 12)
    doneBtn:SetScript("OnClick", function() exportPopup:Hide() end)
  end

  local info = headerNote or string.format(
    "Ready (%d auras, %d chars). Press Ctrl+C to copy, then paste in /fa -> Import.",
    childCount or 0,
    #(importString or "")
  )
  exportPopup._sub:SetText(info)
  exportPopup._editBox:SetText(importString or "")
  exportPopup:Show()
  exportPopup._editBox:SetFocus()
  exportPopup._editBox:HighlightText()
end

function UI.SetStatus(msg, r, g, b)
  if mainFrame and mainFrame._statusText then
    mainFrame._statusText:SetTextColor(r or 0.75, g or 0.85, b or 0.95)
    mainFrame._statusText:SetText(msg or "")
  end
end

local function GetConfig()
  return NS.GetCurrentConfig()
end

local function CountSummary(cfg)
  local ab, al, rg = 0, 0, 0
  for _, s in ipairs(NS.Templates.ABILITY_SLOTS) do
    local c = cfg.abilities[s.key]
    if c and NS.Trim(c.spellInput or "") ~= "" then ab = ab + 1 end
  end
  for _, s in ipairs(NS.Templates.ALERT_SLOTS) do
    local c = cfg.alerts[s.key]
    if c and NS.Trim(c.buffsInput or "") ~= "" then al = al + 1 end
  end
  for _, e in ipairs(cfg.ringEntries or {}) do
    if NS.Trim(e.spellInput or "") ~= "" then rg = rg + 1 end
  end
  return ab, al, rg
end

-- Refresh all visual preview widgets and inspector panel
function UI.Refresh()
  if not mainFrame then return end
  local cfg = GetConfig()

  -- Top bar fields
  if mainFrame._hudNameEdit:GetText() ~= (cfg.hudName or "") then
    mainFrame._hudNameEdit:SetText(cfg.hudName or "")
  end
  local classLabel = cfg.classToken or "ANY"
  for _, c in ipairs(NS.Templates.CLASSES) do
    if c.token == cfg.classToken then classLabel = c.label; break end
  end
  mainFrame._classBtn._label:SetText("Class: " .. classLabel)

  -- Preview ability slots
  for _, slotDef in ipairs(NS.Templates.ABILITY_SLOTS) do
    local btn = mainFrame._abilityBtns[slotDef.key]
    local sc = cfg.abilities[slotDef.key]
    local raw = sc and NS.Trim(sc.spellInput or "") or ""
    if raw ~= "" then
      local name, icon = NS.GetSpellInfoSafe(tonumber(raw) or raw)
      btn._icon:SetTexture(icon or 134400)
      btn._icon:SetAlpha(1)
      btn._plus:SetText("")
      btn._sub:SetText((name or raw):sub(1, 7))
      if sc.readyGlow then
        SetBorderColor(btn, 1.0, 0.82, 0.20, 1)
      elseif sc.rangeCheck then
        SetBorderColor(btn, 0.20, 0.55, 1.0, 1)
      else
        SetBorderColor(btn, 0.55, 0.65, 0.80, 1)
      end
    else
      btn._icon:SetTexture(nil)
      btn._plus:SetText("+")
      btn._sub:SetText("")
      SetBorderColor(btn, 0.28, 0.32, 0.40, 1)
    end
    if selectedMode == "ability" and selectedKey == slotDef.key then
      SetBorderColor(btn, 0.30, 0.90, 1.0, 1)
    end
  end

  -- Preview right-side alert slots
  for idx, slotDef in ipairs(NS.Templates.ALERT_SLOTS) do
    local btn = mainFrame._alertBtns[slotDef.key]
    local ac = cfg.alerts[slotDef.key]
    local buffs = NS.SplitCSV(ac and ac.buffsInput or "")
    if #buffs > 0 then
      local name, icon = NS.GetSpellInfoSafe(tonumber(buffs[1]) or buffs[1])
      btn._icon:SetTexture(icon or 134400)
      btn._icon:SetAlpha(1)
      btn._plus:SetText("")
      btn._sub:SetText(#buffs > 1 and ("+" .. (#buffs - 1)) or "")
      SetBorderColor(btn, 1.0, 0.78, 0.18, 1)
    else
      btn._icon:SetTexture(nil)
      btn._plus:SetText("Buff " .. idx)
      btn._sub:SetText("")
      SetBorderColor(btn, 0.36, 0.32, 0.24, 1)
    end
    if selectedMode == "alert" and selectedKey == slotDef.key then
      SetBorderColor(btn, 0.30, 0.90, 1.0, 1)
    end
  end

  -- Preview center ring button
  local ringBtn = mainFrame._ringBtn
  local ringEntries = cfg.ringEntries or {}
  local ringCount = 0
  local firstRingIcon, firstRingCol = nil, nil
  for _, e in ipairs(ringEntries) do
    local raw = NS.Trim(e.spellInput or "")
    if raw ~= "" then
      ringCount = ringCount + 1
      if not firstRingIcon then
        local _, ic = NS.GetSpellInfoSafe(tonumber(raw) or raw)
        firstRingIcon = ic or 134400
        firstRingCol = e.color
      end
    end
  end
  if ringCount > 0 then
    ringBtn._icon:SetTexture(firstRingIcon)
    ringBtn._icon:SetAlpha(1)
    ringBtn._plus:SetText("")
    ringBtn._sub:SetText("Ring (" .. ringCount .. ")")
    local rc = firstRingCol or { 0.05, 0.87, 1.0, 1 }
    SetBorderColor(ringBtn, rc[1], rc[2], rc[3], 1)
  else
    ringBtn._icon:SetTexture(nil)
    ringBtn._plus:SetText("Center\nRing")
    ringBtn._sub:SetText("0 buffs")
    SetBorderColor(ringBtn, 0.28, 0.36, 0.44, 1)
  end
  if selectedMode == "ring" then
    SetBorderColor(ringBtn, 0.30, 0.90, 1.0, 1)
  end

  -- Preview resource bar
  local barBtn = mainFrame._barBtn
  local bc = cfg.barColor or { 0, 0.75, 1, 1 }
  if cfg.showResourceBar then
    barBtn._fill:SetColorTexture(bc[1], bc[2], bc[3], 0.85)
    barBtn._leftText:SetText(cfg.barTextMode == "value" and "100" or "100%")
  else
    barBtn._fill:SetColorTexture(0.15, 0.15, 0.18, 0.5)
    barBtn._leftText:SetText("(Resource Bar Hidden)")
  end
  if cfg.showHealthText then
    barBtn._rightText:SetText("|cff24ff003600 \226\128\162 100%|r")
  else
    barBtn._rightText:SetText("")
  end
  if selectedMode == "global" then
    SetBorderColor(barBtn, 0.30, 0.90, 1.0, 1)
  else
    SetBorderColor(barBtn, 0.45, 0.48, 0.54, 1)
  end

  -- Inspector visibility & contents
  mainFrame._panelAbility:SetShown(selectedMode == "ability")
  mainFrame._panelAlert:SetShown(selectedMode == "alert")
  mainFrame._panelRing:SetShown(selectedMode == "ring")
  mainFrame._panelGlobal:SetShown(selectedMode == "global")

  if selectedMode == "ability" and selectedKey then
    UI._RefreshAbilityPanel(cfg, selectedKey)
  elseif selectedMode == "alert" and selectedKey then
    UI._RefreshAlertPanel(cfg, selectedKey)
  elseif selectedMode == "ring" then
    UI._RefreshRingPanel(cfg)
  else
    UI._RefreshGlobalPanel(cfg)
  end

  local ab, al, rg = CountSummary(cfg)
  UI.SetStatus(
    string.format("Configured: %d / %d abilities, %d / %d right-side buff alerts, %d ring buffs",
      ab, #NS.Templates.ABILITY_SLOTS, al, #NS.Templates.ALERT_SLOTS, rg),
    0.72, 0.84, 0.96
  )
end

function UI._RefreshAbilityPanel(cfg, key)
  local p = mainFrame._panelAbility
  local sc = cfg.abilities[key]
  local slotLabel = key
  for _, d in ipairs(NS.Templates.ABILITY_SLOTS) do
    if d.key == key then slotLabel = d.label; break end
  end
  p._title:SetText("Ability Slot: " .. slotLabel)

  p._suppress = true
  local desiredSpell = sc.spellInput or ""
  if p._spellEdit:GetText() ~= desiredSpell then
    p._spellEdit:SetText(desiredSpell)
  end
  p._cbDim:SetChecked(sc.dimOnCooldown ~= false)
  p._cbGlow:SetChecked(sc.readyGlow and true or false)
  p._cbRange:SetChecked(sc.rangeCheck and true or false)
  p._cbCombat:SetChecked(sc.combatOnly and true or false)
  p._cbExact:SetChecked(sc.useExactSpellId and true or false)
  p._suppress = false

  local raw = NS.Trim(sc.spellInput or "")
  if raw ~= "" then
    local name, icon, sid = NS.GetSpellInfoSafe(tonumber(raw) or raw)
    p._previewIcon:SetTexture(icon or 134400)
    if name then
      p._previewText:SetText(string.format("|cff66ff88Resolved:|r %s (ID: %s)", name, tostring(sid or "?")))
    else
      p._previewText:SetText("|cffffcc44Custom / Unresolved:|r " .. raw .. " (will still export as entered)")
    end
  else
    p._previewIcon:SetTexture(134400)
    p._previewText:SetText("|cff888888Blank slot (omitted on export). Type a spell name/ID or drag a spell onto the slot.|r")
  end
end

function UI._RefreshAlertPanel(cfg, key)
  local p = mainFrame._panelAlert
  local ac = cfg.alerts[key]
  local slotLabel = key
  for _, d in ipairs(NS.Templates.ALERT_SLOTS) do
    if d.key == key then slotLabel = d.label; break end
  end
  p._title:SetText("Right-Side Alert: " .. slotLabel)

  p._suppress = true
  local desiredLabel = ac.label or ""
  if p._labelEdit:GetText() ~= desiredLabel then
    p._labelEdit:SetText(desiredLabel)
  end
  local desiredBuffs = ac.buffsInput or ""
  if p._buffsEdit:GetText() ~= desiredBuffs then
    p._buffsEdit:SetText(desiredBuffs)
  end
  local desiredWarn = tostring(ac.warnSeconds or 0)
  if p._warnEdit:GetText() ~= desiredWarn then
    p._warnEdit:SetText(desiredWarn)
  end
  p._cbGlow:SetChecked(ac.glow ~= false)
  p._cbCombat:SetChecked(ac.combatOnly and true or false)
  p._suppress = false
end

function UI._RefreshRingPanel(cfg)
  local p = mainFrame._panelRing
  local entries = cfg.ringEntries or {}
  for i = 1, 6 do
    local row = p._rows[i]
    local e = entries[i]
    if e then
      local raw = NS.Trim(e.spellInput or "")
      local name, icon = NS.GetSpellInfoSafe(tonumber(raw) or raw)
      row._icon:SetTexture(icon or 134400)
      row._name:SetText(tostring(name or raw or ""))
      local c = e.color or { 0.05, 0.87, 1, 1 }
      row._swatch._bg:SetColorTexture(c[1], c[2], c[3], 1)
      row:Show()
    else
      row:Hide()
    end
  end
  p._emptyNote:SetShown(#entries == 0)
end

function UI._RefreshGlobalPanel(cfg)
  local p = mainFrame._panelGlobal
  local powerName = "Mana"
  for _, pt in ipairs(NS.Templates.POWER_TYPES) do
    if pt.id == cfg.powerType then powerName = pt.name; break end
  end
  p._powerBtn._label:SetText("Resource: " .. powerName)
  local bc = cfg.barColor or { 0, 0.75, 1, 1 }
  p._colorSwatch._bg:SetColorTexture(bc[1], bc[2], bc[3], 1)
  p._textModeBtn._label:SetText("Bar Text: " .. (cfg.barTextMode == "value" and "Raw Value" or "Percent %"))
  p._scaleText:SetText(string.format("HUD Scale: %.2f", cfg.scale or 0.7))

  p._cbShowBar:SetChecked(cfg.showResourceBar ~= false)
  p._cbShowHP:SetChecked(cfg.showHealthText ~= false)
  p._cbOOC:SetChecked(cfg.alwaysShowOOC ~= false)
  p._cbMount:SetChecked(cfg.hideWhileMounted and true or false)
end

local function SelectInspector(mode, key)
  selectedMode = mode
  selectedKey = key
  if dropdownMenu then dropdownMenu:Hide() end
  UI.Refresh()
end

-- Create the full interactive HUD Builder window
function UI.CreateMainFrame()
  if mainFrame then return mainFrame end

  local f = CreateFrame("Frame", "ForeverHuDBuilderFrame", UIParent)
  f:SetSize(660, 600)
  f:SetPoint("CENTER", 0, 20)
  f:SetFrameStrata("HIGH")
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  StylePanel(f, 0.07, 0.08, 0.11, 0.97, 0.34, 0.42, 0.56, 1)
  tinsert(UISpecialFrames, "ForeverHuDBuilderFrame")
  mainFrame = f

  -- Header Bar
  local header = CreateFrame("Frame", nil, f)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(34)
  StylePanel(header, 0.10, 0.13, 0.19, 1, 0.24, 0.30, 0.42, 1)

  local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("LEFT", 12, 0)
  title:SetText("|cff4cc9f0ForeverHuDBuilder|r  |cff9aa8bc— ForeverAuras 1.4.71 Template Builder|r")

  local closeBtn = CreateStyledButton(header, 24, 22, "X", 0.45, 0.14, 0.16)
  closeBtn:SetPoint("RIGHT", -6, 0)
  closeBtn:SetScript("OnClick", function() f:Hide() end)

  -- Top Controls Row (HUD Name, Class, Presets)
  local nameLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  nameLbl:SetPoint("TOPLEFT", 16, -46)
  nameLbl:SetText("HUD Name:")

  local hudNameEdit = CreateEditBox(f, 200, 24, "e.g. Mage HUD, Warrior HUD...")
  hudNameEdit:SetPoint("LEFT", nameLbl, "RIGHT", 8, 0)
  hudNameEdit._onChanged = function(self)
    GetConfig().hudName = self:GetText() or ""
  end
  f._hudNameEdit = hudNameEdit

  local classBtn = CreateStyledButton(f, 130, 24, "Class: Any", 0.15, 0.20, 0.28)
  classBtn:SetPoint("LEFT", hudNameEdit, "RIGHT", 10, 0)
  classBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, c in ipairs(NS.Templates.CLASSES) do
      table.insert(items, {
        label = c.label,
        onSelect = function()
          GetConfig().classToken = c.token
          UI.Refresh()
        end,
      })
    end
    ShowMenu(self, items)
  end)
  f._classBtn = classBtn

  local savePresetBtn = CreateStyledButton(f, 88, 24, "Save Preset", 0.16, 0.30, 0.24)
  savePresetBtn:SetPoint("LEFT", classBtn, "RIGHT", 10, 0)
  savePresetBtn:SetScript("OnClick", function()
    local ok, msg = NS.SaveCurrentPreset()
    UI.SetStatus(msg, ok and 0.4 or 1.0, ok and 0.95 or 0.4, ok and 0.55 or 0.35)
  end)

  local loadPresetBtn = CreateStyledButton(f, 92, 24, "Load Preset", 0.18, 0.24, 0.36)
  loadPresetBtn:SetPoint("LEFT", savePresetBtn, "RIGHT", 6, 0)
  loadPresetBtn:SetScript("OnClick", function(self)
    local names = NS.ListPresets()
    if #names == 0 then
      UI.SetStatus("No saved presets yet. Enter a HUD Name and click Save Preset.", 1.0, 0.80, 0.30)
      return
    end
    local items = {}
    for _, pname in ipairs(names) do
      table.insert(items, {
        label = pname,
        onSelect = function()
          NS.LoadPreset(pname)
          UI.Refresh()
          UI.SetStatus("Loaded preset: " .. pname, 0.45, 0.95, 0.60)
        end,
      })
    end
    ShowMenu(self, items)
  end)

  -- Visual HUD Preview Canvas
  local canvas = CreateFrame("Frame", nil, f)
  canvas:SetSize(628, 198)
  canvas:SetPoint("TOP", f, "TOP", 0, -78)
  StylePanel(canvas, 0.04, 0.05, 0.07, 0.98, 0.22, 0.28, 0.38, 1)

  local canvasHint = canvas:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  canvasHint:SetPoint("BOTTOM", canvas, "BOTTOM", 0, 5)
  canvasHint:SetText("Click any slot to edit  •  Drag spells from Spellbook/Action Bar onto slots  •  Blank slots are omitted on export")

  -- Helper to create a clickable + drag-drop preview slot
  local function CreatePreviewSlot(parent, width, height, x, y, onClick, onDrop)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width, height)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    StylePanel(btn, 0.10, 0.12, 0.16, 1, 0.30, 0.35, 0.44, 1)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 2, -2)
    icon:SetPoint("BOTTOMRIGHT", -2, 2)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn._icon = icon

    local plus = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    plus:SetPoint("CENTER", 0, 0)
    btn._plus = plus

    local sub = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sub:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
    btn._sub = sub

    btn:SetScript("OnClick", function()
      local spellName, _, spellId = ResolveCursorSpell()
      if spellName and onDrop then
        onDrop(spellName, spellId)
      elseif onClick then
        onClick()
      end
    end)
    btn:SetScript("OnReceiveDrag", function()
      local spellName, _, spellId = ResolveCursorSpell()
      if spellName and onDrop then
        onDrop(spellName, spellId)
      end
    end)
    return btn
  end

  -- Offset the HUD layout cleanly inside the 628px canvas
  local hudOriginX = 66

  -- 12 Core Ability Slots (two rows of 3 on each side of the center ring)
  f._abilityBtns = {}
  for _, slotDef in ipairs(NS.Templates.ABILITY_SLOTS) do
    local key = slotDef.key
    local btn = CreatePreviewSlot(
      canvas, 44, 44,
      hudOriginX + slotDef.previewX, slotDef.previewY,
      function() SelectInspector("ability", key) end,
      function(spellName, spellId)
        local sc = GetConfig().abilities[key]
        sc.spellInput = spellName
        sc.spellName = spellName
        sc.spellId = spellId
        SelectInspector("ability", key)
      end
    )
    f._abilityBtns[key] = btn
  end

  -- Center Buff Ring preview slot (centered cleanly between the 3x2 left and 3x2 right grids)
  f._ringBtn = CreatePreviewSlot(
    canvas, 64, 64,
    hudOriginX + 184, 32,
    function() SelectInspector("ring", nil) end,
    function(spellName, spellId)
      local entries = GetConfig().ringEntries
      local presetCol = NS.Templates.RING_COLOR_PRESETS[(#entries % #NS.Templates.RING_COLOR_PRESETS) + 1]
      table.insert(entries, {
        spellInput = spellName,
        spellName = spellName,
        spellId = spellId,
        color = { presetCol[1], presetCol[2], presetCol[3], 1 },
      })
      SelectInspector("ring", nil)
    end
  )

  -- Resource Bar + Health % preview (flush with Left Col 1 left edge and Right Col 3 right edge!)
  local barBtn = CreateFrame("Button", nil, canvas)
  barBtn:SetSize(404, 26)
  barBtn:SetPoint("TOPLEFT", canvas, "TOPLEFT", hudOriginX + 14, -128)
  StylePanel(barBtn, 0.05, 0.06, 0.08, 1, 0.45, 0.48, 0.54, 1)

  local fill = barBtn:CreateTexture(nil, "ARTWORK")
  fill:SetPoint("TOPLEFT", 2, -2)
  fill:SetPoint("BOTTOMRIGHT", -2, 2)
  fill:SetColorTexture(0, 0.75, 1, 0.85)
  barBtn._fill = fill

  local leftText = barBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  leftText:SetPoint("LEFT", barBtn, "LEFT", 10, 0)
  barBtn._leftText = leftText

  local rightText = barBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  rightText:SetPoint("RIGHT", barBtn, "RIGHT", -10, 0)
  barBtn._rightText = rightText

  barBtn:SetScript("OnClick", function() SelectInspector("global", nil) end)
  f._barBtn = barBtn

  -- 3 Right-Side Missing Buff Alert Slots
  f._alertBtns = {}
  for _, slotDef in ipairs(NS.Templates.ALERT_SLOTS) do
    local key = slotDef.key
    local btn = CreatePreviewSlot(
      canvas, 50, 50,
      hudOriginX + slotDef.previewX, slotDef.previewY,
      function() SelectInspector("alert", key) end,
      function(spellName)
        local ac = GetConfig().alerts[key]
        local cur = NS.Trim(ac.buffsInput or "")
        if cur == "" then
          ac.buffsInput = spellName
        else
          ac.buffsInput = cur .. ", " .. spellName
        end
        SelectInspector("alert", key)
      end
    )
    f._alertBtns[key] = btn
  end

  -- Quick Tab Strip to switch between Resource/Global & Center Ring
  local globalTabBtn = CreateStyledButton(f, 165, 22, "Resource Bar & Options", 0.16, 0.24, 0.34)
  globalTabBtn:SetPoint("TOPLEFT", canvas, "BOTTOMLEFT", 0, -8)
  globalTabBtn:SetScript("OnClick", function() SelectInspector("global", nil) end)

  local ringTabBtn = CreateStyledButton(f, 130, 22, "Center Buff Ring", 0.16, 0.24, 0.34)
  ringTabBtn:SetPoint("LEFT", globalTabBtn, "RIGHT", 6, 0)
  ringTabBtn:SetScript("OnClick", function() SelectInspector("ring", nil) end)

  -- Inspector Container
  local inspector = CreateFrame("Frame", nil, f)
  inspector:SetSize(628, 224)
  inspector:SetPoint("TOP", canvas, "BOTTOM", 0, -34)
  StylePanel(inspector, 0.09, 0.10, 0.14, 0.96, 0.25, 0.30, 0.40, 1)

  --------------------------------------------------------------------
  -- Inspector 1: Ability Slot Panel
  --------------------------------------------------------------------
  local pAb = CreateFrame("Frame", nil, inspector)
  pAb:SetAllPoints(inspector)
  f._panelAbility = pAb

  pAb._title = pAb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  pAb._title:SetPoint("TOPLEFT", 14, -12)

  local clearAbBtn = CreateStyledButton(pAb, 84, 22, "Clear Slot", 0.42, 0.16, 0.18)
  clearAbBtn:SetPoint("TOPRIGHT", -12, -10)
  clearAbBtn:SetScript("OnClick", function()
    if not selectedKey then return end
    local sc = GetConfig().abilities[selectedKey]
    sc.spellInput = ""
    sc.spellName = ""
    sc.spellId = nil
    sc.readyGlow = false
    sc.rangeCheck = false
    sc.dimOnCooldown = true
    sc.combatOnly = false
    sc.useExactSpellId = false
    UI.Refresh()
  end)

  local spellLbl = pAb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  spellLbl:SetPoint("TOPLEFT", 14, -44)
  spellLbl:SetText("Spell Name or ID:")

  local spellEdit = CreateEditBox(pAb, 250, 24, "Type Spell Name/ID or drag spell onto slot...")
  spellEdit:SetPoint("LEFT", spellLbl, "RIGHT", 8, 0)
  spellEdit._onChanged = function(self)
    if pAb._suppress or not selectedKey then return end
    local sc = GetConfig().abilities[selectedKey]
    sc.spellInput = self:GetText() or ""
    local name, _, sid = NS.GetSpellInfoSafe(tonumber(sc.spellInput) or sc.spellInput)
    sc.spellName = name or sc.spellInput
    sc.spellId = sid
    UI.Refresh()
  end
  pAb._spellEdit = spellEdit

  local previewIcon = pAb:CreateTexture(nil, "ARTWORK")
  previewIcon:SetSize(28, 28)
  previewIcon:SetPoint("TOPLEFT", 14, -76)
  previewIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pAb._previewIcon = previewIcon

  local previewText = pAb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  previewText:SetPoint("LEFT", previewIcon, "RIGHT", 8, 0)
  previewText:SetWidth(550)
  previewText:SetJustifyH("LEFT")
  pAb._previewText = previewText

  pAb._cbDim = CreateCheckBox(pAb, "Dim icon while on cooldown (stays visible when flying)", function(v)
    if pAb._suppress or not selectedKey then return end
    GetConfig().abilities[selectedKey].dimOnCooldown = v
    UI.Refresh()
  end)
  pAb._cbDim:SetPoint("TOPLEFT", 14, -112)

  pAb._cbGlow = CreateCheckBox(pAb, "Golden glow when usable & ready", function(v)
    if pAb._suppress or not selectedKey then return end
    GetConfig().abilities[selectedKey].readyGlow = v
    UI.Refresh()
  end)
  pAb._cbGlow:SetPoint("TOPLEFT", 14, -138)

  pAb._cbRange = CreateCheckBox(pAb, "Blue border when target is out of range", function(v)
    if pAb._suppress or not selectedKey then return end
    GetConfig().abilities[selectedKey].rangeCheck = v
    UI.Refresh()
  end)
  pAb._cbRange:SetPoint("TOPLEFT", 14, -164)

  pAb._cbCombat = CreateCheckBox(pAb, "Show only in combat", function(v)
    if pAb._suppress or not selectedKey then return end
    GetConfig().abilities[selectedKey].combatOnly = v
    UI.Refresh()
  end)
  pAb._cbCombat:SetPoint("TOPLEFT", 340, -112)

  pAb._cbExact = CreateCheckBox(pAb, "Match exact Spell ID only", function(v)
    if pAb._suppress or not selectedKey then return end
    GetConfig().abilities[selectedKey].useExactSpellId = v
    UI.Refresh()
  end)
  pAb._cbExact:SetPoint("TOPLEFT", 340, -138)

  --------------------------------------------------------------------
  -- Inspector 2: Missing Buff Alert Panel
  --------------------------------------------------------------------
  local pAl = CreateFrame("Frame", nil, inspector)
  pAl:SetAllPoints(inspector)
  f._panelAlert = pAl

  pAl._title = pAl:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  pAl._title:SetPoint("TOPLEFT", 14, -12)

  local clearAlBtn = CreateStyledButton(pAl, 84, 22, "Clear Slot", 0.42, 0.16, 0.18)
  clearAlBtn:SetPoint("TOPRIGHT", -12, -10)
  clearAlBtn:SetScript("OnClick", function()
    if not selectedKey then return end
    local ac = GetConfig().alerts[selectedKey]
    ac.label = ""
    ac.buffsInput = ""
    ac.warnSeconds = 0
    ac.glow = true
    ac.combatOnly = false
    UI.Refresh()
  end)

  local alNameLbl = pAl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  alNameLbl:SetPoint("TOPLEFT", 14, -44)
  alNameLbl:SetText("Alert Name (optional):")

  local alLabelEdit = CreateEditBox(pAl, 220, 24, "Auto-uses first buff name")
  alLabelEdit:SetPoint("LEFT", alNameLbl, "RIGHT", 8, 0)
  alLabelEdit._onChanged = function(self)
    if pAl._suppress or not selectedKey then return end
    GetConfig().alerts[selectedKey].label = self:GetText() or ""
  end
  pAl._labelEdit = alLabelEdit

  local alBuffLbl = pAl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  alBuffLbl:SetPoint("TOPLEFT", 14, -78)
  alBuffLbl:SetText("Buff Name(s) / ID(s):")

  local alBuffsEdit = CreateEditBox(pAl, 445, 24, "e.g. Arcane Intellect, Arcane Brilliance")
  alBuffsEdit:SetPoint("LEFT", alBuffLbl, "RIGHT", 8, 0)
  alBuffsEdit._onChanged = function(self)
    if pAl._suppress or not selectedKey then return end
    GetConfig().alerts[selectedKey].buffsInput = self:GetText() or ""
    UI.Refresh()
  end
  pAl._buffsEdit = alBuffsEdit

  local alWarnLbl = pAl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  alWarnLbl:SetPoint("TOPLEFT", 14, -114)
  alWarnLbl:SetText("Also warn below (seconds, 0 = missing only):")

  local alWarnEdit = CreateEditBox(pAl, 70, 24, "0")
  alWarnEdit:SetPoint("LEFT", alWarnLbl, "RIGHT", 8, 0)
  alWarnEdit._onChanged = function(self)
    if pAl._suppress or not selectedKey then return end
    GetConfig().alerts[selectedKey].warnSeconds = tonumber(self:GetText()) or 0
  end
  pAl._warnEdit = alWarnEdit

  pAl._cbGlow = CreateCheckBox(pAl, "Golden glow when buff is missing", function(v)
    if pAl._suppress or not selectedKey then return end
    GetConfig().alerts[selectedKey].glow = v
  end)
  pAl._cbGlow:SetPoint("TOPLEFT", 14, -148)

  pAl._cbCombat = CreateCheckBox(pAl, "Show only in combat", function(v)
    if pAl._suppress or not selectedKey then return end
    GetConfig().alerts[selectedKey].combatOnly = v
  end)
  pAl._cbCombat:SetPoint("TOPLEFT", 280, -148)

  local alHint = pAl:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  alHint:SetPoint("BOTTOMLEFT", 14, 12)
  alHint:SetText("Tip: Dragging multiple buffs onto this right-side alert slot appends them as comma-separated alternatives.")

  --------------------------------------------------------------------
  -- Inspector 3: Center Buff Ring Panel
  --------------------------------------------------------------------
  local pRg = CreateFrame("Frame", nil, inspector)
  pRg:SetAllPoints(inspector)
  f._panelRing = pRg

  local rgTitle = pRg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  rgTitle:SetPoint("TOPLEFT", 14, -12)
  rgTitle:SetText("Center Buff / Seal / Stance Ring (up to 6 entries)")

  local rgAddEdit = CreateEditBox(pRg, 240, 24, "Spell Name or ID to add...")
  rgAddEdit:SetPoint("TOPLEFT", 14, -36)

  local rgAddBtn = CreateStyledButton(pRg, 90, 24, "+ Add Buff", 0.16, 0.34, 0.26)
  rgAddBtn:SetPoint("LEFT", rgAddEdit, "RIGHT", 8, 0)
  rgAddBtn:SetScript("OnClick", function()
    local raw = NS.Trim(rgAddEdit:GetText() or "")
    if raw == "" then return end
    local entries = GetConfig().ringEntries
    if #entries >= 6 then
      UI.SetStatus("Maximum of 6 ring entries reached.", 1.0, 0.70, 0.30)
      return
    end
    local name, _, sid = NS.GetSpellInfoSafe(tonumber(raw) or raw)
    local presetCol = NS.Templates.RING_COLOR_PRESETS[(#entries % #NS.Templates.RING_COLOR_PRESETS) + 1]
    table.insert(entries, {
      spellInput = name or raw,
      spellName = name or raw,
      spellId = sid,
      color = { presetCol[1], presetCol[2], presetCol[3], 1 },
    })
    rgAddEdit:SetText("")
    UI.Refresh()
  end)

  local rgClearBtn = CreateStyledButton(pRg, 84, 24, "Clear All", 0.42, 0.16, 0.18)
  rgClearBtn:SetPoint("TOPRIGHT", -12, -36)
  rgClearBtn:SetScript("OnClick", function()
    GetConfig().ringEntries = {}
    UI.Refresh()
  end)

  pRg._emptyNote = pRg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  pRg._emptyNote:SetPoint("TOPLEFT", 16, -78)
  pRg._emptyNote:SetText("No ring buffs configured (center ring will be omitted on export). Type a buff above or drag a spell onto the Center Ring preview.")

  pRg._rows = {}
  for i = 1, 6 do
    local colIdx = (i <= 3) and 0 or 1
    local rowIdx = (i <= 3) and (i - 1) or (i - 4)
    local row = CreateFrame("Frame", nil, pRg)
    row:SetSize(294, 34)
    row:SetPoint("TOPLEFT", 14 + colIdx * 306, -70 - rowIdx * 42)
    StylePanel(row, 0.06, 0.07, 0.10, 1, 0.24, 0.28, 0.36, 1)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 24)
    icon:SetPoint("LEFT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row._icon = icon

    local nm = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nm:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    nm:SetWidth(165)
    nm:SetJustifyH("LEFT")
    row._name = nm

    local swatch = CreateFrame("Button", nil, row)
    swatch:SetSize(22, 22)
    swatch:SetPoint("RIGHT", -34, 0)
    StylePanel(swatch, 0.05, 0.87, 1, 1, 0.85, 0.85, 0.85, 1)
    swatch:SetScript("OnClick", function()
      local e = GetConfig().ringEntries[i]
      if not e then return end
      local c = e.color or { 0.05, 0.87, 1, 1 }
      OpenColorPicker(c[1], c[2], c[3], function(nr, ng, nb)
        e.color = { nr, ng, nb, 1 }
        UI.Refresh()
      end)
    end)
    row._swatch = swatch

    local delBtn = CreateStyledButton(row, 22, 22, "X", 0.42, 0.16, 0.18)
    delBtn:SetPoint("RIGHT", -6, 0)
    delBtn:SetScript("OnClick", function()
      table.remove(GetConfig().ringEntries, i)
      UI.Refresh()
    end)

    row:Hide()
    pRg._rows[i] = row
  end

  --------------------------------------------------------------------
  -- Inspector 4: Resource Bar & Global Options Panel
  --------------------------------------------------------------------
  local pGl = CreateFrame("Frame", nil, inspector)
  pGl:SetAllPoints(inspector)
  f._panelGlobal = pGl

  local glTitle = pGl:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  glTitle:SetPoint("TOPLEFT", 14, -12)
  glTitle:SetText("Resource Bar & Global HUD Settings")

  local powerBtn = CreateStyledButton(pGl, 155, 24, "Resource: Mana", 0.16, 0.22, 0.32)
  powerBtn:SetPoint("TOPLEFT", 14, -40)
  powerBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, pt in ipairs(NS.Templates.POWER_TYPES) do
      table.insert(items, {
        label = pt.name,
        onSelect = function()
          local cfg = GetConfig()
          cfg.powerType = pt.id
          cfg.barColor = { pt.color[1], pt.color[2], pt.color[3], 1 }
          cfg.barTextMode = pt.defaultText
          UI.Refresh()
        end,
      })
    end
    ShowMenu(self, items)
  end)
  pGl._powerBtn = powerBtn

  local colorLbl = pGl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  colorLbl:SetPoint("LEFT", powerBtn, "RIGHT", 14, 0)
  colorLbl:SetText("Bar Color:")

  local colorSwatch = CreateFrame("Button", nil, pGl)
  colorSwatch:SetSize(28, 22)
  colorSwatch:SetPoint("LEFT", colorLbl, "RIGHT", 6, 0)
  StylePanel(colorSwatch, 0, 0.75, 1, 1, 0.85, 0.85, 0.85, 1)
  colorSwatch:SetScript("OnClick", function()
    local cfg = GetConfig()
    local c = cfg.barColor or { 0, 0.75, 1, 1 }
    OpenColorPicker(c[1], c[2], c[3], function(nr, ng, nb)
      cfg.barColor = { nr, ng, nb, 1 }
      UI.Refresh()
    end)
  end)
  pGl._colorSwatch = colorSwatch

  local textModeBtn = CreateStyledButton(pGl, 145, 24, "Bar Text: Percent %", 0.16, 0.22, 0.32)
  textModeBtn:SetPoint("LEFT", colorSwatch, "RIGHT", 16, 0)
  textModeBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    cfg.barTextMode = (cfg.barTextMode == "value") and "percent" or "value"
    UI.Refresh()
  end)
  pGl._textModeBtn = textModeBtn

  -- HUD Scale controls
  local scaleText = pGl:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  scaleText:SetPoint("TOPLEFT", 14, -78)
  scaleText:SetText("HUD Scale: 0.70")
  pGl._scaleText = scaleText

  local scaleDown = CreateStyledButton(pGl, 26, 20, "-", 0.18, 0.22, 0.30)
  scaleDown:SetPoint("LEFT", scaleText, "RIGHT", 10, 0)
  scaleDown:SetScript("OnClick", function()
    local cfg = GetConfig()
    cfg.scale = math.max(0.4, math.floor(((cfg.scale or 0.7) - 0.05) * 100 + 0.5) / 100)
    UI.Refresh()
  end)

  local scaleUp = CreateStyledButton(pGl, 26, 20, "+", 0.18, 0.22, 0.30)
  scaleUp:SetPoint("LEFT", scaleDown, "RIGHT", 4, 0)
  scaleUp:SetScript("OnClick", function()
    local cfg = GetConfig()
    cfg.scale = math.min(1.4, math.floor(((cfg.scale or 0.7) + 0.05) * 100 + 0.5) / 100)
    UI.Refresh()
  end)

  pGl._cbShowBar = CreateCheckBox(pGl, "Include Resource Bar", function(v)
    GetConfig().showResourceBar = v
    UI.Refresh()
  end)
  pGl._cbShowBar:SetPoint("TOPLEFT", 14, -110)

  pGl._cbShowHP = CreateCheckBox(pGl, "Include Health % Text on Bar", function(v)
    GetConfig().showHealthText = v
    UI.Refresh()
  end)
  pGl._cbShowHP:SetPoint("TOPLEFT", 14, -138)

  pGl._cbOOC = CreateCheckBox(pGl, "Always visible out of combat (uncheck for combat-only)", function(v)
    GetConfig().alwaysShowOOC = v
    UI.Refresh()
  end)
  pGl._cbOOC:SetPoint("TOPLEFT", 260, -110)

  pGl._cbMount = CreateCheckBox(pGl, "Hide HUD while mounted / flying", function(v)
    GetConfig().hideWhileMounted = v
    UI.Refresh()
  end)
  pGl._cbMount:SetPoint("TOPLEFT", 260, -138)

  --------------------------------------------------------------------
  -- Bottom Status & Export Action Bar
  --------------------------------------------------------------------
  local statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("BOTTOMLEFT", 16, 46)
  statusText:SetWidth(628)
  statusText:SetJustifyH("LEFT")
  f._statusText = statusText

  local resetBtn = CreateStyledButton(f, 110, 28, "Reset Blank", 0.38, 0.16, 0.18)
  resetBtn:SetPoint("BOTTOMLEFT", 16, 12)
  resetBtn:SetScript("OnClick", function()
    NS.ResetCurrentConfig()
    selectedMode = "global"
    selectedKey = nil
    UI.Refresh()
    UI.SetStatus("Reset template to blank.", 0.90, 0.85, 0.45)
  end)

  local copyStrBtn = CreateStyledButton(f, 195, 28, "Generate Import String", 0.16, 0.30, 0.48)
  copyStrBtn:SetPoint("BOTTOMRIGHT", -222, 12)
  copyStrBtn:SetScript("OnClick", function()
    local str, err, count = NS.Export.BuildImportString(GetConfig())
    if not str then
      UI.SetStatus(err or "Export failed.", 1.0, 0.35, 0.35)
      return
    end
    UI.SetStatus(string.format("Generated ForeverAuras import string (%d auras, %d chars).", count or 0, #str), 0.40, 0.95, 0.55)
    UI.ShowExportPopup(str, count)
  end)

  local directBtn = CreateStyledButton(f, 198, 28, "Import Into ForeverAuras", 0.14, 0.42, 0.26)
  directBtn:SetPoint("BOTTOMRIGHT", -16, 12)
  directBtn:SetScript("OnClick", function()
    local ok, err, fallbackStr, count = NS.Export.DirectImport(GetConfig(), function(accepted, importedId)
      if accepted then
        UI.SetStatus("Imported into ForeverAuras: " .. tostring(importedId or ""), 0.35, 1.0, 0.50)
      else
        UI.SetStatus("ForeverAuras import cancelled.", 0.90, 0.80, 0.40)
      end
    end)
    if ok then
      UI.SetStatus("Opened ForeverAuras import window! Confirm inside ForeverAuras to finish.", 0.40, 0.95, 0.55)
    else
      UI.SetStatus(err or "Direct import unavailable.", 1.0, 0.45, 0.35)
      if fallbackStr then
        UI.ShowExportPopup(fallbackStr, count, (err or "Direct import unavailable.") .. " Copy the string below instead:")
      end
    end
  end)

  f:SetScript("OnHide", function()
    if dropdownMenu then dropdownMenu:Hide() end
  end)

  f:Hide()
  return f
end

function UI.Toggle()
  local f = UI.CreateMainFrame()
  if f:IsShown() then
    f:Hide()
  else
    UI.Refresh()
    f:Show()
  end
end

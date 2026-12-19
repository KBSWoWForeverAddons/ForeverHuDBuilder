local ADDON_NAME, NS = ...

local UI = {}
NS.UI = UI

local mainFrame
local exportPopup
local importPopup
local dropdownMenu
local dragGhost
local selectedWidgetId = nil
local selectedWidgetIds = {}
local undoStack = {}
local MAX_UNDO = 30
local activeAbilityVariant = 1
local lastVariantWidgetId = nil

local function PushUndo(cfg, preWidgetsSnapshot)
  cfg = cfg or (NS.GetCurrentConfig and NS.GetCurrentConfig())
  if not cfg then return end
  local snap = preWidgetsSnapshot or NS.DeepCopy(cfg.widgets or {})
  table.insert(undoStack, {
    widgets = snap,
    selectedId = selectedWidgetId,
    selectedIds = NS.DeepCopy(selectedWidgetIds),
  })
  if #undoStack > MAX_UNDO then
    table.remove(undoStack, 1)
  end
end

local function PerformUndo()
  if #undoStack == 0 then
    UI.SetStatus("Nothing to undo.", 0.90, 0.78, 0.40)
    return
  end
  local entry = table.remove(undoStack)
  local cfg = NS.GetCurrentConfig()
  cfg.widgets = entry.widgets or {}
  selectedWidgetId = entry.selectedId
  wipe(selectedWidgetIds)
  for k, v in pairs(entry.selectedIds or {}) do
    selectedWidgetIds[k] = v
  end
  UI.Refresh()
  UI.SetStatus(string.format("Undid last change (%d left in history).", #undoStack), 0.45, 0.95, 0.60)
end

local function ClearSelection()
  selectedWidgetId = nil
  wipe(selectedWidgetIds)
end

local function SelectOnly(id)
  wipe(selectedWidgetIds)
  selectedWidgetId = id
  if id then
    selectedWidgetIds[id] = true
  end
end

local function ToggleSelection(id)
  if not id then return end
  if selectedWidgetIds[id] then
    selectedWidgetIds[id] = nil
    if selectedWidgetId == id then
      selectedWidgetId = next(selectedWidgetIds)
    end
  else
    selectedWidgetIds[id] = true
    selectedWidgetId = id
  end
end

local function CountSelected()
  local n = 0
  for _ in pairs(selectedWidgetIds) do
    n = n + 1
  end
  return n
end

local function GetSelectedWidgets(cfg)
  local list = {}
  for _, w in ipairs((cfg and cfg.widgets) or {}) do
    if selectedWidgetIds[w.id] then
      table.insert(list, w)
    end
  end
  return list
end

-- Form Canvas preview scale: 704x336 px canvas == 880x420 HUD pixels (0.80 scale)
local PREVIEW_SCALE = 0.80
local CANVAS_W = math.floor(NS.Templates.FORM_HUD_WIDTH * PREVIEW_SCALE)  -- 704
local CANVAS_H = math.floor(NS.Templates.FORM_HUD_HEIGHT * PREVIEW_SCALE) -- 336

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
  fs:SetText(tostring(text or ""))
  btn._label = fs

  btn:SetScript("OnEnter", function(self)
    self._bg:SetColorTexture(math.min(baseR + 0.10, 1), math.min(baseG + 0.10, 1), math.min(baseB + 0.12, 1), 1)
    SetBorderColor(self, 0.72, 0.80, 0.96, 1)
    if self._tooltip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(self._tooltipTitle or tostring(text or ""), 0.30, 0.82, 1.0)
      GameTooltip:AddLine(self._tooltip, 0.88, 0.88, 0.88, true)
      GameTooltip:Show()
    end
  end)
  btn:SetScript("OnLeave", function(self)
    self._bg:SetColorTexture(baseR, baseG, baseB, 0.95)
    SetBorderColor(self, 0.38, 0.44, 0.56, 1)
    if self._tooltip then GameTooltip:Hide() end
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
    ph:SetText(tostring(placeholder))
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
  eb:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
    if self._onEnter then self._onEnter(self) end
  end)
  eb:SetScript("OnEditFocusGained", function(self) SetBorderColor(self, 0.30, 0.70, 1.0, 1) end)
  eb:SetScript("OnEditFocusLost", function(self)
    SetBorderColor(self, 0.30, 0.34, 0.42, 1)
    if self._onEnter then self._onEnter(self) end
  end)
  return eb
end

local function SetEditTextSafe(eb, text)
  local s = tostring(text or "")
  if eb:GetText() ~= s then
    eb:SetText(s)
  end
end

local function CreateCheckBox(parent, label, hitWidth, onClick)
  local cb = CreateFrame("Button", nil, parent)
  cb:SetSize(16, 16)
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
  fs:SetText(tostring(label or ""))
  cb._label = fs

  cb:SetHitRectInsets(0, -(hitWidth or 150), -2, -2)
  cb:SetScript("OnClick", function(self)
    self:SetChecked(not self:GetChecked())
    if onClick then onClick(self:GetChecked()) end
  end)
  cb:SetScript("OnEnter", function(self)
    if self._tooltip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:AddLine(tostring(self._tooltipTitle or label or ""), 0.30, 0.82, 1.0)
      GameTooltip:AddLine(tostring(self._tooltip), 0.88, 0.88, 0.88, true)
      GameTooltip:Show()
    end
  end)
  cb:SetScript("OnLeave", function(self)
    if self._tooltip then GameTooltip:Hide() end
  end)
  return cb
end

local function CreateColorSwatch(parent, onPick)
  local sw = CreateFrame("Button", nil, parent)
  sw:SetSize(22, 20)
  StylePanel(sw, 1, 1, 1, 1, 0.82, 0.86, 0.92, 1)
  function sw:SetSwatchColor(c)
    local col = c or { 1, 1, 1, 1 }
    self._col = col
    self._bg:SetColorTexture(col[1] or 1, col[2] or 1, col[3] or 1, 1)
  end
  sw:SetScript("OnClick", function(self)
    local c = self._col or { 1, 1, 1, 1 }
    if not ColorPickerFrame then return end
    if ColorPickerFrame.SetupColorPickerAndShow then
      ColorPickerFrame:SetupColorPickerAndShow({
        r = c[1] or 1,
        g = c[2] or 1,
        b = c[3] or 1,
        hasOpacity = false,
        swatchFunc = function()
          local nr, ng, nb = ColorPickerFrame:GetColorRGB()
          if onPick then onPick(nr, ng, nb) end
        end,
        cancelFunc = function(prev)
          if prev and onPick then onPick(prev.r, prev.g, prev.b) end
        end,
      })
    else
      ColorPickerFrame.hasOpacity = false
      ColorPickerFrame.previousValues = { c[1] or 1, c[2] or 1, c[3] or 1 }
      ColorPickerFrame.func = function()
        local nr, ng, nb = ColorPickerFrame:GetColorRGB()
        if onPick then onPick(nr, ng, nb) end
      end
      ColorPickerFrame.cancelFunc = function(prev)
        if prev and onPick then onPick(prev[1], prev[2], prev[3]) end
      end
      ColorPickerFrame:SetColorRGB(c[1] or 1, c[2] or 1, c[3] or 1)
      ColorPickerFrame:Hide()
      ColorPickerFrame:Show()
    end
  end)
  return sw
end

local GLOW_PREVIEW_KEY = "fhbGlowPreview"

local function StopGlowPreview(preview)
  if not preview then return end
  local LCG = LibStub and LibStub("LibCustomGlow-1.0", true)
  if LCG then
    if LCG.ButtonGlow_Stop then LCG.ButtonGlow_Stop(preview) end
    if LCG.PixelGlow_Stop then LCG.PixelGlow_Stop(preview, GLOW_PREVIEW_KEY) end
    if LCG.AutoCastGlow_Stop then LCG.AutoCastGlow_Stop(preview, GLOW_PREVIEW_KEY) end
    if LCG.ProcGlow_Stop then LCG.ProcGlow_Stop(preview, GLOW_PREVIEW_KEY) end
  end
  preview._lastGlowKey = nil
end

local function ApplyGlowPreview(preview, glowType, useColor, color)
  if not preview then return end
  local LCG = LibStub and LibStub("LibCustomGlow-1.0", true)
  if not LCG then return end

  local gType = glowType or "buttonOverlay"
  local col = nil
  if useColor and type(color) == "table" then
    col = { color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1 }
  end

  local key = gType .. "|" .. (col and string.format("%.3f,%.3f,%.3f", col[1], col[2], col[3]) or "default")
  if preview._lastGlowKey == key then
    return
  end

  StopGlowPreview(preview)
  preview._lastGlowKey = key

  if gType == "Pixel" and LCG.PixelGlow_Start then
    LCG.PixelGlow_Start(preview, col, 8, 0.25, 10, 2, 0, 0, false, GLOW_PREVIEW_KEY, 8)
  elseif gType == "ACShine" and LCG.AutoCastGlow_Start then
    LCG.AutoCastGlow_Start(preview, col, 8, 0.25, 1, 0, 0, GLOW_PREVIEW_KEY, 8)
  elseif gType == "Proc" and LCG.ProcGlow_Start then
    LCG.ProcGlow_Start(preview, {
      color = col,
      duration = 1,
      xOffset = 0,
      yOffset = 0,
      key = GLOW_PREVIEW_KEY,
      frameLevel = 8,
      startAnim = true,
    })
  elseif LCG.ButtonGlow_Start then
    LCG.ButtonGlow_Start(preview, col, 0.25, 8)
  end
end

local function UpdateGlowPreview(preview, glowType, useColor, color, iconTexture)
  if not preview then return end
  preview._icon:SetTexture(iconTexture or 135813)
  preview._pendingGlow = {
    glowType = glowType or "buttonOverlay",
    useColor = useColor and true or false,
    color = color,
  }
  if preview:IsVisible() then
    ApplyGlowPreview(preview, preview._pendingGlow.glowType, preview._pendingGlow.useColor, preview._pendingGlow.color)
  end
end

local function CreateGlowPreview(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(32, 32)
  StylePanel(box, 0.08, 0.10, 0.14, 1, 0.34, 0.40, 0.50, 1)

  local icon = box:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 2, -2)
  icon:SetPoint("BOTTOMRIGHT", -2, 2)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  icon:SetTexture(135813)
  box._icon = icon

  box:EnableMouse(true)
  box:SetScript("OnEnter", function(self)
    if GameTooltip then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetText("Glow Preview", 1, 0.85, 0.2)
      GameTooltip:AddLine("Live preview of the selected glow style and tint color.", 0.85, 0.9, 1, true)
      GameTooltip:Show()
    end
  end)
  box:SetScript("OnLeave", function()
    if GameTooltip then GameTooltip:Hide() end
  end)
  box:SetScript("OnHide", function(self)
    StopGlowPreview(self)
  end)
  box:SetScript("OnShow", function(self)
    if self._pendingGlow then
      ApplyGlowPreview(self, self._pendingGlow.glowType, self._pendingGlow.useColor, self._pendingGlow.color)
    end
  end)

  return box
end

-- Resolve dragged spell or bag/equipped item from cursor across Classic & Modern APIs
local function ResolveCursorDrop()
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
      return "spell", name or tostring(spellId), icon, resolvedId or spellId
    end
  elseif kind == "item" then
    local itemId = tonumber(a)
    local name, icon, resolvedId = NS.GetItemInfoSafe(itemId or b)
    ClearCursor()
    return "item", name or ("Item " .. tostring(itemId or "?")), icon, resolvedId or itemId
  end
  return nil, nil, nil, nil
end

-- Lightweight popup menu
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

  for _, b in ipairs(dropdownMenu._buttons) do b:Hide() end

  local rowH = 22
  local width = 215
  for i, item in ipairs(items) do
    local b = dropdownMenu._buttons[i]
    if not b then
      b = CreateFrame("Button", nil, dropdownMenu)
      b:SetHeight(rowH)
      b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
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
    b._text:SetText(tostring(item.label or ""))
    b:SetScript("OnClick", function(_, button)
      dropdownMenu:Hide()
      if button == "RightButton" and item.onRightClick then
        item.onRightClick()
      elseif item.onSelect then
        item.onSelect()
      end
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
  exportPopup._sub:SetText(tostring(info))
  exportPopup._editBox:SetText(tostring(importString or ""))
  exportPopup:Show()
  exportPopup._editBox:SetFocus()
  exportPopup._editBox:HighlightText()
end

function UI.ShowImportPopup()
  if not importPopup then
    importPopup = CreateFrame("Frame", "ForeverHuDBuilderImportPopup", UIParent)
    importPopup:SetSize(560, 360)
    importPopup:SetPoint("CENTER")
    importPopup:SetFrameStrata("DIALOG")
    importPopup:SetMovable(true)
    importPopup:EnableMouse(true)
    importPopup:RegisterForDrag("LeftButton")
    importPopup:SetScript("OnDragStart", importPopup.StartMoving)
    importPopup:SetScript("OnDragStop", importPopup.StopMovingOrSizing)
    StylePanel(importPopup, 0.06, 0.07, 0.10, 0.98, 0.35, 0.48, 0.65, 1)
    tinsert(UISpecialFrames, "ForeverHuDBuilderImportPopup")

    local title = importPopup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText("Import WeakAuras / ForeverAuras (!WA:2!)")

    local sub = importPopup:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 14, -36)
    sub:SetWidth(530)
    sub:SetJustifyH("LEFT")
    sub:SetText("Paste a !WA:2! export string below to load its icons, bars, rings, combo pips, and texts onto the Form.")
    importPopup._sub = sub

    local scrollBg = CreateFrame("Frame", nil, importPopup)
    scrollBg:SetPoint("TOPLEFT", 14, -62)
    scrollBg:SetPoint("BOTTOMRIGHT", -14, 48)
    StylePanel(scrollBg, 0.03, 0.04, 0.06, 1, 0.20, 0.25, 0.34, 1)

    local sf = CreateFrame("ScrollFrame", "ForeverHuDBuilderImportScroll", scrollBg, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6)
    sf:SetPoint("BOTTOMRIGHT", -26, 6)

    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetFontObject(ChatFontNormal)
    eb:SetWidth(495)
    eb:SetAutoFocus(false)
    eb:SetScript("OnEscapePressed", function() importPopup:Hide() end)
    sf:SetScrollChild(eb)
    importPopup._editBox = eb

    local loadBtn = CreateStyledButton(importPopup, 160, 26, "Load Into HUD Form", 0.16, 0.40, 0.28)
    loadBtn:SetPoint("BOTTOMLEFT", 14, 12)
    loadBtn:SetScript("OnClick", function()
      local str = eb:GetText() or ""
      local transmit, decErr = NS.Export.DecodeImportString(str)
      if not transmit then
        importPopup._sub:SetText("|cffff5555" .. tostring(decErr or "Decode failed.") .. "|r")
        return
      end
      local cfg = NS.GetCurrentConfig()
      PushUndo(cfg)
      local res, impErr = NS.Templates.ImportTransmitTable(transmit, cfg)
      if not res then
        importPopup._sub:SetText("|cffff5555" .. tostring(impErr or "Import failed.") .. "|r")
        return
      end
      ClearSelection()
      importPopup:Hide()
      UI.Refresh()
      local msg = string.format("Loaded %d control(s) from !WA:2! string.", res.imported or 0)
      if (res.skipped or 0) > 0 then
        msg = msg .. string.format(" (%d unsupported aura(s) skipped.)", res.skipped)
      end
      UI.SetStatus(msg, 0.45, 0.95, 0.60)
    end)

    local cancelBtn = CreateStyledButton(importPopup, 100, 26, "Cancel", 0.22, 0.24, 0.30)
    cancelBtn:SetPoint("BOTTOMRIGHT", -14, 12)
    cancelBtn:SetScript("OnClick", function() importPopup:Hide() end)
  end

  importPopup._sub:SetText("Paste a !WA:2! export string below to load its icons, bars, rings, combo pips, and texts onto the Form.")
  importPopup._editBox:SetText("")
  importPopup:Show()
  importPopup._editBox:SetFocus()
end

----------------------------------------------------------------------
-- Config & Coordinate Helpers
----------------------------------------------------------------------
local function GetConfig()
  return NS.GetCurrentConfig()
end

local function FindWidget(cfg, id)
  if not id then return nil, nil end
  for idx, w in ipairs(cfg.widgets or {}) do
    if w.id == id then return w, idx end
  end
  return nil, nil
end

local function SnapCoord(val, cfg)
  if cfg.snapToGrid ~= false and not IsAltKeyDown() then
    local step = tonumber(cfg.gridSize) or 6
    if step > 1 then
      return math.floor((val / step) + 0.5) * step
    end
  end
  return math.floor(val + 0.5)
end

local function ClampWidgetCoords(x, y, w, h)
  local halfFormW = NS.Templates.FORM_HUD_WIDTH / 2
  local halfFormH = NS.Templates.FORM_HUD_HEIGHT / 2
  local hw = math.min((w or 48) / 2, halfFormW - 4)
  local hh = math.min((h or 48) / 2, halfFormH - 4)
  local cx = math.max(-halfFormW + hw, math.min(halfFormW - hw, x))
  local cy = math.max(-halfFormH + hh, math.min(halfFormH - hh, y))
  return math.floor(cx + 0.5), math.floor(cy + 0.5)
end

local function CursorToFormHUDCoords(canvas)
  local cx, cy = GetCursorPosition()
  local scale = canvas:GetEffectiveScale()
  cx, cy = cx / scale, cy / scale
  local mx, my = canvas:GetCenter()
  if not mx or not my then return 0, 0, false end
  local dx = cx - mx
  local dy = cy - my
  local inside = (math.abs(dx) <= (CANVAS_W / 2)) and (math.abs(dy) <= (CANVAS_H / 2))
  return dx / PREVIEW_SCALE, dy / PREVIEW_SCALE, inside
end

local function NextWidgetId(cfg)
  local seq = tonumber(cfg.nextWidgetSeq) or #(cfg.widgets or {})
  local cand
  repeat
    seq = seq + 1
    cand = "w_" .. tostring(seq)
  until not FindWidget(cfg, cand)
  cfg.nextWidgetSeq = seq
  return cand
end

local function FindOpenPosition(cfg)
  local candidates = {
    { 0, 125 }, { -64, 125 }, { 64, 125 }, { -128, 125 }, { 128, 125 },
    { 0, -96 }, { -64, -96 }, { 64, -96 }, { -268, 66 }, { -268, 8 },
  }
  for _, pt in ipairs(candidates) do
    local taken = false
    for _, w in ipairs(cfg.widgets or {}) do
      if math.abs((w.x or 0) - pt[1]) < 28 and math.abs((w.y or 0) - pt[2]) < 28 then
        taken = true
        break
      end
    end
    if not taken then return pt[1], pt[2] end
  end
  return math.random(-120, 120), math.random(-80, 120)
end

local function AddNewWidget(widgetType, x, y, extra)
  local cfg = GetConfig()
  PushUndo(cfg)
  if x == nil or y == nil then
    x, y = FindOpenPosition(cfg)
  end
  x = SnapCoord(x, cfg)
  y = SnapCoord(y, cfg)
  extra = extra or {}
  extra.id = NextWidgetId(cfg)
  local w = NS.Templates.CreateWidget(widgetType, x, y, extra)
  w.x, w.y = ClampWidgetCoords(w.x, w.y, w.width, w.height)
  table.insert(cfg.widgets, w)
  SelectOnly(w.id)
  UI.Refresh()
  return w
end

local function ConvertWidgetTypeInPlace(cfg, widgetId, newType, extra)
  local w, idx = FindWidget(cfg, widgetId)
  if not w or not idx then return nil end
  PushUndo(cfg)
  extra = extra or {}
  extra.id = w.id
  extra.width = w.width
  extra.height = w.height
  local nw = NS.Templates.CreateWidget(newType, w.x, w.y, extra)
  cfg.widgets[idx] = nw
  SelectOnly(nw.id)
  return nw
end

local function ApplyDropToWidget(cfg, w, dropKind, name, id)
  if dropKind == "item" then
    if w.type == "ability" then
      ConvertWidgetTypeInPlace(cfg, w.id, "item", {
        slotMode = "item",
        itemInput = tostring(id or name),
        itemName = name,
        itemId = id,
      })
    elseif w.type == "item" then
      w.slotMode = "item"
      w.itemInput = tostring(id or name)
      w.itemName = name
      w.itemId = id
    end
  elseif dropKind == "spell" then
    if w.type == "item" then
      ConvertWidgetTypeInPlace(cfg, w.id, "ability", {
        spellInput = name,
        spellName = name,
        spellId = id,
      })
    elseif w.type == "ability" then
      local vIdx = (w.id == selectedWidgetId) and activeAbilityVariant or 1
      NS.Templates.SetAbilityVariant(w, vIdx, {
        spellInput = name,
        spellName  = name,
        spellId    = id,
      })
    elseif w.type == "missing_buff" or w.type == "active_aura" then
      local cur = NS.Trim(w.buffsInput or "")
      w.buffsInput = (cur == "") and name or (cur .. ", " .. name)
    elseif w.type == "ring" then
      w.entries = w.entries or {}
      if #w.entries < 6 then
        local presetCol = NS.Templates.RING_COLOR_PRESETS[(#w.entries % #NS.Templates.RING_COLOR_PRESETS) + 1]
        table.insert(w.entries, {
          spellInput = name,
          spellName = name,
          spellId = id,
          color = { presetCol[1], presetCol[2], presetCol[3], 1 },
        })
      end
    end
  end
end

function UI.SetStatus(msg, r, g, b)
  if mainFrame and mainFrame._statusText then
    mainFrame._statusText:SetTextColor(r or 0.75, g or 0.85, b or 0.95)
    mainFrame._statusText:SetText(tostring(msg or ""))
  end
end

local function LookupLabel(list, idKey, labelKey, val, fallback)
  for _, item in ipairs(list) do
    if item[idKey] == val then return item[labelKey] end
  end
  return fallback or tostring(val or "")
end

----------------------------------------------------------------------
-- Movable Form Widget Button Pool
----------------------------------------------------------------------
local function AcquireWidgetButton(canvas, index)
  canvas._pool = canvas._pool or {}
  local btn = canvas._pool[index]
  if btn then return btn end

  btn = CreateFrame("Button", nil, canvas)
  btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  StylePanel(btn, 0.11, 0.13, 0.18, 0.94, 0.32, 0.38, 0.48, 1)

  -- Bar fill layer (for bar widgets)
  local barFill = btn:CreateTexture(nil, "ARTWORK")
  barFill:SetPoint("TOPLEFT", 2, -2)
  barFill:SetPoint("BOTTOMRIGHT", -2, 2)
  barFill:Hide()
  btn._barFill = barFill

  -- Combo point pips (for combo widgets)
  btn._comboPips = {}
  for pipIdx = 1, 5 do
    local pip = btn:CreateTexture(nil, "ARTWORK")
    pip:Hide()
    btn._comboPips[pipIdx] = pip
  end

  -- Icon texture layer
  local icon = btn:CreateTexture(nil, "ARTWORK")
  icon:SetPoint("TOPLEFT", 2, -2)
  icon:SetPoint("BOTTOMRIGHT", -2, 2)
  icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  btn._icon = icon

  -- Inner center icon box (for ring widgets)
  local innerBox = CreateFrame("Frame", nil, btn)
  StylePanel(innerBox, 0.08, 0.10, 0.14, 0.95, 0.45, 0.55, 0.68, 1)
  local innerIcon = innerBox:CreateTexture(nil, "ARTWORK")
  innerIcon:SetPoint("TOPLEFT", 2, -2)
  innerIcon:SetPoint("BOTTOMRIGHT", -2, 2)
  innerIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  innerBox._icon = innerIcon
  innerBox:Hide()
  btn._innerBox = innerBox

  -- Bright selection highlight overlay (makes multi-select unmistakably visible)
  local selOverlay = btn:CreateTexture(nil, "OVERLAY")
  selOverlay:SetPoint("TOPLEFT", 1, -1)
  selOverlay:SetPoint("BOTTOMRIGHT", -1, 1)
  selOverlay:SetColorTexture(0.18, 0.88, 1.0, 0.28)
  selOverlay:Hide()
  btn._selOverlay = selOverlay

  local centerText = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  centerText:SetPoint("CENTER", 0, 0)
  btn._centerText = centerText

  local subText = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  subText:SetPoint("BOTTOM", btn, "BOTTOM", 0, 2)
  btn._subText = subText

  local badgeText = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  badgeText:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
  btn._badgeText = badgeText

  -- 8 interactive VB6 resize grab-handles (4 corners + 4 sides)
  btn._handles = {}
  local handleSpecs = {
    { pt = "TOPLEFT",     dx = -1, dy =  1 },
    { pt = "TOP",         dx =  0, dy =  1 },
    { pt = "TOPRIGHT",    dx =  1, dy =  1 },
    { pt = "LEFT",        dx = -1, dy =  0 },
    { pt = "RIGHT",       dx =  1, dy =  0 },
    { pt = "BOTTOMLEFT",  dx = -1, dy = -1 },
    { pt = "BOTTOM",      dx =  0, dy = -1 },
    { pt = "BOTTOMRIGHT", dx =  1, dy = -1 },
  }

  local function SnapEdgeToSiblingsOrGrid(val, fixedOpp, isMaxSide, otherEdges, cfg)
    local minSize = 12
    if not IsAltKeyDown() then
      -- 1) Smart snap flush to any other widget's edge within 6 HUD px
      local bestEdge, bestDist = nil, 6.1
      for _, oe in ipairs(otherEdges) do
        local dist = math.abs(val - oe)
        if dist < bestDist then
          if (isMaxSide and (oe - fixedOpp) >= minSize) or ((not isMaxSide) and (fixedOpp - oe) >= minSize) then
            bestEdge, bestDist = oe, dist
          end
        end
      end
      if bestEdge then
        return bestEdge
      end
      -- 2) Snap size to grid step if Snap to Grid is enabled
      if cfg.snapToGrid ~= false then
        local step = tonumber(cfg.gridSize) or 6
        if step > 1 then
          local rawSize = isMaxSide and (val - fixedOpp) or (fixedOpp - val)
          local snappedSize = math.max(minSize, math.floor((rawSize / step) + 0.5) * step)
          return isMaxSide and (fixedOpp + snappedSize) or (fixedOpp - snappedSize)
        end
      end
    end
    if isMaxSide then
      return math.max(fixedOpp + minSize, val)
    else
      return math.min(fixedOpp - minSize, val)
    end
  end

  for _, hs in ipairs(handleSpecs) do
    local h = CreateFrame("Button", nil, btn)
    h:SetSize(8, 8)
    h:SetPoint("CENTER", btn, hs.pt, 0, 0)
    StylePanel(h, 0.20, 0.92, 1.0, 1, 0.04, 0.08, 0.14, 1)
    h:Hide()

    h:SetScript("OnEnter", function(self)
      self._bg:SetColorTexture(1.0, 0.90, 0.25, 1)
    end)
    h:SetScript("OnLeave", function(self)
      self._bg:SetColorTexture(0.20, 0.92, 1.0, 1)
    end)

    h:SetScript("OnMouseDown", function(self, mouseBtn)
      if mouseBtn ~= "LeftButton" then return end
      local cfg = GetConfig()
      local w = FindWidget(cfg, btn._widgetId)
      if not w then return end
      self._preResizeSnap = NS.DeepCopy(cfg.widgets or {})
      self._didResize = false
      SelectOnly(w.id)

      local effScale = canvas:GetEffectiveScale()
      local startCX, startCY = GetCursorPosition()
      startCX, startCY = startCX / effScale, startCY / effScale

      local origLeft   = (w.x or 0) - (w.width or 48) / 2
      local origRight  = (w.x or 0) + (w.width or 48) / 2
      local origBottom = (w.y or 0) - (w.height or 48) / 2
      local origTop    = (w.y or 0) + (w.height or 48) / 2
      local halfFormW  = NS.Templates.FORM_HUD_WIDTH / 2
      local halfFormH  = NS.Templates.FORM_HUD_HEIGHT / 2

      -- Collect sibling edges for automatic flush alignment
      local otherX, otherY = {}, {}
      for _, ow in ipairs(cfg.widgets or {}) do
        if ow.id ~= w.id then
          local ox, oy = ow.x or 0, ow.y or 0
          local owd, oht = ow.width or 48, ow.height or 48
          table.insert(otherX, ox - owd / 2)
          table.insert(otherX, ox + owd / 2)
          table.insert(otherY, oy - oht / 2)
          table.insert(otherY, oy + oht / 2)
        end
      end

      self:SetScript("OnUpdate", function(hb)
        if not IsMouseButtonDown("LeftButton") then
          hb:SetScript("OnUpdate", nil)
          UI.Refresh()
          return
        end
        local curX, curY = GetCursorPosition()
        curX, curY = curX / effScale, curY / effScale
        local dxHud = (curX - startCX) / PREVIEW_SCALE
        local dyHud = (curY - startCY) / PREVIEW_SCALE

        local newLeft, newRight = origLeft, origRight
        local newBottom, newTop = origBottom, origTop

        if hs.dx == 1 then
          local cand = math.min(halfFormW, origRight + dxHud)
          newRight = SnapEdgeToSiblingsOrGrid(cand, origLeft, true, otherX, cfg)
        elseif hs.dx == -1 then
          local cand = math.max(-halfFormW, origLeft + dxHud)
          newLeft = SnapEdgeToSiblingsOrGrid(cand, origRight, false, otherX, cfg)
        end

        if hs.dy == 1 then
          local cand = math.min(halfFormH, origTop + dyHud)
          newTop = SnapEdgeToSiblingsOrGrid(cand, origBottom, true, otherY, cfg)
        elseif hs.dy == -1 then
          local cand = math.max(-halfFormH, origBottom + dyHud)
          newBottom = SnapEdgeToSiblingsOrGrid(cand, origTop, false, otherY, cfg)
        end

        w.width  = math.max(12, math.floor((newRight - newLeft) + 0.5))
        w.height = math.max(12, math.floor((newTop - newBottom) + 0.5))
        w.x      = math.floor(((newLeft + newRight) / 2) + 0.5)
        w.y      = math.floor(((newBottom + newTop) / 2) + 0.5)
        self._didResize = true
        if w.type == "ring" then
          w.iconSize = math.max(24, math.floor(math.min(w.width, w.height) * 0.43))
        end

        btn:SetSize(math.max(18, w.width * PREVIEW_SCALE), math.max(16, w.height * PREVIEW_SCALE))
        btn:ClearAllPoints()
        btn:SetPoint("CENTER", canvas, "CENTER", w.x * PREVIEW_SCALE, w.y * PREVIEW_SCALE)
        if w.type == "ring" and btn._innerBox then
          local isz = math.max(24, w.iconSize * PREVIEW_SCALE)
          btn._innerBox:SetSize(isz, isz)
        elseif w.type == "combo" and btn._comboPips then
          local sp = (tonumber(w.spacing) or 8) * PREVIEW_SCALE
          local pw = math.max(4, ((w.width or 152) * PREVIEW_SCALE - 4 * sp) / 5)
          local ph = math.max(4, (w.height or 24) * PREVIEW_SCALE)
          for pipIdx = 1, 5 do
            local pip = btn._comboPips[pipIdx]
            pip:SetSize(pw, ph)
            pip:ClearAllPoints()
            pip:SetPoint("CENTER", btn, "CENTER", (pipIdx - 3) * (pw + sp), 0)
          end
        end

        if mainFrame and mainFrame._coordLabel then
          mainFrame._coordLabel:SetText(string.format("Size: %d x %d  Pos: (%d, %d)", w.width, w.height, w.x, w.y))
        end
        if mainFrame and mainFrame._geomX then
          SetEditTextSafe(mainFrame._geomX, w.x)
          SetEditTextSafe(mainFrame._geomY, w.y)
          SetEditTextSafe(mainFrame._geomW, w.width)
          SetEditTextSafe(mainFrame._geomH, w.height)
        end
      end)
    end)

    h:SetScript("OnMouseUp", function(self)
      self:SetScript("OnUpdate", nil)
      if self._didResize and self._preResizeSnap then
        PushUndo(GetConfig(), self._preResizeSnap)
      end
      self._didResize = false
      self._preResizeSnap = nil
      UI.Refresh()
    end)

    table.insert(btn._handles, h)
  end

  -- Drag-to-move on the Form + Click-to-select + Spellbook drop
  btn:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    local curKind = GetCursorInfo()
    if curKind == "spell" or curKind == "item" then return end
    local cfg = GetConfig()
    local w = FindWidget(cfg, self._widgetId)
    if not w then return end

    if IsShiftKeyDown() or IsControlKeyDown() then
      ToggleSelection(w.id)
      self._dragging = false
      self._skipMouseUpSelect = true
      UI.Refresh()
      return
    end

    self._skipMouseUpSelect = false
    if not selectedWidgetIds[w.id] or CountSelected() <= 1 then
      SelectOnly(w.id)
    else
      selectedWidgetId = w.id
    end

    local startCX, startCY = GetCursorPosition()
    local effScale = canvas:GetEffectiveScale()
    startCX, startCY = startCX / effScale, startCY / effScale
    local origX, origY = w.x or 0, w.y or 0
    local preDragSnap = NS.DeepCopy(cfg.widgets or {})
    local multiOrig = nil
    if CountSelected() > 1 then
      multiOrig = {}
      for _, sw in ipairs(GetSelectedWidgets(cfg)) do
        multiOrig[sw.id] = { w = sw, x = sw.x or 0, y = sw.y or 0 }
      end
    end
    self._dragging = false

    self:SetScript("OnUpdate", function(b)
      if not IsMouseButtonDown("LeftButton") then
        b:SetScript("OnUpdate", nil)
        UI.Refresh()
        return
      end
      local curX, curY = GetCursorPosition()
      curX, curY = curX / effScale, curY / effScale
      local dx = curX - startCX
      local dy = curY - startCY
      if not b._dragging and (math.abs(dx) > 3 or math.abs(dy) > 3) then
        b._dragging = true
        PushUndo(cfg, preDragSnap)
      end
      if b._dragging then
        local newX = SnapCoord(origX + (dx / PREVIEW_SCALE), cfg)
        local newY = SnapCoord(origY + (dy / PREVIEW_SCALE), cfg)
        local clampedX, clampedY = ClampWidgetCoords(newX, newY, w.width, w.height)
        local stepX = clampedX - origX
        local stepY = clampedY - origY
        if multiOrig then
          for _, info in pairs(multiOrig) do
            info.w.x, info.w.y = ClampWidgetCoords(info.x + stepX, info.y + stepY, info.w.width, info.w.height)
          end
          if canvas._pool then
            for _, pbtn in ipairs(canvas._pool) do
              if pbtn:IsShown() and pbtn._widgetId and multiOrig[pbtn._widgetId] then
                local mw = multiOrig[pbtn._widgetId].w
                pbtn:ClearAllPoints()
                pbtn:SetPoint("CENTER", canvas, "CENTER", mw.x * PREVIEW_SCALE, mw.y * PREVIEW_SCALE)
              end
            end
          end
          if mainFrame and mainFrame._coordLabel then
            mainFrame._coordLabel:SetText(string.format("Moving %d controls (%+d, %+d)", CountSelected(), stepX, stepY))
          end
        else
          w.x, w.y = clampedX, clampedY
          b:ClearAllPoints()
          b:SetPoint("CENTER", canvas, "CENTER", w.x * PREVIEW_SCALE, w.y * PREVIEW_SCALE)
          if mainFrame and mainFrame._coordLabel then
            mainFrame._coordLabel:SetText(string.format("Moving (%d, %d)  •  Hold Alt for free pixel", w.x, w.y))
          end
          if mainFrame and mainFrame._geomX then
            SetEditTextSafe(mainFrame._geomX, w.x)
            SetEditTextSafe(mainFrame._geomY, w.y)
          end
        end
      end
    end)
  end)

  btn:SetScript("OnMouseUp", function(self, button)
    self:SetScript("OnUpdate", nil)
    if button == "LeftButton" then
      if self._skipMouseUpSelect then
        self._skipMouseUpSelect = false
        return
      end
      local dropKind, dropName, _, dropId = ResolveCursorDrop()
      local cfg = GetConfig()
      local w = FindWidget(cfg, self._widgetId)
      if w then
        if not self._dragging and CountSelected() > 1 and selectedWidgetIds[w.id] then
          -- Clicking one item in a multi-selection without dragging focuses just that item
          SelectOnly(w.id)
        elseif not selectedWidgetIds[w.id] then
          SelectOnly(w.id)
        end
        if dropKind then
          SelectOnly(w.id)
          ApplyDropToWidget(cfg, w, dropKind, dropName, dropId)
        end
      end
      self._dragging = false
      UI.Refresh()
    elseif button == "RightButton" then
      local cfg = GetConfig()
      local w = FindWidget(cfg, self._widgetId)
      if w then
        selectedWidgetId = w.id
        UI.Refresh()
        local typeTitle = LookupLabel(NS.Templates.TOOLBOX_ITEMS, "type", "label", w.type, "Control")
        ShowMenu(self, {
          {
            label = "Clone " .. typeTitle,
            onSelect = function()
              local curCfg = GetConfig()
              local curW = FindWidget(curCfg, w.id)
              if not curW then return end
              local copy = NS.DeepCopy(curW)
              copy.id = NextWidgetId(curCfg)
              copy.x, copy.y = ClampWidgetCoords((curW.x or 0) + 18, (curW.y or 0) - 18, curW.width, curW.height)
              table.insert(curCfg.widgets, copy)
              SelectOnly(copy.id)
              UI.Refresh()
            end,
          },
          {
            label = "Center Horizontally (X = 0)",
            onSelect = function()
              local curW = FindWidget(GetConfig(), w.id)
              if curW then curW.x = 0; UI.Refresh() end
            end,
          },
          {
            label = "|cffff5555Delete " .. typeTitle .. "|r",
            onSelect = function()
              local curCfg = GetConfig()
              local _, idx = FindWidget(curCfg, w.id)
              if idx then
                table.remove(curCfg.widgets, idx)
                selectedWidgetId = nil
                UI.Refresh()
              end
            end,
          },
        })
      end
    end
  end)

  btn:SetScript("OnReceiveDrag", function(self)
    local dropKind, dropName, _, dropId = ResolveCursorDrop()
    if not dropKind then return end
    local cfg = GetConfig()
    local w = FindWidget(cfg, self._widgetId)
    if w then
      SelectOnly(w.id)
      ApplyDropToWidget(cfg, w, dropKind, dropName, dropId)
      UI.Refresh()
    end
  end)

  canvas._pool[index] = btn
  return btn
end

local function RenderWidgetOnForm(btn, canvas, w, isSelected, showHandles)
  btn._widgetId = w.id
  local pw = math.max(18, (w.width or 48) * PREVIEW_SCALE)
  local ph = math.max(16, (w.height or 48) * PREVIEW_SCALE)
  btn:SetSize(pw, ph)
  btn:ClearAllPoints()
  btn:SetPoint("CENTER", canvas, "CENTER", (w.x or 0) * PREVIEW_SCALE, (w.y or 0) * PREVIEW_SCALE)

  -- Reset layers
  if btn._selOverlay then btn._selOverlay:Hide() end
  btn._barFill:Hide()
  if btn._comboPips then
    for pipIdx = 1, 5 do btn._comboPips[pipIdx]:Hide() end
  end
  btn._icon:SetTexture(nil)
  btn._innerBox:Hide()
  btn._centerText:SetText("")
  btn._subText:SetText("")
  btn._badgeText:SetText("")
  btn._bg:SetColorTexture(0.11, 0.13, 0.18, 0.92)
  btn:SetFrameLevel(canvas:GetFrameLevel() + 4)

  if w.type == "ability" then
    local cfg = GetConfig()
    local activeSpec = NS.Templates.GetEffectivePreviewSpec(cfg)
    local vCount = NS.Templates.CountAbilityVariants(w)
    local vData = nil
    local matchesPreview = true

    if isSelected then
      vData = NS.Templates.GetAbilityVariant(w, activeAbilityVariant)
      if NS.Trim(vData.spellInput or "") == "" then
        for idx = 1, 4 do
          local cand = NS.Templates.GetAbilityVariant(w, idx)
          if NS.Trim(cand.spellInput or "") ~= "" then
            vData = cand
            break
          end
        end
      end
    else
      -- Prefer exact spec match first, then shared ("any") variant
      local exactMatch, sharedMatch, firstFilled = nil, nil, nil
      for idx = 1, 4 do
        local cand = NS.Templates.GetAbilityVariant(w, idx)
        if NS.Trim(cand.spellInput or "") ~= "" then
          if not firstFilled then firstFilled = cand end
          local cSpec = cand.specId or "any"
          if activeSpec and activeSpec ~= "any" then
            if cSpec == activeSpec and not exactMatch then
              exactMatch = cand
            elseif cSpec == "any" and not sharedMatch then
              sharedMatch = cand
            end
          else
            if cSpec == "any" and not sharedMatch then
              sharedMatch = cand
            end
          end
        end
      end
      vData = exactMatch or sharedMatch or firstFilled or NS.Templates.GetAbilityVariant(w, 1)
      if activeSpec and activeSpec ~= "any" and NS.Trim(vData.spellInput or "") ~= "" then
        matchesPreview = NS.Templates.MatchesSpec(vData.specId or "any", activeSpec)
      end
    end

    local raw = NS.Trim(vData.spellInput or "")
    if raw ~= "" then
      local name, icon = NS.GetSpellInfoSafe(tonumber(raw) or raw)
      if not icon and vData.spellId then
        local fn, fic = NS.GetSpellInfoSafe(tonumber(vData.spellId))
        name = name or fn
        icon = fic
      end
      btn._icon:SetTexture(icon or 134400)
      btn._subText:SetText(tostring((name or raw):sub(1, 6)))
      if vCount > 1 then
        btn._badgeText:SetText("|cffffdd44" .. vCount .. "x|r")
      elseif vData.specId and vData.specId ~= "any" then
        btn._badgeText:SetText("|cff7bdff2" .. NS.Templates.GetSpecLabel(vData.specId, true) .. "|r")
      end
      btn:SetAlpha(matchesPreview and 1.0 or 0.35)
      if w.readyGlow then
        SetBorderColor(btn, 1.0, 0.82, 0.20, 1)
      elseif w.rangeCheck then
        local rc = w.rangeColor or { 0.2, 0.55, 1, 1 }
        SetBorderColor(btn, rc[1], rc[2], rc[3], 1)
      else
        SetBorderColor(btn, 0.52, 0.62, 0.78, 1)
      end
    else
      btn:SetAlpha(1.0)
      btn._centerText:SetText("+")
      SetBorderColor(btn, 0.28, 0.34, 0.44, 1)
    end

  elseif w.type == "item" then
    if type(w.slotMode) == "number" then
      local _, icon = NS.GetEquippedSlotPreview(w.slotMode)
      btn._icon:SetTexture(icon or 136528)
      btn._subText:SetText("S" .. tostring(w.slotMode))
      btn._badgeText:SetText("|cff88e0ffEQ|r")
      SetBorderColor(btn, w.readyGlow and 1.0 or 0.45, w.readyGlow and 0.82 or 0.78, w.readyGlow and 0.20 or 0.88, 1)
    else
      local raw = NS.Trim(w.itemInput or "")
      if raw ~= "" or w.itemId then
        local name, icon = NS.GetItemInfoSafe(w.itemId or tonumber(raw) or raw)
        btn._icon:SetTexture(icon or 134400)
        btn._subText:SetText(tostring((name or w.itemName or raw):sub(1, 6)))
        btn._badgeText:SetText("|cff88e0ffIT|r")
        SetBorderColor(btn, w.readyGlow and 1.0 or 0.45, w.readyGlow and 0.82 or 0.78, w.readyGlow and 0.20 or 0.88, 1)
      else
        btn._centerText:SetText("ITEM")
        SetBorderColor(btn, 0.28, 0.44, 0.52, 1)
      end
    end

  elseif w.type == "missing_buff" then
    local buffs = NS.SplitCSV(w.buffsInput or "")
    local isWE = (w.triggerMode == "weapon_enchant")
    local weTag = isWE and ((w.weaponSlot == "off") and "OH" or "MH") or nil
    if #buffs > 0 or isWE then
      local icon
      if #buffs > 0 then
        icon = select(2, NS.GetSpellInfoSafe(tonumber(buffs[1]) or buffs[1]))
      end
      if not icon and w.iconSpellId then
        icon = select(2, NS.GetSpellInfoSafe(tonumber(w.iconSpellId)))
      end
      btn._icon:SetTexture(icon or 134400)
      if isWE then
        btn._subText:SetText(weTag)
      else
        btn._subText:SetText(#buffs > 1 and ("+" .. (#buffs - 1)) or "MISS")
      end
      SetBorderColor(btn, 1.0, 0.78, 0.18, 1)
    else
      btn._centerText:SetText("MISS")
      SetBorderColor(btn, 0.46, 0.38, 0.22, 1)
    end

  elseif w.type == "active_aura" then
    local buffs = NS.SplitCSV(w.buffsInput or "")
    local tag = (w.unit == "target") and "DoT" or "BUFF"
    if #buffs > 0 then
      local _, icon = NS.GetSpellInfoSafe(tonumber(buffs[1]) or buffs[1])
      if not icon and w.iconSpellId then
        icon = select(2, NS.GetSpellInfoSafe(tonumber(w.iconSpellId)))
      end
      btn._icon:SetTexture(icon or 134400)
      btn._subText:SetText(tag)
      SetBorderColor(btn, 0.30, 0.90, 0.55, 1)
    else
      btn._centerText:SetText(tag)
      SetBorderColor(btn, 0.24, 0.48, 0.36, 1)
    end

  elseif w.type == "ring" then
    btn:SetFrameLevel(canvas:GetFrameLevel() + 2)
    btn._bg:SetColorTexture(0.06, 0.10, 0.16, 0.45)
    local count = 0
    local firstIcon, firstCol = nil, nil
    for _, e in ipairs(w.entries or {}) do
      local raw = NS.Trim(e.spellInput or "")
      if raw ~= "" then
        count = count + 1
        if not firstIcon then
          local _, ic = NS.GetSpellInfoSafe(tonumber(raw) or raw)
          if not ic and e.spellId then
            ic = select(2, NS.GetSpellInfoSafe(tonumber(e.spellId)))
          end
          firstIcon = ic or 134400
          firstCol = e.color
        end
      end
    end
    local isz = math.max(24, (w.iconSize or 54) * PREVIEW_SCALE)
    btn._innerBox:SetSize(isz, isz)
    btn._innerBox:SetPoint("CENTER", btn, "CENTER", 0, 0)
    btn._innerBox:Show()
    if count > 0 then
      btn._innerBox._icon:SetTexture(firstIcon)
      btn._subText:SetText("Ring (" .. count .. ")")
      local rc = firstCol or { 0.05, 0.87, 1, 1 }
      SetBorderColor(btn, rc[1], rc[2], rc[3], 1)
    else
      btn._innerBox._icon:SetTexture(nil)
      btn._centerText:SetText("Ring")
      btn._subText:SetText("0 buffs")
      SetBorderColor(btn, 0.25, 0.44, 0.56, 1)
    end

  elseif w.type == "bar" then
    btn:SetFrameLevel(canvas:GetFrameLevel() + 3)
    local bc = w.barColor or { 0, 0.75, 1, 1 }
    btn._barFill:SetColorTexture(bc[1], bc[2], bc[3], 0.85)
    btn._barFill:Show()
    if w.barTextMode == "none" then
      btn._centerText:SetText("")
    elseif w.barTextMode == "value" then
      btn._centerText:SetText("100")
    elseif w.barTextMode == "both" then
      btn._centerText:SetText("3600 \226\128\162 100%")
    else
      btn._centerText:SetText("100%")
    end
    SetBorderColor(btn, 0.48, 0.52, 0.58, 1)

  elseif w.type == "combo" then
    btn:SetFrameLevel(canvas:GetFrameLevel() + 4)
    btn._bg:SetColorTexture(0.06, 0.08, 0.12, 0.40)
    local shapeTex = NS.Templates.COMBO_SHAPES[1].texture
    for _, sh in ipairs(NS.Templates.COMBO_SHAPES) do
      if sh.id == w.pipShape then shapeTex = sh.texture; break end
    end
    local sp = (tonumber(w.spacing) or 8) * PREVIEW_SCALE
    local pipW = math.max(4, ((w.width or 152) * PREVIEW_SCALE - 4 * sp) / 5)
    local pipH = math.max(4, (w.height or 24) * PREVIEW_SCALE)
    local activeCol = w.activeColor or { 1.00, 0.80, 0.12, 1 }
    local emptyCol = w.emptyColor or { 0.16, 0.16, 0.20, 0.80 }
    for pipIdx = 1, 5 do
      local pip = btn._comboPips[pipIdx]
      pip:SetTexture(shapeTex)
      pip:SetSize(pipW, pipH)
      pip:ClearAllPoints()
      pip:SetPoint("CENTER", btn, "CENTER", (pipIdx - 3) * (pipW + sp), 0)
      local c = (pipIdx <= 3) and activeCol or emptyCol
      pip:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
      pip:Show()
    end
    SetBorderColor(btn, 0.45, 0.36, 0.22, 0.90)

  elseif w.type == "text" then
    btn:SetFrameLevel(canvas:GetFrameLevel() + 6)
    btn._bg:SetColorTexture(0.08, 0.10, 0.14, 0.35)
    local m = w.readoutMode or "hp_both"
    if m == "hp_pct" then
      btn._centerText:SetText("|cff24ff00100%|r")
    elseif m == "power_pct" then
      btn._centerText:SetText("100%")
    elseif m == "power_val" then
      btn._centerText:SetText("3600")
    elseif m == "target_pct" then
      btn._centerText:SetText("|cffff6644Target 100%|r")
    else
      btn._centerText:SetText("|cff24ff003600 \226\128\162 100%|r")
    end
    SetBorderColor(btn, 0.28, 0.36, 0.32, 0.85)
  end

  local btnLevel = btn:GetFrameLevel()
  for _, h in ipairs(btn._handles) do
    h:SetFrameLevel(btnLevel + 5)
    h:SetShown(showHandles and true or false)
  end
  if isSelected then
    if btn._selOverlay then btn._selOverlay:Show() end
    SetBorderColor(btn, 0.25, 0.95, 1.0, 1)
  end

  btn:Show()
end

----------------------------------------------------------------------
-- Refresh All Panels
----------------------------------------------------------------------
function UI.Refresh()
  if not mainFrame then return end
  local cfg = GetConfig()

  -- Top toolbar
  SetEditTextSafe(mainFrame._hudNameEdit, cfg.hudName or "")
  local classLabel = LookupLabel(NS.Templates.CLASSES, "token", "label", cfg.classToken, "Any Class")
  mainFrame._classBtn._label:SetText("Class: " .. classLabel)
  if mainFrame._specBtn then
    local mode = cfg.previewSpec or "auto"
    local specText
    if mode == "auto" then
      local detected = NS.Templates.GetEffectivePreviewSpec(cfg)
      if detected and detected ~= "any" then
        specText = "Spec: Auto (" .. NS.Templates.GetSpecLabel(detected, false) .. ")"
      else
        specText = "Spec: Auto (All)"
      end
    elseif mode == "any" then
      specText = "Spec: All Specs"
    else
      specText = "Spec: " .. NS.Templates.GetSpecLabel(mode, false)
    end
    mainFrame._specBtn._label:SetText(specText)
  end
  mainFrame._cbSnap:SetChecked(cfg.snapToGrid ~= false)
  mainFrame._gridBtn._label:SetText("Grid: " .. tostring(cfg.gridSize or 6) .. "px")
  if mainFrame._undoBtn then
    mainFrame._undoBtn._label:SetText(#undoStack > 0 and ("Undo (" .. #undoStack .. ")") or "Undo")
    mainFrame._undoBtn:SetAlpha(#undoStack > 0 and 1.0 or 0.45)
  end

  -- Grid overlay visibility
  if mainFrame._gridLayer then
    mainFrame._gridLayer:SetAlpha((cfg.snapToGrid ~= false) and 1.0 or 0.28)
  end

  -- Heal any duplicate widget IDs (e.g. from earlier !WA:2! imports)
  local seenIds = {}
  for _, w in ipairs(cfg.widgets or {}) do
    if not w.id or seenIds[w.id] then
      w.id = NextWidgetId(cfg)
    end
    seenIds[w.id] = true
  end

  -- Validate selected widgets still exist
  local selectedWidget = FindWidget(cfg, selectedWidgetId)
  if not selectedWidget then
    selectedWidgetId = nil
  end
  for id in pairs(selectedWidgetIds) do
    if not FindWidget(cfg, id) then
      selectedWidgetIds[id] = nil
    end
  end
  if selectedWidgetId and not selectedWidgetIds[selectedWidgetId] then
    selectedWidgetIds[selectedWidgetId] = true
  end
  local selCount = CountSelected()
  if selCount == 1 and not selectedWidget then
    selectedWidgetId = next(selectedWidgetIds)
    selectedWidget = FindWidget(cfg, selectedWidgetId)
  end

  -- Render all movable widgets on the Form Canvas
  local canvas = mainFrame._canvas
  local widgets = cfg.widgets or {}
  for i, w in ipairs(widgets) do
    local btn = AcquireWidgetButton(canvas, i)
    local isSel = selectedWidgetIds[w.id] == true
    local showHandles = isSel and (selCount <= 1)
    RenderWidgetOnForm(btn, canvas, w, isSel, showHandles)
  end
  if canvas._pool then
    for i = #widgets + 1, #canvas._pool do
      canvas._pool[i]:Hide()
    end
  end

  -- Refresh Properties Inspector
  UI._RefreshProperties(cfg, selectedWidget)

  -- Status summary
  local counts = { ability = 0, items = 0, alerts = 0, rings = 0, bars = 0 }
  local activeAbilities = 0
  for _, w in ipairs(widgets) do
    if w.type == "ability" then
      counts.ability = counts.ability + 1
      if NS.Templates.CountAbilityVariants(w) > 0 then activeAbilities = activeAbilities + 1 end
    elseif w.type == "item" then
      counts.items = counts.items + 1
    elseif w.type == "missing_buff" or w.type == "active_aura" then
      counts.alerts = counts.alerts + 1
    elseif w.type == "ring" then
      counts.rings = counts.rings + 1
    elseif w.type == "bar" or w.type == "combo" or w.type == "text" then
      counts.bars = counts.bars + 1
    end
  end
  UI.SetStatus(
    string.format(
      "Form Controls: %d total (%d/%d abilities, %d items, %d buff/DoT alerts, %d rings, %d bars/texts)",
      #widgets, activeAbilities, counts.ability, counts.items, counts.alerts, counts.rings, counts.bars
    ),
    0.72, 0.84, 0.96
  )
end

function UI._RefreshProperties(cfg, w)
  local f = mainFrame
  local selCount = CountSelected()
  local isMulti = (selCount > 1)
  local hasW = (w ~= nil) and (not isMulti)
  f._geomPane:SetShown(hasW)

  f._panelForm:SetShown((not hasW) and (not isMulti))
  f._panelMulti:SetShown(isMulti)
  f._panelAbility:SetShown(hasW and w.type == "ability")
  f._panelItem:SetShown(hasW and w.type == "item")
  f._panelMissing:SetShown(hasW and w.type == "missing_buff")
  f._panelActive:SetShown(hasW and w.type == "active_aura")
  f._panelRing:SetShown(hasW and w.type == "ring")
  f._panelBar:SetShown(hasW and w.type == "bar")
  f._panelCombo:SetShown(hasW and w.type == "combo")
  f._panelText:SetShown(hasW and w.type == "text")

  if isMulti then
    f._panelMulti._title:SetText(string.format("Multi-Select: %d controls selected  (Drag any selected control to move group, or Shift+Click to toggle)", selCount))
    return
  end

  if not hasW then
    local p = f._panelForm
    p._suppress = true
    p._scaleLbl:SetText(string.format("HUD Scale: %.2f", tonumber(cfg.scale) or 0.70))
    SetEditTextSafe(p._offXEdit, cfg.hudX or 2)
    SetEditTextSafe(p._offYEdit, cfg.hudY or -308)
    p._cbOOC:SetChecked(cfg.alwaysShowOOC ~= false)
    p._cbMount:SetChecked(cfg.hideWhileMounted and true or false)
    p._suppress = false
    return
  end

  -- Common geometry column
  f._geomSuppress = true
  local typeTitle = LookupLabel(NS.Templates.TOOLBOX_ITEMS, "type", "label", w.type, w.type)
  f._geomTitle:SetText(typeTitle)
  SetEditTextSafe(f._geomX, w.x or 0)
  SetEditTextSafe(f._geomY, w.y or 0)
  SetEditTextSafe(f._geomW, w.width or 48)
  SetEditTextSafe(f._geomH, w.height or 48)
  f._geomSuppress = false

  if w.type == "ability" then
    if lastVariantWidgetId ~= w.id then
      lastVariantWidgetId = w.id
      activeAbilityVariant = 1
    end
    local p = f._panelAbility
    local vData = NS.Templates.GetAbilityVariant(w, activeAbilityVariant)

    p._suppress = true
    for idx = 1, 4 do
      local vb = p._variantBtns[idx]
      local vd = NS.Templates.GetAbilityVariant(w, idx)
      local hasSpell = NS.Trim(vd.spellInput or "") ~= ""
      vb._label:SetText(hasSpell and ("|cff66ff88" .. idx .. "|r") or tostring(idx))
      if idx == activeAbilityVariant then
        SetBorderColor(vb, 0.28, 0.90, 1.0, 1)
      elseif hasSpell then
        SetBorderColor(vb, 0.85, 0.72, 0.24, 1)
      else
        SetBorderColor(vb, 0.34, 0.40, 0.50, 1)
      end
    end

    SetEditTextSafe(p._spellEdit, vData.spellInput or "")
    local formLbl = LookupLabel(NS.Templates.FORM_FILTERS, "id", "label", vData.formId or "any", "Any Form / Stance")
    p._formBtn._label:SetText("Form: " .. formLbl)
    if p._specBtn then
      local specLbl = NS.Templates.GetSpecLabel(vData.specId or "any", false)
      p._specBtn._label:SetText("Spec: " .. specLbl)
    end

    p._cbDim:SetChecked(w.dimOnCooldown ~= false)
    p._cbDimUsable:SetChecked(w.dimUntilUsable and true or false)
    p._cbHideUsable:SetChecked(w.hideUntilUsable and true or false)
    p._cbHideNotKnown:SetChecked(w.hideIfNotKnown and true or false)
    p._cbCDText:SetChecked(w.showCooldownText ~= false)
    p._cbCombat:SetChecked(w.combatOnly and true or false)
    p._cbExact:SetChecked(w.useExactSpellId and true or false)

    p._cbGlow:SetChecked(w.readyGlow and true or false)
    p._glowTypeBtn._label:SetText(LookupLabel(NS.Templates.GLOW_TYPES, "id", "label", w.readyGlowType, "Button Overlay"))
    p._cbGlowCol:SetChecked(w.useReadyGlowColor and true or false)
    p._glowSwatch:SetSwatchColor(w.readyGlowColor or { 1, 0.85, 0.2, 1 })

    p._cbRange:SetChecked(w.rangeCheck and true or false)
    p._rangeTypeBtn._label:SetText(LookupLabel(NS.Templates.RANGE_STYLES, "id", "label", w.rangeStyle, "Button Overlay"))
    p._rangeSwatch:SetSwatchColor(w.rangeColor or { 0, 0.42, 1, 1 })

    p._borderBtn._label:SetText("Border: " .. LookupLabel(NS.Templates.BORDER_STYLES, "id", "label", w.borderStyle or "None", "None"))
    p._borderSwatch:SetSwatchColor(w.borderColor or { 0, 0, 0, 1 })
    p._cbLowRes:SetChecked(w.lowResourceTint and true or false)
    p._lowResSwatch:SetSwatchColor(w.lowResourceColor or { 0.35, 0.45, 1.00, 1 })
    p._suppress = false

    local raw = NS.Trim(vData.spellInput or "")
    local glowPreviewIcon = 135813
    if raw ~= "" then
      local name, icon, sid = NS.GetSpellInfoSafe(tonumber(raw) or raw)
      if not icon and vData.spellId then
        local fn, fic, fsid = NS.GetSpellInfoSafe(tonumber(vData.spellId))
        name = name or fn
        icon = fic
        sid = sid or fsid or vData.spellId
      end
      p._previewIcon:SetTexture(icon or 134400)
      glowPreviewIcon = icon or 135813
      if name then
        p._previewText:SetText(string.format("Skill %d: |cff66ff88%s|r (ID %s)  •  Click [2]/[3] to add another form's skill on this same icon!", activeAbilityVariant, name, tostring(sid or "?")))
      else
        p._previewText:SetText(string.format("Skill %d: |cffffcc44%s|r  •  Click [2]/[3] to add another form's skill on this same icon!", activeAbilityVariant, raw))
      end
    else
      p._previewIcon:SetTexture(134400)
      p._previewText:SetText(string.format("|cff888888Skill %d is blank — type or drop a spell here, and pick a Form if this slot swaps per form.|r", activeAbilityVariant))
    end
    UpdateGlowPreview(p._glowPreview, w.readyGlowType, w.useReadyGlowColor, w.readyGlowColor, glowPreviewIcon)

  elseif w.type == "item" then
    local p = f._panelItem
    local isSlot = (type(w.slotMode) == "number")
    p._suppress = true
    p._modeBtn._label:SetText(LookupLabel(NS.Templates.EQUIP_SLOTS, "id", "label", w.slotMode or "item", "Specific Item (ID / Name)"))
    p._itemEdit:SetShown(not isSlot)
    p._clearBtn:SetShown(not isSlot)
    SetEditTextSafe(p._itemEdit, w.itemInput or "")
    p._cbDim:SetChecked(w.dimOnCooldown ~= false)
    p._cbCDText:SetChecked(w.showCooldownText ~= false)
    p._cbCount:SetChecked((not isSlot) and (w.showItemCount and true or false))
    p._cbCount:SetShown(not isSlot)
    p._cbDimZero:SetChecked((not isSlot) and (w.dimWhenZero and true or false))
    p._cbDimZero:SetShown(not isSlot)
    p._cbGlow:SetChecked(w.readyGlow and true or false)
    p._glowTypeBtn._label:SetText(LookupLabel(NS.Templates.GLOW_TYPES, "id", "label", w.readyGlowType, "Button Overlay"))
    p._cbGlowCol:SetChecked(w.useReadyGlowColor and true or false)
    p._glowSwatch:SetSwatchColor(w.readyGlowColor or { 1, 0.85, 0.2, 1 })
    p._borderBtn._label:SetText("Border: " .. LookupLabel(NS.Templates.BORDER_STYLES, "id", "label", w.borderStyle or "None", "None"))
    p._borderSwatch:SetSwatchColor(w.borderColor or { 0, 0, 0, 1 })
    p._cbCombat:SetChecked(w.combatOnly and true or false)
    p._cbHideReady:SetChecked(w.hideUntilReady and true or false)
    p._suppress = false

    local glowPreviewIcon = 135813
    if isSlot then
      local eqName, eqIcon, eqId = NS.GetEquippedSlotPreview(w.slotMode)
      p._previewIcon:SetTexture(eqIcon or 136528)
      glowPreviewIcon = eqIcon or 136528
      if eqName then
        p._previewText:SetText(string.format("|cff66ff88Equipped:|r %s (ID %s) — auto-updates if you swap gear!", eqName, tostring(eqId or "?")))
      else
        p._previewText:SetText("|cff88cceeTracking equipped slot " .. tostring(w.slotMode) .. " (auto-tracks whatever is equipped there).|r")
      end
    else
      local raw = NS.Trim(w.itemInput or "")
      if raw ~= "" or w.itemId then
        local name, icon, iid = NS.GetItemInfoSafe(w.itemId or tonumber(raw) or raw)
        p._previewIcon:SetTexture(icon or 134400)
        glowPreviewIcon = icon or 135813
        if iid then
          p._previewText:SetText(string.format("|cff66ff88Resolved:|r %s (ItemID %s)", tostring(name or w.itemName or raw), tostring(iid)))
        else
          p._previewText:SetText("|cffffaa44Unresolved ItemID for '" .. raw .. "' — enter numeric ItemID or drag item from your Bags.|r")
        end
      else
        p._previewIcon:SetTexture(134400)
        p._previewText:SetText("|cff888888Blank (omitted on export) — type ItemID / Item Name, or drag an item from your Bags.|r")
      end
    end
    UpdateGlowPreview(p._glowPreview, w.readyGlowType, w.useReadyGlowColor, w.readyGlowColor, glowPreviewIcon)

  elseif w.type == "missing_buff" then
    local p = f._panelMissing
    p._suppress = true
    SetEditTextSafe(p._labelEdit, w.label or "")
    SetEditTextSafe(p._buffsEdit, w.buffsInput or "")
    SetEditTextSafe(p._warnEdit, tostring((w.warnSeconds ~= nil) and w.warnSeconds or 60))
    p._cbGlow:SetChecked(w.glow ~= false)
    p._glowTypeBtn._label:SetText(LookupLabel(NS.Templates.GLOW_TYPES, "id", "label", w.glowType, "Button Overlay"))
    p._cbGlowCol:SetChecked(w.useGlowColor and true or false)
    p._glowSwatch:SetSwatchColor(w.glowColor or { 1, 0.85, 0.2, 1 })
    p._borderBtn._label:SetText("Border: " .. LookupLabel(NS.Templates.BORDER_STYLES, "id", "label", w.borderStyle or "None", "None"))
    p._borderSwatch:SetSwatchColor(w.borderColor or { 1, 0.82, 0.2, 1 })
    p._cbCombat:SetChecked(w.combatOnly and true or false)
    p._cbClickCast:SetChecked(w.clickToCast and true or false)
    p._cbRemember:SetChecked(w.rememberLastCast ~= false)
    local isWE = (w.triggerMode == "weapon_enchant")
    p._modeBtn._label:SetText("Mode: " .. LookupLabel(NS.Templates.MISSING_BUFF_MODES, "id", "label", w.triggerMode or "aura", "Player Buff"))
    p._slotBtn._label:SetText((w.weaponSlot == "off") and "Off Hand" or "Main Hand")
    local kindShort = (w.enchantKind == "imbue" and "Imbue")
      or (w.enchantKind == "temporary" and "Oil/Stone/Poison")
      or "Any"
    p._kindBtn._label:SetText("Kind: " .. kindShort)
    p._slotBtn:SetShown(isWE)
    p._kindBtn:SetShown(isWE)
    p._buffLbl:SetText(isWE and "Enchant:" or "Buff(s):")
    p._suppress = false

    local msBuffs = NS.SplitCSV(w.buffsInput or "")
    local msIcon = 135813
    if #msBuffs > 0 then
      local _, ic = NS.GetSpellInfoSafe(tonumber(msBuffs[1]) or msBuffs[1])
      if ic then msIcon = ic end
    end
    UpdateGlowPreview(p._glowPreview, w.glowType, w.useGlowColor, w.glowColor, msIcon)

  elseif w.type == "active_aura" then
    local p = f._panelActive
    p._suppress = true
    SetEditTextSafe(p._buffsEdit, w.buffsInput or "")
    SetEditTextSafe(p._stacksEdit, tostring(w.minStacks or 0))
    p._unitBtn._label:SetText("Unit: " .. ((w.unit == "target") and "Target" or "Player"))
    p._typeBtn._label:SetText((w.debuffType == "HARMFUL") and "Type: Debuff / DoT" or "Type: Helpful Buff")
    p._cbOwn:SetChecked(w.ownOnly ~= false)
    p._cbTimer:SetChecked(w.showTimer ~= false)
    p._cbStacks:SetChecked(w.showStacks ~= false)
    p._cbGlow:SetChecked(w.glow and true or false)
    p._glowTypeBtn._label:SetText(LookupLabel(NS.Templates.GLOW_TYPES, "id", "label", w.glowType, "Button Overlay"))
    p._borderBtn._label:SetText("Border: " .. LookupLabel(NS.Templates.BORDER_STYLES, "id", "label", w.borderStyle or "None", "None"))
    p._borderSwatch:SetSwatchColor(w.borderColor or { 0.2, 0.85, 1, 1 })
    p._cbCombat:SetChecked(w.combatOnly and true or false)
    p._suppress = false

    local acBuffs = NS.SplitCSV(w.buffsInput or "")
    local acIcon = 135813
    if #acBuffs > 0 then
      local _, ic = NS.GetSpellInfoSafe(tonumber(acBuffs[1]) or acBuffs[1])
      if ic then acIcon = ic end
    end
    UpdateGlowPreview(p._glowPreview, w.glowType, false, nil, acIcon)

  elseif w.type == "ring" then
    local p = f._panelRing
    p._suppress = true
    SetEditTextSafe(p._stacksEdit, tostring(w.minStacks or 0))
    p._cbIcon:SetChecked(w.showCenterIcon ~= false)
    p._cbActiveOnly:SetChecked(w.onlyWhenActive and true or false)
    p._cbProcGlow:SetChecked(w.procGlow and true or false)
    p._suppress = false

    local entries = w.entries or {}
    for i = 1, 8 do
      local row = p._rows[i]
      local e = entries[i]
      if e then
        local raw = NS.Trim(e.spellInput or "")
        local name, icon = NS.GetSpellInfoSafe(tonumber(raw) or raw)
        if not icon and e.spellId then
          local fn, fic = NS.GetSpellInfoSafe(tonumber(e.spellId))
          name = name or fn
          icon = fic
        end
        row._icon:SetTexture(icon or 134400)
        row._name:SetText(tostring(name or raw or ""))
        row._swatch:SetSwatchColor(e.color or { 0.05, 0.87, 1, 1 })
        row:Show()
      else
        row:Hide()
      end
    end
    p._emptyNote:SetShown(#entries == 0)

  elseif w.type == "bar" then
    local p = f._panelBar
    local resName = LookupLabel(NS.Templates.BAR_RESOURCES, "id", "name", w.resourceId, "Mana")
    p._resBtn._label:SetText("Resource: " .. resName)
    p._colorSwatch:SetSwatchColor(w.barColor or { 0, 0.75, 1, 1 })
    p._textBtn._label:SetText("Bar Text: " .. LookupLabel(NS.Templates.BAR_TEXT_MODES, "id", "label", w.barTextMode, "Percent (%)"))
    p._borderBtn._label:SetText("Border: " .. LookupLabel(NS.Templates.BORDER_STYLES, "id", "label", w.borderStyle or "Blizzard Dialog", "Blizzard Dialog"))
    p._borderSwatch:SetSwatchColor(w.borderColor or { 0.51, 0.51, 0.51, 1 })
    p._cbOOC:SetChecked(w.alwaysShowOOC ~= false)
    p._cbHideCaster:SetChecked(w.hideInCasterForm and true or false)

  elseif w.type == "combo" then
    local p = f._panelCombo
    p._shapeBtn._label:SetText("Shape: " .. LookupLabel(NS.Templates.COMBO_SHAPES, "id", "label", w.pipShape or "circle", "Circle / Orb"))
    p._spacingLbl:SetText("Spacing: " .. tostring(tonumber(w.spacing) or 8))
    p._activeSwatch:SetSwatchColor(w.activeColor or { 1.00, 0.80, 0.12, 1 })
    p._finisherSwatch:SetSwatchColor(w.finisherColor or { 0.95, 0.22, 0.18, 1 })
    p._emptySwatch:SetSwatchColor(w.emptyColor or { 0.16, 0.16, 0.20, 0.80 })
    p._cbFinisher:SetChecked(w.useFinisherColor ~= false)
    p._cbCatOnly:SetChecked(w.catOnly ~= false)
    p._cbHideZero:SetChecked(w.hideWhenZero and true or false)
    p._cbCombat:SetChecked(w.combatOnly and true or false)

  elseif w.type == "text" then
    local p = f._panelText
    p._modeBtn._label:SetText("Display: " .. LookupLabel(NS.Templates.TEXT_READOUT_MODES, "id", "label", w.readoutMode, "Health + %"))
    p._fontLbl:SetText("Font Size: " .. tostring(w.fontSize or 20))
    p._colorSwatch:SetSwatchColor(w.color or { 1, 1, 1, 1 })
    p._cbColorHP:SetChecked(w.colorCodeHealth ~= false)
    p._cbCombat:SetChecked(w.combatOnly and true or false)
  end
end

----------------------------------------------------------------------
-- Build Main VB6 Form Designer Window
----------------------------------------------------------------------
function UI.CreateMainFrame()
  if mainFrame then return mainFrame end

  local f = CreateFrame("Frame", "ForeverHuDBuilderFrame", UIParent)
  f:SetSize(884, 668)
  f:SetPoint("CENTER", 0, 14)
  f:SetFrameStrata("HIGH")
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", f.StartMoving)
  f:SetScript("OnDragStop", f.StopMovingOrSizing)
  StylePanel(f, 0.07, 0.08, 0.11, 0.97, 0.34, 0.42, 0.56, 1)
  mainFrame = f

  -- Header Bar
  local header = CreateFrame("Frame", nil, f)
  header:SetPoint("TOPLEFT", 1, -1)
  header:SetPoint("TOPRIGHT", -1, -1)
  header:SetHeight(32)
  StylePanel(header, 0.10, 0.13, 0.19, 1, 0.24, 0.30, 0.42, 1)

  local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("LEFT", 12, 0)
  title:SetText("|cff4cc9f0ForeverHuDBuilder|r  |cff9aa8bc— Visual HUD Form Designer (ForeverAuras 1.4.71)|r")

  local closeBtn = CreateStyledButton(header, 24, 22, "X", 0.45, 0.14, 0.16)
  closeBtn:SetPoint("RIGHT", -6, 0)
  closeBtn:SetScript("OnClick", function() f:Hide() end)

  -- Top Toolbar Row
  local nameLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  nameLbl:SetPoint("TOPLEFT", 14, -43)
  nameLbl:SetText("HUD Name:")

  local hudNameEdit = CreateEditBox(f, 140, 22, "e.g. Mage HUD...")
  hudNameEdit:SetPoint("LEFT", nameLbl, "RIGHT", 6, 0)
  hudNameEdit._onChanged = function(self)
    GetConfig().hudName = self:GetText() or ""
  end
  f._hudNameEdit = hudNameEdit

  local classBtn = CreateStyledButton(f, 108, 22, "Class: Any", 0.15, 0.20, 0.28)
  classBtn:SetPoint("LEFT", hudNameEdit, "RIGHT", 6, 0)
  classBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, c in ipairs(NS.Templates.CLASSES) do
      table.insert(items, {
        label = c.label,
        onSelect = function()
          local cfg = GetConfig()
          cfg.classToken = c.token
          -- Reset previewSpec to Auto if previous spec belonged to another class
          if cfg.previewSpec and cfg.previewSpec ~= "auto" and cfg.previewSpec ~= "any" then
            local valid = false
            for _, s in ipairs(NS.Templates.SPEC_FILTERS_BY_CLASS[c.token] or {}) do
              if s.id == cfg.previewSpec then valid = true; break end
            end
            if not valid then cfg.previewSpec = "auto" end
          end
          UI.Refresh()
        end,
      })
    end
    ShowMenu(self, items)
  end)
  f._classBtn = classBtn

  local specBtn = CreateStyledButton(f, 142, 22, "Spec: Auto (All)", 0.14, 0.24, 0.34)
  specBtn:SetPoint("LEFT", classBtn, "RIGHT", 6, 0)
  specBtn._tooltipTitle = "Preview Specialization"
  specBtn._tooltip = "Switch which spec's spells are previewed across the whole HUD canvas. Auto detects your current WoW specialization."
  specBtn:SetScript("OnClick", function(self)
    local cfg = GetConfig()
    local detected = NS.GetPlayerSpecKey()
    local autoLabel = detected and ("Auto (" .. NS.Templates.GetSpecLabel(detected, false) .. ")") or "Auto (Current)"
    local items = {
      {
        label = autoLabel,
        onSelect = function()
          cfg.previewSpec = "auto"
          UI.Refresh()
        end,
      },
      {
        label = "All Specs",
        onSelect = function()
          cfg.previewSpec = "any"
          UI.Refresh()
        end,
      },
    }
    local classSpecs = NS.Templates.SPEC_FILTERS_BY_CLASS[cfg.classToken]
    if classSpecs then
      for _, s in ipairs(classSpecs) do
        table.insert(items, {
          label = s.label,
          onSelect = function()
            cfg.previewSpec = s.id
            UI.Refresh()
          end,
        })
      end
    end
    ShowMenu(self, items)
  end)
  f._specBtn = specBtn

  local cbSnap = CreateCheckBox(f, "Snap to Grid", 78, function(v)
    GetConfig().snapToGrid = v
    UI.Refresh()
  end)
  cbSnap:SetPoint("LEFT", specBtn, "RIGHT", 8, 0)
  f._cbSnap = cbSnap

  local gridBtn = CreateStyledButton(f, 66, 22, "Grid: 6px", 0.15, 0.20, 0.28)
  gridBtn:SetPoint("LEFT", cbSnap, "RIGHT", 82, 0)
  gridBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local steps = { 2, 6, 10, 16 }
    local nextStep = 6
    for i, s in ipairs(steps) do
      if s == (cfg.gridSize or 6) then
        nextStep = steps[(i % #steps) + 1]
        break
      end
    end
    cfg.gridSize = nextStep
    UI.Refresh()
  end)
  f._gridBtn = gridBtn

  local savePresetBtn = CreateStyledButton(f, 88, 22, "Save Preset", 0.16, 0.30, 0.24)
  savePresetBtn:SetPoint("TOPRIGHT", -106, -39)
  savePresetBtn:SetScript("OnClick", function()
    local ok, msg = NS.SaveCurrentPreset()
    UI.SetStatus(msg, ok and 0.4 or 1.0, ok and 0.95 or 0.4, ok and 0.55 or 0.35)
  end)

  local loadPresetBtn = CreateStyledButton(f, 88, 22, "Load Preset", 0.18, 0.24, 0.36)
  loadPresetBtn:SetPoint("LEFT", savePresetBtn, "RIGHT", 6, 0)
  loadPresetBtn:SetScript("OnClick", function(self)
    local builtins = NS.ListBuiltinPresets and NS.ListBuiltinPresets() or {}
    local savedNames = NS.ListPresets()
    if #builtins == 0 and #savedNames == 0 then
      UI.SetStatus("No templates or saved presets yet. Enter a HUD Name and click Save Preset.", 1.0, 0.80, 0.30)
      return
    end
    local items = {}
    if #builtins > 0 then
      table.insert(items, { label = "|cff7bdff2— Built-in Templates —|r", onSelect = function() end })
      for _, def in ipairs(builtins) do
        table.insert(items, {
          label = def.name,
          onSelect = function()
            PushUndo(GetConfig())
            local ok, res = NS.LoadBuiltinPreset(def.id)
            if ok then
              selectedWidgetId = nil
              wipe(selectedWidgetIds)
              UI.Refresh()
              local src = (res and res.sourceUrl) and ("  •  Inspired by " .. res.sourceUrl) or ""
              UI.SetStatus("Loaded template: " .. def.name .. src, 0.45, 0.95, 0.60)
            else
              UI.SetStatus(tostring(res), 1.0, 0.4, 0.35)
            end
          end,
        })
      end
    end
    if #savedNames > 0 then
      table.insert(items, { label = "|cffffdd44— Saved (Right-Click: Delete) —|r", onSelect = function() end })
      for _, pname in ipairs(savedNames) do
        table.insert(items, {
          label = pname,
          onSelect = function()
            PushUndo(GetConfig())
            NS.LoadPreset(pname)
            selectedWidgetId = nil
            wipe(selectedWidgetIds)
            UI.Refresh()
            UI.SetStatus("Loaded preset: " .. pname, 0.45, 0.95, 0.60)
          end,
          onRightClick = function()
            if NS.DeletePreset(pname) then
              UI.SetStatus("Deleted preset: " .. pname, 1.0, 0.65, 0.30)
            end
          end,
        })
      end
    end
    ShowMenu(self, items)
  end)

  --------------------------------------------------------------------
  -- Left-Side VB6 Toolbox + Spacious User Form Canvas
  --------------------------------------------------------------------
  local toolbox = CreateFrame("Frame", nil, f)
  toolbox:SetSize(148, CANVAS_H)
  toolbox:SetPoint("TOPLEFT", 12, -70)
  StylePanel(toolbox, 0.09, 0.10, 0.14, 0.98, 0.26, 0.32, 0.44, 1)

  local tbHeader = toolbox:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  tbHeader:SetPoint("TOPLEFT", 10, -8)
  tbHeader:SetText("|cff7bdff2Toolbox|r")

  local tbSub = toolbox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  tbSub:SetPoint("TOPLEFT", 10, -23)
  tbSub:SetText("Click or Drag -> Form")

  local canvas = CreateFrame("Button", nil, f)
  canvas:SetSize(CANVAS_W, CANVAS_H)
  canvas:SetPoint("TOPLEFT", toolbox, "TOPRIGHT", 8, 0)
  canvas:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  StylePanel(canvas, 0.04, 0.05, 0.07, 0.99, 0.26, 0.34, 0.46, 1)
  f._canvas = canvas

  -- VB6 Grid + Center Crosshair Layer
  local gridLayer = CreateFrame("Frame", nil, canvas)
  gridLayer:SetAllPoints(canvas)
  f._gridLayer = gridLayer

  local axisH = gridLayer:CreateTexture(nil, "BACKGROUND")
  axisH:SetHeight(1)
  axisH:SetPoint("LEFT", canvas, "LEFT", 1, 0)
  axisH:SetPoint("RIGHT", canvas, "RIGHT", -1, 0)
  axisH:SetColorTexture(0.20, 0.30, 0.44, 0.55)

  local axisV = gridLayer:CreateTexture(nil, "BACKGROUND")
  axisV:SetWidth(1)
  axisV:SetPoint("TOP", canvas, "TOP", 0, -1)
  axisV:SetPoint("BOTTOM", canvas, "BOTTOM", 0, 1)
  axisV:SetColorTexture(0.20, 0.30, 0.44, 0.55)

  -- Crisp VB6 dot grid every 24 preview pixels (30 HUD px)
  for gx = -336, 336, 24 do
    for gy = -144, 144, 24 do
      if gx ~= 0 or gy ~= 0 then
        local dot = gridLayer:CreateTexture(nil, "BACKGROUND")
        dot:SetSize(2, 2)
        dot:SetPoint("CENTER", canvas, "CENTER", gx, gy)
        dot:SetColorTexture(0.26, 0.34, 0.48, 0.55)
      end
    end
  end

  local formTag = canvas:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  formTag:SetPoint("TOPLEFT", 8, -6)
  formTag:SetText("User Form (880 x 420 HUD px)  •  Drop Spells or Bag Items anywhere")

  local coordLabel = canvas:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  coordLabel:SetPoint("TOPRIGHT", -8, -6)
  coordLabel:SetText("(0, 0)")
  f._coordLabel = coordLabel

  -- Marquee selection rectangle on Form Canvas
  local marqueeBox = CreateFrame("Frame", nil, canvas)
  marqueeBox:SetFrameLevel(canvas:GetFrameLevel() + 20)
  StylePanel(marqueeBox, 0.18, 0.62, 0.95, 0.20, 0.30, 0.88, 1.0, 0.95)
  marqueeBox:Hide()

  canvas:SetScript("OnMouseDown", function(self, button)
    if button ~= "LeftButton" then return end
    local curKind = GetCursorInfo()
    if curKind == "spell" or curKind == "item" then return end

    local startHX, startHY = CursorToFormHUDCoords(self)
    local startCX, startCY = GetCursorPosition()
    local effScale = self:GetEffectiveScale()
    startCX, startCY = startCX / effScale, startCY / effScale
    self._marqueeStarted = false

    self:SetScript("OnUpdate", function(c)
      if not IsMouseButtonDown("LeftButton") then
        c:SetScript("OnUpdate", nil)
        marqueeBox:Hide()
        return
      end
      local curCX, curCY = GetCursorPosition()
      curCX, curCY = curCX / effScale, curCY / effScale
      if not c._marqueeStarted and (math.abs(curCX - startCX) > 4 or math.abs(curCY - startCY) > 4) then
        c._marqueeStarted = true
      end
      if c._marqueeStarted then
        local curHX, curHY = CursorToFormHUDCoords(c)
        local minHX, maxHX = math.min(startHX, curHX), math.max(startHX, curHX)
        local minHY, maxHY = math.min(startHY, curHY), math.max(startHY, curHY)
        local pw = math.max(2, (maxHX - minHX) * PREVIEW_SCALE)
        local ph = math.max(2, (maxHY - minHY) * PREVIEW_SCALE)
        marqueeBox:SetSize(pw, ph)
        marqueeBox:ClearAllPoints()
        marqueeBox:SetPoint("BOTTOMLEFT", c, "CENTER", minHX * PREVIEW_SCALE, minHY * PREVIEW_SCALE)
        marqueeBox:Show()
        coordLabel:SetText(string.format("Select: %d x %d", math.floor(maxHX - minHX + 0.5), math.floor(maxHY - minHY + 0.5)))
      end
    end)
  end)

  canvas:SetScript("OnMouseUp", function(self, button)
    if button ~= "LeftButton" then return end
    self:SetScript("OnUpdate", nil)
    marqueeBox:Hide()

    if self._marqueeStarted then
      self._marqueeStarted = false
      local endHX, endHY = CursorToFormHUDCoords(self)
      -- Reconstruct start from marqueeBox if needed, or store on self; let's store on self?
      -- Wait: marqueeBox already holds the exact final bounds!
      local cx, cy = self:GetCenter()
      local ml, mb, mr, mt = marqueeBox:GetLeft(), marqueeBox:GetBottom(), marqueeBox:GetRight(), marqueeBox:GetTop()
      if cx and cy and ml and mb and mr and mt then
        local minHX = (ml - cx) / PREVIEW_SCALE
        local maxHX = (mr - cx) / PREVIEW_SCALE
        local minHY = (mb - cy) / PREVIEW_SCALE
        local maxHY = (mt - cy) / PREVIEW_SCALE
        if not IsShiftKeyDown() then
          ClearSelection()
        end
        local cfg = GetConfig()
        for _, w in ipairs(cfg.widgets or {}) do
          local hw = (w.width or 48) / 2
          local hh = (w.height or 48) / 2
          local wl, wr = (w.x or 0) - hw, (w.x or 0) + hw
          local wb, wt = (w.y or 0) - hh, (w.y or 0) + hh
          if wr >= minHX and wl <= maxHX and wt >= minHY and wb <= maxHY then
            selectedWidgetIds[w.id] = true
            selectedWidgetId = w.id
          end
        end
        UI.Refresh()
      end
      return
    end

    local dropKind, dropName, _, dropId = ResolveCursorDrop()
    if dropKind == "spell" then
      local hx, hy = CursorToFormHUDCoords(canvas)
      AddNewWidget("ability", hx, hy, {
        spellInput = dropName,
        spellName = dropName,
        spellId = dropId,
      })
      UI.SetStatus("Added Ability Icon for " .. dropName .. " onto the form.", 0.45, 0.95, 0.60)
    elseif dropKind == "item" then
      local hx, hy = CursorToFormHUDCoords(canvas)
      AddNewWidget("item", hx, hy, {
        slotMode = "item",
        itemInput = tostring(dropId or dropName),
        itemName = dropName,
        itemId = dropId,
      })
      UI.SetStatus("Added Item Cooldown icon for " .. dropName .. " onto the form.", 0.45, 0.95, 0.60)
    else
      ClearSelection()
      UI.Refresh()
    end
  end)

  canvas:SetScript("OnReceiveDrag", function()
    local dropKind, dropName, _, dropId = ResolveCursorDrop()
    if dropKind == "spell" then
      local hx, hy = CursorToFormHUDCoords(canvas)
      AddNewWidget("ability", hx, hy, {
        spellInput = dropName,
        spellName = dropName,
        spellId = dropId,
      })
      UI.SetStatus("Dropped " .. dropName .. " onto the form as a new Ability Icon.", 0.45, 0.95, 0.60)
    elseif dropKind == "item" then
      local hx, hy = CursorToFormHUDCoords(canvas)
      AddNewWidget("item", hx, hy, {
        slotMode = "item",
        itemInput = tostring(dropId or dropName),
        itemName = dropName,
        itemId = dropId,
      })
      UI.SetStatus("Dropped " .. dropName .. " onto the form as an Item Cooldown icon.", 0.45, 0.95, 0.60)
    end
  end)

  -- Floating ghost frame when dragging a tool from the VB6 Toolbox onto the Form
  if not dragGhost then
    dragGhost = CreateFrame("Frame", nil, UIParent)
    dragGhost:SetSize(96, 26)
    dragGhost:SetFrameStrata("TOOLTIP")
    StylePanel(dragGhost, 0.14, 0.28, 0.44, 0.92, 0.40, 0.88, 1.0, 1)
    dragGhost._text = dragGhost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dragGhost._text:SetPoint("CENTER", 0, 0)
    dragGhost:Hide()
  end

  local badgeColors = {
    ability      = { 0.16, 0.34, 0.56 },
    item         = { 0.16, 0.40, 0.46 },
    missing_buff = { 0.48, 0.36, 0.14 },
    active_aura  = { 0.16, 0.42, 0.30 },
    ring         = { 0.14, 0.40, 0.48 },
    bar          = { 0.20, 0.28, 0.46 },
    combo        = { 0.46, 0.24, 0.16 },
    text         = { 0.28, 0.24, 0.44 },
  }

  for idx, item in ipairs(NS.Templates.TOOLBOX_ITEMS) do
    local col = badgeColors[item.type] or { 0.18, 0.22, 0.30 }
    local tbBtn = CreateStyledButton(toolbox, 132, 24, "[" .. item.short .. "] " .. item.label, col[1], col[2], col[3])
    tbBtn:SetPoint("TOPLEFT", 8, -34 - (idx - 1) * 26)
    tbBtn._label:ClearAllPoints()
    tbBtn._label:SetPoint("LEFT", 8, 0)
    tbBtn._tooltipTitle = item.label
    tbBtn._tooltip = item.desc .. "\n\nClick to add, or drag onto the User Form."

    tbBtn:SetScript("OnMouseDown", function(self, button)
      if button ~= "LeftButton" then return end
      local startX, startY = GetCursorPosition()
      self._dragStarted = false
      self:SetScript("OnUpdate", function(b)
        if not IsMouseButtonDown("LeftButton") then
          b:SetScript("OnUpdate", nil)
          dragGhost:Hide()
          local hx, hy, inside = CursorToFormHUDCoords(canvas)
          if b._dragStarted then
            if inside then
              AddNewWidget(item.type, hx, hy)
              UI.SetStatus("Placed new " .. item.label .. " at (" .. math.floor(hx + 0.5) .. ", " .. math.floor(hy + 0.5) .. ").", 0.45, 0.95, 0.60)
            end
          else
            AddNewWidget(item.type, nil, nil)
            UI.SetStatus("Added new " .. item.label .. " to the form.", 0.45, 0.95, 0.60)
          end
          b._dragStarted = false
          return
        end
        local cx, cy = GetCursorPosition()
        if not b._dragStarted and (math.abs(cx - startX) > 5 or math.abs(cy - startY) > 5) then
          b._dragStarted = true
          dragGhost._text:SetText("+ " .. item.label)
          dragGhost:Show()
        end
        if b._dragStarted then
          local uis = UIParent:GetEffectiveScale()
          dragGhost:ClearAllPoints()
          dragGhost:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / uis, cy / uis)
          local hx, hy, inside = CursorToFormHUDCoords(canvas)
          if inside then
            local sx = SnapCoord(hx, GetConfig())
            local sy = SnapCoord(hy, GetConfig())
            coordLabel:SetText(string.format("Drop at (%d, %d)", sx, sy))
          else
            coordLabel:SetText("(Outside Form)")
          end
        end
      end)
    end)
  end

  -- Toolbox Bottom Utility Buttons (Duplicate / Delete / Form Settings)
  local dupBtn = CreateStyledButton(toolbox, 64, 24, "Clone", 0.18, 0.28, 0.40)
  dupBtn:SetPoint("BOTTOMLEFT", 8, 36)
  dupBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local w = FindWidget(cfg, selectedWidgetId)
    if not w then
      UI.SetStatus("Select a control on the form first to clone it.", 1.0, 0.78, 0.30)
      return
    end
    PushUndo(cfg)
    local copy = NS.DeepCopy(w)
    copy.id = NextWidgetId(cfg)
    copy.x, copy.y = ClampWidgetCoords((w.x or 0) + 18, (w.y or 0) - 18, w.width, w.height)
    table.insert(cfg.widgets, copy)
    SelectOnly(copy.id)
    UI.Refresh()
  end)

  local delBtn = CreateStyledButton(toolbox, 64, 24, "Delete", 0.45, 0.16, 0.18)
  delBtn:SetPoint("LEFT", dupBtn, "RIGHT", 4, 0)
  delBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    if CountSelected() > 1 then
      PushUndo(cfg)
      local kept = {}
      local removed = 0
      for _, item in ipairs(cfg.widgets or {}) do
        if selectedWidgetIds[item.id] then
          removed = removed + 1
        else
          table.insert(kept, item)
        end
      end
      cfg.widgets = kept
      ClearSelection()
      UI.Refresh()
      UI.SetStatus("Deleted " .. removed .. " selected controls.", 0.95, 0.72, 0.45)
      return
    end
    local _, idx = FindWidget(cfg, selectedWidgetId)
    if not idx then
      UI.SetStatus("Select a control on the form first to delete it.", 1.0, 0.78, 0.30)
      return
    end
    PushUndo(cfg)
    table.remove(cfg.widgets, idx)
    ClearSelection()
    UI.Refresh()
  end)

  local formPropsBtn = CreateStyledButton(toolbox, 132, 24, "Form Settings", 0.16, 0.22, 0.32)
  formPropsBtn:SetPoint("BOTTOMLEFT", 8, 8)
  formPropsBtn:SetScript("OnClick", function()
    selectedWidgetId = nil
    UI.Refresh()
  end)

  --------------------------------------------------------------------
  -- Bottom VB6 Properties Inspector
  --------------------------------------------------------------------
  local inspector = CreateFrame("Frame", nil, f)
  inspector:SetSize(860, 196)
  inspector:SetPoint("TOPLEFT", 12, -414)
  StylePanel(inspector, 0.09, 0.10, 0.14, 0.96, 0.25, 0.30, 0.40, 1)

  -- Left Common Geometry Pane (X, Y, Width, Height)
  local geom = CreateFrame("Frame", nil, inspector)
  geom:SetSize(206, 194)
  geom:SetPoint("TOPLEFT", 1, -1)
  StylePanel(geom, 0.07, 0.08, 0.12, 0.98, 0.22, 0.27, 0.36, 1)
  f._geomPane = geom

  local geomTitle = geom:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  geomTitle:SetPoint("TOPLEFT", 10, -10)
  geomTitle:SetText("Control")
  f._geomTitle = geomTitle

  local function CreateNumField(parent, lbl, x, y, getter, setter)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(lbl)
    local eb = CreateEditBox(parent, 54, 22, nil)
    eb:SetPoint("TOPLEFT", x + 20, y + 4)
    eb._onEnter = function(self)
      if f._geomSuppress then return end
      local cfg = GetConfig()
      local w = FindWidget(cfg, selectedWidgetId)
      if not w then return end
      local val = tonumber(self:GetText())
      if val then
        setter(w, math.floor(val + 0.5))
        w.x, w.y = ClampWidgetCoords(w.x, w.y, w.width, w.height)
        UI.Refresh()
      else
        SetEditTextSafe(self, getter(w))
      end
    end
    return eb
  end

  f._geomX = CreateNumField(geom, "X:", 10, -40,
    function(w) return w.x or 0 end,
    function(w, v) w.x = v end
  )
  f._geomY = CreateNumField(geom, "Y:", 106, -40,
    function(w) return w.y or 0 end,
    function(w, v) w.y = v end
  )
  f._geomW = CreateNumField(geom, "W:", 10, -72,
    function(w) return w.width or 48 end,
    function(w, v) w.width = math.max(12, math.min(700, v)) end
  )
  f._geomH = CreateNumField(geom, "H:", 106, -72,
    function(w) return w.height or 48 end,
    function(w, v) w.height = math.max(12, math.min(360, v)) end
  )

  local centerXBtn = CreateStyledButton(geom, 88, 22, "Center X=0", 0.16, 0.24, 0.34)
  centerXBtn:SetPoint("TOPLEFT", 10, -104)
  centerXBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.x = 0; UI.Refresh() end
  end)

  local centerYBtn = CreateStyledButton(geom, 88, 22, "Center Y=0", 0.16, 0.24, 0.34)
  centerYBtn:SetPoint("LEFT", centerXBtn, "RIGHT", 8, 0)
  centerYBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.y = 0; UI.Refresh() end
  end)

  local geomDupBtn = CreateStyledButton(geom, 88, 22, "Clone", 0.18, 0.28, 0.40)
  geomDupBtn:SetPoint("TOPLEFT", 10, -132)
  geomDupBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local w = FindWidget(cfg, selectedWidgetId)
    if not w then return end
    local copy = NS.DeepCopy(w)
    copy.id = NextWidgetId(cfg)
    copy.x, copy.y = ClampWidgetCoords((w.x or 0) + 18, (w.y or 0) - 18, w.width, w.height)
    table.insert(cfg.widgets, copy)
    selectedWidgetId = copy.id
    UI.Refresh()
  end)

  local geomDelBtn = CreateStyledButton(geom, 88, 22, "Delete", 0.48, 0.16, 0.18)
  geomDelBtn:SetPoint("LEFT", geomDupBtn, "RIGHT", 8, 0)
  geomDelBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local _, idx = FindWidget(cfg, selectedWidgetId)
    if not idx then return end
    PushUndo(cfg)
    table.remove(cfg.widgets, idx)
    ClearSelection()
    UI.Refresh()
  end)

  local nudgeHint = geom:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  nudgeHint:SetPoint("BOTTOMLEFT", 10, 8)
  nudgeHint:SetWidth(186)
  nudgeHint:SetJustifyH("LEFT")
  nudgeHint:SetText("Right-click any control to Clone/Delete. Hold Alt for 1px drag.")

  -- Right Detail Area (650 px wide when a widget is selected, full width for Form Settings)
  local detailArea = CreateFrame("Frame", nil, inspector)
  detailArea:SetPoint("TOPLEFT", 208, -1)
  detailArea:SetPoint("BOTTOMRIGHT", -1, 1)

  --------------------------------------------------------------------
  -- Detail 0: Form (Global HUD) Settings
  --------------------------------------------------------------------
  local pForm = CreateFrame("Frame", nil, inspector)
  pForm:SetAllPoints(inspector)
  f._panelForm = pForm

  local pfTitle = pForm:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  pfTitle:SetPoint("TOPLEFT", 14, -12)
  pfTitle:SetText("Form Properties (Global HUD Settings)")

  local scaleLbl = pForm:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  scaleLbl:SetPoint("TOPLEFT", 14, -44)
  scaleLbl:SetText("HUD Scale: 0.70")
  pForm._scaleLbl = scaleLbl

  local scDown = CreateStyledButton(pForm, 24, 20, "-", 0.18, 0.22, 0.30)
  scDown:SetPoint("LEFT", scaleLbl, "RIGHT", 8, 0)
  scDown:SetScript("OnClick", function()
    local cfg = GetConfig()
    cfg.scale = math.max(0.40, math.floor(((cfg.scale or 0.70) - 0.05) * 100 + 0.5) / 100)
    UI.Refresh()
  end)

  local scUp = CreateStyledButton(pForm, 24, 20, "+", 0.18, 0.22, 0.30)
  scUp:SetPoint("LEFT", scDown, "RIGHT", 4, 0)
  scUp:SetScript("OnClick", function()
    local cfg = GetConfig()
    cfg.scale = math.min(1.40, math.floor(((cfg.scale or 0.70) + 0.05) * 100 + 0.5) / 100)
    UI.Refresh()
  end)

  local oxLbl = pForm:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  oxLbl:SetPoint("LEFT", scUp, "RIGHT", 24, 0)
  oxLbl:SetText("Screen X:")

  local oxEdit = CreateEditBox(pForm, 62, 22, nil)
  oxEdit:SetPoint("LEFT", oxLbl, "RIGHT", 6, 0)
  oxEdit._onEnter = function(self)
    if pForm._suppress then return end
    GetConfig().hudX = tonumber(self:GetText()) or 2
  end
  pForm._offXEdit = oxEdit

  local oyLbl = pForm:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  oyLbl:SetPoint("LEFT", oxEdit, "RIGHT", 14, 0)
  oyLbl:SetText("Screen Y:")

  local oyEdit = CreateEditBox(pForm, 62, 22, nil)
  oyEdit:SetPoint("LEFT", oyLbl, "RIGHT", 6, 0)
  oyEdit._onEnter = function(self)
    if pForm._suppress then return end
    GetConfig().hudY = tonumber(self:GetText()) or -308
  end
  pForm._offYEdit = oyEdit

  pForm._cbOOC = CreateCheckBox(pForm, "Always visible out of combat (uncheck for global combat-only)", 340, function(v)
    GetConfig().alwaysShowOOC = v
    UI.Refresh()
  end)
  pForm._cbOOC:SetPoint("TOPLEFT", 14, -84)

  pForm._cbMount = CreateCheckBox(pForm, "Hide entire HUD while mounted / flying", 260, function(v)
    GetConfig().hideWhileMounted = v
    UI.Refresh()
  end)
  pForm._cbMount:SetPoint("TOPLEFT", 14, -112)

  local pfNote = pForm:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  pfNote:SetPoint("BOTTOMLEFT", 14, 14)
  pfNote:SetText("Click any control on the User Form above to edit its properties, drag tools from the Toolbox, or drop spells from your Spellbook.")

  --------------------------------------------------------------------
  -- Detail 1: Ability Cooldown Icon Properties (multi-form + optional visuals!)
  --------------------------------------------------------------------
  local pAb = CreateFrame("Frame", nil, detailArea)
  pAb:SetAllPoints(detailArea)
  f._panelAbility = pAb

  local slotLbl = pAb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  slotLbl:SetPoint("TOPLEFT", 12, -12)
  slotLbl:SetText("Skill:")

  pAb._variantBtns = {}
  for idx = 1, 4 do
    local vb = CreateStyledButton(pAb, 21, 20, tostring(idx), 0.15, 0.20, 0.28)
    if idx == 1 then
      vb:SetPoint("LEFT", slotLbl, "RIGHT", 6, 0)
    else
      vb:SetPoint("LEFT", pAb._variantBtns[idx - 1], "RIGHT", 2, 0)
    end
    vb._tooltipTitle = "Skill Variant " .. idx .. " (Same Icon Slot)"
    vb._tooltip = "Hold up to 4 Spec/Form skills in this one icon slot (e.g. Balance, Cat DPS, Bear Tank, Restoration)."
    vb:SetScript("OnClick", function()
      activeAbilityVariant = idx
      UI.Refresh()
    end)
    pAb._variantBtns[idx] = vb
  end

  local abSpellEdit = CreateEditBox(pAb, 120, 20, "Spell Name or ID...")
  abSpellEdit:SetPoint("LEFT", pAb._variantBtns[4], "RIGHT", 6, 0)
  abSpellEdit._onChanged = function(self)
    if pAb._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    local txt = self:GetText() or ""
    local name, _, sid = NS.GetSpellInfoSafe(tonumber(txt) or txt)
    NS.Templates.SetAbilityVariant(w, activeAbilityVariant, {
      spellInput   = txt,
      spellName    = name or txt,
      spellId      = sid,
      clearSpellId = (sid == nil),
    })
    UI.Refresh()
  end
  pAb._spellEdit = abSpellEdit

  local abSpecBtn = CreateStyledButton(pAb, 108, 20, "Spec: All Specs", 0.14, 0.24, 0.34)
  abSpecBtn:SetPoint("LEFT", abSpellEdit, "RIGHT", 5, 0)
  abSpecBtn._tooltipTitle = "Specialization Filter"
  abSpecBtn._tooltip = "Restrict this skill variant to a specific spec (e.g. Arcane, Fire, or Frost). Uses ForeverAuras native specialization load conditions."
  abSpecBtn:SetScript("OnClick", function(self)
    local cfg = GetConfig()
    local items = {}
    for _, sf in ipairs(NS.Templates.GetSpecChoices(cfg.classToken)) do
      table.insert(items, {
        label = sf.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then
            NS.Templates.SetAbilityVariant(w, activeAbilityVariant, { specId = sf.id })
            UI.Refresh()
          end
        end,
      })
    end
    ShowMenu(self, items)
  end)
  pAb._specBtn = abSpecBtn

  local abFormBtn = CreateStyledButton(pAb, 126, 20, "Form: Any Form / Stance", 0.16, 0.22, 0.32)
  abFormBtn:SetPoint("LEFT", abSpecBtn, "RIGHT", 5, 0)
  abFormBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, ff in ipairs(NS.Templates.FORM_FILTERS) do
      table.insert(items, {
        label = ff.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then
            NS.Templates.SetAbilityVariant(w, activeAbilityVariant, { formId = ff.id })
            UI.Refresh()
          end
        end,
      })
    end
    ShowMenu(self, items)
  end)
  pAb._formBtn = abFormBtn

  local abClearBtn = CreateStyledButton(pAb, 44, 20, "Clear", 0.40, 0.16, 0.18)
  abClearBtn:SetPoint("LEFT", abFormBtn, "RIGHT", 4, 0)
  abClearBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    NS.Templates.SetAbilityVariant(w, activeAbilityVariant, {
      spellInput   = "",
      spellName    = "",
      spellId      = nil,
      clearSpellId = true,
      formId       = "any",
      specId       = "any",
    })
    UI.Refresh()
  end)

  local abToItemBtn = CreateStyledButton(pAb, 62, 20, "Item CD", 0.16, 0.36, 0.42)
  abToItemBtn:SetPoint("LEFT", abClearBtn, "RIGHT", 5, 0)
  abToItemBtn._tooltipTitle = "Switch Slot to Item Cooldown"
  abToItemBtn._tooltip = "Convert this slot into an Item Cooldown icon (for potions, trinkets, bombs, or gear slots)."
  abToItemBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    if selectedWidgetId then
      ConvertWidgetTypeInPlace(cfg, selectedWidgetId, "item", {})
      UI.Refresh()
    end
  end)

  local abIcon = pAb:CreateTexture(nil, "ARTWORK")
  abIcon:SetSize(18, 18)
  abIcon:SetPoint("TOPLEFT", 12, -37)
  abIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pAb._previewIcon = abIcon

  local abText = pAb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  abText:SetPoint("LEFT", abIcon, "RIGHT", 6, 0)
  abText:SetWidth(600)
  abText:SetJustifyH("LEFT")
  pAb._previewText = abText

  -- Row 3: Core behavior toggles
  pAb._cbDim = CreateCheckBox(pAb, "Dim on CD", 78, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.dimOnCooldown = v; UI.Refresh() end
  end)
  pAb._cbDim:SetPoint("TOPLEFT", 12, -64)

  pAb._cbHideUsable = CreateCheckBox(pAb, "Hide Until Usable", 116, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.hideUntilUsable = v end
  end)
  pAb._cbHideUsable._tooltipTitle = "Hide Until Usable"
  pAb._cbHideUsable._tooltip = "Do not show this icon until the skill is off cooldown AND usable (enough resources and any target/proc requirement met — great for Execute, Overpower, Riposte, Hammer of Wrath)."
  pAb._cbHideUsable:SetPoint("TOPLEFT", 118, -64)

  pAb._cbCDText = CreateCheckBox(pAb, "Cooldown Text", 94, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showCooldownText = v end
  end)
  pAb._cbCDText:SetPoint("TOPLEFT", 264, -64)

  pAb._cbCombat = CreateCheckBox(pAb, "Combat Only", 86, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pAb._cbCombat:SetPoint("TOPLEFT", 388, -64)

  pAb._cbExact = CreateCheckBox(pAb, "Exact Spell ID", 96, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.useExactSpellId = v end
  end)
  pAb._cbExact:SetPoint("TOPLEFT", 504, -64)

  -- Row 4: Optional Ready Glow + Glow Type + Custom Color
  pAb._cbGlow = CreateCheckBox(pAb, "Ready Glow (optional):", 140, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.readyGlow = v; UI.Refresh() end
  end)
  pAb._cbGlow:SetPoint("TOPLEFT", 12, -94)

  pAb._glowTypeBtn = CreateStyledButton(pAb, 126, 20, "Button Overlay", 0.16, 0.22, 0.32)
  pAb._glowTypeBtn:SetPoint("TOPLEFT", 180, -92)
  pAb._glowTypeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, gt in ipairs(NS.Templates.GLOW_TYPES) do
      table.insert(items, {
        label = gt.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.readyGlowType = gt.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pAb._cbGlowCol = CreateCheckBox(pAb, "Tint:", 38, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.useReadyGlowColor = v; UI.Refresh() end
  end)
  pAb._cbGlowCol:SetPoint("LEFT", pAb._glowTypeBtn, "RIGHT", 10, 0)

  pAb._glowSwatch = CreateColorSwatch(pAb, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then
      w.readyGlowColor = { r, g, b, 1 }
      w.useReadyGlowColor = true
      UI.Refresh()
    end
  end)
  pAb._glowSwatch:SetPoint("LEFT", pAb._cbGlowCol, "RIGHT", 42, 0)

  pAb._glowPreview = CreateGlowPreview(pAb)
  pAb._glowPreview:SetPoint("LEFT", pAb._glowSwatch, "RIGHT", 28, 0)

  -- Row 5: Optional Out-of-Range Indicator + Style (Glow or Solid Border) + Color
  pAb._cbRange = CreateCheckBox(pAb, "Out-of-Range Indicator:", 148, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.rangeCheck = v; UI.Refresh() end
  end)
  pAb._cbRange:SetPoint("TOPLEFT", 12, -124)

  pAb._rangeTypeBtn = CreateStyledButton(pAb, 126, 20, "Button Overlay", 0.16, 0.22, 0.32)
  pAb._rangeTypeBtn:SetPoint("TOPLEFT", 180, -122)
  pAb._rangeTypeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, rs in ipairs(NS.Templates.RANGE_STYLES) do
      table.insert(items, {
        label = rs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.rangeStyle = rs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pAb._rangeSwatch = CreateColorSwatch(pAb, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.rangeColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pAb._rangeSwatch:SetPoint("LEFT", pAb._rangeTypeBtn, "RIGHT", 10, 0)

  pAb._cbDimUsable = CreateCheckBox(pAb, "Dim Until Usable", 118, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.dimUntilUsable = v end
  end)
  pAb._cbDimUsable._tooltipTitle = "Dim Until Usable"
  pAb._cbDimUsable._tooltip = "Keep this icon dimmed (greyed out) until the skill is actually usable — great for conditional skills like Hammer of Wrath (<=20% target HP), Execute, Overpower, or Riposte."
  pAb._cbDimUsable:SetPoint("LEFT", pAb._rangeSwatch, "RIGHT", 24, 0)

  -- Row 6: Optional Static Border Style + Color
  pAb._borderBtn = CreateStyledButton(pAb, 175, 20, "Border: None", 0.16, 0.22, 0.32)
  pAb._borderBtn:SetPoint("TOPLEFT", 12, -154)
  pAb._borderBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, bs in ipairs(NS.Templates.BORDER_STYLES) do
      table.insert(items, {
        label = bs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.borderStyle = bs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pAb._borderSwatch = CreateColorSwatch(pAb, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.borderColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pAb._borderSwatch:SetPoint("LEFT", pAb._borderBtn, "RIGHT", 8, 0)

  pAb._cbLowRes = CreateCheckBox(pAb, "Low Resource Tint:", 126, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.lowResourceTint = v; UI.Refresh() end
  end)
  pAb._cbLowRes:SetPoint("LEFT", pAb._borderSwatch, "RIGHT", 24, 0)

  pAb._lowResSwatch = CreateColorSwatch(pAb, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then
      w.lowResourceColor = { r, g, b, 1 }
      w.lowResourceTint = true
      UI.Refresh()
    end
  end)
  pAb._lowResSwatch:SetPoint("LEFT", pAb._cbLowRes, "RIGHT", 130, 0)

  pAb._cbHideNotKnown = CreateCheckBox(pAb, "Hide if Not Learned", 130, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.hideIfNotKnown = v end
  end)
  pAb._cbHideNotKnown._tooltipTitle = "Hide if Not Learned"
  pAb._cbHideNotKnown._tooltip = "Only show this icon if your character has learned or talented the spell."
  pAb._cbHideNotKnown:SetPoint("LEFT", pAb._lowResSwatch, "RIGHT", 24, 0)

  --------------------------------------------------------------------
  -- Detail 1b: Item / Equipment Slot Cooldown Properties
  --------------------------------------------------------------------
  local pIt = CreateFrame("Frame", nil, detailArea)
  pIt:SetAllPoints(detailArea)
  f._panelItem = pIt

  local itModeBtn = CreateStyledButton(pIt, 175, 20, "Specific Item (ID / Name)", 0.16, 0.22, 0.32)
  itModeBtn:SetPoint("TOPLEFT", 12, -12)
  itModeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, es in ipairs(NS.Templates.EQUIP_SLOTS) do
      table.insert(items, {
        label = es.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then
            w.slotMode = es.id
            UI.Refresh()
          end
        end,
      })
    end
    ShowMenu(self, items)
  end)
  pIt._modeBtn = itModeBtn

  local itEdit = CreateEditBox(pIt, 215, 20, "Item ID or Name (or drag from Bags)...")
  itEdit:SetPoint("LEFT", itModeBtn, "RIGHT", 6, 0)
  itEdit._onChanged = function(self)
    if pIt._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    local txt = self:GetText() or ""
    w.itemInput = txt
    local name, _, iid = NS.GetItemInfoSafe(tonumber(txt) or txt)
    w.itemName = name or ""
    w.itemId = iid
    UI.Refresh()
  end
  pIt._itemEdit = itEdit

  local itClearBtn = CreateStyledButton(pIt, 52, 20, "Clear", 0.40, 0.16, 0.18)
  itClearBtn:SetPoint("LEFT", itEdit, "RIGHT", 6, 0)
  itClearBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    w.itemInput = ""
    w.itemName = ""
    w.itemId = nil
    UI.Refresh()
  end)
  pIt._clearBtn = itClearBtn

  local itToSpellBtn = CreateStyledButton(pIt, 68, 20, "Spell CD", 0.16, 0.28, 0.44)
  itToSpellBtn:SetPoint("TOPRIGHT", -12, -12)
  itToSpellBtn._tooltipTitle = "Switch Slot to Spell Cooldown"
  itToSpellBtn._tooltip = "Convert this slot back into a Spell Ability Cooldown icon."
  itToSpellBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    if selectedWidgetId then
      ConvertWidgetTypeInPlace(cfg, selectedWidgetId, "ability", {})
      UI.Refresh()
    end
  end)

  local itIcon = pIt:CreateTexture(nil, "ARTWORK")
  itIcon:SetSize(18, 18)
  itIcon:SetPoint("TOPLEFT", 12, -37)
  itIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  pIt._previewIcon = itIcon

  local itText = pIt:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  itText:SetPoint("LEFT", itIcon, "RIGHT", 6, 0)
  itText:SetWidth(600)
  itText:SetJustifyH("LEFT")
  pIt._previewText = itText

  pIt._cbDim = CreateCheckBox(pIt, "Dim on Cooldown", 110, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.dimOnCooldown = v end
  end)
  pIt._cbDim:SetPoint("TOPLEFT", 12, -64)

  pIt._cbCDText = CreateCheckBox(pIt, "Cooldown Text", 100, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showCooldownText = v end
  end)
  pIt._cbCDText:SetPoint("TOPLEFT", 156, -64)

  pIt._cbCount = CreateCheckBox(pIt, "Bag/Charge Count", 115, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showItemCount = v end
  end)
  pIt._cbCount:SetPoint("TOPLEFT", 290, -64)

  pIt._cbDimZero = CreateCheckBox(pIt, "Dim at 0 Count", 105, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.dimWhenZero = v end
  end)
  pIt._cbDimZero:SetPoint("TOPLEFT", 436, -64)

  pIt._cbGlow = CreateCheckBox(pIt, "Ready Glow (optional):", 140, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.readyGlow = v; UI.Refresh() end
  end)
  pIt._cbGlow:SetPoint("TOPLEFT", 12, -94)

  pIt._glowTypeBtn = CreateStyledButton(pIt, 126, 20, "Button Overlay", 0.16, 0.22, 0.32)
  pIt._glowTypeBtn:SetPoint("TOPLEFT", 180, -92)
  pIt._glowTypeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, gt in ipairs(NS.Templates.GLOW_TYPES) do
      table.insert(items, {
        label = gt.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.readyGlowType = gt.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pIt._cbGlowCol = CreateCheckBox(pIt, "Tint:", 38, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.useReadyGlowColor = v; UI.Refresh() end
  end)
  pIt._cbGlowCol:SetPoint("LEFT", pIt._glowTypeBtn, "RIGHT", 10, 0)

  pIt._glowSwatch = CreateColorSwatch(pIt, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then
      w.readyGlowColor = { r, g, b, 1 }
      w.useReadyGlowColor = true
      UI.Refresh()
    end
  end)
  pIt._glowSwatch:SetPoint("LEFT", pIt._cbGlowCol, "RIGHT", 42, 0)

  pIt._glowPreview = CreateGlowPreview(pIt)
  pIt._glowPreview:SetPoint("LEFT", pIt._glowSwatch, "RIGHT", 28, 0)

  pIt._borderBtn = CreateStyledButton(pIt, 175, 20, "Border: None", 0.16, 0.22, 0.32)
  pIt._borderBtn:SetPoint("TOPLEFT", 12, -126)
  pIt._borderBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, bs in ipairs(NS.Templates.BORDER_STYLES) do
      table.insert(items, {
        label = bs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.borderStyle = bs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pIt._borderSwatch = CreateColorSwatch(pIt, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.borderColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pIt._borderSwatch:SetPoint("LEFT", pIt._borderBtn, "RIGHT", 8, 0)

  pIt._cbCombat = CreateCheckBox(pIt, "Show only in combat", 126, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pIt._cbCombat:SetPoint("LEFT", pIt._borderSwatch, "RIGHT", 24, 0)

  pIt._cbHideReady = CreateCheckBox(pIt, "Hide Until Ready", 116, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.hideUntilReady = v end
  end)
  pIt._cbHideReady._tooltipTitle = "Hide Until Ready"
  pIt._cbHideReady._tooltip = "Do not show this item icon while it is on cooldown (or when your bag/charge count is 0)."
  pIt._cbHideReady:SetPoint("LEFT", pIt._cbCombat, "RIGHT", 148, 0)

  --------------------------------------------------------------------
  -- Detail 2: Missing Buff Alert Properties
  --------------------------------------------------------------------
  local pMs = CreateFrame("Frame", nil, detailArea)
  pMs:SetAllPoints(detailArea)
  f._panelMissing = pMs

  local msLbl1 = pMs:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  msLbl1:SetPoint("TOPLEFT", 12, -14)
  msLbl1:SetText("Label:")

  pMs._labelEdit = CreateEditBox(pMs, 125, 22, "Auto (first buff)")
  pMs._labelEdit:SetPoint("LEFT", msLbl1, "RIGHT", 6, 0)
  pMs._labelEdit._onChanged = function(self)
    if pMs._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.label = self:GetText() or "" end
  end

  local msWarnLbl = pMs:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  msWarnLbl:SetPoint("LEFT", pMs._labelEdit, "RIGHT", 10, 0)
  msWarnLbl:SetText("Warn (sec):")

  pMs._warnEdit = CreateEditBox(pMs, 48, 22, "60")
  pMs._warnEdit:SetPoint("LEFT", msWarnLbl, "RIGHT", 6, 0)
  pMs._warnEdit._onChanged = function(self)
    if pMs._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.warnSeconds = tonumber(self:GetText()) or 0 end
  end

  pMs._modeBtn = CreateStyledButton(pMs, 158, 22, "Mode: Player Buff", 0.16, 0.22, 0.32)
  pMs._modeBtn:SetPoint("LEFT", pMs._warnEdit, "RIGHT", 12, 0)
  pMs._modeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, m in ipairs(NS.Templates.MISSING_BUFF_MODES) do
      table.insert(items, {
        label = m.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.triggerMode = m.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  local msClearBtn = CreateStyledButton(pMs, 64, 22, "Clear", 0.40, 0.16, 0.18)
  msClearBtn:SetPoint("TOPRIGHT", -12, -10)
  msClearBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.buffsInput = ""; w.label = ""; UI.Refresh() end
  end)

  local msBuffLbl = pMs:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  msBuffLbl:SetPoint("TOPLEFT", 12, -48)
  msBuffLbl:SetText("Buff(s):")
  pMs._buffLbl = msBuffLbl

  pMs._buffsEdit = CreateEditBox(pMs, 565, 22, "Comma-separated alternatives (e.g. Arcane Intellect, Arcane Brilliance)")
  pMs._buffsEdit:SetPoint("LEFT", msBuffLbl, "RIGHT", 6, 0)
  pMs._buffsEdit._onChanged = function(self)
    if pMs._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.buffsInput = self:GetText() or ""; UI.Refresh() end
  end

  pMs._cbGlow = CreateCheckBox(pMs, "Alert Glow:", 75, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.glow = v; UI.Refresh() end
  end)
  pMs._cbGlow:SetPoint("TOPLEFT", 12, -84)

  pMs._glowTypeBtn = CreateStyledButton(pMs, 126, 22, "Button Overlay", 0.16, 0.22, 0.32)
  pMs._glowTypeBtn:SetPoint("TOPLEFT", 112, -81)
  pMs._glowTypeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, gt in ipairs(NS.Templates.GLOW_TYPES) do
      table.insert(items, {
        label = gt.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.glowType = gt.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pMs._cbGlowCol = CreateCheckBox(pMs, "Tint:", 38, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.useGlowColor = v; UI.Refresh() end
  end)
  pMs._cbGlowCol:SetPoint("LEFT", pMs._glowTypeBtn, "RIGHT", 10, 0)

  pMs._glowSwatch = CreateColorSwatch(pMs, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.glowColor = { r, g, b, 1 }; w.useGlowColor = true; UI.Refresh() end
  end)
  pMs._glowSwatch:SetPoint("LEFT", pMs._cbGlowCol, "RIGHT", 42, 0)

  pMs._glowPreview = CreateGlowPreview(pMs)
  pMs._glowPreview:SetPoint("LEFT", pMs._glowSwatch, "RIGHT", 28, 0)

  pMs._borderBtn = CreateStyledButton(pMs, 150, 22, "Border: None", 0.16, 0.22, 0.32)
  pMs._borderBtn:SetPoint("TOPLEFT", 12, -118)
  pMs._borderBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, bs in ipairs(NS.Templates.BORDER_STYLES) do
      table.insert(items, {
        label = bs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.borderStyle = bs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pMs._borderSwatch = CreateColorSwatch(pMs, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.borderColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pMs._borderSwatch:SetPoint("LEFT", pMs._borderBtn, "RIGHT", 8, 0)

  pMs._cbCombat = CreateCheckBox(pMs, "Only in combat", 105, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pMs._cbCombat:SetPoint("LEFT", pMs._borderSwatch, "RIGHT", 14, 0)

  pMs._slotBtn = CreateStyledButton(pMs, 94, 22, "Main Hand", 0.16, 0.22, 0.32)
  pMs._slotBtn:SetPoint("LEFT", pMs._cbCombat, "RIGHT", 120, 0)
  pMs._slotBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, s in ipairs(NS.Templates.WEAPON_ENCHANT_SLOTS) do
      table.insert(items, {
        label = s.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.weaponSlot = s.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pMs._kindBtn = CreateStyledButton(pMs, 148, 22, "Kind: Any", 0.16, 0.22, 0.32)
  pMs._kindBtn:SetPoint("LEFT", pMs._slotBtn, "RIGHT", 6, 0)
  pMs._kindBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, k in ipairs(NS.Templates.WEAPON_ENCHANT_KINDS) do
      table.insert(items, {
        label = k.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.enchantKind = k.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pMs._cbClickCast = CreateCheckBox(pMs, "Click icon to cast buff (OOC)", 185, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.clickToCast = v end
  end)
  pMs._cbClickCast:SetPoint("TOPLEFT", 12, -150)

  pMs._cbRemember = CreateCheckBox(pMs, "Remember last cast (for multi-buff lists)", 245, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.rememberLastCast = v end
  end)
  pMs._cbRemember:SetPoint("TOPLEFT", 220, -150)

  --------------------------------------------------------------------
  -- Detail 3: Active Buff / Target Debuff Icon Properties
  --------------------------------------------------------------------
  local pAc = CreateFrame("Frame", nil, detailArea)
  pAc:SetAllPoints(detailArea)
  f._panelActive = pAc

  local acBuffLbl = pAc:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  acBuffLbl:SetPoint("TOPLEFT", 12, -14)
  acBuffLbl:SetText("Aura(s):")

  pAc._buffsEdit = CreateEditBox(pAc, 470, 22, "Spell Name(s) or ID(s) to track while active...")
  pAc._buffsEdit:SetPoint("LEFT", acBuffLbl, "RIGHT", 6, 0)
  pAc._buffsEdit._onChanged = function(self)
    if pAc._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.buffsInput = self:GetText() or ""; UI.Refresh() end
  end

  local acClearBtn = CreateStyledButton(pAc, 70, 22, "Clear", 0.40, 0.16, 0.18)
  acClearBtn:SetPoint("TOPRIGHT", -12, -10)
  acClearBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.buffsInput = ""; UI.Refresh() end
  end)

  pAc._unitBtn = CreateStyledButton(pAc, 110, 22, "Unit: Player", 0.16, 0.22, 0.32)
  pAc._unitBtn:SetPoint("TOPLEFT", 12, -46)
  pAc._unitBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    w.unit = (w.unit == "target") and "player" or "target"
    if w.unit == "target" then w.debuffType = "HARMFUL" else w.debuffType = "HELPFUL" end
    UI.Refresh()
  end)

  pAc._typeBtn = CreateStyledButton(pAc, 146, 22, "Type: Helpful Buff", 0.16, 0.22, 0.32)
  pAc._typeBtn:SetPoint("LEFT", pAc._unitBtn, "RIGHT", 8, 0)
  pAc._typeBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    w.debuffType = (w.debuffType == "HARMFUL") and "HELPFUL" or "HARMFUL"
    UI.Refresh()
  end)

  local acStkLbl = pAc:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  acStkLbl:SetPoint("LEFT", pAc._typeBtn, "RIGHT", 12, 0)
  acStkLbl:SetText("Min Stacks:")

  pAc._stacksEdit = CreateEditBox(pAc, 46, 22, "0")
  pAc._stacksEdit:SetPoint("LEFT", acStkLbl, "RIGHT", 6, 0)
  pAc._stacksEdit._onChanged = function(self)
    if pAc._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.minStacks = tonumber(self:GetText()) or 0 end
  end

  pAc._cbOwn = CreateCheckBox(pAc, "Own Casts Only", 110, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.ownOnly = v end
  end)
  pAc._cbOwn:SetPoint("LEFT", pAc._stacksEdit, "RIGHT", 14, 0)

  pAc._cbTimer = CreateCheckBox(pAc, "Show Timer", 85, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showTimer = v end
  end)
  pAc._cbTimer:SetPoint("TOPLEFT", 12, -82)

  pAc._cbStacks = CreateCheckBox(pAc, "Show Stacks", 90, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showStacks = v end
  end)
  pAc._cbStacks:SetPoint("TOPLEFT", 128, -82)

  pAc._cbCombat = CreateCheckBox(pAc, "Combat Only", 95, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pAc._cbCombat:SetPoint("TOPLEFT", 248, -82)

  pAc._cbGlow = CreateCheckBox(pAc, "Active Glow:", 85, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.glow = v; UI.Refresh() end
  end)
  pAc._cbGlow:SetPoint("TOPLEFT", 12, -116)

  pAc._glowTypeBtn = CreateStyledButton(pAc, 126, 22, "Button Overlay", 0.16, 0.22, 0.32)
  pAc._glowTypeBtn:SetPoint("TOPLEFT", 120, -113)
  pAc._glowTypeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, gt in ipairs(NS.Templates.GLOW_TYPES) do
      table.insert(items, {
        label = gt.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.glowType = gt.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pAc._borderBtn = CreateStyledButton(pAc, 165, 22, "Border: None", 0.16, 0.22, 0.32)
  pAc._borderBtn:SetPoint("LEFT", pAc._glowTypeBtn, "RIGHT", 14, 0)
  pAc._borderBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, bs in ipairs(NS.Templates.BORDER_STYLES) do
      table.insert(items, {
        label = bs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.borderStyle = bs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pAc._borderSwatch = CreateColorSwatch(pAc, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.borderColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pAc._borderSwatch:SetPoint("LEFT", pAc._borderBtn, "RIGHT", 8, 0)

  pAc._glowPreview = CreateGlowPreview(pAc)
  pAc._glowPreview:SetPoint("LEFT", pAc._borderSwatch, "RIGHT", 28, 0)

  --------------------------------------------------------------------
  -- Detail 4: Glowing Center / Proc Ring Properties
  --------------------------------------------------------------------
  local pRg = CreateFrame("Frame", nil, detailArea)
  pRg:SetAllPoints(detailArea)
  f._panelRing = pRg

  local rgAddEdit = CreateEditBox(pRg, 195, 22, "Buff / Seal / Proc Name or ID...")
  rgAddEdit:SetPoint("TOPLEFT", 12, -10)

  local rgAddBtn = CreateStyledButton(pRg, 78, 22, "+ Add Buff", 0.16, 0.34, 0.26)
  rgAddBtn:SetPoint("LEFT", rgAddEdit, "RIGHT", 6, 0)
  rgAddBtn:SetScript("OnClick", function()
    local raw = NS.Trim(rgAddEdit:GetText() or "")
    if raw == "" then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if not w then return end
    w.entries = w.entries or {}
    if #w.entries >= 8 then
      UI.SetStatus("Maximum of 8 buffs per ring control (add another Ring from Toolbox for more!).", 1.0, 0.75, 0.30)
      return
    end
    local name, _, sid = NS.GetSpellInfoSafe(tonumber(raw) or raw)
    local presetCol = NS.Templates.RING_COLOR_PRESETS[(#w.entries % #NS.Templates.RING_COLOR_PRESETS) + 1]
    table.insert(w.entries, {
      spellInput = name or raw,
      spellName = name or raw,
      spellId = sid,
      color = { presetCol[1], presetCol[2], presetCol[3], 1 },
    })
    rgAddEdit:SetText("")
    UI.Refresh()
  end)

  local rgStkLbl = pRg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  rgStkLbl:SetPoint("LEFT", rgAddBtn, "RIGHT", 12, 0)
  rgStkLbl:SetText("Min Stacks:")

  pRg._stacksEdit = CreateEditBox(pRg, 42, 22, "0")
  pRg._stacksEdit:SetPoint("LEFT", rgStkLbl, "RIGHT", 4, 0)
  pRg._stacksEdit._onChanged = function(self)
    if pRg._suppress then return end
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.minStacks = tonumber(self:GetText()) or 0 end
  end

  local rgClearBtn = CreateStyledButton(pRg, 72, 22, "Clear All", 0.40, 0.16, 0.18)
  rgClearBtn:SetPoint("TOPRIGHT", -12, -10)
  rgClearBtn:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.entries = {}; UI.Refresh() end
  end)

  pRg._cbIcon = CreateCheckBox(pRg, "Center Icon", 85, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.showCenterIcon = v; UI.Refresh() end
  end)
  pRg._cbIcon:SetPoint("TOPLEFT", 12, -38)

  pRg._cbActiveOnly = CreateCheckBox(pRg, "Hide Icon Until Active", 145, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.onlyWhenActive = v end
  end)
  pRg._cbActiveOnly:SetPoint("TOPLEFT", 132, -38)

  pRg._cbProcGlow = CreateCheckBox(pRg, "Proc Glow on Icon", 125, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.procGlow = v end
  end)
  pRg._cbProcGlow:SetPoint("TOPLEFT", 312, -38)

  pRg._emptyNote = pRg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  pRg._emptyNote:SetPoint("TOPLEFT", 14, -74)
  pRg._emptyNote:SetText("No ring buffs yet (omitted on export). Add a buff above or drop spells onto the Ring on the Form.")

  pRg._rows = {}
  for i = 1, 8 do
    local colIdx = (i <= 4) and 0 or 1
    local rowIdx = (i <= 4) and (i - 1) or (i - 5)
    local row = CreateFrame("Frame", nil, pRg)
    row:SetSize(306, 28)
    row:SetPoint("TOPLEFT", 12 + colIdx * 316, -62 - rowIdx * 30)
    StylePanel(row, 0.06, 0.07, 0.10, 1, 0.24, 0.28, 0.36, 1)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("LEFT", 6, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row._icon = icon

    local nm = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nm:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    nm:SetWidth(190)
    nm:SetJustifyH("LEFT")
    row._name = nm

    local sw = CreateColorSwatch(row, function(r, g, b)
      local w = FindWidget(GetConfig(), selectedWidgetId)
      if w and w.entries and w.entries[i] then
        w.entries[i].color = { r, g, b, 1 }
        UI.Refresh()
      end
    end)
    sw:SetPoint("RIGHT", -32, 0)
    row._swatch = sw

    local del = CreateStyledButton(row, 20, 20, "X", 0.42, 0.16, 0.18)
    del:SetPoint("RIGHT", -6, 0)
    del:SetScript("OnClick", function()
      local w = FindWidget(GetConfig(), selectedWidgetId)
      if w and w.entries then
        table.remove(w.entries, i)
        UI.Refresh()
      end
    end)

    row:Hide()
    pRg._rows[i] = row
  end

  --------------------------------------------------------------------
  -- Detail 5: Resource / Health Bar Properties
  --------------------------------------------------------------------
  local pBr = CreateFrame("Frame", nil, detailArea)
  pBr:SetAllPoints(detailArea)
  f._panelBar = pBr

  pBr._resBtn = CreateStyledButton(pBr, 165, 24, "Resource: Mana", 0.16, 0.22, 0.32)
  pBr._resBtn:SetPoint("TOPLEFT", 12, -16)
  pBr._resBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, pt in ipairs(NS.Templates.BAR_RESOURCES) do
      table.insert(items, {
        label = pt.name,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then
            w.resourceId = pt.id
            w.barColor = { pt.color[1], pt.color[2], pt.color[3], 1 }
            w.barTextMode = pt.defaultText
            UI.Refresh()
          end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  local brColLbl = pBr:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  brColLbl:SetPoint("LEFT", pBr._resBtn, "RIGHT", 14, 0)
  brColLbl:SetText("Color:")

  pBr._colorSwatch = CreateColorSwatch(pBr, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.barColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pBr._colorSwatch:SetPoint("LEFT", brColLbl, "RIGHT", 6, 0)

  pBr._textBtn = CreateStyledButton(pBr, 165, 24, "Bar Text: Percent (%)", 0.16, 0.22, 0.32)
  pBr._textBtn:SetPoint("LEFT", pBr._colorSwatch, "RIGHT", 16, 0)
  pBr._textBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, tm in ipairs(NS.Templates.BAR_TEXT_MODES) do
      table.insert(items, {
        label = tm.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.barTextMode = tm.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pBr._borderBtn = CreateStyledButton(pBr, 185, 24, "Border: Blizzard Dialog", 0.16, 0.22, 0.32)
  pBr._borderBtn:SetPoint("TOPLEFT", 12, -56)
  pBr._borderBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, bs in ipairs(NS.Templates.BORDER_STYLES) do
      table.insert(items, {
        label = bs.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.borderStyle = bs.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pBr._borderSwatch = CreateColorSwatch(pBr, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.borderColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pBr._borderSwatch:SetPoint("LEFT", pBr._borderBtn, "RIGHT", 8, 0)

  pBr._cbOOC = CreateCheckBox(pBr, "Always visible out of combat (uncheck to fade at 100% OOC)", 350, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.alwaysShowOOC = v end
  end)
  pBr._cbOOC:SetPoint("TOPLEFT", 12, -98)

  pBr._cbHideCaster = CreateCheckBox(pBr, "Hide in Caster / Humanoid form", 220, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.hideInCasterForm = v end
  end)
  pBr._cbHideCaster:SetPoint("LEFT", pBr._borderSwatch, "RIGHT", 16, 0)

  --------------------------------------------------------------------
  -- Detail 6b: Combo Points Properties
  --------------------------------------------------------------------
  local pCp = CreateFrame("Frame", nil, detailArea)
  pCp:SetAllPoints(detailArea)
  f._panelCombo = pCp

  pCp._shapeBtn = CreateStyledButton(pCp, 165, 24, "Shape: Circle / Orb", 0.16, 0.22, 0.32)
  pCp._shapeBtn:SetPoint("TOPLEFT", 12, -16)
  pCp._shapeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, sh in ipairs(NS.Templates.COMBO_SHAPES) do
      table.insert(items, {
        label = sh.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.pipShape = sh.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pCp._spacingLbl = pCp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  pCp._spacingLbl:SetPoint("LEFT", pCp._shapeBtn, "RIGHT", 16, 0)
  pCp._spacingLbl:SetText("Spacing: 8")

  local spDown = CreateStyledButton(pCp, 24, 20, "-", 0.18, 0.22, 0.30)
  spDown:SetPoint("LEFT", pCp._spacingLbl, "RIGHT", 8, 0)
  spDown:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.spacing = math.max(0, (tonumber(w.spacing) or 8) - 2); UI.Refresh() end
  end)

  local spUp = CreateStyledButton(pCp, 24, 20, "+", 0.18, 0.22, 0.30)
  spUp:SetPoint("LEFT", spDown, "RIGHT", 4, 0)
  spUp:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.spacing = math.min(32, (tonumber(w.spacing) or 8) + 2); UI.Refresh() end
  end)

  local cpActLbl = pCp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cpActLbl:SetPoint("TOPLEFT", 12, -56)
  cpActLbl:SetText("Active:")

  pCp._activeSwatch = CreateColorSwatch(pCp, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.activeColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pCp._activeSwatch:SetPoint("LEFT", cpActLbl, "RIGHT", 6, 0)

  local cpFinLbl = pCp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cpFinLbl:SetPoint("LEFT", pCp._activeSwatch, "RIGHT", 16, 0)
  cpFinLbl:SetText("5 CP:")

  pCp._finisherSwatch = CreateColorSwatch(pCp, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.finisherColor = { r, g, b, 1 }; UI.Refresh() end
  end)
  pCp._finisherSwatch:SetPoint("LEFT", cpFinLbl, "RIGHT", 6, 0)

  local cpEmpLbl = pCp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  cpEmpLbl:SetPoint("LEFT", pCp._finisherSwatch, "RIGHT", 16, 0)
  cpEmpLbl:SetText("Empty:")

  pCp._emptySwatch = CreateColorSwatch(pCp, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.emptyColor = { r, g, b, 0.80 }; UI.Refresh() end
  end)
  pCp._emptySwatch:SetPoint("LEFT", cpEmpLbl, "RIGHT", 6, 0)

  pCp._cbFinisher = CreateCheckBox(pCp, "Highlight 5 CP in finisher color", 200, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.useFinisherColor = v end
  end)
  pCp._cbFinisher:SetPoint("LEFT", pCp._emptySwatch, "RIGHT", 16, 0)

  pCp._cbCatOnly = CreateCheckBox(pCp, "Only in Cat Form / Rogue (Energy)", 220, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.catOnly = v end
  end)
  pCp._cbCatOnly:SetPoint("TOPLEFT", 12, -92)

  pCp._cbHideZero = CreateCheckBox(pCp, "Hide at 0 combo points", 165, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.hideWhenZero = v end
  end)
  pCp._cbHideZero:SetPoint("TOPLEFT", 240, -92)

  pCp._cbCombat = CreateCheckBox(pCp, "Show only in combat", 140, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pCp._cbCombat:SetPoint("TOPLEFT", 412, -92)

  --------------------------------------------------------------------
  -- Detail 6: Text Readout Properties
  --------------------------------------------------------------------
  local pTx = CreateFrame("Frame", nil, detailArea)
  pTx:SetAllPoints(detailArea)
  f._panelText = pTx

  pTx._modeBtn = CreateStyledButton(pTx, 250, 24, "Display: Health + %", 0.16, 0.22, 0.32)
  pTx._modeBtn:SetPoint("TOPLEFT", 12, -16)
  pTx._modeBtn:SetScript("OnClick", function(self)
    local items = {}
    for _, rm in ipairs(NS.Templates.TEXT_READOUT_MODES) do
      table.insert(items, {
        label = rm.label,
        onSelect = function()
          local w = FindWidget(GetConfig(), selectedWidgetId)
          if w then w.readoutMode = rm.id; UI.Refresh() end
        end,
      })
    end
    ShowMenu(self, items)
  end)

  pTx._fontLbl = pTx:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  pTx._fontLbl:SetPoint("LEFT", pTx._modeBtn, "RIGHT", 16, 0)
  pTx._fontLbl:SetText("Font Size: 20")

  local fnDown = CreateStyledButton(pTx, 24, 20, "-", 0.18, 0.22, 0.30)
  fnDown:SetPoint("LEFT", pTx._fontLbl, "RIGHT", 8, 0)
  fnDown:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.fontSize = math.max(10, (w.fontSize or 20) - 2); UI.Refresh() end
  end)

  local fnUp = CreateStyledButton(pTx, 24, 20, "+", 0.18, 0.22, 0.30)
  fnUp:SetPoint("LEFT", fnDown, "RIGHT", 4, 0)
  fnUp:SetScript("OnClick", function()
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.fontSize = math.min(40, (w.fontSize or 20) + 2); UI.Refresh() end
  end)

  local txColLbl = pTx:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  txColLbl:SetPoint("LEFT", fnUp, "RIGHT", 16, 0)
  txColLbl:SetText("Color:")

  pTx._colorSwatch = CreateColorSwatch(pTx, function(r, g, b)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.color = { r, g, b, 1 }; UI.Refresh() end
  end)
  pTx._colorSwatch:SetPoint("LEFT", txColLbl, "RIGHT", 6, 0)

  pTx._cbColorHP = CreateCheckBox(pTx, "Auto color-code Health (>70% Green, 35-70% Yellow, <=34% Red)", 380, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.colorCodeHealth = v end
  end)
  pTx._cbColorHP:SetPoint("TOPLEFT", 12, -58)

  pTx._cbCombat = CreateCheckBox(pTx, "Show only in combat", 140, function(v)
    local w = FindWidget(GetConfig(), selectedWidgetId)
    if w then w.combatOnly = v end
  end)
  pTx._cbCombat:SetPoint("TOPLEFT", 12, -88)

  --------------------------------------------------------------------
  -- Detail 8: Multi-Select Alignment & Spacing Panel
  --------------------------------------------------------------------
  local pMu = CreateFrame("Frame", nil, inspector)
  pMu:SetPoint("TOPLEFT", 1, -1)
  pMu:SetPoint("BOTTOMRIGHT", -1, 1)
  pMu:Hide()
  f._panelMulti = pMu

  pMu._title = pMu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  pMu._title:SetPoint("TOPLEFT", 14, -12)
  pMu._title:SetText("Multi-Select")

  local clearSelBtn = CreateStyledButton(pMu, 118, 22, "Clear Selection", 0.24, 0.22, 0.30)
  clearSelBtn:SetPoint("TOPRIGHT", -14, -10)
  clearSelBtn:SetScript("OnClick", function()
    ClearSelection()
    UI.Refresh()
  end)

  local alignLbl = pMu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  alignLbl:SetPoint("TOPLEFT", 14, -48)
  alignLbl:SetText("Align:")

  local alignTopBtn = CreateStyledButton(pMu, 108, 24, "Align Top", 0.16, 0.26, 0.38)
  alignTopBtn:SetPoint("LEFT", alignLbl, "RIGHT", 10, 0)
  alignTopBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local maxTop = -99999
    for _, sw in ipairs(list) do
      local t = (sw.y or 0) + (sw.height or 48) / 2
      if t > maxTop then maxTop = t end
    end
    for _, sw in ipairs(list) do
      local newY = math.floor(maxTop - (sw.height or 48) / 2 + 0.5)
      sw.x, sw.y = ClampWidgetCoords(sw.x, newY, sw.width, sw.height)
    end
    UI.Refresh()
    UI.SetStatus("Aligned " .. #list .. " controls to top edge.", 0.45, 0.95, 0.60)
  end)

  local alignRowBtn = CreateStyledButton(pMu, 118, 24, "Align Y (Center)", 0.16, 0.26, 0.38)
  alignRowBtn:SetPoint("LEFT", alignTopBtn, "RIGHT", 8, 0)
  alignRowBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local targetY = (FindWidget(cfg, selectedWidgetId) or list[1]).y or 0
    for _, sw in ipairs(list) do
      sw.x, sw.y = ClampWidgetCoords(sw.x, targetY, sw.width, sw.height)
    end
    UI.Refresh()
    UI.SetStatus("Aligned " .. #list .. " controls to Y = " .. targetY .. ".", 0.45, 0.95, 0.60)
  end)

  local alignColBtn = CreateStyledButton(pMu, 118, 24, "Align X (Column)", 0.16, 0.26, 0.38)
  alignColBtn:SetPoint("LEFT", alignRowBtn, "RIGHT", 8, 0)
  alignColBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local targetX = (FindWidget(cfg, selectedWidgetId) or list[1]).x or 0
    for _, sw in ipairs(list) do
      sw.x, sw.y = ClampWidgetCoords(targetX, sw.y, sw.width, sw.height)
    end
    UI.Refresh()
    UI.SetStatus("Aligned " .. #list .. " controls to X = " .. targetX .. ".", 0.45, 0.95, 0.60)
  end)

  local centerGroupBtn = CreateStyledButton(pMu, 130, 24, "Center Group (X=0)", 0.18, 0.30, 0.34)
  centerGroupBtn:SetPoint("LEFT", alignColBtn, "RIGHT", 8, 0)
  centerGroupBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local minL, maxR = 99999, -99999
    for _, sw in ipairs(list) do
      local hw = (sw.width or 48) / 2
      minL = math.min(minL, (sw.x or 0) - hw)
      maxR = math.max(maxR, (sw.x or 0) + hw)
    end
    local shift = math.floor(-((minL + maxR) / 2) + 0.5)
    for _, sw in ipairs(list) do
      sw.x, sw.y = ClampWidgetCoords((sw.x or 0) + shift, sw.y, sw.width, sw.height)
    end
    UI.Refresh()
    UI.SetStatus("Centered " .. #list .. " controls horizontally at X = 0.", 0.45, 0.95, 0.60)
  end)

  local distLbl = pMu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  distLbl:SetPoint("TOPLEFT", 14, -92)
  distLbl:SetText("Gap (px):")

  local gapEdit = CreateEditBox(pMu, 48, 22, "6")
  gapEdit:SetPoint("LEFT", distLbl, "RIGHT", 8, 0)
  gapEdit:SetText("6")
  pMu._gapEdit = gapEdit

  local spaceHBtn = CreateStyledButton(pMu, 128, 24, "Space H (Set Gap)", 0.20, 0.34, 0.26)
  spaceHBtn:SetPoint("LEFT", gapEdit, "RIGHT", 10, 0)
  spaceHBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local gap = tonumber(gapEdit:GetText()) or 6
    -- Cluster into horizontal rows so 2D grids (e.g. 2x2, 3x2) don't collapse into 1 line
    table.sort(list, function(a, b) return (a.y or 0) > (b.y or 0) end)
    local rows = {}
    for _, sw in ipairs(list) do
      local placed = false
      for _, r in ipairs(rows) do
        local tol = math.max(12, ((r[1].height or 48) + (sw.height or 48)) * 0.25)
        if math.abs((sw.y or 0) - (r[1].y or 0)) <= tol then
          table.insert(r, sw)
          placed = true
          break
        end
      end
      if not placed then table.insert(rows, { sw }) end
    end
    for _, r in ipairs(rows) do
      if #r >= 2 then
        table.sort(r, function(a, b) return (a.x or 0) < (b.x or 0) end)
        local cursorRight = (r[1].x or 0) + (r[1].width or 48) / 2
        for i = 2, #r do
          local sw = r[i]
          local hw = (sw.width or 48) / 2
          local newX = math.floor(cursorRight + gap + hw + 0.5)
          sw.x, sw.y = ClampWidgetCoords(newX, sw.y, sw.width, sw.height)
          cursorRight = sw.x + hw
        end
      end
    end
    UI.Refresh()
    UI.SetStatus(string.format("Spaced %d row(s) horizontally with %dpx gap.", #rows, gap), 0.45, 0.95, 0.60)
  end)

  local spaceVBtn = CreateStyledButton(pMu, 128, 24, "Space V (Set Gap)", 0.20, 0.34, 0.26)
  spaceVBtn:SetPoint("LEFT", spaceHBtn, "RIGHT", 8, 0)
  spaceVBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local gap = tonumber(gapEdit:GetText()) or 6
    -- Cluster into vertical columns so 2D grids (e.g. 2x2, 3x2) don't collapse into 1 column
    table.sort(list, function(a, b) return (a.x or 0) < (b.x or 0) end)
    local cols = {}
    for _, sw in ipairs(list) do
      local placed = false
      for _, c in ipairs(cols) do
        local tol = math.max(12, ((c[1].width or 48) + (sw.width or 48)) * 0.25)
        if math.abs((sw.x or 0) - (c[1].x or 0)) <= tol then
          table.insert(c, sw)
          placed = true
          break
        end
      end
      if not placed then table.insert(cols, { sw }) end
    end
    for _, c in ipairs(cols) do
      if #c >= 2 then
        table.sort(c, function(a, b) return (a.y or 0) > (b.y or 0) end)
        local cursorBottom = (c[1].y or 0) - (c[1].height or 48) / 2
        for i = 2, #c do
          local sw = c[i]
          local hh = (sw.height or 48) / 2
          local newY = math.floor(cursorBottom - gap - hh + 0.5)
          sw.x, sw.y = ClampWidgetCoords(sw.x, newY, sw.width, sw.height)
          cursorBottom = sw.y - hh
        end
      end
    end
    UI.Refresh()
    UI.SetStatus(string.format("Spaced %d column(s) vertically with %dpx gap.", #cols, gap), 0.45, 0.95, 0.60)
  end)

  local balHBtn = CreateStyledButton(pMu, 108, 24, "Balance H", 0.22, 0.28, 0.40)
  balHBtn:SetPoint("LEFT", spaceVBtn, "RIGHT", 12, 0)
  balHBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 3 then
      UI.SetStatus("Select at least 3 controls to balance spacing.", 1.0, 0.78, 0.30)
      return
    end
    PushUndo(cfg)
    table.sort(list, function(a, b) return (a.x or 0) < (b.x or 0) end)
    local firstLeft = (list[1].x or 0) - (list[1].width or 48) / 2
    local lastRight = (list[#list].x or 0) + (list[#list].width or 48) / 2
    local totalW = 0
    for _, sw in ipairs(list) do totalW = totalW + (sw.width or 48) end
    local gap = ((lastRight - firstLeft) - totalW) / (#list - 1)
    local cursorRight = firstLeft + (list[1].width or 48)
    for i = 2, #list - 1 do
      local sw = list[i]
      local hw = (sw.width or 48) / 2
      local newX = math.floor(cursorRight + gap + hw + 0.5)
      sw.x, sw.y = ClampWidgetCoords(newX, sw.y, sw.width, sw.height)
      cursorRight = sw.x + hw
    end
    UI.Refresh()
    UI.SetStatus(string.format("Balanced %d controls horizontally (~%dpx gap).", #list, math.floor(gap + 0.5)), 0.45, 0.95, 0.60)
  end)

  local balVBtn = CreateStyledButton(pMu, 108, 24, "Balance V", 0.22, 0.28, 0.40)
  balVBtn:SetPoint("LEFT", balHBtn, "RIGHT", 8, 0)
  balVBtn:SetScript("OnClick", function()
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 3 then
      UI.SetStatus("Select at least 3 controls to balance spacing.", 1.0, 0.78, 0.30)
      return
    end
    PushUndo(cfg)
    table.sort(list, function(a, b) return (a.y or 0) > (b.y or 0) end)
    local firstTop = (list[1].y or 0) + (list[1].height or 48) / 2
    local lastBottom = (list[#list].y or 0) - (list[#list].height or 48) / 2
    local totalH = 0
    for _, sw in ipairs(list) do totalH = totalH + (sw.height or 48) end
    local gap = ((firstTop - lastBottom) - totalH) / (#list - 1)
    local cursorBottom = firstTop - (list[1].height or 48)
    for i = 2, #list - 1 do
      local sw = list[i]
      local hh = (sw.height or 48) / 2
      local newY = math.floor(cursorBottom - gap - hh + 0.5)
      sw.x, sw.y = ClampWidgetCoords(sw.x, newY, sw.width, sw.height)
      cursorBottom = sw.y - hh
    end
    UI.Refresh()
    UI.SetStatus(string.format("Balanced %d controls vertically (~%dpx gap).", #list, math.floor(gap + 0.5)), 0.45, 0.95, 0.60)
  end)

  local nudgeLbl = pMu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  nudgeLbl:SetPoint("TOPLEFT", 14, -132)
  nudgeLbl:SetText("Nudge Group (1px, Shift=6px):")

  local function NudgeSelected(dx, dy)
    local cfg = GetConfig()
    local list = GetSelectedWidgets(cfg)
    if #list < 2 then return end
    PushUndo(cfg)
    local step = IsShiftKeyDown() and 6 or 1
    for _, sw in ipairs(list) do
      sw.x, sw.y = ClampWidgetCoords((sw.x or 0) + dx * step, (sw.y or 0) + dy * step, sw.width, sw.height)
    end
    UI.Refresh()
    UI.SetStatus(string.format("Nudged %d controls (%+d, %+d).", #list, dx * step, dy * step), 0.45, 0.95, 0.60)
  end

  local nLeft = CreateStyledButton(pMu, 68, 22, "< Left", 0.18, 0.24, 0.34)
  nLeft:SetPoint("LEFT", nudgeLbl, "RIGHT", 10, 0)
  nLeft:SetScript("OnClick", function() NudgeSelected(-1, 0) end)

  local nRight = CreateStyledButton(pMu, 68, 22, "Right >", 0.18, 0.24, 0.34)
  nRight:SetPoint("LEFT", nLeft, "RIGHT", 6, 0)
  nRight:SetScript("OnClick", function() NudgeSelected(1, 0) end)

  local nUp = CreateStyledButton(pMu, 60, 22, "^ Up", 0.18, 0.24, 0.34)
  nUp:SetPoint("LEFT", nRight, "RIGHT", 6, 0)
  nUp:SetScript("OnClick", function() NudgeSelected(0, 1) end)

  local nDown = CreateStyledButton(pMu, 68, 22, "v Down", 0.18, 0.24, 0.34)
  nDown:SetPoint("LEFT", nUp, "RIGHT", 6, 0)
  nDown:SetScript("OnClick", function() NudgeSelected(0, -1) end)

  local multiHint = pMu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  multiHint:SetPoint("TOPLEFT", 14, -164)
  multiHint:SetText("Tip: Hold Alt while dragging for 1px free movement (ignores grid snap). Shift+Click to add/remove controls.")

  --------------------------------------------------------------------
  -- Bottom Status & Export Action Bar
  --------------------------------------------------------------------
  local statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  statusText:SetPoint("BOTTOMLEFT", 14, 42)
  statusText:SetWidth(856)
  statusText:SetJustifyH("LEFT")
  f._statusText = statusText

  local resetDefaultBtn = CreateStyledButton(f, 114, 26, "Default Layout", 0.24, 0.20, 0.34)
  resetDefaultBtn:SetPoint("BOTTOMLEFT", 14, 10)
  resetDefaultBtn:SetScript("OnClick", function()
    PushUndo(GetConfig())
    NS.ResetCurrentConfig(false)
    ClearSelection()
    UI.Refresh()
    UI.SetStatus("Restored default HUD form layout.", 0.85, 0.88, 0.98)
  end)

  local clearFormBtn = CreateStyledButton(f, 92, 26, "Clear Form", 0.40, 0.16, 0.18)
  clearFormBtn:SetPoint("LEFT", resetDefaultBtn, "RIGHT", 6, 0)
  clearFormBtn:SetScript("OnClick", function()
    PushUndo(GetConfig())
    NS.ResetCurrentConfig(true)
    ClearSelection()
    UI.Refresh()
    UI.SetStatus("Cleared all controls from form — drag tools from the Toolbox to build from scratch.", 0.95, 0.82, 0.45)
  end)

  local undoBtn = CreateStyledButton(f, 92, 26, "Undo", 0.20, 0.26, 0.36)
  undoBtn:SetPoint("LEFT", clearFormBtn, "RIGHT", 6, 0)
  undoBtn:SetScript("OnClick", function()
    PerformUndo()
  end)
  f._undoBtn = undoBtn

  local importWABtn = CreateStyledButton(f, 112, 26, "Import !WA:2!", 0.22, 0.30, 0.42)
  importWABtn:SetPoint("LEFT", undoBtn, "RIGHT", 6, 0)
  importWABtn:SetScript("OnClick", function()
    UI.ShowImportPopup()
  end)

  local copyStrBtn = CreateStyledButton(f, 196, 26, "Generate Import String", 0.16, 0.30, 0.48)
  copyStrBtn:SetPoint("BOTTOMRIGHT", -222, 10)
  copyStrBtn:SetScript("OnClick", function()
    local str, err, count = NS.Export.BuildImportString(GetConfig())
    if not str then
      UI.SetStatus(err or "Export failed.", 1.0, 0.35, 0.35)
      return
    end
    UI.SetStatus(string.format("Generated ForeverAuras import string (%d auras, %d chars).", count or 0, #str), 0.40, 0.95, 0.55)
    UI.ShowExportPopup(str, count)
  end)

  local directBtn = CreateStyledButton(f, 200, 26, "Import Into ForeverAuras", 0.14, 0.42, 0.26)
  directBtn:SetPoint("BOTTOMRIGHT", -14, 10)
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

  f:SetScript("OnShow", function(self)
    pcall(self.RegisterEvent, self, "GET_ITEM_INFO_RECEIVED")
  end)
  f:SetScript("OnEvent", function(self, event)
    if event == "GET_ITEM_INFO_RECEIVED" and self:IsShown() then
      UI.Refresh()
    end
  end)
  f:SetScript("OnHide", function(self)
    pcall(self.UnregisterEvent, self, "GET_ITEM_INFO_RECEIVED")
    if dropdownMenu then dropdownMenu:Hide() end
    if dragGhost then dragGhost:Hide() end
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

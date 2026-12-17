local ADDON_NAME, NS = ...

local Export = {}
NS.Export = Export

local CONFIG_LS = { errorOnUnserializableType = false }
local CONFIG_DEFLATE = { level = 9 }

local function GetLibs()
  local LibSerialize = _G.ForeverAurasLibSerialize or (LibStub and LibStub("LibSerialize", true))
  local LibDeflate = LibStub and LibStub:GetLibrary("LibDeflate", true)
  return LibSerialize, LibDeflate
end

-- Encode a ForeverHuDBuilder config into a native ForeverAuras 1.4.71 !WA:2! import string
function Export.BuildImportString(cfg)
  local LibSerialize, LibDeflate = GetLibs()
  if not LibSerialize or not LibDeflate then
    return nil, "ForeverAuras serialization libraries (LibSerialize / LibDeflate) are not loaded."
  end

  local transmit, err = NS.Templates.BuildTransmitTable(cfg)
  if not transmit then
    return nil, err
  end

  local okSer, serialized = pcall(LibSerialize.SerializeEx, LibSerialize, CONFIG_LS, transmit)
  if not okSer or not serialized then
    return nil, "Serialization failed: " .. tostring(serialized)
  end

  local okComp, compressed = pcall(LibDeflate.CompressDeflate, LibDeflate, serialized, CONFIG_DEFLATE)
  if not okComp or not compressed then
    return nil, "Compression failed: " .. tostring(compressed)
  end

  local encoded = LibDeflate:EncodeForPrint(compressed)
  if not encoded then
    return nil, "Base64 print encoding failed."
  end

  local importString = "!WA:2!" .. encoded

  -- Round-trip self-check via ForeverAurasAPI when available
  if _G.ForeverAurasAPI and type(_G.ForeverAurasAPI.DecodeAuraString) == "function" then
    local decoded = _G.ForeverAurasAPI:DecodeAuraString(importString)
    if not decoded or decoded.m ~= "d" then
      return nil, "Self-verification via ForeverAurasAPI failed."
    end
  end

  return importString, nil, #transmit.c
end

-- Directly trigger ForeverAuras's native import dialog for the built HUD
function Export.DirectImport(cfg, callback)
  if InCombatLockdown() then
    return false, "Cannot open ForeverAuras import window while in combat."
  end

  local importString, err, childCount = Export.BuildImportString(cfg)
  if not importString then
    return false, err
  end

  if _G.ForeverAurasAPI and type(_G.ForeverAurasAPI.ImportAura) == "function" then
    local opened, reason = _G.ForeverAurasAPI:ImportAura(importString, callback)
    if opened then
      return true, nil, importString, childCount
    end
    return false, "ForeverAuras could not open import window: " .. tostring(reason), importString
  end

  if _G.WeakAuras and type(_G.WeakAuras.Import) == "function" then
    local ok, errMsg = pcall(_G.WeakAuras.Import, importString)
    if ok then
      return true, nil, importString, childCount
    end
    return false, tostring(errMsg), importString
  end

  return false, "ForeverAuras import API not found. Use 'Copy Import String' instead.", importString
end

-- Decode a ForeverAuras / WeakAuras !WA:2! string back into a transmit table
function Export.DecodeImportString(importString)
  local str = NS.Trim(importString or "")
  if str == "" then
    return nil, "Please paste a !WA:2! import string first."
  end

  if _G.ForeverAurasAPI and type(_G.ForeverAurasAPI.DecodeAuraString) == "function" then
    local ok, decoded, err = pcall(_G.ForeverAurasAPI.DecodeAuraString, _G.ForeverAurasAPI, str)
    if ok and type(decoded) == "table" and decoded.d then
      return decoded, nil
    end
  end

  local encoded = str:match("^!WA:2!(.+)$")
  if not encoded then
    return nil, "Unsupported format. Expected a string starting with !WA:2!."
  end

  local LibSerialize, LibDeflate = GetLibs()
  if not LibSerialize or not LibDeflate then
    return nil, "ForeverAuras serialization libraries (LibSerialize / LibDeflate) are not loaded."
  end

  local compressed = LibDeflate:DecodeForPrint(encoded)
  if not compressed then
    return nil, "Failed to decode Base64 print string."
  end

  local serialized = LibDeflate:DecompressDeflate(compressed)
  if not serialized then
    return nil, "Failed to decompress deflate payload."
  end

  local okDeser, success, transmit = pcall(LibSerialize.Deserialize, LibSerialize, serialized)
  if not okDeser or not success or type(transmit) ~= "table" or not transmit.d then
    return nil, "Failed to deserialize WeakAuras/ForeverAuras table."
  end

  return transmit, nil
end

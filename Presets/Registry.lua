local ADDON_NAME, NS = ...

local Presets = {}
NS.Presets = Presets

local registry = {}
local byId = {}

-- Register a built-in class preset.
-- def = { id, classToken, name, specScope, description, sourceUrl, build = function() return cfg end }
function NS.RegisterBuiltinPreset(def)
  if type(def) ~= "table" or not def.id or type(def.build) ~= "function" then
    return
  end
  if not byId[def.id] then
    table.insert(registry, def)
  else
    for i, existing in ipairs(registry) do
      if existing.id == def.id then
        registry[i] = def
        break
      end
    end
  end
  byId[def.id] = def
end

function NS.ListBuiltinPresets(classToken)
  local out = {}
  for _, def in ipairs(registry) do
    if not classToken or def.classToken == classToken then
      table.insert(out, def)
    end
  end
  table.sort(out, function(a, b)
    if (a.classToken or "") ~= (b.classToken or "") then
      return (a.classToken or "") < (b.classToken or "")
    end
    return (a.name or "") < (b.name or "")
  end)
  return out
end

function NS.GetBuiltinPreset(id)
  return id and byId[id] or nil
end

function NS.LoadBuiltinPreset(id)
  local def = byId[id]
  if not def then return false, "Template not found." end

  local ok, cfg = pcall(def.build)
  if not ok or type(cfg) ~= "table" then
    return false, "Failed to build template: " .. tostring(cfg)
  end

  local db = ForeverHuDBuilderDB
  if type(db) ~= "table" then
    db = {}
    ForeverHuDBuilderDB = db
  end
  -- Preserve user's snap/grid preferences when loading a built-in template
  if db.current then
    if db.current.snapToGrid ~= nil then cfg.snapToGrid = db.current.snapToGrid end
    if db.current.gridSize ~= nil then cfg.gridSize = db.current.gridSize end
  end
  db.current = NS.Templates.MigrateV1Config(cfg)
  return true, def
end

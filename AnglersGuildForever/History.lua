-- Angler's Guild - undo / redo of the last actions on spots
-- Every change made through Data.Add / Validate / Unvalidate / Delete / Restore /
-- SetSeenType / Erase is recorded with a copy of the spot before and after it.
local ADDON, ns = ...
local L = ns.L
local Data = ns.Data

local History = {}
ns.History = History

local MAX = 20
local undoStack, redoStack = {}, {}
local recording = false

local function Copy(t)
    if type(t) ~= "table" then return t end
    local c = {}
    for k, v in pairs(t) do c[k] = Copy(v) end
    return c
end

-- Puts a snapshot back in the database (nil = the spot does not exist)
local function ApplySnapshot(id, snap)
    ns.db.spots[id] = snap and Copy(snap) or nil
end

local function Push(stack, entry)
    table.insert(stack, entry)
    if #stack > MAX then table.remove(stack, 1) end
end

-- Runs fn and records the change of spot `id` (or of the spot it returns).
local function Record(labelKey, id, fn)
    if recording then return fn() end
    recording = true
    local before = id and Copy(ns.db.spots[id])
    local ok, r1, r2 = pcall(fn)
    recording = false
    if not ok then error(r1, 0) end
    local newId = id or (type(r1) == "table" and r1.id)
    if newId then
        local after = Copy(ns.db.spots[newId])
        local where = Data.ZoneName((after or before or {}).m)
        Push(undoStack, { id = newId, before = before, after = after, label = L[labelKey]:format(where) })
        redoStack = {} -- a new action cancels what could be redone
    end
    return r1, r2
end

local function Wrap(name, labelKey)
    local orig = Data[name]
    Data[name] = function(spot, ...)
        local args = { ... }
        local n = select("#", ...)
        return Record(labelKey, spot and spot.id, function() return orig(spot, unpack(args, 1, n)) end)
    end
end

Wrap("Validate", "H_VALIDATE")
Wrap("Unvalidate", "H_UNVALIDATE")
Wrap("Delete", "H_DELETE")
Wrap("Restore", "H_RESTORE")
Wrap("SetSeenType", "H_TYPE")
Wrap("Erase", "H_ERASE")
Wrap("MoveTo", "H_MOVE")

do
    local origAdd = Data.Add
    Data.Add = function(mapID, x, y, ...)
        local args = { ... }
        local n = select("#", ...)
        local existing = Data.FindNear(mapID, x, y)
        return Record("H_ADD", existing and existing.id, function()
            return origAdd(mapID, x, y, unpack(args, 1, n))
        end)
    end
end

function History.CanUndo() return #undoStack > 0 end
function History.CanRedo() return #redoStack > 0 end
function History.UndoLabel() local e = undoStack[#undoStack]; return e and e.label end
function History.RedoLabel() local e = redoStack[#redoStack]; return e and e.label end

function History.Undo()
    local e = table.remove(undoStack)
    if not e then ns.Print(L.H_NOTHING_UNDO) return end
    ApplySnapshot(e.id, e.before)
    Push(redoStack, e)
    ns.Print(L.H_UNDONE, e.label)
    ns.Refresh()
end

function History.Redo()
    local e = table.remove(redoStack)
    if not e then ns.Print(L.H_NOTHING_REDO) return end
    ApplySnapshot(e.id, e.after)
    Push(undoStack, e)
    ns.Print(L.H_REDONE, e.label)
    ns.Refresh()
end

-- Adds "Undo: ..." / "Redo: ..." lines to a menu (only when available)
function History.AddMenuLines(root)
    if not (History.CanUndo() or History.CanRedo()) then return false end
    if History.CanUndo() then
        root:CreateButton(L.M_UNDO:format(History.UndoLabel()), History.Undo)
    end
    if History.CanRedo() then
        root:CreateButton(L.M_REDO:format(History.RedoLabel()), History.Redo)
    end
    return true
end

-- Key bindings (Game Menu > Options > Keybindings > Angler's Guild)
BINDING_HEADER_ONDURSSHOALS = "Angler's Guild"
BINDING_NAME_ONDURSSHOALS_UNDO = L.BIND_UNDO
BINDING_NAME_ONDURSSHOALS_REDO = L.BIND_REDO
BINDING_NAME_ONDURSSHOALS_SEARCH = L.BIND_SEARCH

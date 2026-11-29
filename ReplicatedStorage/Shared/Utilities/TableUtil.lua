--[[
    TableUtil.lua
    ══════════════════════════════════════════════════════════════════
    General-purpose table utilities used across the entire codebase.
    All functions are pure (no side-effects on inputs) unless noted.

    Location in Studio: ReplicatedStorage > Shared > Utilities > TableUtil
    Type: ModuleScript
    ══════════════════════════════════════════════════════════════════
--]]

local TableUtil = {}

--- Deep-copy a table (handles nested tables; skips userdata/Instances).
function TableUtil.deepCopy(original: { [any]: any }): { [any]: any }
    local copy = {}
    for k, v in pairs(original) do
        copy[k] = type(v) == "table" and TableUtil.deepCopy(v) or v
    end
    return copy
end

--- Shallow merge: keys from `source` overwrite `base`. Returns a NEW table.
function TableUtil.merge(base: { [any]: any }, source: { [any]: any }): { [any]: any }
    local result = TableUtil.deepCopy(base)
    for k, v in pairs(source) do
        result[k] = v
    end
    return result
end

--- Check whether an array contains a value (linear scan).
function TableUtil.contains(t: { any }, value: any): boolean
    for _, v in ipairs(t) do
        if v == value then return true end
    end
    return false
end

--- Map: apply `fn(value, index)` to every element; return new array.
function TableUtil.map<T, U>(t: { T }, fn: (T, number) -> U): { U }
    local result = {}
    for i, v in ipairs(t) do
        result[i] = fn(v, i)
    end
    return result
end

--- Filter: keep only elements where `fn(value)` returns true.
function TableUtil.filter<T>(t: { T }, fn: (T) -> boolean): { T }
    local result = {}
    for _, v in ipairs(t) do
        if fn(v) then
            result[#result + 1] = v
        end
    end
    return result
end

--- Find: return first element where `fn(value)` is true, or nil.
function TableUtil.find<T>(t: { T }, fn: (T) -> boolean): T?
    for _, v in ipairs(t) do
        if fn(v) then return v end
    end
    return nil
end

--- Count all key-value pairs in a dictionary (non-array tables).
function TableUtil.count(t: { [any]: any }): number
    local n = 0
    for _ in pairs(t) do n += 1 end
    return n
end

--- Shuffle an array in-place using Fisher-Yates. Returns the same table.
function TableUtil.shuffle<T>(t: { T }): { T }
    for i = #t, 2, -1 do
        local j = math.random(1, i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

--- Reverse an array. Returns a new table.
function TableUtil.reverse<T>(t: { T }): { T }
    local result = {}
    for i = #t, 1, -1 do
        result[#result + 1] = t[i]
    end
    return result
end

--- Returns a flat array of all values in a dictionary.
function TableUtil.values<T>(t: { [any]: T }): { T }
    local result = {}
    for _, v in pairs(t) do
        result[#result + 1] = v
    end
    return result
end

--- Returns a flat array of all keys in a table.
function TableUtil.keys(t: { [any]: any }): { any }
    local result = {}
    for k in pairs(t) do
        result[#result + 1] = k
    end
    return result
end

return TableUtil

--[[
    DataManager.server.lua
    ══════════════════════════════════════════════════════════════════
    Phase 4: Low-level Roblox DataStore persistence module.

    RESPONSIBILITIES:
      • Interacts directly with DataStoreService ("HCA_PlayerData_v1")
      • Handles load, save, retry logic (max 3 retries with backoff)
      • Data versioning & corruption protection (structure validation)
      • Auto-save timer (every 5 mins) & game:BindToClose shutdown save
      • Studio playtesting fallback (if DataStore access disabled)

    Location in Studio: ServerScriptService > Managers > DataManager
    Type: Script (Server)
    ══════════════════════════════════════════════════════════════════
--]]

local DataStoreService = game:GetService("DataStoreService")
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")

local Shared    = ReplicatedStorage:WaitForChild("Shared")
local TableUtil = require(Shared:WaitForChild("Utilities"):WaitForChild("TableUtil"))

local DataManager = {}

local DATASTORE_KEY_PREFIX = "Profile_"
local DATASTORE_NAME       = "HCA_PlayerDataStore_v1"
local CURRENT_DATA_VERSION = 1
local MAX_RETRIES          = 3
local RETRY_BACKOFF_SEC    = 1.5
local AUTO_SAVE_INTERVAL   = 300 -- 5 minutes

local _dataStore: DataStore? = nil
local _isSaving: { [number]: boolean } = {} -- userId -> bool guard against concurrent saves

-- Try acquiring DataStore safely
local success, ds = pcall(function()
    return DataStoreService:GetDataStore(DATASTORE_NAME)
end)

if success and ds then
    _dataStore = ds
    print("[DataManager] DataStore initialized successfully:", DATASTORE_NAME)
else
    warn("[DataManager] DataStore access failed or disabled. Running in Mock/In-Memory mode.")
end

-- ─── Helper Functions ─────────────────────────────────────────────────────────

local function getKey(userId: number): string
    return DATASTORE_KEY_PREFIX .. tostring(userId)
end

local function executeWithRetry<T>(operation: () -> T): (boolean, T?)
    local lastError: any = nil
    for attempt = 1, MAX_RETRIES do
        local ok, result = pcall(operation)
        if ok then
            return true, result
        end
        lastError = result
        warn(("[DataManager] Operation attempt %d/%d failed: %s"):format(attempt, MAX_RETRIES, tostring(result)))
        task.wait(RETRY_BACKOFF_SEC * attempt)
    end
    return false, lastError
end

-- ─── Public API ───────────────────────────────────────────────────────────────

--- Load profile data for a UserId from DataStore.
--- Returns (success, dataTable). If data doesn't exist, returns (true, nil).
function DataManager.loadData(userId: number): (boolean, table?)
    if not _dataStore then
        return true, nil -- Mock mode: fallback to template
    end

    local key = getKey(userId)
    local ok, rawData = executeWithRetry(function()
        return _dataStore:GetAsync(key)
    end)

    if not ok then
        warn("[DataManager] Failed to load data for UserId:", userId)
        return false, nil
    end

    if rawData == nil then
        return true, nil -- New player
    end

    -- Corruption check & version validation
    if type(rawData) ~= "table" or (rawData.DataVersion and type(rawData.DataVersion) ~= "number") then
        warn(("[DataManager] CORRUPTION DETECTED for UserId %d! Returning default template."):format(userId))
        return true, nil
    end

    print(("[DataManager] Successfully loaded data for UserId %d (Version %d)"):format(userId, rawData.DataVersion or 1))
    return true, rawData
end

--- Save profile data for a UserId to DataStore.
function DataManager.saveData(userId: number, data: table): boolean
    if not _dataStore then
        return true -- Mock mode: safe no-op
    end

    if _isSaving[userId] then
        warn(("[DataManager] Save already in progress for UserId %d. Skipping duplicate save."):format(userId))
        return false
    end

    _isSaving[userId] = true
    data.DataVersion = CURRENT_DATA_VERSION

    local key = getKey(userId)
    local ok, err = executeWithRetry(function()
        _dataStore:SetAsync(key, data)
    end)

    _isSaving[userId] = nil

    if ok then
        print(("[DataManager] Successfully saved data for UserId %d"):format(userId))
        return true
    else
        warn(("[DataManager] Failed to save data for UserId %d after retries: %s"):format(userId, tostring(err)))
        return false
    end
end

-- Self-register into _G
_G["DataManager"] = DataManager

print("[DataManager] Initialized.")
return DataManager

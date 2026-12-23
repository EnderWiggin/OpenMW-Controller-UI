---@omw-context player|menu

local async = require 'openmw.async'
local storage = require 'openmw.storage'

local D = require 'scripts.TPABOBAP.ControllerUI.defaults'

---@class ControllerUI.Config.Main
---@field s_Mode string
---@field n_Duration number
---@field b_MapOpenState boolean
---@field b_TabSound boolean
---@field b_JournalTab boolean

---@class ControllerUI.Config
---@field main ControllerUI.Config.Main

local config = {}

---@param section openmw.storage.StorageSection
local function subscribe(section, name)
    section:subscribe(async:callback(function() config[name] = section:asTable() end))
    config[name] = section:asTable()
end

subscribe(storage.playerSection(D.Section.Main), 'main')


return config --[[@as ControllerUI.Config]]

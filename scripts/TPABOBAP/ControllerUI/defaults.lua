---@omw-context none

local MOD = 'TPA_ControllerUI'
local function section(name)
    return 'Settings/' .. MOD .. '/' .. name
end

---@class ControllerUI.Defaults
local M = {
    PageKey = MOD,
    L10N = MOD,
    Version = '1.0.0',
    Section = {
        Main = section 'Interface',
    },
    Mode = {
        Off    = 'ConfigMode_Off',
        Auto   = 'ConfigMode_Auto',
        Always = 'ConfigMode_Always',
    },
    Duration = {
        default = 0.3,
        min = 0.1,
        max = 1,
    },
}

return M

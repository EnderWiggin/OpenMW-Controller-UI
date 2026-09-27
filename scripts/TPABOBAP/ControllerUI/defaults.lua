---@omw-context none

local MOD = 'TPA_ControllerUI'
local function section(name)
    return 'Settings/' .. MOD .. '/' .. name
end

---@class ControllerUI.Defaults
local M = {
    PageKey = MOD,
    L10N = MOD,
    Version = '0.0.1-alpha',
    Section = {
        Main = section 'Interface',
    },
    Mode = {
        Off    = 'ConfigMode_Off',
        Auto   = 'ConfigMode_Auto',
        Always = 'ConfigMode_Always',
    },
}

return M

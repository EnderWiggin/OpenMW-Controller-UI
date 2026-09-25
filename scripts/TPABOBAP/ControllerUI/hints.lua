---@omw-context player


local core    = require 'openmw.core'
local input   = require 'openmw.input'
local I       = require 'openmw.interfaces'

local l10n    = core.l10n('TPA_ControllerUI')
local UI      = I.UI
local AXIS    = input.CONTROLLER_AXIS
local BUTTON  = input.CONTROLLER_BUTTON
local DEFAULT = 'Default'

local WINDOWS = {
    Map       = UI.WINDOW.Map,
    Magic     = UI.WINDOW.Magic,
    Stats     = UI.WINDOW.Stats,
    Inventory = UI.WINDOW.Inventory,
    Journal   = UI.WINDOW.Journal,
}


local FLAVORS = {
    Inventory = {
        InventoryExtender = 'IE'
    },
    Map = {
        AdvancedWorldMap = 'AWM',
    },
    Journal = {
        Questman = 'Questman',
    },
}

--TODO: L10N
local HINTS   = {
    [WINDOWS.Inventory] = {
        ---@type UIToolkit.Controller.HintList
        [FLAVORS.Inventory.InventoryExtender] = {
            { text = l10n 'Category', input = { { id = BUTTON.LeftShoulder }, { id = BUTTON.RightShoulder } } },
            { text = l10n 'Pickup',   input = { id = BUTTON.Y } },
            { text = l10n 'Use',      input = { id = BUTTON.A } },
            'separator',
            { text = l10n 'Close', input = { id = BUTTON.B } },
        },
    },
    [WINDOWS.Map] = {
        ---@type UIToolkit.Controller.HintList
        [DEFAULT] = {
            { text = l10n 'Zoom', input = { id = AXIS.RightY, axis = true } },
            { text = l10n 'Pan',  input = { { id = AXIS.LeftX, axis = true }, { id = BUTTON.A } }, combo = true },
            'separator',
            { text = l10n 'Close', input = { id = BUTTON.B } },
        },
        ---@type UIToolkit.Controller.HintList
        [FLAVORS.Map.AdvancedWorldMap] = {
            { text = l10n 'Transport', input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadRight } } },
            { text = l10n 'Menu',      input = { id = BUTTON.Y } },
            { text = l10n 'Pan',       input = { id = AXIS.RightX, axis = true }, },
            'separator',
            { text = l10n 'Close', input = { id = BUTTON.B } },
        },
    },
    [WINDOWS.Journal] = {
        ---@type UIToolkit.Controller.HintList
        [DEFAULT] = {
            { text = l10n 'Pages',  input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadDown } } },
            { text = l10n 'Scroll', input = { id = AXIS.RightY, axis = true } },
            'separator',
            { text = l10n 'Close', input = { id = BUTTON.B } },
        },
        ---@type UIToolkit.Controller.HintList
        [FLAVORS.Journal.Questman] = {
            { text = l10n 'Category', input = { { id = BUTTON.LeftShoulder }, { id = BUTTON.RightShoulder } } },
            { text = l10n 'Select',   input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadDown } } },
            { text = l10n 'Favorite', input = { id = BUTTON.Y } },
            { text = l10n 'Hide',     input = { id = BUTTON.X } },
            'separator',
            { text = l10n 'Close', input = { id = BUTTON.B } },
        },
    },
}


return {
    ---@param window string?
    ---@param flavor string?
    ---@return UIToolkit.Controller.HintList|nil
    get = function(window, flavor)
        if not window then return nil end
        flavor = flavor or DEFAULT
        local wnd = HINTS[window]
        if not wnd then return nil end
        return wnd[flavor]
    end,
    WINDOWS = WINDOWS,
    FLAVORS = FLAVORS,
}

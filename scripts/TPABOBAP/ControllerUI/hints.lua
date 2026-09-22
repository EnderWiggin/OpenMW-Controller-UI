---@omw-context player


local input   = require 'openmw.input'
local I       = require 'openmw.interfaces'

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
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        [FLAVORS.Inventory.InventoryExtender] = {
            { text = 'Category', input = { { id = BUTTON.LeftShoulder }, { id = BUTTON.RightShoulder } } },
            { text = 'Pickup',   input = { id = BUTTON.Y } },
            { text = 'Use',      input = { id = BUTTON.A } },
            'separator',
            { text = 'Close', input = { id = BUTTON.B } },
        },
    },
    [WINDOWS.Map] = {
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        [DEFAULT] = {
            { text = 'Zoom', input = { id = AXIS.RightY, axis = true } },
            { text = 'Move', input = { { id = AXIS.LeftX, axis = true }, { id = BUTTON.A } }, combo = true },
            'separator',
            { text = 'Close', input = { id = BUTTON.B } },
        },
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        [FLAVORS.Map.AdvancedWorldMap] = {
            { text = 'Transport', input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadRight } } },
            { text = 'Menu',      input = { id = BUTTON.Y } },
            { text = 'Move',      input = { id = AXIS.RightX, axis = true }, },
            'separator',
            { text = 'Close', input = { id = BUTTON.B } },
        },
    },
    [WINDOWS.Journal] = {
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        [DEFAULT] = {
            { text = 'Pages', input = { { id = BUTTON.DPadLeft }, { id = BUTTON.DPadRight }, { id = AXIS.RightY, axis = true } } },
            'separator',
            { text = 'Close', input = { id = BUTTON.B } },
        },
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        [FLAVORS.Journal.Questman] = {
            { text = 'Category', input = { { id = BUTTON.LeftShoulder }, { id = BUTTON.RightShoulder } } },
            { text = 'Select',   input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadDown } } },
            { text = 'Favorite', input = { id = BUTTON.Y } },
            { text = 'Hide',     input = { id = BUTTON.X } },
            'separator',
            { text = 'Close', input = { id = BUTTON.B } },
        },
    },
}


return {
    ---@param window string?
    ---@param flavor string?
    get = function(window, flavor)
        print('----', 'HINTS', window, flavor)
        if not window then return nil end
        flavor = flavor or DEFAULT
        local wnd = HINTS[window]
        if not wnd then return nil end
        return wnd[flavor]
    end,
    WINDOWS = WINDOWS,
    FLAVORS = FLAVORS,
}

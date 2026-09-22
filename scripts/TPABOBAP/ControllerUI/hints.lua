---@omw-context player


local input  = require 'openmw.input'

local AXIS   = input.CONTROLLER_AXIS
local BUTTON = input.CONTROLLER_BUTTON

--TODO: L10N
return {
    Inventory = {
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        IE = { -- Inventory Extender
            { text = 'Category', input = { { id = BUTTON.LeftShoulder }, { id = BUTTON.RightShoulder } } },
            { text = 'Pickup',   input = { id = BUTTON.Y } },
            { text = 'Use',      input = { id = BUTTON.A } },
            { text = 'Close',    input = { id = BUTTON.B } },
        },
    },
    Map = {
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        Default = {
            { text = 'Zoom',  input = { id = AXIS.RightY, axis = true } },
            { text = 'Move',  input = { { id = AXIS.LeftX, axis = true }, { id = BUTTON.A } }, combo = true },
            { text = 'Close', input = { id = BUTTON.B } },
        },
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        AWM = { --Advanced World Map
            { text = 'Transport', input = { { id = BUTTON.DPadUp }, { id = BUTTON.DPadRight } } },
            { text = 'Menu',      input = { id = BUTTON.Y } },
            { text = 'Move',      input = { id = AXIS.RightX, axis = true }, },
            { text = 'Close',     input = { id = BUTTON.B } },
        },
    },
    Journal = {
        ---@type ('separator'|UIToolkit.Controller.Hint)[]
        Default = {
            { text = 'Pages', input = { { id = BUTTON.DPadLeft }, { id = BUTTON.DPadRight }, { id = AXIS.RightY, axis = true } } },
            { text = 'Close', input = { id = BUTTON.B } },
        },
    },
}

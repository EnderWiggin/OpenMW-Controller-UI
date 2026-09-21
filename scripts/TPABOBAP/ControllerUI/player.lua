---@omw-context player

local async     = require 'openmw.async'
local input     = require 'openmw.input'
local ui        = require 'openmw.ui'
local util      = require 'openmw.util'
local I         = require 'openmw.interfaces'

local H         = require 'scripts.UIToolkit.helpers'
local Component = require 'scripts.UIToolkit.components.component'

local v2        = util.vector2
local UI        = I.UI
local TOOLKIT   = I.UIToolkit
local T         = TOOLKIT.Templates
local AXIS      = input.CONTROLLER_AXIS
local BUTTON    = input.CONTROLLER_BUTTON

if I.GamepadControls.isControllerMenusEnabled() then
    --TODO: warn about controller ui
    return
end

local INTERFACE = 'Interface'
---@type {Map:string, Magic:string, Stats:string, Inventory:string, Journal:string, Map:string}
local WND = UI.WINDOW

--TODO: L10N
local HINTS = {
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

local TABS = { WND.Map, WND.Inventory, WND.Magic, WND.Stats }
local tabIndex = 2

local tabs = {}
local isInterface = false
local anyWindows = false
local panel

local M = {}

function M.getTab() return TABS[tabIndex] end

function M.setTab(idx)
    tabIndex = idx
    if tabIndex > #TABS then tabIndex = 1 end
    if tabIndex < 1 then tabIndex = #TABS end
    for i = 1, #tabs do
        tabs[i]:setActive(i == tabIndex)
    end
    UI.setMode()
    UI.setMode(INTERFACE, { windows = { M.getTab() } })
end

function M.showPanel(show)
    panel.layout.props.visible = show ~= false
    TOOLKIT.update(panel)
    if show then
        TOOLKIT.Controller.setHints(M.getControllerHints(M.getTab()))
    else
        TOOLKIT.Controller.setHints(nil)
    end
end

function M.nextTab() M.setTab(tabIndex + 1) end

function M.prevTab() M.setTab(tabIndex - 1) end

local function isIEInventory()
    local IE = I.InventoryExtender
    if not IE then return false end
    local wnd = I.InventoryExtender.getWindow(WND.Inventory)
    if not wnd then return false end
    return wnd:isVisible() == true
end

---@param window string
---@return nil|('separator'|UIToolkit.Controller.Hint)[]
function M.getControllerHints(window)
    print('----', 'hints', window)
    if window == WND.Inventory then
        if isIEInventory() then
            return HINTS.Inventory.IE
        end
        return nil
    elseif window == WND.Map then
        return HINTS.Map.Default
        --return HINTS.Map.AWM
    elseif window == WND.Journal then
        return HINTS.Journal.Default
    end
end

--TODO: do we need this as a separate function?
local function init()
    local content = ui.content {
        TOOLKIT.Controller.makeAxisLayout(input.CONTROLLER_AXIS.TriggerLeft),
        T.intervalH(50),
    }

    for i = 1, #TABS do
        local name = TABS[i]
        local component = Component:new()
        component:init(TOOLKIT.Interactive.makeInteractive({
            onClick = function() M.setTab(i) end,
        }, {
            name = name,
            template = T.text(),
            props = {
                text = name, --TODO: L10N
            },
            userData = { colorable = true },
        }))
        component:setActive(i == tabIndex)
        tabs[#tabs + 1] = component
        content:add(component.element)
        content:add(T.intervalH(50))
    end
    content:add(TOOLKIT.Controller.makeAxisLayout(input.CONTROLLER_AXIS.TriggerRight))
    panel = ui.create {
        name = 'TabSwitcher',
        layer = 'Windows',
        template = T.border { background = 'solid', style = 'thick' },
        props = {
            size = v2(0, 48),
            relativeSize = v2(1, 0),
            visible = false
        },
        content = ui.content { {
            type = ui.TYPE.Flex,
            props = {
                horizontal = true,
                align = ui.ALIGNMENT.Center,
                arrange = ui.ALIGNMENT.Center,
                autoSize = false,
                relativeSize = v2(1, 1),
            },
            content = content,
        } },
    }

    input.registerTriggerHandler('Inventory', async:callback(function()
        local mode = UI.getMode()
        if isInterface then
            UI.setMode()
        elseif mode == nil then
            UI.setMode(INTERFACE, { windows = { M.getTab() } })
        end
    end))
end

init()

local function onUIModeChanged(data)
    isInterface = data.newMode == INTERFACE
    anyWindows = false
    if not isInterface then
        M.showPanel(false)
        --TODO: detect other windows for hints
        --TODO: extract window detection?
        local hints = nil
        if UI.isWindowVisible(WND.Journal) then
            hints = M.getControllerHints(WND.Journal)
        elseif UI.isWindowVisible(WND.Map) then
            print('----', 'MAAAAP')
        end
        TOOLKIT.Controller.setHints(hints)
        return
    end
    for i = 1, #TABS do
        if UI.isWindowVisible(TABS[i]) then
            anyWindows = true
            break
        end
    end
    M.showPanel(anyWindows)
end

---@param key openmw.input.KeyboardEvent
local function onKeyRelease(key)
    if not isInterface or not anyWindows then return end
    if key.code == input.KEY.LeftArrow then
        M.prevTab()
        return
    end
    if key.code == input.KEY.RightArrow then
        M.nextTab()
        return
    end
end

local pressedLT = false
local pressedRT = false
local function onFrame()
    local lt = input.getAxisValue(AXIS.TriggerLeft)
    local rt = input.getAxisValue(AXIS.TriggerRight)

    if lt > 0.55 and not pressedLT then
        pressedLT = true
        M.prevTab()
    elseif lt < 0.1 and pressedLT then
        pressedLT = false
    end

    if rt > 0.55 and not pressedRT then
        pressedRT = true
        M.nextTab()
    elseif rt < 0.1 and pressedRT then
        pressedRT = false
    end
end

return {
    engineHandlers = {
        onFrame = onFrame,
        onKeyRelease = onKeyRelease,
    },
    eventHandlers = {
        UiModeChanged = onUIModeChanged,
    },
}

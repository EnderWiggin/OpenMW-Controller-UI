---@omw-context player

local async     = require 'openmw.async'
local input     = require 'openmw.input'
local storage   = require 'openmw.storage'
local ui        = require 'openmw.ui'
local util      = require 'openmw.util'
local I         = require 'openmw.interfaces'

local H         = require 'scripts.TPABOBAP.ControllerUI.hints'
local D         = require 'scripts.TPABOBAP.ControllerUI.defaults'
local config    = require 'scripts.TPABOBAP.ControllerUI.config'
local helpers   = require 'scripts.UIToolkit.helpers'
local Component = require 'scripts.UIToolkit.components.component'

local v2        = util.vector2
local UI        = I.UI
local TOOLKIT   = I.UIToolkit
local T         = TOOLKIT.Templates
local AXIS      = input.CONTROLLER_AXIS


local questManSettings = storage.playerSection('Settings/Questman/Options')

if I.GamepadControls.isControllerMenusEnabled() then
    --TODO: warn about controller ui
    return
end


local SOURCE    = 'controller-ui'
local INTERFACE = 'Interface'
local WND       = H.WINDOWS
local getHints  = H.get


local setExternalHints = TOOLKIT.Controller.setExternalHints

---@param hints? UIToolkit.Controller.HintList
local function setHints(hints)
    setExternalHints(SOURCE, hints)
end

local function isActive()
    local mode = config.main.s_Mode
    if mode == D.Mode.Always then return true end
    if mode == D.Mode.Auto then return TOOLKIT.Controller.isControllerActive() end
    return false
end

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
        setHints(M.getInterfaceHints(M.getTab()))
    else
        setHints(nil)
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

---@param isDefault boolean
---@return boolean
local function isAWMOpened(isDefault)
    local AWM = I.AdvancedWorldMap
    if not AWM then return false end
    local menu = AWM.getMapMenu()
    if menu then return true end
    --When replacing default map AWM does not open immediately - it starts 0.05s timer
    --So we'll check config value instead
    local cfg = AWM.getConfig()
    return isDefault and cfg.main.overrideDefault
end

---@return boolean
local function isQuestManOpened()
    if not I.QuestmanData then return false end
    local override = not not questManSettings:get('OverrideJournal')
    return override
end

--Returns hints for windows of the main interface
---@param window string
---@return UIToolkit.Controller.HintList|nil
function M.getInterfaceHints(window)
    ---@type string?
    local flavor
    if window == WND.Inventory then
        if isIEInventory() then
            flavor = H.FLAVORS.Inventory.InventoryExtender
        end
    elseif window == WND.Map then
        if isAWMOpened(true) then
            flavor = H.FLAVORS.Map.AdvancedWorldMap
        end
    end
    return getHints(window, flavor)
end

--Returns hints for ui modes other than main interface
---@param mode string
---@return UIToolkit.Controller.HintList|nil
function M.getModeHints(mode)
    local window, flavor
    --TODO: detect other windows for hints
    --TODO: extract window detection?
    if mode == 'Journal' then
        if UI.isWindowVisible(WND.Journal) then
            window = WND.Journal
            if isQuestManOpened() then
                flavor = H.FLAVORS.Journal.Questman
            end
        elseif isAWMOpened(false) then
            --When AWM is opened through standalone button it uses 'Journal' mode
            window = WND.Map
            flavor = H.FLAVORS.Map.AdvancedWorldMap
        end
    end
    return getHints(window, flavor)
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
        if not isActive() then
            M.showPanel(false)
            setHints(nil)
            return
        end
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
    local newMode = data.newMode
    isInterface = newMode == INTERFACE
    anyWindows = false
    if not isActive() then
        M.showPanel(false)
        setHints(nil)
        return
    end
    if not isInterface then
        M.showPanel(false)
        setHints(M.getModeHints(newMode))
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

local function anyButtonPressed()
    for _, id in pairs(input.CONTROLLER_BUTTON) do
        if input.isControllerButtonPressed(id) then return true end
    end
    return false
end

local pressedLT = false
local pressedRT = false
local function onFrame()
    if not isInterface or not anyWindows or TOOLKIT.Popups.hasActivePopup() then return end
    --TODO: use triggers or actions instead of manual axis detection
    local lt = input.getAxisValue(AXIS.TriggerLeft)
    local rt = input.getAxisValue(AXIS.TriggerRight)

    if lt > 0.55 and not pressedLT then
        pressedLT = true
        if not anyButtonPressed() then M.prevTab() end
    elseif lt < 0.1 and pressedLT then
        pressedLT = false
    end

    if rt > 0.55 and not pressedRT then
        pressedRT = true
        if not anyButtonPressed() then M.nextTab() end
    elseif rt < 0.1 and pressedRT then
        pressedRT = false
    end
end

return {
    engineHandlers = {
        onFrame = onFrame,
    },
    eventHandlers = {
        UiModeChanged = onUIModeChanged,
    },
}

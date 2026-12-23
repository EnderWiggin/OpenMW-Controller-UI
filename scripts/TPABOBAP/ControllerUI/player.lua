---@omw-context player

local ambient   = require 'openmw.ambient'
local async     = require 'openmw.async'
local core      = require 'openmw.core'
local input     = require 'openmw.input'
local storage   = require 'openmw.storage'
local ui        = require 'openmw.ui'
local util      = require 'openmw.util'
local I         = require 'openmw.interfaces'

local H         = require 'scripts.TPABOBAP.ControllerUI.hints'
local D         = require 'scripts.TPABOBAP.ControllerUI.defaults'
local config    = require 'scripts.TPABOBAP.ControllerUI.config'
local Component = require 'scripts.UIToolkit.components.component'

local l10n      = core.l10n('TPA_ControllerUI')
local v2        = util.vector2
local UI        = I.UI
local TOOLKIT   = I.UIToolkit
local T         = TOOLKIT.Templates
local AXIS      = input.CONTROLLER_AXIS


local controllerMenus  = I.GamepadControls.isControllerMenusEnabled()
local questManSettings = storage.playerSection('Settings/Questman/Options')


local SOURCE    = 'controller-ui'
local INTERFACE = 'Interface'
local WND       = H.WINDOWS
local getHints  = H.get

local PRESS     = 0.55
local RELEASE   = 0.15


local tabs = {}
local anyWindows = false
local panel
local isInterface = false
local panelMode = false


--This is undocumented method - may be gone later
local isNativeVisible = ui['_isWindowVisible']
local isNative = isNativeVisible or function(_) return false end

local M = {}

local setExternalHints = TOOLKIT.Controller.setExternalHints

---@param hints? UIToolkit.Controller.HintList
local function setHints(hints)
    if isInterface and controllerMenus and isNative(M.getTab()) then return end
    setExternalHints(SOURCE, hints)
end

local function isActive()
    if controllerMenus then return true end
    local mode = config.main.s_Mode
    if mode == D.Mode.Always then return true end
    if mode == D.Mode.Auto then return TOOLKIT.Controller.isControllerActive() end
    return false
end

local JOURNAL = UI.MODE.Journal

--The tab strip is rebuilt when this changes: script settings do not reload scripts, and the section
--subscription below is what notices. The value is read from the section because config.lua subscribes
--to the same section for its own copy and subscriber callback order is not defined.
local mainSection = storage.playerSection(D.Section.Main)

---@return string[]
local function buildTabList()
    local res = { WND.Map, WND.Inventory, WND.Magic, WND.Stats }
    if mainSection:get('b_JournalTab') then
        res[#res + 1] = WND.Journal
    end
    return res
end

local journalTab = mainSection:get('b_JournalTab') == true
local TABS = buildTabList()
local tabIndex = 2

function M.getTab() return TABS[tabIndex] end

--Which interface windows the player may use is WindowManager::mAllowed, a bitfield a new game clears
--(disallowAll) and that chargen and the tutorial raise from MWScript (opcodeEnableInventoryMenu ->
--OpEnableWindow). There is no Lua event for those opcodes, so the set is refreshed on UI mode changes.
--WindowManager::getJournalAllowed() is (mAllowed & GW_Magic), so the Journal tab follows the Magic bit
--exactly as the engine's own Journal trigger does.
local allowedWindows = UI.getWindowsForMode(INTERFACE)

---@param tab string
---@return boolean
local function isTabAllowed(tab)
    if tab == WND.Journal then
        return allowedWindows[WND.Magic] ~= nil
    end
    return allowedWindows[tab] ~= nil
end

---The first tab the engine has enabled, or nil when it has enabled none of them.
---@return integer?
local function firstAllowedTab()
    for i = 1, #TABS do
        if isTabAllowed(TABS[i]) then
            return i
        end
    end
    return nil
end

---@param from integer
---@param step integer
---@return integer? -- nil when there is nowhere to move
local function findAllowedTab(from, step)
    local idx = from
    for _ = 1, #TABS do
        idx = idx + step
        if idx > #TABS then idx = 1 end
        if idx < 1 then idx = #TABS end
        if isTabAllowed(TABS[idx]) then return idx end
    end
    return nil
end

---Tabs the engine has not enabled yet are greyed out and swallow clicks. Tabs it has enabled stay
---reachable even when their window is off screen: UI.setMode(INTERFACE, {windows = {tab}}) hides
---every other allowed window, so an off-screen window is what a tab switch is about to show.
local function syncTabs()
    --A disallowed tab swallows clicks, so the strip must not be left sitting on one: that would
    --leave the player with no way to move. Land on the first tab the engine has enabled.
    if not isTabAllowed(TABS[tabIndex]) then
        tabIndex = firstAllowedTab() or tabIndex
    end
    for i = 1, #tabs do
        tabs[i]:setActive(i == tabIndex)
        tabs[i]:setDisabled(not isTabAllowed(TABS[i]))
    end
end

local function selectTab(idx)
    tabIndex = idx
    if tabIndex > #TABS then tabIndex = 1 end
    if tabIndex < 1 then tabIndex = #TABS end
    syncTabs()
end

--Journal is not one of the Interface windows: WindowManager::getAllowedWindowIds(GM_Inventory)
--only whitelists Map/Inventory/Magic/Stats, so the Journal tab switches UI mode instead.
local function openTab(tab)
    if tab == WND.Journal then
        UI.setMode(JOURNAL)
    else
        UI.setMode(INTERFACE, { windows = { tab } })
    end
end

--With the Journal tab on, the strip stays visible while the journal mode is open, so tabs keep cycling
local function isPanelMode(mode)
    if mode == INTERFACE then return true end
    return journalTab and mode == JOURNAL
end

function M.setTab(idx)
    selectTab(idx)
    UI.setMode()
    openTab(M.getTab())
end

---@param show boolean
---@param fullModeChange? boolean Interface is being re-entered from another UI mode, not from another interface window
function M.showPanel(show, fullModeChange)
    if show then
        local tab = M.getTab()
        if tab == WND.Journal then
            --journal is a separate mode: flavor detection lives in getModeHints,
            --and the engine's ui.lua already plays the 'book open' sound for it
            setHints(M.getModeHints(JOURNAL))
        elseif isNative(tab) then
            setHints(nil)
            if not fullModeChange then
                M.fixMapSize(tab)
            end
        else
            if config.main.b_TabSound then
                ambient.playSound('menu size')
            end
            setHints(M.getInterfaceHints(tab))
        end
    else
        setHints(nil)
    end
    panel.layout.props.visible = show ~= false
    TOOLKIT.update(panel)
end

function M.nextTab()
    local idx = findAllowedTab(tabIndex, 1)
    if idx then M.setTab(idx) end
end

function M.prevTab()
    local idx = findAllowedTab(tabIndex, -1)
    if idx then M.setTab(idx) end
end

--Undocumented method: may disappear!
local _disableNative = ui['_setWindowDisabled']

--- This method is needed because OpenMW has issues with window sizing and positioning (noticeable for Map)
--- when switching Interface mode from replaced window to native one
---@param map string
function M.fixMapSize(map)
    --if method is gone - nothing to do
    if not _disableNative then return end
    if map ~= WND.Map then return end
    local xxx = WND.Magic      -- any non-map Interface window
    _disableNative(map, true)  -- park Map: topWin invisible, no visible window → strip hides
    _disableNative(xxx, false) -- native xxx visible → cycle lands on xxx (sized off-screen-bound, doesn't matter); strip re-shown
    _disableNative(map, false) -- Map back; topWin = xxx visible → NO cycle, strip stays visible
    _disableNative(xxx, true)  -- xxx invisible → cycle lands on Map → MapWindow::setActiveControllerWindow(true) with strip visible → correct height
    _disableNative(map, false) -- idempotent; topWin = Map visible → strip visible
end

local function isIEInventory()
    local IE = I['InventoryExtender']
    if not IE then return false end
    local wnd = IE.getWindow(WND.Inventory)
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
    if not I['QuestmanData'] then return false end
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
            elseif isNative(window) then
                flavor = H.FLAVORS.Journal.Controller
            end
        elseif isAWMOpened(false) then
            --When AWM is opened through standalone button it uses 'Journal' mode
            window = WND.Map
            flavor = H.FLAVORS.Map.AdvancedWorldMap
        end
    end
    return getHints(window, flavor)
end

---@param visible boolean
local function buildStrip(visible)
    local content = ui.content {
        TOOLKIT.Controller.makeAxisLayout(input.CONTROLLER_AXIS.TriggerLeft),
    }
    local TAB_WIDTH = config.main.b_JournalTab and 80 or 100

    for i = 1, #TABS do
        local name = TABS[i]
        local component = Component:new()
        component:init(TOOLKIT.Interactive.makeInteractive({
            onClick = function() M.setTab(i) end,
        }, {
            name = name,
            template = T.text(),
            props = {
                text = l10n(name),
                size = v2(TAB_WIDTH, 48),
                textAlignH = ui.ALIGNMENT.Center,
                textAlignV = ui.ALIGNMENT.Center,
                autoSize = false,
            },
            userData = { colorable = true },
        }))
        tabs[#tabs + 1] = component
        content:add(component.element)
    end
    content:add(TOOLKIT.Controller.makeAxisLayout(input.CONTROLLER_AXIS.TriggerRight))
    syncTabs()
    return ui.create {
        name = 'TabSwitcher',
        layer = 'Windows',
        template = T.border { background = 'solid', style = 'thick' },
        props = {
            size = v2(0, 48),
            relativeSize = v2(1, 0),
            visible = visible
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
end

--Journal is the only tab whose presence is decided by a setting, and changing a script setting does not
--reload scripts, so a mid-game flip rebuilds the strip: the tab is either in the flex row or it isn't,
--and LuaFlex::updateChildren gives an invisible child no way to opt out of layout, so hiding is not enough.
local function rebuildTabs()
    journalTab = mainSection:get('b_JournalTab') == true
    TABS = buildTabList()
    local visible = panel.layout.props.visible ~= false
    for i = 1, #tabs do
        TOOLKIT.destroy(tabs[i].element)
    end
    TOOLKIT.destroy(panel, true)
    tabs = {}
    panel = buildStrip(visible)
    selectTab(tabIndex)
    panelMode = isPanelMode(UI.getMode())
    if not panelMode then
        M.showPanel(false)
        return
    end
    anyWindows = false
    for i = 1, #TABS do
        if UI.isWindowVisible(TABS[i]) then
            anyWindows = true
            break
        end
    end
    M.showPanel(anyWindows, true)
end

local function init()
    panel = buildStrip(false)

    input.registerTriggerHandler('Inventory', async:callback(function()
        if not isActive() then
            M.showPanel(false)
            setHints(nil)
            return
        end
        local mode = UI.getMode()
        if not isInterface and (mode == nil or (journalTab and mode == JOURNAL)) then
            if not isTabAllowed(M.getTab()) then
                --chargen and the tutorial enable one window at a time, and the tab the strip is sitting
                --on may not be one of them: opening it would hide the windows that are enabled
                local idx = firstAllowedTab()
                if idx then
                    M.setTab(idx)
                end
                return
            end
            local tab = M.getTab()
            if tab == WND.Journal then
                --journal is not an interface window: opening the journal from here would be a no-op
                local idx = findAllowedTab(tabIndex, 1)
                if idx then M.setTab(idx) end
            elseif tab == WND.Map and config.main.b_MapOpenState then
                --the map is set to start closed, so the trigger moves to the next tab instead
                local idx = findAllowedTab(tabIndex, 1)
                if idx then M.setTab(idx) end
            else
                UI.setMode(INTERFACE, { windows = { tab } })
            end
        end
    end))
end

init()

mainSection:subscribe(async:callback(function()
    if (mainSection:get('b_JournalTab') == true) ~= journalTab then
        rebuildTabs()
    end
end))

--Journal mode is also entered without the tab strip: by the Journal button, by reading a book or by AWM's
--standalone map. prevWindowedMode remembers the last mode that had windows open, which is what tells
--fixMapSize apart an interface reshuffle (engine sizing bug applies) from a full mode change (it does not).
local prevWindowedMode = nil

local function onUIModeChanged(data)
    local newMode = data.newMode
    isInterface = newMode == INTERFACE
    panelMode = isPanelMode(newMode)
    local fullModeChange = prevWindowedMode ~= nil and prevWindowedMode ~= INTERFACE
    if newMode then prevWindowedMode = newMode end
    --chargen and the tutorial raise the mAllowed bits from MWScript, which fires no Lua event of its
    --own, so the set is re-read here on every mode change
    allowedWindows = UI.getWindowsForMode(INTERFACE)
    syncTabs()
    anyWindows = false
    if not isActive() then
        M.showPanel(false)
        setHints(nil)
        return
    end
    if not panelMode then
        M.showPanel(false)
        setHints(M.getModeHints(newMode))
        return
    end
    if newMode == JOURNAL then
        --journal is the last tab: sync the strip to the journal that is already open
        selectTab(#TABS)
        anyWindows = UI.isWindowVisible(WND.Journal)
    else
        for i = 1, #TABS do
            local tab = TABS[i]
            if UI.isWindowVisible(tab) then
                anyWindows = true
                break
            end
        end
    end
    M.showPanel(anyWindows, fullModeChange)
end

local pressedLT = false
local pressedRT = false
local valid = false
local startedAt = nil

local function isSwitchAllowed()
    return valid
        and startedAt ~= nil
        and core.getRealTime() - startedAt < config.main.n_Duration
end

local function tryStart()
    if not startedAt then
        valid = true
        startedAt = core.getRealTime()
    else
        valid = false
    end
end

local function tryCleanup()
    if pressedLT or pressedRT then return end
    valid = false
    startedAt = nil
end

local function onFrame()
    if not panelMode or not anyWindows or TOOLKIT.Popups.hasActivePopup() then return end
    local lt = input.getAxisValue(AXIS.TriggerLeft)
    local rt = input.getAxisValue(AXIS.TriggerRight)

    if lt > PRESS and not pressedLT then
        pressedLT = true
        tryStart()
    elseif lt < RELEASE and pressedLT then
        pressedLT = false
        if isSwitchAllowed() then M.prevTab() end
        tryCleanup()
    end

    if rt > PRESS and not pressedRT then
        pressedRT = true
        tryStart()
    elseif rt < RELEASE and pressedRT then
        pressedRT = false
        if isSwitchAllowed() then M.nextTab() end
        tryCleanup()
    end
end

local function onControllerButtonPress()
    valid = false
end

return {
    engineHandlers = {
        onFrame = onFrame,
        onControllerButtonPress = onControllerButtonPress,
    },
    eventHandlers = {
        UiModeChanged = onUIModeChanged,
    },
}

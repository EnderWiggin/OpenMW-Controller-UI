---@omw-context menu

local core = require 'openmw.core'
local I    = require 'openmw.interfaces'
local D    = require 'scripts.TPABOBAP.ControllerUI.defaults'


local l10n = core.l10n(D.L10N)

I.Settings.registerPage {
    key = D.PageKey,
    l10n = D.L10N,
    name = 'SettingPageName',
    description = l10n('SettingPageDesc', { version = D.Version }),
}

I.Settings.registerGroup {
    key = D.Section.Main,
    page = D.PageKey,
    l10n = D.L10N,
    name = 'MainSettingsName',
    order = 2,
    permanentStorage = true,
    settings = {
        {
            key = 's_Mode',
            renderer = 'UIToolkit/Dropbox',
            name = 'SettingModeName',
            description = 'SettingModeDesc',
            default = D.Mode.Auto,
            argument = {
                l10n = D.L10N,
                items = { D.Mode.Off, D.Mode.Auto, D.Mode.Always },
            }
        },
        {
            key = 'n_Duration',
            renderer = 'UIToolkit/Slider',
            name = 'SettingDurationName',
            description = 'SettingDurationDesc',
            default = D.Duration.default,
            ---@type UIToolkit.SettingRenderer.Slider
            argument = {
                min = D.Duration.min,
                max = D.Duration.max,
                default = D.Duration.default,
                step = 0.005,
                roundToStep = true,
            }
        },
        {
            key = 'b_MapOpenState',
            renderer = 'checkbox',
            name = 'SettingMapOpenStateName',
            description = 'SettingMapOpenStateDesc',
            default = false,
        },
        {
            key = 'b_TabSound',
            renderer = 'checkbox',
            name = 'SettingTabSoundName',
            description = 'SettingTabSoundDesc',
            default = true,
        },
        {
            key = 'b_JournalTab',
            renderer = 'checkbox',
            name = 'SettingJournalTabName',
            description = 'SettingJournalTabDesc',
            default = false,
        },
    },
}

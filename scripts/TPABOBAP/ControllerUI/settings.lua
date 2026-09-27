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
    },
}

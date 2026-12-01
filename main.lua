--[[--
KWordle for KOReader — Wordle game plugin.

A port of KWordle (https://github.com/crizmo/KWordle) by crizmo / kurizu.

@module koplugin.kwordle
--]]

local DataStorage = require("datastorage")
local Dispatcher = require("dispatcher")
local LuaSettings = require("luasettings")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

-- Plugin-local modules must be required here: KOReader only puts the plugin
-- directory on package.path while main.lua is being loaded.
local KWordleScreen = require("kwordle_screen")

local function pluginDir()
    local source = debug.getinfo(1, "S").source
    local dir = source:match("^@(.*)[/\\][^/\\]*$")
    return dir or "plugins/kwordle.koplugin"
end
local PLUGIN_DIR = pluginDir()

math.randomseed(os.time())

local KWordle = WidgetContainer:extend{
    name = "kwordle",
    is_doc_only = false,
}

function KWordle:onDispatcherRegisterActions()
    Dispatcher:registerAction("kwordle_open", {
        category = "none",
        event = "KWordleOpen",
        title = _("KWordle"),
        general = true,
    })
end

function KWordle:init()
    self:onDispatcherRegisterActions()
    self.ui.menu:registerToMainMenu(self)
end

function KWordle:addToMainMenu(menu_items)
    menu_items.kwordle = {
        text = _("KWordle"),
        sorting_hint = "tools",
        callback = function()
            self:onKWordleOpen()
        end,
    }
end

function KWordle:getSettings()
    if not self.settings then
        self.settings = LuaSettings:open(DataStorage:getSettingsDir() .. "/kwordle.lua")
    end
    return self.settings
end

function KWordle:onKWordleOpen()
    local screen = KWordleScreen:new{
        plugin_path = self.path or PLUGIN_DIR,
        settings = self:getSettings(),
    }
    UIManager:show(screen, "flashui")
    return true
end

return KWordle

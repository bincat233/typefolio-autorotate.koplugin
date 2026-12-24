local Device = require("device")
local Event = require("ui/event")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local lfs = require("libs/libkoreader-lfs")
local _ = require("gettext")

local Screen = Device.screen

local TypeFolioAutoRotate = WidgetContainer:extend{
    name = "typefolio_autorotate",
    poll_interval = 2,
}

local function isTypeFolioAttached()
    local ok, iter, dir_obj = pcall(lfs.dir, "/sys/class/input")
    if not ok then
        return false
    end
    for entry in iter, dir_obj do
        if entry:match("^input%d+$") then
            local f = io.open("/sys/class/input/" .. entry .. "/name", "r")
            if f then
                local name = f:read("*l")
                f:close()
                if name == "rM_Keyboard" then
                    return true
                end
            end
        end
    end
    return false
end

function TypeFolioAutoRotate:init()
    self.ui.menu:registerToMainMenu(self)
    self.landscape_mode = G_reader_settings:readSetting("typefolio_landscape_mode")
        or Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
    self.last_attached = nil
    self.poll_cb = function()
        self:checkAndRotate()
        UIManager:scheduleIn(self.poll_interval, self.poll_cb)
    end
    UIManager:nextTick(function()
        self:checkAndRotate()
        UIManager:scheduleIn(self.poll_interval, self.poll_cb)
    end)
end

function TypeFolioAutoRotate:checkAndRotate()
    local attached = isTypeFolioAttached()
    if attached == self.last_attached then
        return
    end
    self.last_attached = attached
    local target = attached and self.landscape_mode or Screen.DEVICE_ROTATED_UPRIGHT
    if Screen:getRotationMode() ~= target then
        UIManager:broadcastEvent(Event:new("SetRotationMode", target))
    end
end

function TypeFolioAutoRotate:onResume()
    self:checkAndRotate()
end

function TypeFolioAutoRotate:onCloseWidget()
    if self.poll_cb then
        UIManager:unschedule(self.poll_cb)
    end
end

function TypeFolioAutoRotate:addToMainMenu(menu_items)
    menu_items.typefolio_autorotate = {
        text = _("Type Folio Auto-Rotate"),
        sorting_hint = "screen",
        sub_item_table = {
            {
                text = _("Landscape 270° (CCW)"),
                checked_func = function()
                    return self.landscape_mode == Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
                end,
                callback = function()
                    self.landscape_mode = Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
                    G_reader_settings:saveSetting("typefolio_landscape_mode", self.landscape_mode)
                    self.last_attached = nil
                    self:checkAndRotate()
                end,
            },
            {
                text = _("Landscape 90° (CW)"),
                checked_func = function()
                    return self.landscape_mode == Screen.DEVICE_ROTATED_CLOCKWISE
                end,
                callback = function()
                    self.landscape_mode = Screen.DEVICE_ROTATED_CLOCKWISE
                    G_reader_settings:saveSetting("typefolio_landscape_mode", self.landscape_mode)
                    self.last_attached = nil
                    self:checkAndRotate()
                end,
            },
        },
    }
end

return TypeFolioAutoRotate

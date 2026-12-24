local Device = require("device")
local Event = require("ui/event")
local SpinWidget = require("ui/widget/spinwidget")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local T = require("ffi/util").template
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

local function formatDPI(dpi)
    return dpi and tostring(dpi) or _("Auto")
end

function TypeFolioAutoRotate:init()
    self.ui.menu:registerToMainMenu(self)
    self.landscape_mode = G_reader_settings:readSetting("typefolio_landscape_mode")
        or Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
    self.portrait_dpi = G_reader_settings:readSetting("typefolio_portrait_dpi")
    self.landscape_dpi = G_reader_settings:readSetting("typefolio_landscape_dpi")
    self.last_attached = nil
    self.poll_cb = function()
        self:checkAndApply()
        UIManager:scheduleIn(self.poll_interval, self.poll_cb)
    end
    UIManager:nextTick(function()
        self:checkAndApply()
        UIManager:scheduleIn(self.poll_interval, self.poll_cb)
    end)
end

function TypeFolioAutoRotate:applyDPI(target_dpi)
    if self.portrait_dpi == nil and self.landscape_dpi == nil then
        return
    end
    local current_dpi = Screen.dpi_override and Screen:getDPI() or nil
    if current_dpi ~= target_dpi then
        G_reader_settings:saveSetting("screen_dpi", target_dpi)
        Device:setScreenDPI(target_dpi)
    end
end

function TypeFolioAutoRotate:checkAndApply()
    local attached = isTypeFolioAttached()
    if attached == self.last_attached then
        return
    end
    self.last_attached = attached
    local target_rot = attached and self.landscape_mode or Screen.DEVICE_ROTATED_UPRIGHT
    local target_dpi = attached and self.landscape_dpi or self.portrait_dpi
    self:applyDPI(target_dpi)
    if Screen:getRotationMode() ~= target_rot then
        UIManager:broadcastEvent(Event:new("SetRotationMode", target_rot))
    end
end

function TypeFolioAutoRotate:onResume()
    self:checkAndApply()
end

function TypeFolioAutoRotate:onCloseWidget()
    if self.poll_cb then
        UIManager:unschedule(self.poll_cb)
    end
end

function TypeFolioAutoRotate:showDPISpin(is_landscape, touchmenu_instance)
    local current = is_landscape and self.landscape_dpi or self.portrait_dpi
    local title = is_landscape and _("Set Landscape DPI") or _("Set Portrait DPI")
    local spin = SpinWidget:new{
        value = current or Screen:getDPI(),
        value_min = 90,
        value_max = 600,
        value_step = 10,
        value_hold_step = 50,
        default_value = 0,
        extra_text = _("Use Auto"),
        ok_text = _("Set DPI"),
        title_text = title,
        callback = function(widget)
            local val = (widget.value and widget.value > 0) and widget.value or nil
            if is_landscape then
                self.landscape_dpi = val
                G_reader_settings:saveSetting("typefolio_landscape_dpi", val)
            else
                self.portrait_dpi = val
                G_reader_settings:saveSetting("typefolio_portrait_dpi", val)
            end
            self.last_attached = nil
            self:checkAndApply()
            if touchmenu_instance then
                touchmenu_instance:updateItems()
            end
        end,
        extra_callback = function(widget)
            widget.value = 0
            widget.callback(widget)
        end,
    }
    UIManager:show(spin)
end

function TypeFolioAutoRotate:addToMainMenu(menu_items)
    menu_items.typefolio_autorotate = {
        text = _("Type Folio Auto-Rotate"),
        sorting_hint = "screen",
        sub_item_table = {
            {
                text_func = function()
                    return T(_("Portrait DPI (%1)"), formatDPI(self.portrait_dpi))
                end,
                keep_menu_open = true,
                callback = function(touchmenu_instance)
                    self:showDPISpin(false, touchmenu_instance)
                end,
            },
            {
                text_func = function()
                    return T(_("Landscape DPI (%1)"), formatDPI(self.landscape_dpi))
                end,
                keep_menu_open = true,
                callback = function(touchmenu_instance)
                    self:showDPISpin(true, touchmenu_instance)
                end,
            },
            {
                text = _("Landscape 270° (CCW)"),
                separator = true,
                checked_func = function()
                    return self.landscape_mode == Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
                end,
                callback = function()
                    self.landscape_mode = Screen.DEVICE_ROTATED_COUNTER_CLOCKWISE
                    G_reader_settings:saveSetting("typefolio_landscape_mode", self.landscape_mode)
                    self.last_attached = nil
                    self:checkAndApply()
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
                    self:checkAndApply()
                end,
            },
        },
    }
end

return TypeFolioAutoRotate

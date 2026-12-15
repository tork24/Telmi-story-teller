-- Telmi OS : Flam story runtime.
--
-- Emulates the host environment of the Lunii Flam (audio, progression, state,
-- context menu, timers...) on top of the C "host" API (flam_reader.h), then runs
-- the story scripts as they are. The Flam UI framework (global.lua and the UI
-- modules) is replaced by the files of this directory.
--
-- Globals set by the C side: host, FLAM_RUNTIME, FLAM_STORY, FLAM_SAVE.
-- Entry points called by the C side: flam_boot, flam_tick, flam_key, flam_save, flam_redraw.

local RT = {}
FLAM = RT

package.path = FLAM_RUNTIME .. "?.lua;" .. FLAM_STORY .. "flam/script/?.lua;" .. FLAM_STORY .. "flam/?.lua"
package.cpath = ""

-- The decrypted Flam scripts may end with NUL padding (cipher blocks): strip it before loading.
-- Stray NUL bytes inside a script (decryption artifacts) are replaced by spaces.
local function loadScript(path)
    local f = io.open(path, "rb")
    if f == nil then
        return nil, "cannot open " .. path
    end
    local content = f:read("a")
    f:close()
    content = content:gsub("%z+$", ""):gsub("%z", " ")
    return load(content, "@" .. path, "t")
end

package.searchers = {
    package.searchers[1],
    function(name)
        local path, err = package.searchpath(name, package.path)
        if path == nil then
            return "\n\t" .. err
        end
        local chunk, loadErr = loadScript(path)
        if chunk == nil then
            error("error loading module '" .. name .. "' from file '" .. path .. "':\n\t" .. loadErr, 0)
        end
        return chunk, path
    end
}

function dofile(path)
    local chunk, err = loadScript(path)
    if chunk == nil then
        error(err, 2)
    end
    return chunk()
end

RT.debug = host.fileExists(FLAM_RUNTIME .. "debug")
RT.dirty = true
RT.timers = {}
RT.lastInput = host.now()
RT.screenOn = true
RT.screenOffDelay = 30000
RT.showPause = false
RT.menuEntries = {}
RT.menu = nil
RT.lastSave = 0

function RT.log(...)
    if not RT.debug then
        return
    end
    local parts = {}
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    host.log(table.concat(parts, " "))
end

function RT.invalidate()
    RT.dirty = true
end

------------------------------------------------------------------------------
-- Paths
------------------------------------------------------------------------------

function RT.imagePath(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    name = name:gsub("%.lif$", ".png")
    return FLAM_STORY .. "images/" .. name
end

function RT.audioPath(name)
    if type(name) ~= "string" or name == "" then
        return nil
    end
    return FLAM_STORY .. "audios/" .. name
end

------------------------------------------------------------------------------
-- Serialization (saves)
------------------------------------------------------------------------------

local function serialize(value, out, seen, indent)
    local t = type(value)
    if t == "string" then
        out[#out + 1] = string.format("%q", value)
    elseif t == "number" then
        if math.type(value) == "integer" then
            out[#out + 1] = tostring(value)
        elseif value ~= value then
            out[#out + 1] = "0/0"
        elseif value == math.huge then
            out[#out + 1] = "math.huge"
        elseif value == -math.huge then
            out[#out + 1] = "-math.huge"
        else
            out[#out + 1] = string.format("%.17g", value)
        end
    elseif t == "boolean" then
        out[#out + 1] = tostring(value)
    elseif t == "table" then
        if seen[value] then
            out[#out + 1] = "nil"
            return
        end
        seen[value] = true
        out[#out + 1] = "{\n"
        for k, v in pairs(value) do
            local kt, vt = type(k), type(v)
            if (kt == "string" or kt == "number" or kt == "boolean")
                    and (vt == "string" or vt == "number" or vt == "boolean" or vt == "table") then
                out[#out + 1] = indent .. "  ["
                serialize(k, out, seen, "")
                out[#out + 1] = "] = "
                serialize(v, out, seen, indent .. "  ")
                out[#out + 1] = ",\n"
            end
        end
        out[#out + 1] = indent .. "}"
        seen[value] = nil
    else
        out[#out + 1] = "nil"
    end
end

function RT.saveTable(path, tbl)
    local out = { "return " }
    serialize(tbl, out, {}, "")
    local tmp = path .. ".tmp"
    local f = io.open(tmp, "wb")
    if f == nil then
        RT.log("save failed", path)
        return false
    end
    f:write(table.concat(out))
    f:close()
    os.remove(path)
    os.rename(tmp, path)
    return true
end

function RT.loadTable(path)
    local f = io.open(path, "rb")
    if f == nil then
        return nil
    end
    local content = f:read("a")
    f:close()
    local chunk = load(content, "=" .. path, "t", { math = math })
    if chunk == nil then
        return nil
    end
    local ok, result = pcall(chunk)
    if ok and type(result) == "table" then
        return result
    end
    return nil
end

function RT.deepcopy(value, seen)
    if type(value) ~= "table" then
        return value
    end
    seen = seen or {}
    if seen[value] then
        return seen[value]
    end
    local copy = {}
    seen[value] = copy
    for k, v in pairs(value) do
        copy[RT.deepcopy(k, seen)] = RT.deepcopy(v, seen)
    end
    return copy
end

local function saveName(name)
    return (tostring(name):gsub("[^%w_%-]", "_"))
end

function RT.save()
    if type(state) == "table" then
        RT.saveTable(FLAM_SAVE .. "state.lua", state)
    end
    RT.lastSave = host.now()
end

------------------------------------------------------------------------------
-- Timers (lv.timer equivalent)
------------------------------------------------------------------------------

local Timer = {}
Timer.__index = Timer

function Timer:reset()
    self.next = host.now() + self.period
end

function Timer:del()
    self.active = false
end

function Timer:set_repeat_count(count)
    self.repeatCount = count
end

-- repeatCount: nil or -1 = infinite
function RT.timer(cb, period, repeatCount)
    local t = setmetatable({
        cb = cb,
        period = period or 0,
        repeatCount = repeatCount or -1,
        next = host.now() + (period or 0),
        active = true
    }, Timer)
    RT.timers[#RT.timers + 1] = t
    return t
end

function RT.after(delay, cb)
    return RT.timer(cb, delay, 1)
end

local function runTimers(now)
    local active = {}
    for _, t in ipairs(RT.timers) do
        if t.active then
            active[#active + 1] = t
        end
    end
    RT.timers = active
    for _, t in ipairs(active) do
        if t.active and now >= t.next then
            if t.repeatCount > 0 then
                t.repeatCount = t.repeatCount - 1
                if t.repeatCount == 0 then
                    t.active = false
                end
            end
            t.next = now + t.period
            t.cb(t)
        end
    end
end

------------------------------------------------------------------------------
-- Flam host API emulation
------------------------------------------------------------------------------

-- audio: the firmware calls the feedback callback each second while playing,
-- and when the audio is paused / stopped.
local A = { path = nil, cb = nil, pending = false, reported = nil, lastReport = 0, volume = 50 }
RT.audioState = A

audio = {}

function audio.load(_, path, cb)
    A.path = path
    A.cb = cb
    A.pending = true
    A.reported = nil
    return 0
end

function audio.play()
    if A.pending then
        A.pending = false
        A.reported = nil
        local p = RT.audioPath(A.path)
        if p == nil or not host.audioPlay(p, true) then
            RT.log("audio not found", tostring(A.path))
        end
    elseif host.audioStatus() == "pause" then
        host.audioResume()
    end
    return 0
end

function audio.pause()
    if host.audioStatus() == "play" then
        host.audioPause()
    end
end

function audio.pause_resume()
    local status = host.audioStatus()
    if status == "play" then
        host.audioPause()
    elseif status == "pause" then
        host.audioResume()
    end
end

function audio.stop()
    A.pending = false
    host.audioStop()
end

function audio.seek(seconds)
    if type(seconds) == "number" then
        host.audioSeek(math.max(0, seconds))
    end
end

function audio.tell()
    return host.audioPosition()
end

function audio.duration()
    local d = host.audioDuration()
    if d == nil or d < 0 then
        return 0
    end
    return d
end

function audio.get_status()
    if A.pending then
        return "stop"
    end
    return host.audioStatus()
end

function audio.get_volume()
    return A.volume
end

function audio.set_volume(volume)
    A.volume = volume
end

local function audioTick(now)
    if A.cb == nil or A.pending then
        return
    end
    local status = host.audioStatus()
    if status ~= A.reported or (status == "play" and now - A.lastReport >= 1000) then
        A.reported = status
        A.lastReport = now
        A.cb(status, math.floor(host.audioPosition()))
    end
end

-- progression: named tables persisted on the SD card
local progressionCache = {}
progression = {}

function progression.load(name)
    local key = saveName(name)
    if progressionCache[key] == nil then
        progressionCache[key] = RT.loadTable(FLAM_SAVE .. "progression_" .. key .. ".lua") or {}
    end
    return RT.deepcopy(progressionCache[key])
end

function progression.save(name, tbl)
    local key = saveName(name)
    progressionCache[key] = RT.deepcopy(tbl or {})
    RT.saveTable(FLAM_SAVE .. "progression_" .. key .. ".lua", progressionCache[key])
end

screen = {
    EVENT_POWERON = 1,
    EVENT_POWEROFF = 0,
    set_state = function()
    end,
    on_state_changed = function()
    end
}

context_menu = {
    set_entries = function(entries)
        RT.menuEntries = type(entries) == "table" and entries or {}
    end
}

function goto_library()
    RT.save()
    audio.stop()
    host.exit()
end

function current_time()
    return host.now()
end

progress = 0
document = {}
window = {}
back_callback = nil

function print_mem_stat()
end

function break_gdb()
end

print = function(...)
    RT.log(...)
end

lv = setmetatable({}, {
    __index = function(_, key)
        error("Fonction graphique Flam non supportée par Telmi : lv." .. tostring(key), 2)
    end
})

------------------------------------------------------------------------------
-- Rendering
------------------------------------------------------------------------------

local ui = require("telmi-ui")

function RT.setScreen(on)
    if RT.screenOn ~= on then
        RT.screenOn = on
        host.screen(on)
    end
end

function RT.currentModule()
    if Global ~= nil and type(Global) == "table" then
        return Global.current_module
    end
    return nil
end

local function renderPause()
    ui.rect(0, 0, ui.W, ui.H, ui.colors.black, 150)
    if not ui.image("script/audio-player-pause.lif", (ui.W - 43) / 2, 70) then
        ui.rect(ui.W / 2 - 14, 76, 10, 32, ui.colors.white)
        ui.rect(ui.W / 2 + 4, 76, 10, 32, ui.colors.white)
    end
end

local function menuItems()
    local items = {}
    for _, entry in ipairs(RT.menuEntries) do
        if type(entry) == "table" and entry.title ~= nil then
            items[#items + 1] = { title = entry.title, cb = entry.cb }
        end
    end
    items[#items + 1] = { title = "Quitter l'histoire", cb = goto_library }
    return items
end

local function renderMenu()
    local m = RT.menu
    ui.rect(0, 0, ui.W, ui.H, ui.colors.black, 225)
    ui.text("Menu", 16, 12, 288, 16, true, ui.colors.accent)
    local y = 44
    for i, item in ipairs(m.items) do
        local focused = i == m.focus
        local h = ui.textHeight(item.title, 260, 16, true)
        if focused then
            ui.arrow(12, y)
        end
        ui.text(item.title, 40, y, 260, 16, true, focused and ui.colors.white or ui.colors.dim)
        y = y + h + 12
    end
end

function RT.render()
    RT.dirty = false
    host.clear(0, 0, 0)
    local m = RT.currentModule()
    if m ~= nil and type(m.render) == "function" then
        m.render()
    end
    ui.clip()
    if RT.showPause and RT.menu == nil then
        renderPause()
    end
    if RT.menu ~= nil then
        renderMenu()
    end
    host.present()
end

------------------------------------------------------------------------------
-- Context (lateral) menu, opened with the MENU button
------------------------------------------------------------------------------

local function openMenu()
    RT.menu = { items = menuItems(), focus = 1 }
    RT.invalidate()
end

local function menuKey(key)
    local m = RT.menu
    if key == "left" or key == "up" then
        m.focus = math.max(1, m.focus - 1)
    elseif key == "right" or key == "down" then
        m.focus = math.min(#m.items, m.focus + 1)
    elseif key == "ok" then
        local item = m.items[m.focus]
        RT.menu = nil
        if type(item.cb) == "function" then
            if item.cb ~= goto_library then
                Global.requestAudioStop(true, true)
            end
            item.cb()
        end
    elseif key == "back" or key == "menu" then
        RT.menu = nil
    end
    RT.invalidate()
end

------------------------------------------------------------------------------
-- Entry points
------------------------------------------------------------------------------

function flam_boot()
    state = RT.loadTable(FLAM_SAVE .. "state.lua") or {}
    local chunk, err = loadScript(FLAM_STORY .. "flam/main.lua")
    if chunk == nil then
        error(err, 0)
    end
    chunk()
    if type(setup) ~= "function" then
        error("main.lua : fonction setup() absente", 0)
    end
    setup()
    RT.invalidate()
end

function flam_tick()
    local now = host.now()
    audioTick(now)
    runTimers(now)
    local m = RT.currentModule()
    if m ~= nil and type(m.update) == "function" then
        m.update(now)
    end
    -- long audios (audio player): switch the screen off to save the battery
    if RT.screenOn and m ~= nil and m.allowScreenOff and RT.menu == nil
            and host.audioStatus() == "play" and now - RT.lastInput > RT.screenOffDelay then
        RT.setScreen(false)
    end
    if RT.dirty and RT.screenOn then
        RT.render()
    end
end

local keyAliases = { up = "left", down = "right" }

function flam_key(key)
    RT.lastInput = host.now()
    if not RT.screenOn then
        RT.setScreen(true)
        RT.render()
        return
    end

    if RT.menu ~= nil then
        menuKey(key)
    elseif key == "menu" then
        openMenu()
    elseif key == "back" then
        if type(back_callback) == "function" then
            back_callback()
        end
    else
        local m = RT.currentModule()
        local handled = false
        if m ~= nil and type(m.key) == "function" then
            handled = m.key(keyAliases[key] or key, key)
        end
        if key == "pause" and not handled then
            audio.pause_resume()
        end
    end

    if RT.dirty then
        RT.render()
    end
end

function flam_save()
    RT.save()
end

function flam_redraw()
    RT.render()
end

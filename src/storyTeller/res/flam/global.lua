-- Telmi OS : replacement of the Flam "global" module.
-- Same API as the original (used by the story scripts), without LVGL.

local RT = FLAM

---@class global
local global = {}

global.screen_width = 320
global.screen_height = 240
global.header_height = 28
global.visual_width = global.screen_width
global.visual_height = global.screen_height - global.header_height

global.current_module = nil
global.current_module_name = nil
global.loadedResources = {}
global.current_branch = nil
global.current_branch_name = nil
global.isMultiBranches = false

global.progression = require("progressionManager")
-- some stories (Coriandre) call progression.getProgression(), absent from progressionManager
if global.progression.getProgression == nil then
    global.progression.getProgression = global.progression.isStoryStarted
end

global.audioDelayTimer = nil
global.audioDelayValue = 500
global.audioDelayPath = nil
global.audioFeedbackCallback = nil
global.audioDuration = nil
global.audioCB = nil
global.audioNextHavePriority = false
global.canShowPausePanel = true

-- Default audioPlayer images
global.apDefaultCover = "player_cover.lif"
global.apDefaultBGCover = "Player_BG.lif"
global.apDefaultFGCover = "Player_FG.lif"

global.chapterViewTitle = nil
global.chapterViewDialog = nil

------------------------------------------------------------------------------
-- Back button
------------------------------------------------------------------------------

function global.setBackBehavior(backBehavior, backBehaviorArgs)
    back_callback = function()
        global.requestAudioStop(true, true)
        global.cleanCurrentModule()
        if backBehavior == nil then
            return goto_library()
        end
        if backBehaviorArgs ~= nil then
            backBehavior(backBehaviorArgs)
        else
            backBehavior()
        end
    end
end

function global.setBackModule(backModule)
    back_callback = function()
        global.requestAudioStop(true, true)
        global.cleanCurrentModule()
        global.load_module(backModule.name, backModule.version).create(backModule.args)
    end
end

function global.setBackToLibrary()
    back_callback = function()
        goto_library()
    end
end

function global.mainMenu()
    goto_library()
end

function global.clean()
    global.cleanCurrentModule()
    goto_library()
end

------------------------------------------------------------------------------
-- Misc helpers
------------------------------------------------------------------------------

function global.testCallBack(tcallback)
    return tcallback()
end

function global.reset_variables()
    state = {}
end

function global.get_effective_coords()
    return nil
end

-- Returns an image "source" (its name), its width and height
function global.load_image(path)
    local w, h = require("telmi-ui").imageSize(path)
    return path, w or 0, h or 0
end

function global.table_length(tbl)
    local count = 0
    if type(tbl) == "table" then
        for _ in pairs(tbl) do
            count = count + 1
        end
    end
    return count
end

function global.dumpTable(t, parent)
    for i, e in pairs(t) do
        if type(e) == "table" then
            global.dumpTable(e, parent .. ";" .. tostring(i))
        else
            RT.log("var: " .. parent .. ";" .. tostring(i) .. "=" .. tostring(e))
        end
    end
end

function global.memLog()
end

function global.printMemoryUsage()
end

function global.strip_chars(str)
    local accents = {
        ["à"] = "a", ["á"] = "a", ["â"] = "a", ["ã"] = "a", ["ä"] = "a", ["ç"] = "c",
        ["è"] = "e", ["é"] = "e", ["ê"] = "e", ["ë"] = "e", ["ì"] = "i", ["í"] = "i",
        ["î"] = "i", ["ï"] = "i", ["ñ"] = "n", ["ò"] = "o", ["ó"] = "o", ["ô"] = "o",
        ["õ"] = "o", ["ö"] = "o", ["ù"] = "u", ["ú"] = "u", ["û"] = "u", ["ü"] = "u",
        ["ý"] = "y", ["ÿ"] = "y", ["À"] = "A", ["Á"] = "A", ["Â"] = "A", ["Ã"] = "A",
        ["Ä"] = "A", ["Ç"] = "C", ["È"] = "E", ["É"] = "E", ["Ê"] = "E", ["Ë"] = "E",
        ["Ì"] = "I", ["Í"] = "I", ["Î"] = "I", ["Ï"] = "I", ["Ñ"] = "N", ["Ò"] = "O",
        ["Ó"] = "O", ["Ô"] = "O", ["Õ"] = "O", ["Ö"] = "O", ["Ù"] = "U", ["Ú"] = "U",
        ["Û"] = "U", ["Ü"] = "U", ["Ý"] = "Y"
    }
    local normalized = {}
    for char in string.gmatch(str, "([%z\1-\127\194-\244][\128-\191]*)") do
        normalized[#normalized + 1] = accents[char] or char
    end
    return table.concat(normalized)
end

function global.sortCollectionTable(inTable)
    local resTable = {}
    local i = 1
    for _ in pairs(inTable) do
        for _, entry in pairs(inTable) do
            if type(entry) == "table" and entry.order == i then
                table.insert(resTable, entry)
            end
        end
        i = i + 1
    end
    return resTable
end

------------------------------------------------------------------------------
-- Audio (same logic as the Flam framework: requests are delayed by 500ms)
------------------------------------------------------------------------------

function global.audioFeedback(audioState, second)
    global.audioState = audioState
    global.audioDuration = second
    if global.audioFeedbackCallback ~= nil then
        global.audioFeedbackCallback(audioState, second)
    end
    if audioState ~= "pause" then
        global.removePauseImage()
    elseif global.canShowPausePanel then
        global.showPauseImage()
    end
end

function global.audioDelayerCallback()
    if global.audioDelayPath ~= nil then
        local status = audio.get_status()
        if status == "play" then
            if global.audioNextHavePriority == true then
                global.audioFeedbackCallback = nil
                audio.stop()
            end
        elseif status == "pause" then
            global.audioFeedbackCallback = nil
            audio.stop()
        elseif status == "stop" then
            if audio.load(0, global.audioDelayPath, global.audioFeedback) == 0 then
                audio.play()
                global.audioDelayPath = nil
                global.audioFeedbackCallback = nil
                if global.audioCB ~= nil then
                    global.audioFeedbackCallback = global.audioCB
                    global.audioCB = nil
                end
            end
        end
    end
end

function global.requestAudioPlay(args)
    if args == nil or args.path == nil then
        return
    end
    global.audioDelayPath = args.path
    global.registerAudioFeedbackCb(args.AFCb)
    global.audioNextHavePriority = args.priority
    if args.showPause ~= nil then
        global.canShowPausePanel = args.showPause
    else
        global.canShowPausePanel = true
    end
    if global.audioDelayTimer ~= nil then
        global.audioDelayTimer:reset()
    else
        global.audioDelayTimer = RT.timer(global.audioDelayerCallback, global.audioDelayValue, -1)
    end
end

function global.registerAudioFeedbackCb(AFCb)
    global.audioCB = AFCb
end

function global.removeAudioFeedbackCB()
    global.audioFeedbackCallback = nil
    global.audioCB = nil
end

function global.requestAudioStop(instant, cleancb)
    if cleancb == true then
        global.removeAudioFeedbackCB()
        global.audioDelayPath = nil
    end
    if instant == true then
        if audio.get_status() ~= "stop" then
            audio.stop()
        end
    end
end

function global.showPauseImage()
    if not RT.showPause then
        RT.showPause = true
        RT.invalidate()
    end
end

function global.removePauseImage()
    if RT.showPause then
        RT.showPause = false
        RT.invalidate()
    end
end

------------------------------------------------------------------------------
-- Modules and branches
------------------------------------------------------------------------------

local function moduleFile(name)
    return FLAM_RUNTIME .. name .. ".lua"
end

function global.cleanCurrentModule()
    global.removePauseImage()
    if global.current_module ~= nil then
        local module = global.current_module
        local name = global.current_module_name
        global.current_module = nil
        global.current_module_name = nil
        if type(module.clean) == "function" then
            module.clean()
        end
        package.loaded[name] = nil
    end
    RT.invalidate()
end

function global.load_module(name, version, screenShutdownDelay, wakeUpScreen)
    global.removeAudioFeedbackCB()
    global.cleanCurrentModule()

    local moduleName = name
    if version ~= nil and version ~= "" then
        moduleName = name .. "_" .. version
    end
    local module
    if host.fileExists(moduleFile(moduleName)) then
        package.loaded[moduleName] = nil
        module = require(moduleName)
    else
        RT.log("unsupported module", moduleName)
        package.loaded["unsupported"] = nil
        module = require("unsupported")
        module.setName(moduleName)
        moduleName = "unsupported"
    end

    global.current_module = module
    global.current_module_name = moduleName

    -- new screen: wake the screen up, autosave from time to time
    RT.lastInput = host.now()
    RT.setScreen(true)
    if host.now() - RT.lastSave > 5000 then
        RT.save()
    end
    RT.invalidate()
    return module
end

function global.load_script(name, version)
    return require(name .. "_" .. version)
end

function global.loadBranch(name)
    global.cleanCurrentModule()
    global.removeCurrentBranch()
    package.loaded[name] = nil
    global.current_branch = require(name)
    global.current_branch_name = name
end

function global.removeCurrentBranch()
    global.cleanCurrentModule()
    if global.current_branch ~= nil then
        if type(global.current_branch.clear) == "function" then
            global.current_branch.clear()
        end
        package.loaded[global.current_branch_name] = nil
        global.current_branch = nil
        global.current_branch_name = nil
    end
end

function global.setDefaultAudioPlayerCover(apDefaultCover, apDefaultBGCover, apDefaultFGCover)
    global.apDefaultCover = apDefaultCover
    global.apDefaultBGCover = apDefaultBGCover
    global.apDefaultFGCover = apDefaultFGCover
end

function global.loadResource(name)
    table.insert(global.loadedResources, name)
    package.loaded[name] = nil
    return require(name)
end

function global.freeResource(name)
    package.loaded[name] = nil
    for i = #global.loadedResources, 1, -1 do
        if global.loadedResources[i] == name then
            table.remove(global.loadedResources, i)
        end
    end
end

function global.init()
end

return global

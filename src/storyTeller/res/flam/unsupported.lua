-- Telmi OS : screen shown when a story uses a Flam module that Telmi does not support yet.

local ui = require("telmi-ui")

local M = {}
local moduleName = "?"

-- any call (create, display...) shows the message
setmetatable(M, {
    __index = function(_, key)
        if key == "allowScreenOff" then
            return nil
        end
        return function()
        end
    end
})

function M.setName(name)
    moduleName = name
end

function M.key(key)
    if key == "ok" then
        goto_library()
        return true
    end
    return false
end

function M.render()
    ui.text("Écran non supporté", 16, 40, 288, 20, true, ui.colors.accent, 1)
    ui.text("Cette histoire utilise un écran Flam que Telmi ne sait pas encore afficher (" .. moduleName .. ").",
            16, 80, 288, 14, false, ui.colors.text, 1)
    ui.text("OK pour revenir aux histoires, Retour pour revenir en arrière.", 16, 150, 288, 14, false, ui.colors.grey, 1)
end

return M

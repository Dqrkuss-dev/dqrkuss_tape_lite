if Lite.off then return end -- the full version runs (shared/lite.lua)

-- The style picker. Opened with G while placing, it shows the styles (every one is open to everyone who may place
-- tape); a click picks a style, Esc or the X closes it.
local RES = GetCurrentResourceName()
local open = false
local onPick

function PickerOpen()
    return open
end

local function styleList()
    local out = {}
    for _, style in ipairs(Tape.styles()) do
        if MayUseStyle(style.name) then
            out[#out + 1] = {
                name = style.name,
                label = StyleLabel(style.name),
                image = ('https://cfx-nui-%s/textures/%s.png'):format(RES, style.texture),
            }
        end
    end
    return out
end

-- The player's /ui theme colour and size, when dqrkuss_lib runs (optional). Without it the page keeps its default look.
local function uiPreferences()
    local lib = 'dqrkuss_lib'
    if GetResourceState(lib) ~= 'started' then return {} end
    local ok, value = pcall(function() return exports[lib]:GetUIPreferences() end)
    return ok and type(value) == 'table' and value or {}
end

RegisterNUICallback('dqrkussPreferences', function(_, cb) cb(uiPreferences()) end)

AddEventHandler('dqrkuss_lib:client:uiPreferencesChanged', function(preferences)
    SendNUIMessage({ action = 'dqrkuss:preferences', data = type(preferences) == 'table' and preferences or uiPreferences() })
end)

local function close()
    if not open then return end
    open = false
    onPick = nil
    SetNuiFocus(false, false)
    SendUi('pickerClose')
end

ClosePicker = close

function OpenPicker(current, picked)
    if open then return end
    open = true
    onPick = picked
    SetNuiFocus(true, true)
    SendUi('picker', { current = current, styles = styleList(), scale = uiPreferences().scale })
end

RegisterNUICallback('pick', function(data, cb)
    local name = type(data) == 'table' and data.name
    if open and onPick and MayUseStyle(name) then onPick(name) end
    close()
    cb({ ok = true })
end)

RegisterNUICallback('close', function(_, cb)
    close()
    cb({ ok = true })
end)

AddEventHandler('onResourceStop', function(resource)
    if resource == RES and open then SetNuiFocus(false, false) end
end)

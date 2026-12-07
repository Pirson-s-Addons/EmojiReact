-- Emoji & React: emojis en el chat y en los bocadillos, y una rueda de
-- reacciones (como la Ping Wheel del juego) que se ven encima de tu personaje.
-- Solo WoW Forever.
--
-- Core/Emojis.lua    lista de emojis y conversion de texto a texturas
-- Core/Chat.lua      filtro de chat, bocadillos y cuadricula de emojis
-- Core/Reactions.lua envio/recepcion, pintar la reaccion y tecla de la rueda
-- UI/Wheel.lua       la rueda (plantilla de la Ping Wheel del juego)
-- UI/Options.lua     panel de opciones (Opciones > AddOns)

local ADDON_NAME, ns = ...

ns.DEFAULTS = {
    chatEmojis = true,
    bubbleEmojis = true,
    emoticons = true,
    pickerButton = true,
    pickerTyping = false, -- el boton solo con la caja del chat abierta (al pulsar Intro)
    autocomplete = true, -- lista de codigos al escribir ":mon" (UI/Autocomplete.lua)
    chatSize = 16,
    bubbleSize = 22,
    reactions = true,
    hideReactions = false, -- no mostrar las reacciones de los demas
    reactionEmote = false, -- hacer tambien el emote del juego (/aplaudir...)
    reactionSize = 80,
    selfHeight = 170,
    wheelScale = 1,
    recent = {}, -- ultimos emojis escritos desde el panel (ficheros)
    tones = {},  -- tono de piel elegido para cada emoji base (1..5)
    page = 1,
}

-- Huecos de la rueda (db.pages x ns.SLOTS; en cada pagina: arriba, izquierda,
-- abajo, derecha): las reacciones en orden, repitiendo si faltan
ns.DEFAULTS.pages = ns.PAGES
ns.DEFAULTS.slots = {}
for i = 1, ns.PAGES * ns.SLOTS do ns.DEFAULTS.slots[i] = ns.DefaultSlot(i) end
for _, auto in ipairs(ns.AUTO) do
    ns.DEFAULTS["auto" .. auto.key] = true
    ns.DEFAULTS["auto" .. auto.key .. "Code"] = auto.code
end

-- Completa y corrige un perfil (los de versiones anteriores pueden no traerlo todo)
local function Normalize(db)
    for key, value in pairs(ns.DEFAULTS) do
        if db[key] == nil then db[key] = type(value) == "table" and CopyTable(value) or value end
    end
    -- El tamano por defecto fue 56 (pequeno) y luego 128 (tapaba los nombres): si no se toco, al actual
    if db.reactionSize == 56 or db.reactionSize == 128 then db.reactionSize = ns.DEFAULTS.reactionSize end
    -- Paginas fuera de rango, huecos que faltan o con una reaccion quitada de la
    -- lista, y huecos de mas
    if type(db.pages) ~= "number" or db.pages < 1 then db.pages = ns.PAGES end
    db.pages = math.min(math.floor(db.pages), ns.MAX_PAGES)
    for i = 1, db.pages * ns.SLOTS do
        if not ns.REACTION_VALID[db.slots[i] or ""] then db.slots[i] = ns.DefaultSlot(i) end
    end
    for i = #db.slots, db.pages * ns.SLOTS + 1, -1 do db.slots[i] = nil end
    if db.page > db.pages then db.page = 1 end
    for _, auto in ipairs(ns.AUTO) do
        local key = "auto" .. auto.key .. "Code"
        if not ns.REACTION_VALID[db[key]] then db[key] = auto.code end
    end
end

-- Perfiles: EmojiReactProfiles (de la cuenta) guarda cada perfil por su nombre y el
-- que usa cada personaje. ns.db (y EmojiReactDB) apuntan al perfil activo; EmojiReactDB
-- solo se guarda para migrar los ajustes de antes (pasan a "Default") y se borra al salir.
local DEFAULT_PROFILE = "Default"
local function CharKey() return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?") end

local function UseProfile(name)
    local store = EmojiReactProfiles
    store.profiles[name] = store.profiles[name] or {}
    store.chars[CharKey()] = name
    ns.db = store.profiles[name]
    EmojiReactDB = ns.db
    Normalize(ns.db)
    if ns.ApplyPickerButton then ns.ApplyPickerButton() end
end

local function LoadProfiles()
    local store = EmojiReactProfiles or {}
    EmojiReactProfiles = store
    store.profiles = store.profiles or {}
    store.chars = store.chars or {}
    if not next(store.profiles) then store.profiles[DEFAULT_PROFILE] = EmojiReactDB or {} end
    local name = store.chars[CharKey()]
    UseProfile(store.profiles[name] and name or DEFAULT_PROFILE)
end

function ns.ProfileNames()
    local names = {}
    for name in pairs(EmojiReactProfiles.profiles) do names[#names + 1] = name end
    table.sort(names)
    return names
end
function ns.ProfileExists(name) return EmojiReactProfiles.profiles[name] ~= nil end
function ns.CurrentProfile() return EmojiReactProfiles.chars[CharKey()] end
function ns.SetProfile(name) UseProfile(name) end
-- Perfil nuevo con los ajustes del actual. Devuelve false si el nombre ya existe.
function ns.NewProfile(name)
    if EmojiReactProfiles.profiles[name] then return false end
    EmojiReactProfiles.profiles[name] = CopyTable(ns.db)
    UseProfile(name)
    return true
end
-- Copia los ajustes de otro perfil en el actual
function ns.CopyProfile(from)
    local source = EmojiReactProfiles.profiles[from]
    if not source or source == ns.db then return end
    local copy = CopyTable(source)
    wipe(ns.db)
    for key, value in pairs(copy) do ns.db[key] = value end
    Normalize(ns.db)
end
function ns.ResetProfile()
    wipe(ns.db)
    Normalize(ns.db)
end
-- Borra un perfil que no sea el actual ni el de por defecto; quien lo usaba vuelve al de por defecto
function ns.DeleteProfile(name)
    local store = EmojiReactProfiles
    if name == DEFAULT_PROFILE or name == ns.CurrentProfile() or not store.profiles[name] then return end
    store.profiles[name] = nil
    for char, used in pairs(store.chars) do
        if used == name then store.chars[char] = nil end
    end
end
ns.DEFAULT_PROFILE = DEFAULT_PROFILE

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(self, event, name)
    if event == "PLAYER_LOGOUT" then
        EmojiReactDB = nil -- ya va dentro de EmojiReactProfiles
        return
    end
    if name ~= ADDON_NAME then return end
    LoadProfiles()

    ns.InitChat()
    ns.InitAutocomplete()
    ns.InitReactions()
    ns.CreateOptions()
    self:UnregisterEvent("ADDON_LOADED")
end)

local _, ns = ...
local L = ns.L

-- ==========================================
-- AUTOCOMPLETAR CODIGOS (como Discord)
-- ==========================================
-- Al escribir ":" y alguna letra en la caja del chat sale, encima, la lista de
-- emojis cuyo codigo coincide (":mon" -> :monkey:, :money_mouth:...). Siempre se
-- ofrece el codigo principal, que es el de Discord (Data/EmojiData.lua), con el
-- tono de piel elegido en el panel de emojis.
--
-- Teclas: Tab completa y las flechas cambian de emoji (atajos temporales mientras
-- se ve la lista, ver BindArrows). Raton: pasar por encima elige, clic completa,
-- rueda desplaza.
-- Intro NO se toca: el OnEnterPressed del chat es de Blizzard y cambiarlo
-- contaminaria el envio (/cast y demas desde la caja se bloquearian). Tab va por
-- ChatEdit_CustomTabPressed, el gancho que Blizzard deja para los addons (lo
-- llama con securecall). Clic en una fila tambien completa.

local ROWS, ROW_H, WIDTH, MAX = 8, 22, 300, 40

local entries -- { file, code principal, codigos en minusculas }, se monta la primera vez
local function Entries()
    if entries then return entries end
    entries = {}
    for i, e in ipairs(ns.EMOJI_DATA) do
        local codes = {}
        for j = 3, #e do codes[#codes + 1] = e[j]:lower() end
        entries[i] = { file = e[1], code = e[3], codes = codes, order = i }
    end
    return entries
end

-- Mejor primero: el codigo principal (el de Discord) empieza por la consulta,
-- la contiene; despues los alias (empieza, contiene); a igualdad, el orden de
-- los datos. Asi ":mon" da :monkey: antes que :flag_mc: (alias "monaco").
function ns.AutocompleteMatches(query, max)
    query = query:lower()
    local found = {}
    for _, e in ipairs(Entries()) do
        local score
        for k, code in ipairs(e.codes) do
            local at = code:find(query, 1, true)
            if at then
                local s = (k == 1 and 1 or 3) + (at == 1 and 0 or 1)
                if not score or s < score then score = s end
            end
        end
        if score then found[#found + 1] = { e = e, score = score } end
    end
    table.sort(found, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        return a.e.order < b.e.order
    end)
    local out = {}
    for i = 1, math.min(#found, max or MAX) do out[i] = found[i].e end
    return out
end

-- Fichero que se escribe: con el tono de piel que se eligio en el panel
local function WithTone(file)
    local tone = ns.db.tones and ns.db.tones[file]
    local tones = ns.EMOJI_TONES[file]
    return tone and tones and tones[tone] or file
end

-- Consulta bajo el cursor: ":" al principio o tras un espacio y letras sin cerrar.
-- Devuelve la consulta y la posicion del ":" (desde 1).
function ns.AutocompleteQuery(text, cursor)
    local before = text:sub(1, cursor)
    local at, query = before:match("()%:([%w_+%-]+)$")
    if not at then return end
    if at > 1 and not before:sub(at - 1, at - 1):match("%s") then return end
    return query, at
end

local list = CreateFrame("Frame", "EmojiReactAutocomplete", UIParent, "TooltipBackdropTemplate")
list:SetSize(WIDTH, 30 + ROWS * ROW_H)
list:SetFrameStrata("FULLSCREEN_DIALOG")
list:SetClampedToScreen(true)
list:EnableMouse(true)
list:EnableMouseWheel(true)
list:Hide()

local header = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
header:SetPoint("TOPLEFT", 10, -9)
header:SetJustifyH("LEFT")
local hint = list:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hint:SetPoint("TOPRIGHT", -10, -9)
hint:SetText(L.AUTOCOMPLETE_HINT)

-- Barra de desplazamiento (solo indica: se mueve con la rueda y las flechas)
local track = list:CreateTexture(nil, "ARTWORK")
track:SetColorTexture(1, 1, 1, 0.06)
track:SetWidth(4)
track:SetPoint("TOPRIGHT", -6, -26)
local thumb = list:CreateTexture(nil, "OVERLAY")
thumb:SetColorTexture(1, 1, 1, 0.35)
thumb:SetWidth(4)

local results, selected, offset, box, at, cursorEnd = {}, 1, 0, nil, nil, nil
local rows = {}

local function Complete(index)
    local e = results[index]
    if not e or not box then return end
    local code = ns.CodeOf(WithTone(e.file)) or e.code
    local target = box
    -- Se sustituye ":consulta" por ":codigo: " (marcar y escribir encima)
    target:SetFocus()
    target:HighlightText(at - 1, cursorEnd)
    target:Insert(":" .. code .. ": ")
    list:Hide()
end

local function Paint()
    local shown = math.min(#results, ROWS)
    for i, row in ipairs(rows) do
        local e = results[offset + i]
        if e then
            row.icon:SetTexture(ns.EMOJI .. WithTone(e.file))
            row.text:SetText(":" .. e.code .. ":")
            row.sel:SetShown(offset + i == selected)
            row:Show()
        else
            row:Hide()
        end
    end
    list:SetHeight(30 + shown * ROW_H)
    local scrolls = #results > ROWS
    track:SetShown(scrolls)
    thumb:SetShown(scrolls)
    if scrolls then
        local height = shown * ROW_H
        track:SetHeight(height)
        thumb:SetHeight(math.max(12, height * ROWS / #results))
        thumb:SetPoint("TOPRIGHT", track, "TOPRIGHT", 0, -(height - thumb:GetHeight()) * offset / (#results - ROWS))
    end
end

local function Select(index)
    if #results == 0 then return end
    selected = (index - 1) % #results + 1
    if selected <= offset then offset = selected - 1 end
    if selected > offset + ROWS then offset = selected - ROWS end
    Paint()
end

for i = 1, ROWS do
    local row = CreateFrame("Button", nil, list)
    row:SetSize(WIDTH - 20, ROW_H)
    row:SetPoint("TOPLEFT", 6, -24 - (i - 1) * ROW_H)
    row.sel = row:CreateTexture(nil, "BACKGROUND")
    row.sel:SetAllPoints()
    row.sel:SetColorTexture(1, 1, 1, 0.12)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(18, 18)
    row.icon:SetPoint("LEFT", 4, 0)
    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.text:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.text:SetPoint("RIGHT", -4, 0)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(false)
    row:SetScript("OnEnter", function() Select(offset + i) end)
    row:SetScript("OnClick", function() Complete(offset + i) end)
    rows[i] = row
end

list:SetScript("OnMouseWheel", function(_, delta)
    offset = math.max(0, math.min(offset - delta, #results - ROWS))
    -- La seleccion sigue a la vista, para que Tab complete lo que se ve
    if selected <= offset then selected = offset + 1 end
    if selected > offset + ROWS then selected = offset + ROWS end
    Paint()
end)

-- Flechas: la caja del chat las ignora (ignoreArrows: con el chat abierto mueven
-- al personaje) y, si se le dejan, recorre su historial de mensajes. Asi que,
-- mientras se ve la lista, arriba y abajo son atajos temporales que la recorren.
-- En combate no se pueden cambiar atajos: rueda y raton.
local up = CreateFrame("Button", "EmojiReactAutocompleteUp", list)
up:SetScript("OnClick", function() Select(selected - 1) end)
local down = CreateFrame("Button", "EmojiReactAutocompleteDown", list)
down:SetScript("OnClick", function() Select(selected + 1) end)

local arrowsBound
local function BindArrows(on)
    if on == arrowsBound or InCombatLockdown() then return end
    if on then
        SetOverrideBindingClick(list, true, "UP", "EmojiReactAutocompleteUp")
        SetOverrideBindingClick(list, true, "DOWN", "EmojiReactAutocompleteDown")
    else
        ClearOverrideBindings(list)
    end
    arrowsBound = on
end
-- Al entrar en combate se sueltan (luego ya no se podria) y al salir se repone
list:RegisterEvent("PLAYER_REGEN_DISABLED")
list:RegisterEvent("PLAYER_REGEN_ENABLED")
list:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if arrowsBound then ClearOverrideBindings(self) arrowsBound = false end
    elseif self:IsShown() then
        BindArrows(true)
    end
end)

list:SetScript("OnHide", function()
    BindArrows(false)
    box = nil
end)

local function Update(editBox)
    if not ns.db.autocomplete then list:Hide() return end
    local text, cursor = editBox:GetText(), editBox:GetCursorPosition()
    local query, colon = ns.AutocompleteQuery(text or "", cursor or 0)
    results = query and ns.AutocompleteMatches(query) or {}
    if #results == 0 then list:Hide() return end
    if box ~= editBox then list:Hide() end
    box = editBox
    at, cursorEnd = colon, cursor
    selected, offset = 1, 0
    header:SetText(L.AUTOCOMPLETE_HEADER:format(":" .. query))
    list:ClearAllPoints()
    list:SetPoint("BOTTOMLEFT", editBox, "TOPLEFT", 0, 2)
    Paint()
    list:Show()
    BindArrows(true)
end

local hooked = {}
local function Hook(editBox)
    if not editBox or hooked[editBox] then return end
    hooked[editBox] = true
    editBox:HookScript("OnTextChanged", function(self) Update(self) end)
    -- Al hacer clic en la lista la caja pierde el foco: entonces no se cierra
    editBox:HookScript("OnEditFocusLost", function(self)
        if box == self and not list:IsMouseOver() then list:Hide() end
    end)
    editBox:HookScript("OnHide", function(self) if box == self then list:Hide() end end)
    -- Cajas sin gancho de Tab (la de la ventana de la hermandad no usa Tab). En las
    -- del chat ChatEdit_CustomTabPressed ya completo y cerro la lista: no hace nada.
    editBox:HookScript("OnTabPressed", function(self)
        if box == self and list:IsShown() then Complete(selected) end
    end)
end

ns.AutocompleteHook = Hook -- para los tests (una caja de chat de mentira)
ns.AutocompleteRows = rows

function ns.InitAutocomplete()
    for i = 1, (NUM_CHAT_WINDOWS or 10) do Hook(_G["ChatFrame" .. i .. "EditBox"]) end
    Hook(ns.ChatEditBox())
    -- Tab: el gancho de Blizzard para addons; se encadena con el que hubiera
    local previous = ChatEdit_CustomTabPressed
    function ChatEdit_CustomTabPressed(editBox)
        if list:IsShown() and box == editBox then
            Complete(selected)
            return true
        end
        if previous then return previous(editBox) end
    end
end

local ADDON_NAME, ns = ...
local L = ns.L

-- ==========================================
-- OPCIONES
-- ==========================================
-- Raiz "Acerca de" (UI/About.lua) y, colgando de ella, dos paneles propios con
-- la plantilla de todos los addons de Pirson (titulo, logo con version,
-- secciones en morado y "Valores por defecto"):
--   * General: el chat.
--   * Reacciones: la rueda a la vista para elegir la reaccion de cada hueco,
--     paginas que se anaden y se quitan, y el resto de ajustes de reacciones.

local HEADER = "|cffC47FF3"
local GOLD = "|cffffff00"
-- Margen izquierdo y derecho iguales (el del logo); la columna de la derecha va
-- pegada al borde derecho y todo se reajusta al cambiar el ancho de la ventana.
local X, RIGHT = 16, 38
local SLIDER_W = 240
-- Los paneles leen y escriben siempre el perfil activo (ns.db cambia al cambiar de perfil)
local DB = setmetatable({}, {
    __index = function(_, key) return ns.db[key] end,
    __newindex = function(_, key, value) ns.db[key] = value end,
})

local function AddTooltip(widget, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(text, nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Panel vacio con titulo, logo y version, y los controles de la plantilla.
-- Cada control se apunta en ui.widgets y se refresca en OnShow.
local function NewPanel(titleText)
    local db = DB
    local panel = CreateFrame("Frame")
    panel:Hide() -- nace oculto: si no, el Show() al abrir la categoria no dispara OnShow
    local ui = { panel = panel, widgets = {}, labels = {} }

    -- Los textos de la columna izquierda no pueden meterse bajo los deslizadores
    local function FitLabels()
        local width = math.max(120, panel:GetWidth() - X - RIGHT - SLIDER_W - 60)
        for _, label in ipairs(ui.labels) do label:SetWidth(width) end
    end
    panel:SetScript("OnSizeChanged", FitLabels)

    function ui.Header(y, text)
        local fs = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        fs:SetPoint("TOPLEFT", X, y)
        fs:SetText(HEADER .. text .. "|r")
        return fs
    end

    function ui.Separator(y)
        local line = panel:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(1, 1, 1, 0.1)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", X, y)
        line:SetPoint("TOPRIGHT", -RIGHT, y)
    end

    function ui.Checkbox(key, label, tooltip, y, onChange)
        local cb = CreateFrame("CheckButton", "EmojiReact_" .. key, panel, "InterfaceOptionsCheckButtonTemplate")
        cb:SetPoint("TOPLEFT", X, y)
        local text = _G[cb:GetName() .. "Text"]
        text:SetText(label)
        text:SetJustifyH("LEFT")
        ui.labels[#ui.labels + 1] = text
        cb:SetScript("OnClick", function(self)
            db[key] = self:GetChecked() and true or false
            if onChange then onChange() end
        end)
        AddTooltip(cb, tooltip)
        cb.Refresh = function(self) self:SetChecked(db[key]) end
        ui.widgets[#ui.widgets + 1] = cb
        return cb
    end

    -- En la columna de la derecha, o en la izquierda con left = true
    function ui.Slider(key, label, tooltip, y, min, max, step, onChange, left)
        local slider = CreateFrame("Slider", "EmojiReact_" .. key, panel, "OptionsSliderTemplate")
        if left then slider:SetPoint("TOPLEFT", X + 10, y) else slider:SetPoint("TOPRIGHT", -RIGHT, y) end
        slider:SetWidth(SLIDER_W)
        slider:SetMinMaxValues(min, max)
        slider:SetValueStep(step)
        slider:SetObeyStepOnDrag(true)
        local name = slider:GetName()
        _G[name .. "Low"]:SetText(min)
        _G[name .. "High"]:SetText(max)
        local function Label() _G[name .. "Text"]:SetText(label .. ": " .. db[key]) end
        slider:SetScript("OnValueChanged", function(_, value)
            value = math.floor(value / step + 0.5) * step
            if value == db[key] then return end
            db[key] = value
            Label()
            if onChange then onChange() end
        end)
        AddTooltip(slider, tooltip)
        slider.Refresh = function(self)
            self:SetValue(db[key])
            Label()
            if onChange then onChange() end
        end
        ui.widgets[#ui.widgets + 1] = slider
        return slider
    end

    function ui.Button(text, width, tooltip, onClick, parent)
        local b = CreateFrame("Button", nil, parent or panel, "UIPanelButtonTemplate")
        b:SetSize(width, 26)
        b:SetText(text)
        b:SetScript("OnClick", onClick)
        if tooltip then AddTooltip(b, tooltip) end
        return b
    end

    function ui.Refresh()
        FitLabels()
        for _, widget in ipairs(ui.widgets) do widget:Refresh() end
        if ui.OnRefresh then ui.OnRefresh() end
    end
    panel:SetScript("OnShow", ui.Refresh)

    -- "Valores por defecto" de los ajustes de este panel
    function ui.ResetButton(keys, y, after)
        local reset = ui.Button(L.DEFAULTS, 180, nil, function()
            for _, key in ipairs(keys) do
                local value = ns.DEFAULTS[key]
                db[key] = type(value) == "table" and CopyTable(value) or value
            end
            if after then after() end
            ui.Refresh()
        end)
        reset:SetPoint("TOPLEFT", X, y)
        return reset
    end

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", X, -16)
    title:SetText(titleText)

    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetSize(110, 110)
    logo:SetPoint("TOPRIGHT", -RIGHT, -5)
    logo:SetTexture(ns.LOGO)
    ui.logo = logo

    local version = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    version:SetPoint("TOP", logo, "BOTTOM", 0, -2)
    version:SetText("v" .. (C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version") or "?"))

    return ui
end

-- ==========================================
-- GENERAL (CHAT)
-- ==========================================

local function CreateGeneral()
    local db = DB
    local ui = NewPanel(L.OPTIONS_TITLE)
    ui.Header(-60, L.CHAT_HEADER)
    ui.Checkbox("chatEmojis", L.CHAT_EMOJIS, L.CHAT_EMOJIS_TOOLTIP, -88)
    ui.Checkbox("bubbleEmojis", L.BUBBLE_EMOJIS, L.BUBBLE_EMOJIS_TOOLTIP, -120)
    ui.Checkbox("emoticons", L.EMOTICONS, L.EMOTICONS_TOOLTIP, -152)
    ui.Checkbox("autocomplete", L.AUTOCOMPLETE, L.AUTOCOMPLETE_TOOLTIP, -184)
    -- "Solo al escribir" cuelga del boton: sangrada y atenuada si el boton esta apagado
    local typing
    local function Dependent()
        typing:SetEnabled(db.pickerButton)
        typing:SetAlpha(db.pickerButton and 1 or 0.5)
    end
    ui.Checkbox("pickerButton", L.PICKER_BUTTON, L.PICKER_BUTTON_TOOLTIP, -216, function()
        ns.ApplyPickerButton()
        Dependent()
    end)
    typing = ui.Checkbox("pickerTyping", L.PICKER_TYPING, L.PICKER_TYPING_TOOLTIP, -248, ns.ApplyPickerButton)
    typing:SetPoint("TOPLEFT", X + 20, -248)
    ui.OnRefresh = Dependent
    ui.Separator(-290)

    -- Tamanos, cada uno con una muestra de como se veran los emojis
    ui.Header(-306, L.SIZES_HEADER)
    local SAMPLE = ":joy: :heart_eyes: :thumbsup: :fire:"
    local function Preview(slider, key)
        local fs = ui.panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        fs:SetPoint("TOP", slider, "BOTTOM", 0, -24)
        return function() fs:SetText(ns.Emojify(SAMPLE, db[key], false)) end
    end
    local chatPreview, bubblePreview
    local chat = ui.Slider("chatSize", L.CHAT_SIZE, L.CHAT_SIZE_TOOLTIP, -354, 10, 32, 1,
        function() if chatPreview then chatPreview() end end, true)
    local bubble = ui.Slider("bubbleSize", L.BUBBLE_SIZE, L.BUBBLE_SIZE_TOOLTIP, -354, 10, 40, 1,
        function() if bubblePreview then bubblePreview() end end)
    chatPreview, bubblePreview = Preview(chat, "chatSize"), Preview(bubble, "bubbleSize")
    ui.Separator(-454)
    ui.ResetButton({ "chatEmojis", "bubbleEmojis", "emoticons", "autocomplete", "pickerButton", "pickerTyping",
        "chatSize", "bubbleSize" }, -470, ns.ApplyPickerButton)
    return ui.panel
end

-- ==========================================
-- REACCIONES
-- ==========================================
-- Arriba la rueda como se ve en el juego (fondo y marco de la Ping Wheel) con
-- los 4 huecos de la pagina elegida: clic en un hueco y luego en una reaccion
-- de la cuadricula. Debajo, las paginas: ver, anadir (+) y quitar la actual (-).

local WHEEL, SLOT, RADIUS = 210, 52, 70
-- Orden de la rueda del juego: 1 arriba, 2 izquierda, 3 abajo, 4 derecha
local SLOT_OFFSETS = { { 0, RADIUS }, { -RADIUS, 0 }, { 0, -RADIUS }, { RADIUS, 0 } }
-- Cuadricula por paginas: celdas de tamano fijo en GRID_ROWS filas, tantas columnas
-- como quepan; abajo, flechas de pagina (tambien con la rueda del raton)
local GRID_ROWS, GRID_CELL, GRID_PAD, GRID_NAV = 2, 52, 8, 26

local function CreateReactions()
    local db = DB
    local ui = NewPanel(L.REACTIONS_TITLE)
    local panel = ui.panel
    local reactionWidgets = {}
    local page, selected = 1, 1

    -- Todo lo de este panel cuelga de "Activar reacciones"
    local function UpdateEnabled()
        for _, widget in ipairs(reactionWidgets) do
            widget:SetEnabled(db.reactions)
            widget:SetAlpha(db.reactions and 1 or 0.5)
        end
    end

    ui.Header(-56, L.WHEEL_HEADER)

    -- Vista previa de la rueda
    local wheel = CreateFrame("Frame", nil, panel)
    wheel:SetSize(WHEEL, WHEEL)
    wheel:SetPoint("TOPLEFT", X + 6, -80)
    local bg = wheel:CreateTexture(nil, "BACKGROUND")
    bg:SetAtlas("Radial_Wheel_BG")
    bg:SetAllPoints()
    local ring = wheel:CreateTexture(nil, "BORDER")
    ring:SetAtlas("Radial_Wheel_Frame_Count_" .. ns.SLOTS)
    ring:SetAllPoints()
    local pageLabel = wheel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    pageLabel:SetPoint("CENTER")

    -- Cuadricula con todas las reacciones, a la derecha de la rueda
    local pick = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    pick:SetPoint("TOPLEFT", wheel, "TOPRIGHT", 24, -4)
    pick:SetText(GOLD .. L.PICK_HEADER .. "|r")
    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", pick, "BOTTOMLEFT", 0, -6)
    hint:SetPoint("RIGHT", ui.logo, "LEFT", -10, 0) -- sin meterse bajo el logo
    hint:SetJustifyH("LEFT")
    hint:SetText(L.PICK_HINT)
    local selectedText = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    selectedText:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -10)
    selectedText:SetPoint("RIGHT", ui.logo, "LEFT", -10, 0)
    selectedText:SetJustifyH("LEFT")

    local slots, cells, tabs = {}, {}, {}
    local Refresh
    local gridPage, gridPer, gridStyle = 1, 1, nil

    local function Index(i) return (page - 1) * ns.SLOTS + (i or selected) end

    local function Mark(button, on)
        button.mark:SetShown(on)
    end

    local function NewMark(button, size)
        button.mark = button:CreateTexture(nil, "OVERLAY")
        button.mark:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        button.mark:SetBlendMode("ADD")
        button.mark:SetSize(size, size)
        button.mark:SetPoint("CENTER")
        button.mark:Hide()
    end

    for i = 1, ns.SLOTS do
        local slot = CreateFrame("Button", nil, wheel)
        slot:SetSize(SLOT, SLOT)
        slot:SetPoint("CENTER", SLOT_OFFSETS[i][1], SLOT_OFFSETS[i][2])
        slot.icon = slot:CreateTexture(nil, "ARTWORK")
        slot.icon:SetAllPoints()
        slot:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        NewMark(slot, SLOT * 1.8)
        slot:SetScript("OnClick", function()
            selected = i
            Refresh()
        end)
        AddTooltip(slot, L.SLOT_TOOLTIP)
        slots[i] = slot
        reactionWidgets[#reactionWidgets + 1] = slot
    end

    local grid = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    grid:SetPoint("TOPLEFT", selectedText, "BOTTOMLEFT", 0, -8)
    grid:SetPoint("RIGHT", panel, "RIGHT", -RIGHT, 0)
    grid:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12, insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    grid:SetBackdropColor(0, 0, 0, 0.5)
    grid:SetBackdropBorderColor(0.6, 0.6, 0.6, 0.8)

    grid:SetHeight(GRID_ROWS * GRID_CELL + 2 * GRID_PAD + GRID_NAV)

    local function PageButton(dir)
        local b = CreateFrame("Button", nil, grid)
        b:SetSize(GRID_NAV, GRID_NAV)
        local tex = "Interface\\Buttons\\UI-SpellbookIcon-" .. (dir < 0 and "Prev" or "Next") .. "Page-"
        b:SetNormalTexture(tex .. "Up")
        b:SetPushedTexture(tex .. "Down")
        b:SetDisabledTexture(tex .. "Disabled")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        return b
    end
    local gridNav = grid:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    gridNav:SetPoint("BOTTOM", 0, GRID_PAD + 6)
    local prev, next = PageButton(-1), PageButton(1)
    prev:SetPoint("RIGHT", gridNav, "LEFT", -6, 0)
    next:SetPoint("LEFT", gridNav, "RIGHT", 6, 0)

    -- Solo las celdas de la pagina que se ve, centradas en la caja
    local function LayoutGrid()
        local width = grid:GetWidth() - 2 * GRID_PAD
        if width <= 0 then return end
        local cols = math.max(1, math.floor(width / GRID_CELL))
        gridPer = cols * GRID_ROWS
        -- Solo las del estilo de la pestana elegida (nil = todas)
        local shown = {}
        for _, cell in ipairs(cells) do
            if not gridStyle or (ns.REACTION_STYLE[cell.code] or "SIMPLE") == gridStyle then
                shown[#shown + 1] = cell
                cell.index = #shown
            else
                cell:Hide()
            end
        end
        local pages = math.max(1, math.ceil(#shown / gridPer))
        gridPage = math.max(1, math.min(gridPage, pages))
        local first = (gridPage - 1) * gridPer
        local left = GRID_PAD + (width - cols * GRID_CELL) / 2
        for i, cell in ipairs(shown) do
            local k = i - 1 - first
            cell:SetShown(k >= 0 and k < gridPer)
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", grid, "TOPLEFT",
                left + 2 + k % cols * GRID_CELL, -GRID_PAD - 2 - math.floor(k / cols) * GRID_CELL)
        end
        gridNav:SetText(gridPage .. " / " .. pages)
        prev:SetEnabled(db.reactions and gridPage > 1)
        next:SetEnabled(db.reactions and gridPage < pages)
    end
    local function TurnGrid(delta)
        if not db.reactions then return end
        gridPage = gridPage + delta
        LayoutGrid()
    end
    prev:SetScript("OnClick", function() TurnGrid(-1) end)
    next:SetScript("OnClick", function() TurnGrid(1) end)
    grid:EnableMouseWheel(true)
    grid:SetScript("OnMouseWheel", function(_, delta) TurnGrid(-delta) end)
    grid:SetScript("OnSizeChanged", LayoutGrid)

    -- Pestanas de estilo encima de la cuadricula, a la derecha: Todas, Simple, Warcraft...
    local styleTabs, lastTab = {}, nil
    local function SetStyle(style)
        gridStyle, gridPage = style, 1
        for s, tab in pairs(styleTabs) do
            if s == (style or "ALL") then tab:LockHighlight() else tab:UnlockHighlight() end
        end
        LayoutGrid()
    end
    local styleList = { "ALL" }
    for _, s in ipairs(ns.STYLES) do styleList[#styleList + 1] = s end
    for i = #styleList, 1, -1 do
        local s = styleList[i]
        local tab = ui.Button(L["STYLE_" .. s], 80, L.STYLE_TOOLTIP, function() SetStyle(s ~= "ALL" and s or nil) end)
        if lastTab then
            tab:SetPoint("RIGHT", lastTab, "LEFT", -2, 0)
        else
            tab:SetPoint("BOTTOMRIGHT", grid, "TOPRIGHT", 0, 2)
        end
        lastTab, styleTabs[s] = tab, tab
        reactionWidgets[#reactionWidgets + 1] = tab
    end

    for i, code in ipairs(ns.REACTIONS) do
        local cell = CreateFrame("Button", nil, grid)
        local back = cell:CreateTexture(nil, "BACKGROUND")
        back:SetColorTexture(1, 1, 1, 0.06)
        back:SetAllPoints()
        cell:SetSize(GRID_CELL - 4, GRID_CELL - 4)
        cell:SetNormalTexture(ns.REACTION .. code)
        cell:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        NewMark(cell, GRID_CELL * 1.7)
        cell:SetScript("OnClick", function()
            db.slots[Index()] = code
            Refresh()
        end)
        cell:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns.ReactionName(code))
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
        cell.code = code
        cells[i] = cell
        reactionWidgets[#reactionWidgets + 1] = cell
    end
    SetStyle(nil)

    -- Paginas: una pestana por pagina, "+" anade una al final, "-" quita la actual
    local pagesLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    -- Debajo de la rueda y de la cuadricula: con muchas paginas las pestanas pasan bajo ella
    pagesLabel:SetPoint("TOPLEFT", X + 4, -328)
    pagesLabel:SetText(L.SLOTS)

    for p = 1, ns.MAX_PAGES do
        local tab = ui.Button(p, 26, L.PAGE_TOOLTIP, function()
            page = p
            Refresh()
        end)
        tab:SetPoint("LEFT", pagesLabel, "RIGHT", 8 + (p - 1) * 28, 0)
        tabs[p] = tab
        reactionWidgets[#reactionWidgets + 1] = tab
    end
    local add = ui.Button("+", 26, L.ADD_PAGE_TOOLTIP, function()
        ns.AddPage()
        page = db.pages
        Refresh()
    end)
    local remove = ui.Button("-", 26, L.REMOVE_PAGE_TOOLTIP, function()
        ns.RemovePage(page)
        page = math.min(page, db.pages)
        Refresh()
    end)
    reactionWidgets[#reactionWidgets + 1] = add
    reactionWidgets[#reactionWidgets + 1] = remove

    function Refresh()
        page = math.min(page, db.pages)
        pageLabel:SetText(page .. "/" .. db.pages)
        local current = db.slots[Index()]
        for i, slot in ipairs(slots) do
            slot.icon:SetTexture(ns.REACTION .. db.slots[Index(i)])
            Mark(slot, i == selected)
        end
        for _, cell in ipairs(cells) do
            Mark(cell, cell.code == current)
            -- La pagina de la cuadricula con la reaccion del hueco elegido
            if cell.code == current and type(cell.index) == "number" and (not gridStyle or (ns.REACTION_STYLE[cell.code] or "SIMPLE") == gridStyle) then
                gridPage = math.ceil(cell.index / gridPer)
            end
        end
        selectedText:SetText(L.SLOT_SELECTED:format(selected, ns.ReactionName(current)))
        -- Pestanas de las paginas que hay, y +/- detras de la ultima
        for p, tab in ipairs(tabs) do
            tab:SetShown(p <= db.pages)
            if p == page then tab:LockHighlight() else tab:UnlockHighlight() end
        end
        add:SetPoint("LEFT", tabs[db.pages], "RIGHT", 8, 0)
        remove:SetPoint("LEFT", add, "RIGHT", 2, 0)
        UpdateEnabled()
        add:SetEnabled(db.reactions and db.pages < ns.MAX_PAGES)
        remove:SetEnabled(db.reactions and db.pages > 1)
        LayoutGrid()
    end
    ui.OnRefresh = Refresh

    -- Opciones
    ui.Separator(-358)
    ui.Header(-370, L.OPTIONS_HEADER)
    ui.Checkbox("reactions", L.REACTIONS, L.REACTIONS_TOOLTIP, -390, function() Refresh() end)
    -- Las de los demas; las tuyas se siguen enviando
    reactionWidgets[#reactionWidgets + 1] =
        ui.Checkbox("hideReactions", L.HIDE_REACTIONS, L.HIDE_REACTIONS_TOOLTIP, -416)
    reactionWidgets[#reactionWidgets + 1] =
        ui.Checkbox("reactionEmote", L.REACTION_EMOTE, L.REACTION_EMOTE_TOOLTIP, -442)

    -- Fila "etiqueta + tecla + Borrar" de un atajo (which: "wheel" o "page")
    local function KeyRow(y, label, tooltip, which)
        local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        text:SetPoint("TOPLEFT", X + 4, y)
        text:SetText(label)
        local button
        button = ui.Button("", 130, tooltip, function()
            button:SetText(L.KEY_WAITING)
            ns.PickKey(function() button:SetText(ns.CurrentKey(which)) end, which)
        end)
        button:SetPoint("LEFT", text, "RIGHT", 10, 0)
        button.Refresh = function(self) self:SetText(ns.CurrentKey(which)) end
        ui.widgets[#ui.widgets + 1] = button
        local clear = ui.Button(L.KEY_CLEAR, 70, nil, function()
            ns.ClearKey(which)
            button:SetText(ns.CurrentKey(which))
        end)
        clear:SetPoint("LEFT", button, "RIGHT", 4, 0)
        reactionWidgets[#reactionWidgets + 1] = button
        reactionWidgets[#reactionWidgets + 1] = clear
    end
    KeyRow(-478, L.KEY, L.KEY_TOOLTIP, "wheel")
    KeyRow(-508, L.PAGE_KEY, L.PAGE_KEY_TOOLTIP, "page")
    local test = ui.Button(L.TEST, 120, L.TEST_TOOLTIP, function() ns.ShowOnSelf(db.slots[Index()]) end)

    for _, widget in ipairs({ test,
        ui.Slider("reactionSize", L.REACTION_SIZE, L.REACTION_SIZE_TOOLTIP, -402, 24, 256, 4),
        ui.Slider("selfHeight", L.SELF_HEIGHT, L.SELF_HEIGHT_TOOLTIP, -448, 0, 500, 10),
        ui.Slider("wheelScale", L.WHEEL_SCALE, L.WHEEL_SCALE_TOOLTIP, -494, 0.6, 1.6, 0.1) }) do
        reactionWidgets[#reactionWidgets + 1] = widget
    end

    -- Las teclas no se tocan: son atajos del juego y se quitan con "Borrar"
    ui.Separator(-542)
    local reset = ui.ResetButton({ "reactions", "hideReactions", "reactionEmote", "reactionSize", "selfHeight", "wheelScale", "slots", "pages", "page" },
        -554, function() page, selected = 1, 1 end)
    -- "Probar" junto a "Valores por defecto", para que todo quepa en el alto del panel
    test:SetPoint("LEFT", reset, "RIGHT", 10, 0)
    return ui.panel
end

-- ==========================================
-- AUTOMATICAS
-- ==========================================
-- Una fila por suceso de ns.AUTO: casilla + desplegable con la reaccion.

local function CreateAuto()
    local db = DB
    local ui = NewPanel(L.OPTIONS_TITLE)
    local panel = ui.panel
    ui.Header(-60, L.AUTO_HEADER)
    local desc = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    desc:SetPoint("TOPLEFT", X, -80)
    desc:SetPoint("RIGHT", ui.logo, "LEFT", -20, 0)
    desc:SetJustifyH("LEFT")
    desc:SetText(L.AUTO_DESC)

    local keys = {}
    for i, auto in ipairs(ns.AUTO) do
        local key, codeKey = "auto" .. auto.key, "auto" .. auto.key .. "Code"
        keys[#keys + 1] = key
        keys[#keys + 1] = codeKey
        local y = -140 - (i - 1) * 40
        local dropdown = CreateFrame("Frame", "EmojiReact_" .. codeKey, panel, "UIDropDownMenuTemplate")
        local function Update()
            local on = db.reactions and db[key]
            UIDropDownMenu_SetText(dropdown, ns.ReactionName(db[codeKey]))
            if on then UIDropDownMenu_EnableDropDown(dropdown) else UIDropDownMenu_DisableDropDown(dropdown) end
            dropdown:SetAlpha(on and 1 or 0.5)
        end
        local cb = ui.Checkbox(key, L["AUTO_" .. auto.key:upper()], L.AUTO_TOOLTIP, y, Update)
        cb:SetEnabled(db.reactions)
        dropdown:SetPoint("TOPRIGHT", -RIGHT + 16, y + 2)
        UIDropDownMenu_SetWidth(dropdown, 160)
        AddTooltip(dropdown, L.AUTO_PICK_TOOLTIP)
        UIDropDownMenu_Initialize(dropdown, function()
            for _, code in ipairs(ns.REACTIONS) do
                local info = UIDropDownMenu_CreateInfo()
                info.text = ns.ReactionName(code)
                info.icon = ns.REACTION .. code
                info.checked = db[codeKey] == code
                info.func = function()
                    db[codeKey] = code
                    Update()
                    ns.ShowOnSelf(code) -- vista previa, solo la ves tu
                end
                UIDropDownMenu_AddButton(info)
            end
        end)
        dropdown.Refresh = function()
            cb:SetEnabled(db.reactions)
            cb:SetAlpha(db.reactions and 1 or 0.5)
            Update()
        end
        ui.widgets[#ui.widgets + 1] = dropdown
    end

    local bottom = -140 - #ns.AUTO * 40
    ui.Separator(bottom)
    ui.ResetButton(keys, bottom - 12)
    return panel
end

-- ==========================================
-- PERFILES
-- ==========================================
-- Mismas piezas que AceDBOptions (Details, HandyNotes...): perfil en uso, nuevo,
-- copiar de, restablecer y borrar. Lo que no se puede deshacer pide confirmacion.
-- Los perfiles son de la cuenta y cada personaje recuerda el suyo.
local function ProfileLabel(name) return name == ns.DEFAULT_PROFILE and L.PROFILE_DEFAULT or name end

StaticPopupDialogs.EMOJIREACT_CONFIRM = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function(_, data) data() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}
local function Confirm(text, onAccept)
    StaticPopup_Show("EMOJIREACT_CONFIRM", text, nil, onAccept)
end

local function CreateProfiles()
    local ui = NewPanel(L.OPTIONS_TITLE)
    local panel = ui.panel
    local function Label(y, text, font, dx)
        local fs = panel:CreateFontString(nil, "ARTWORK", font or "GameFontHighlight")
        fs:SetPoint("TOPLEFT", X + (dx or 0), y)
        fs:SetText(text)
        return fs
    end
    local function Description(y, text)
        local fs = Label(y, text, "GameFontHighlightSmall")
        fs:SetWidth(440)
        fs:SetJustifyH("LEFT")
    end
    local function Widget(refresh) ui.widgets[#ui.widgets + 1] = { Refresh = refresh } end

    -- Desplegable de perfiles: list() da los nombres, pick(nombre) actua, text() lo que se ve cerrado
    local function ProfileDropdown(name, dx, y, list, pick, text, tooltip)
        local dropdown = CreateFrame("Frame", name, panel, "UIDropDownMenuTemplate")
        dropdown:SetPoint("TOPLEFT", X + dx, y)
        UIDropDownMenu_SetWidth(dropdown, 180)
        AddTooltip(dropdown, tooltip)
        UIDropDownMenu_Initialize(dropdown, function()
            for _, profile in ipairs(list()) do
                local info = UIDropDownMenu_CreateInfo()
                info.text = ProfileLabel(profile)
                info.checked = profile == ns.CurrentProfile()
                info.func = function() pick(profile) end
                UIDropDownMenu_AddButton(info)
            end
        end)
        Widget(function()
            UIDropDownMenu_SetText(dropdown, text())
            if #list() > 0 then UIDropDownMenu_EnableDropDown(dropdown) else UIDropDownMenu_DisableDropDown(dropdown) end
        end)
    end
    -- Todos menos el actual (y, si se pide, menos el de por defecto)
    local function Others(withDefault)
        return function()
            local names = {}
            for _, profile in ipairs(ns.ProfileNames()) do
                if profile ~= ns.CurrentProfile() and (withDefault or profile ~= ns.DEFAULT_PROFILE) then
                    names[#names + 1] = profile
                end
            end
            return names
        end
    end

    ui.Header(-56, L.PROFILES)
    Description(-78, L.PROFILES_DESC)

    Label(-126, L.PROFILE_CURRENT)
    ProfileDropdown("EmojiReact_ProfileCurrent", 150, -118, ns.ProfileNames,
        function(profile) ns.SetProfile(profile) ui.Refresh() end,
        function() return ProfileLabel(ns.CurrentProfile()) end, L.PROFILE_CURRENT_TOOLTIP)
    ui.Separator(-160)

    -- Nuevo: con los ajustes que tienes ahora
    ui.Header(-176, L.PROFILE_NEW)
    Description(-196, L.PROFILE_NEW_DESC)
    local input = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    input:SetSize(200, 22)
    input:SetPoint("TOPLEFT", X + 6, -222)
    input:SetAutoFocus(false)
    input:SetMaxLetters(32)
    AddTooltip(input, L.PROFILE_NEW_TOOLTIP)
    local create = ui.Button(L.PROFILE_CREATE, 100)
    create:SetPoint("LEFT", input, "RIGHT", 10, 0)
    local status = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    status:SetPoint("LEFT", create, "RIGHT", 10, 0)
    local function Name() return strtrim(input:GetText() or "") end
    local function UpdateCreate()
        local name = Name()
        local taken = name ~= "" and ns.ProfileExists(name)
        create:SetEnabled(name ~= "" and not taken)
        status:SetText(taken and ("|cffff4040" .. L.PROFILE_EXISTS .. "|r") or "")
    end
    local function Create()
        if not create:IsEnabled() then return end
        local name = Name()
        ns.NewProfile(name)
        input:SetText("")
        input:ClearFocus()
        ui.Refresh()
        status:SetText("|cff40ff40" .. format(L.PROFILE_CREATED, name) .. "|r")
    end
    create:SetScript("OnClick", Create)
    input:SetScript("OnEnterPressed", Create)
    input:SetScript("OnEscapePressed", input.ClearFocus)
    input:SetScript("OnTextChanged", UpdateCreate)
    Widget(UpdateCreate)
    ui.Separator(-258)

    -- Copiar de otro perfil en el actual
    ui.Header(-274, L.PROFILE_COPY)
    Description(-294, L.PROFILE_COPY_DESC)
    ProfileDropdown("EmojiReact_ProfileCopy", -10, -312, Others(true),
        function(profile)
            Confirm(format(L.PROFILE_COPY_CONFIRM, ProfileLabel(profile), ProfileLabel(ns.CurrentProfile())),
                function() ns.CopyProfile(profile) ui.Refresh() end)
        end,
        function() return L.PROFILE_PICK end, L.PROFILE_COPY_TOOLTIP)
    ui.Separator(-352)

    -- Restablecer el actual y borrar otros
    ui.Header(-368, L.PROFILE_MANAGE)
    local reset = ui.Button(L.PROFILE_RESET, 180, L.PROFILE_RESET_TOOLTIP, function()
        Confirm(format(L.PROFILE_RESET_CONFIRM, ProfileLabel(ns.CurrentProfile())),
            function() ns.ResetProfile() ui.Refresh() end)
    end)
    reset:SetPoint("TOPLEFT", X, -392)
    Label(-436, L.PROFILE_DELETE)
    ProfileDropdown("EmojiReact_ProfileDelete", 150, -428, Others(false),
        function(profile)
            Confirm(format(L.PROFILE_DELETE_CONFIRM, profile), function() ns.DeleteProfile(profile) ui.Refresh() end)
        end,
        function() return L.PROFILE_PICK end, L.PROFILE_DELETE_TOOLTIP)
    return panel
end

function ns.CreateOptions()
    ns.LOGO = ns.IMG .. "logo_er"
    local root = ns.CreateAbout({
        name = "Emoji & React",
        logo = ns.LOGO,
        github = "https://github.com/Pirson-s-Addons/EmojiReact",
        curseforge = "https://www.curseforge.com/wow/addons/emoji-react",
        commands = {
            { "/emoji", L.CMD_OPEN },
            { "/emoji wheel", L.CMD_WHEEL },
            { "/emoji panel", L.CMD_PICKER },
            { "/emoji key", L.CMD_KEY },
            { "/emoji test", L.CMD_TEST },
        },
    })
    local general = Settings.RegisterCanvasLayoutSubcategory(root, CreateGeneral(), L.GENERAL)
    local reactions = Settings.RegisterCanvasLayoutSubcategory(root, CreateReactions(), L.REACTIONS_TAB)
    Settings.RegisterCanvasLayoutSubcategory(root, CreateAuto(), L.AUTO_TAB)
    Settings.RegisterCanvasLayoutSubcategory(root, CreateProfiles(), L.PROFILES)

    SLASH_EMOJIREACT1 = "/emoji"
    SlashCmdList.EMOJIREACT = function(input)
        local cmd = strtrim(input or ""):lower()
        if cmd == "key" then
            ns.PickKey()
        elseif cmd == "test" then
            ns.ShowOnSelf()
        elseif cmd == "panel" then
            ns.TogglePicker()
        elseif cmd == "wheel" then
            Settings.OpenToCategory(reactions:GetID())
        else
            Settings.OpenToCategory(general:GetID())
        end
    end
end

-- Menu de addons del minimapa (## AddonCompartmentFunc del .toc): lo mismo que el comando
function EmojiReact_OnAddonCompartmentClick()
    local open = SlashCmdList and SlashCmdList.EMOJIREACT
    if open then open("") end
end

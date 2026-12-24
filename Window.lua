-- Janela do Olegverso: a mesa de som. A arte vem de Art/ e as medidas dela de Art.lua.
local _, ns = ...

local ART = "Interface\\AddOns\\Olegverso\\Art\\"
local CREAM, INK, DIM = { 1, 0.95, 0.85 }, { 0.12, 0.06, 0.01 }, { 0.82, 0.73, 0.6 }
local ALL = "Todos"
local PAD_COLUMNS, PAD_ROWS, PEOPLE_ROWS = 2, 5, 10
local CHANNELS = {
  { "Master", "Geral" }, { "SFX", "Efeitos" }, { "Music", "Música" }, { "Ambience", "Ambiente" }, { "Dialog", "Diálogo" },
}
local TARGETS = { { "GROUP", "Grupo" }, { "GUILD", "Guilda" } }
local GAPS = { 2, 3, 5, 10, 20, 30 }


local window, sounds, config

StaticPopupDialogs.OLEGVERSO_RELOAD = {
  text = "O alerta de vida usa uma opção do próprio jogo, que só passa a valer depois de recarregar a interface. Recarregar agora?",
  button1 = "Recarregar", button2 = "Depois",
  OnAccept = function() ReloadUI() end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

local function SoundLabel(ref)
  local sound = ns.sounds[ref]
  if not sound then return ref .. " (não instalado)" end
  return sound.group == "Outros" and sound.title or sound.group .. " - " .. sound.title
end

local function SlotLabel(slot)
  local key = GetBindingKey("OLEGVERSO_SLOT_" .. slot)
  local ref = ns.db.slots[slot]
  return "Favorito " .. slot .. (key and " [" .. GetBindingText(key) .. "]" or " (sem tecla)")
    .. (ref and ": " .. SoundLabel(ref) or "")
end

local function Say(text)
  ns.status = text
  ns.OnStatus()
end

-- Dá a tecla ao favorito no lugar da que ele tinha; sem tecla, só tira. O jogo não deixa mudar em combate.
local function Bind(slot, key)
  if InCombatLockdown() then return Say("O jogo não deixa mudar teclas em combate.") end
  local action = "OLEGVERSO_SLOT_" .. slot
  for _, old in ipairs({ GetBindingKey(action) }) do SetBinding(old) end
  if key and not SetBinding(key, action) then
    Say("O jogo não aceitou a tecla " .. GetBindingText(key) .. ".")
  else
    Say(key and "Favorito " .. slot .. ": " .. GetBindingText(key) .. "." or "O favorito " .. slot .. " ficou sem tecla.")
  end
  SaveBindings(GetCurrentBindingSet())
  window.RefreshKeys()
end

StaticPopupDialogs.OLEGVERSO_KEY = {
  text = "A tecla %s já é usada para \"%s\". Usar no Olegverso mesmo assim?",
  button1 = "Usar", button2 = "Cancelar",
  OnAccept = function(_, data) Bind(data.slot, data.key) end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- Enquanto espera a tecla, cobre a tela e segura o teclado: qualquer clique comum, Esc ou combate cancela.
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local capture
local function CaptureKey(slot)
  if InCombatLockdown() then return Say("O jogo não deixa mudar teclas em combate.") end
  if not capture then
    capture = CreateFrame("Frame", nil, window)
    capture:SetAllPoints(UIParent)
    capture:SetFrameStrata("DIALOG")
    capture:EnableMouse(true)
    capture:EnableKeyboard(true)
    capture:RegisterEvent("PLAYER_REGEN_DISABLED")
    local function Finish(key)
      local target = capture.slot
      capture:Hide()
      if not key then return Say("Nenhuma tecla mudou.") end
      key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
      local used = GetBindingAction(key)
      if used and used ~= "" and used ~= "OLEGVERSO_SLOT_" .. target then
        Say("A tecla " .. GetBindingText(key) .. " já está em uso.")
        StaticPopup_Show("OLEGVERSO_KEY", GetBindingText(key), GetBindingName(used), { slot = target, key = key })
      else
        Bind(target, key)
      end
    end
    capture:SetScript("OnKeyDown", function(_, key)
      if key == "ESCAPE" then Finish() elseif not MODIFIERS[key] then Finish(key) end
    end)
    capture:SetScript("OnMouseDown", function(_, button)
      if button == "MiddleButton" then return Finish("BUTTON3") end
      Finish(button:find("^Button%d+$") and button:upper() or nil)
    end)
    capture:SetScript("OnEvent", function(self) if self:IsShown() then Finish() end end)
    capture:SetScript("OnHide", function(self) -- também quando a janela fecha
      self:Hide()
      window.RefreshKeys()
    end)
  end
  capture.slot = slot
  window.search:ClearFocus()
  capture:Show()
  window.keys[slot].binding:SetText("...")
  Say("Aperte a tecla do favorito " .. slot .. ". Pode usar Alt, Ctrl e Shift. Esc cancela.")
end

local function KeyOptions(root, slot)
  root:CreateButton("Definir tecla", function() CaptureKey(slot) end)
  if GetBindingKey("OLEGVERSO_SLOT_" .. slot) then
    root:CreateButton("Tirar a tecla", function() Bind(slot) end)
  end
end

-- slot: o favorito em que se clicou, se foi em um.
local function OpenSoundMenu(owner, sound, slot)
  local db, ref = ns.db, sound.ref
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(sound.title)
    if slot then KeyOptions(root, slot) end
    root:CreateButton("Ouvir só eu", function() ns.PlayLocal(ref) end)
    root:CreateButton("Tocar para o grupo", function() ns.Send(ref, "GROUP") end)
    root:CreateButton("Tocar para a guilda", function() ns.Send(ref, "GUILD") end)
    local slots = root:CreateButton("Colocar nos favoritos")
    for slot = 1, ns.SLOTS do
      slots:CreateCheckbox(SlotLabel(slot), function() return db.slots[slot] == ref end, function()
        db.slots[slot] = db.slots[slot] ~= ref and ref or nil
        window.RefreshKeys()
      end)
    end
    local triggers = root:CreateButton("Tocar sozinho")
    for _, trigger in ipairs(ns.TRIGGERS) do
      triggers:CreateCheckbox(trigger.label, function()
        return db.triggers[trigger.key] and db.triggers[trigger.key].ref == ref
      end, function()
        local entry = db.triggers[trigger.key] or {}
        db.triggers[trigger.key] = entry
        entry.ref = entry.ref ~= ref and ref or nil
      end)
    end
  end)
end

-- Tudo é posicionado a partir do canto superior esquerdo do pai.
local function Place(region, x, y, w, h)
  region:SetPoint("TOPLEFT", x, -y)
  region:SetSize(w, h)
end

local function Text(parent, font, x, y, w, h, align)
  local text = parent:CreateFontString(nil, "OVERLAY", font)
  Place(text, x, y, w, h)
  text:SetJustifyH(align or "LEFT")
  text:SetJustifyV("MIDDLE")
  text:SetTextColor(unpack(CREAM))
  return text
end

local function Piece(parent, layer, name)
  local p = ns.PIECES[name]
  local texture = parent:CreateTexture(nil, layer)
  texture:SetTexture(ART .. "Pieces.tga")
  texture:SetTexCoord(p[1] / 1024, (p[1] + p[3]) / 1024, p[2] / 512, (p[2] + p[4]) / 512)
  texture:SetAllPoints()
  return texture
end

-- Botão com a arte de uma peça. O brilho do mouse é a própria peça, então tem sempre o formato dela.
local function Button(parent, off, on, x, y, w, h)
  local button = CreateFrame("Button", nil, parent)
  Place(button, x, y, w, h)
  button.off = Piece(button, "BACKGROUND", off)
  button.on = Piece(button, "BACKGROUND", on or off)
  local dark = off == "pad" or off == "tab" -- miolo escuro: somar a própria cor quase não aparece
  button.glow = Piece(button, "HIGHLIGHT", dark and on or off)
  button.glow:SetBlendMode("ADD")
  button.glow:SetAlpha(dark and 0.2 or 0.45)
  function button:SetLit(lit)
    self.lit = lit
    self.off:SetShown(not lit)
    self.on:SetShown(lit)
    if self.text then
      self.text:SetTextColor(unpack(lit and INK or CREAM))
      self.text:SetShadowColor(0, 0, 0, lit and 0 or 1)
    end
  end
  button:SetLit(false)
  return button
end

local function Tip(button, fill)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    fill(self)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function SoundTip(sound, slot)
  GameTooltip:SetText(sound.title)
  GameTooltip:AddLine(sound.group .. ", " .. math.ceil(sound.seconds) .. " s", 1, 1, 1)
  GameTooltip:AddLine("Clique: toca para " .. (ns.db.target == "GUILD" and "a guilda" or "o grupo"))
  GameTooltip:AddLine("Shift + clique: só você ouve")
  GameTooltip:AddLine(slot and "Botão direito: tecla, favoritos e som automático" or "Botão direito: favoritos e som automático")
end

local function ClickSound(button, sound, mouse, slot)
  if mouse == "RightButton" then
    OpenSoundMenu(button, sound, slot)
  elseif IsShiftKeyDown() then
    ns.PlayLocal(sound.ref)
  else
    ns.Send(sound.ref)
  end
end

-- Barra de rolagem em passos de uma linha. A roda do mouse vale em toda a bandeja.
local function Scroll(tray, x, y, h, step, onChange)
  local bar = CreateFrame("Slider", nil, tray)
  Place(bar, x, y, 9, h)
  bar:SetOrientation("VERTICAL")
  local thumb = Piece(bar, "ARTWORK", "thumb")
  thumb:ClearAllPoints()
  thumb:SetSize(9, 52)
  bar:SetThumbTexture(thumb)
  bar:SetMinMaxValues(0, 0)
  bar:SetValueStep(1)
  bar:SetObeyStepOnDrag(true)
  bar:SetValue(0)
  bar:SetScript("OnValueChanged", function() onChange() end)
  tray:EnableMouseWheel(true)
  tray:SetScript("OnMouseWheel", function(_, delta) bar:SetValue(bar:GetValue() - delta * step) end)
  function bar:Offset() return math.floor(self:GetValue() + 0.5) end
  function bar:SetHidden(rows)
    self:SetMinMaxValues(0, math.max(rows, 0))
    self:SetShown(rows > 0)
  end
  return bar
end

local function BuildSounds(parent)
  local page = CreateFrame("Frame", nil, parent)
  page:SetAllPoints()
  local tabs, pads, matches = {}, {}, {}
  local people, seen = { { label = ALL } }, {}
  for _, sound in ipairs(ns.list) do
    local key = sound.pack .. ": " .. sound.group
    if not seen[key] then
      seen[key] = true
      people[#people + 1] = { key = key, label = sound.group }
    end
  end
  local chosen -- a pessoa escolhida; nil = todos

  local peopleTray = CreateFrame("Frame", nil, page)
  Place(peopleTray, 32, 98, 149, 311)
  local padTray = CreateFrame("Frame", nil, page)
  Place(padTray, 203, 98, 602, 311)
  local peopleBar, padBar

  local function DrawPeople()
    for index, tab in ipairs(tabs) do
      local person = people[index + peopleBar:Offset()]
      tab:SetShown(person ~= nil)
      if person then
        tab.person = person
        tab.text:SetText(person.label)
        tab:SetLit(person.key == chosen and parent.search:GetText() == "")
      end
    end
  end

  local function DrawPads()
    local searching = parent.search:GetText() ~= ""
    for index, pad in ipairs(pads) do
      local sound = matches[index + padBar:Offset() * PAD_COLUMNS]
      pad.sound = sound
      pad:SetShown(sound ~= nil)
      if sound then
        pad.text:SetText(sound.title)
        local owner = (searching or not chosen) and sound.group ~= "Outros"
        pad.owner:SetText(owner and sound.group or "")
        pad.text:SetWidth(owner and 158 or 237) -- o nome da pessoa ocupa a direita
      end
    end
    parent.Light()
  end

  peopleBar = Scroll(peopleTray, 137, 14, 283, 3, DrawPeople)
  padBar = Scroll(padTray, 582, 14, 283, 1, function()
    GameTooltip:Hide() -- o áudio debaixo do mouse mudou
    DrawPads()
  end)

  for index = 1, PEOPLE_ROWS do
    local tab = Button(peopleTray, "tab", "tabOn", 5, 7 + (index - 1) * 30, 129, 27)
    tab.text = Text(tab, "GameFontHighlight", 12, 0, 106, 27)
    tab.text:SetWordWrap(false)
    tab:SetScript("OnClick", function(self)
      chosen = self.person.key
      parent.search:SetText("")
      parent.search:ClearFocus()
      padBar:SetValue(0)
      page.Refresh()
    end)
    tabs[index] = tab
  end
  for index = 1, PAD_COLUMNS * PAD_ROWS do
    local column, row = (index - 1) % PAD_COLUMNS, math.floor((index - 1) / PAD_COLUMNS)
    local pad = Button(padTray, "pad", "padOn", 12 + column * 282, 7 + row * 60, 277, 57)
    pad:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pad.text = Text(pad, "GameFontHighlightMedium", 20, 0, 237, 57)
    pad.owner = Text(pad, "GameFontHighlightSmall", 182, 0, 75, 57, "RIGHT")
    pad.owner:SetWordWrap(false)
    pad:SetScript("OnClick", function(self, mouse) ClickSound(self, self.sound, mouse) end)
    Tip(pad, function(self) SoundTip(self.sound) end)
    pads[index] = pad
  end
  local empty = Text(padTray, "GameFontHighlight", 60, 120, 480, 60, "CENTER")

  function page.Light(lit)
    for _, pad in ipairs(pads) do
      if pad.sound then
        local on = lit(pad.sound.ref)
        if on ~= pad.lit then pad:SetLit(on) end
        pad.owner:SetTextColor(unpack(on and INK or DIM))
      end
    end
  end

  function page.Refresh()
    local query = ns.Fold(parent.search:GetText())
    wipe(matches)
    for _, sound in ipairs(ns.list) do
      local match
      if query ~= "" then
        match = sound.id:find(query, 1, true)
      else
        match = not chosen or chosen == sound.pack .. ": " .. sound.group
      end
      if match then matches[#matches + 1] = sound end
    end
    peopleBar:SetHidden(#people - PEOPLE_ROWS)
    padBar:SetHidden(math.ceil(#matches / PAD_COLUMNS) - PAD_ROWS)
    empty:SetText(#ns.list == 0 and "Nenhum pacote de áudios instalado." or "Nenhum áudio com esse nome.")
    empty:SetShown(#matches == 0)
    DrawPeople()
    DrawPads()
  end

  function page.Search()
    padBar:SetValue(0)
    page.Refresh()
  end
  return page
end

local function BuildConfig(parent)
  local page = CreateFrame("Frame", nil, parent)
  page:SetAllPoints()
  local refresh, sections, section, y = {}, {}, nil, 0

  -- Cada seção é uma aba na bandeja da esquerda e uma folha na da direita.
  local function Section(text)
    local index = #sections + 1
    section, y = CreateFrame("Frame", nil, page), 14
    Place(section, 203, 98, 602, 311)
    local tab = Button(page, "tab", "tabOn", 37, 105 + (index - 1) * 30, 129, 27)
    tab.text = Text(tab, "GameFontHighlight", 12, 0, 118, 27)
    tab.text:SetText(text)
    tab:SetScript("OnClick", function() page.Show(index) end)
    sections[index] = { sheet = section, tab = tab }
  end
  function page.Show(index)
    for i, entry in ipairs(sections) do
      entry.sheet:SetShown(i == index)
      entry.tab:SetLit(i == index)
    end
  end

  local function Label(text)
    Text(section, "GameFontHighlight", 20, y, 225, 28):SetText(text)
  end

  local function Dropdown(text, build)
    local dropdown = CreateFrame("DropdownButton", nil, section)
    Place(dropdown, 250, y, 200, 30)
    Piece(dropdown, "BACKGROUND", "drop")
    local glow = Piece(dropdown, "HIGHLIGHT", "drop")
    glow:SetBlendMode("ADD")
    glow:SetAlpha(0.45)
    local label = Text(dropdown, "GameFontHighlight", 14, 0, 156, 30)
    label:SetWordWrap(false)
    refresh[#refresh + 1] = function() label:SetText(text()) end
    dropdown:SetupMenu(function(_, root) build(root) end)
  end

  local function Check(x, text, get, set)
    local check = Button(section, "check", "checkOn", x, y + 3, 24, 24)
    Text(check, "GameFontHighlight", 30, 0, 110, 24):SetText(text)
    check:SetHitRectInsets(0, -90, 0, 0)
    refresh[#refresh + 1] = function() check:SetLit(get() and true or false) end
    check:SetScript("OnClick", function(self)
      set(not self.lit)
      page.Refresh()
    end)
  end

  function page.Refresh()
    for _, update in ipairs(refresh) do update() end
  end
  local function Radio(root, text, get, set)
    root:CreateRadio(text, get, function()
      set()
      page.Refresh()
    end)
  end

  Section("Automáticos")
  for _, trigger in ipairs(ns.TRIGGERS) do
    local key = trigger.key
    local function Entry()
      local triggers = ns.db.triggers
      triggers[key] = triggers[key] or {}
      return triggers[key]
    end
    Label(trigger.label)
    Dropdown(function() return Entry().ref and SoundLabel(Entry().ref) or "Nenhum" end, function(root)
      Radio(root, "Nenhum", function() return not Entry().ref end, function() Entry().ref = nil end)
      local groups = {}
      for _, sound in ipairs(ns.list) do
        local name = sound.pack .. ": " .. sound.group
        groups[name] = groups[name] or root:CreateButton(sound.group)
        Radio(groups[name], sound.title, function() return Entry().ref == sound.ref end, function()
          Entry().ref = sound.ref
          ns.PlayLocal(sound.ref)
        end)
      end
    end)
    Check(465, "Para o grupo", function() return Entry().group end, function(on) Entry().group = on end)
    y = y + 35
  end
  Label("Mana baixa é")
  Dropdown(function() return ns.db.manaPercent .. "% ou menos" end, function(root)
    for percent = 5, 90, 5 do
      Radio(root, percent .. "%", function() return ns.db.manaPercent == percent end, function() ns.db.manaPercent = percent end)
    end
  end)
  y = y + 35
  Label("Vida baixa é")
  Dropdown(function() return (ns.HealthLimit() or 35) .. "% ou menos" end, function(root)
    local function Limit(text, percent)
      Radio(root, text, function() return ns.HealthLimit() == percent end, function()
        ns.SetHealthLimit(percent)
        StaticPopup_Show("OLEGVERSO_RELOAD")
      end)
    end
    Limit("35% (aviso vermelho do jogo)", nil)
    for percent = 10, 90, 10 do Limit(percent .. "%", percent) end
  end)

  Section("Geral")
  Check(20, "Ouvir o grupo", function() return ns.db.listen end, function(on) ns.db.listen = on end)
  Check(250, "Ouvir a guilda", function() return ns.db.listenGuild end, function(on) ns.db.listenGuild = on end)
  y = y + 35
  Label("Pessoas silenciadas")
  Dropdown(function()
    local count = 0
    for _ in pairs(ns.db.muted) do count = count + 1 end
    return count == 0 and "Ninguém" or count == 1 and "1 pessoa" or count .. " pessoas"
  end, function(root)
    local names, seen = {}, {}
    for _, source in ipairs({ ns.db.muted, ns.heard }) do
      for name in pairs(source) do
        if not seen[name] then
          seen[name] = true
          names[#names + 1] = name
        end
      end
    end
    table.sort(names)
    if #names == 0 then root:CreateTitle("Quem tocar um som aparece aqui") end
    for _, name in ipairs(names) do
      root:CreateCheckbox(name, function() return ns.db.muted[name] end, function()
        ns.db.muted[name] = not ns.db.muted[name] or nil
        page.Refresh()
      end)
    end
  end)
  y = y + 35
  Label("Intervalo entre sons da mesma pessoa")
  Dropdown(function() return ns.db.gap .. " segundos" end, function(root)
    for _, gap in ipairs(GAPS) do
      Radio(root, gap .. " segundos", function() return ns.db.gap == gap end, function() ns.db.gap = gap end)
    end
  end)
  y = y + 35
  Label("Usar o volume do jogo para")
  Dropdown(function()
    for _, channel in ipairs(CHANNELS) do
      if channel[1] == ns.db.channel then return channel[2] end
    end
  end, function(root)
    for _, channel in ipairs(CHANNELS) do
      Radio(root, channel[2], function() return ns.db.channel == channel[1] end, function() ns.db.channel = channel[1] end)
    end
  end)
  y = y + 35
  Text(section, "GameFontHighlightSmall", 20, y, 560, 28):SetText("Para dar uma tecla a um favorito, clique nele com o botão direito.")
  page.Show(1)
  return page
end

local function BuildTop()
  local title = Text(window, "GameFontNormalHuge", 104, 30, 202, 42, "CENTER")
  title:SetText("Olegverso")
  title:SetTextColor(1, 0.82, 0.35)

  local search = CreateFrame("EditBox", "OlegversoSearch", window)
  Place(search, 341, 37, 128, 28)
  search:SetFontObject("GameFontHighlight")
  search:SetAutoFocus(false)
  search:SetMaxLetters(40)
  local hint = Text(search, "GameFontHighlight", 0, 0, 128, 28)
  hint:SetText("Buscar áudio")
  hint:SetTextColor(unpack(DIM))
  search:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    if self:GetText() ~= "" and config:IsShown() then window.ShowConfig(false) end
    sounds.Search()
  end)
  search:SetScript("OnEnterPressed", search.ClearFocus)
  search:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
  end)
  window.search = search

  local targets = {}
  local function ShowTarget()
    for value, button in pairs(targets) do button:SetLit(ns.db.target == value) end
  end
  for index, option in ipairs(TARGETS) do
    local button = Button(window, "button", "buttonOn", 511.5 + (index - 1) * 74, 36.5, 73, 29.5)
    button.text = Text(button, "GameFontHighlight", 4, 0, 65, 29, "CENTER")
    button.text:SetText(option[2])
    button:SetScript("OnClick", function()
      ns.db.target = option[1]
      ShowTarget()
    end)
    Tip(button, function()
      GameTooltip:SetText(option[2])
      GameTooltip:AddLine("Quem ouve quando você clica em um áudio", 1, 1, 1)
    end)
    targets[option[1]] = button
  end
  ShowTarget()

  local stop = Button(window, "buttonRed", nil, 668.5, 36.5, 70, 29.5)
  stop.text = Text(stop, "GameFontHighlight", 4, 0, 62, 29, "CENTER")
  stop.text:SetText("Parar")
  stop:SetScript("OnClick", Olegverso.StopAll)
  Tip(stop, function()
    GameTooltip:SetText("Parar")
    GameTooltip:AddLine("Para o som aqui. Se foi você que mandou, para também para quem recebeu.", 1, 1, 1, true)
  end)

  -- A engrenagem e o X já estão pintados na janela: aqui entra só o brilho redondo.
  local function Round(x, tip, r, g, b)
    local button = Button(window, "disc", nil, x, 36.5, 29, 29)
    button.off:SetAlpha(0)
    button.on:SetBlendMode("ADD")
    button.on:SetVertexColor(r, g, b)
    button.on:SetAlpha(0.5)
    button.glow:SetVertexColor(r, g, b)
    Tip(button, function() GameTooltip:SetText(tip()) end)
    return button
  end
  local gear = Round(746.9, function() return config:IsShown() and "Voltar aos áudios" or "Configurar" end, 1, 0.75, 0.3)
  gear:SetScript("OnClick", function() window.ShowConfig(not config:IsShown()) end)
  Round(782.9, function() return "Fechar" end, 1, 0.15, 0.08):SetScript("OnClick", function() window:Hide() end)

  function window.ShowConfig(on)
    config:SetShown(on)
    sounds:SetShown(not on)
    gear:SetLit(on)
    if on then config.Refresh() else sounds.Refresh() end
  end
end

local function BuildKeys()
  local keys = {}
  window.keys = keys
  for slot = 1, ns.SLOTS do
    local key = Button(window, "key", "keyOn", 41 + (slot - 1) * 75.6, 434, 73, 49)
    key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    key.binding = Text(key, "GameFontHighlightSmall", 11, 6.5, 51, 11, "CENTER")
    key.binding:SetWordWrap(false)
    key.text = Text(key, "GameFontHighlightSmall", 7, 19, 59, 24, "CENTER")
    key:SetScript("OnClick", function(self, mouse)
      local sound = ns.sounds[ns.db.slots[slot]]
      if sound then
        ClickSound(self, sound, mouse, slot)
      elseif mouse == "RightButton" then
        MenuUtil.CreateContextMenu(self, function(_, root)
          root:CreateTitle("Favorito " .. slot)
          KeyOptions(root, slot)
        end)
      else
        Olegverso.PlaySlot(slot)
      end
    end)
    Tip(key, function()
      local sound = ns.sounds[ns.db.slots[slot]]
      if sound then return SoundTip(sound, slot) end
      GameTooltip:SetText("Favorito " .. slot)
      GameTooltip:AddLine("Vazio. Clique com o botão direito em um áudio para colocar aqui.", 1, 1, 1, true)
      GameTooltip:AddLine("Botão direito: definir a tecla")
    end)
    keys[slot] = key
  end
  function window.RefreshKeys()
    for slot, key in ipairs(keys) do
      local ref = ns.db.slots[slot]
      local binding = GetBindingKey("OLEGVERSO_SLOT_" .. slot)
      key.binding:SetText(binding and GetBindingText(binding) or tostring(slot))
      key.text:SetText(ref and (ns.sounds[ref] and ns.sounds[ref].title or "?") or "")
    end
  end

  -- Acende tudo que está tocando.
  function window.Light()
    local now = GetTime()
    local function Lit(ref) return (ns.playing[ref] or 0) > now end
    sounds.Light(Lit)
    for slot, key in ipairs(keys) do
      local lit = Lit(ns.db.slots[slot] or "")
      if lit ~= key.lit then key:SetLit(lit) end
    end
  end
end

local function Build()
  local art = ns.WINDOW
  window = CreateFrame("Frame", "OlegversoFrame", UIParent)
  window:SetSize(art.w, art.h)
  window:SetPoint("CENTER")
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", window.StopMovingOrSizing)
  tinsert(UISpecialFrames, "OlegversoFrame") -- Esc fecha
  window:Hide()
  local back = window:CreateTexture(nil, "BACKGROUND")
  back:SetTexture(ART .. "Window.tga")
  back:SetTexCoord(0, art.right, 0, art.bottom)
  back:SetAllPoints()

  BuildTop()
  sounds, config = BuildSounds(window), BuildConfig(window)
  BuildKeys()

  local status = Text(window, "GameFontHighlightSmall", 38, 497, 760, 21)
  status:SetWordWrap(false)
  function ns.OnStatus()
    status:SetText(ns.status or "Clique em um áudio para tocar. Shift + clique toca só para você, e o botão direito abre as opções.")
  end
  ns.OnStatus()

  window:SetScript("OnShow", function() window.RefreshKeys() end) -- as teclas podem ter mudado
  local elapsed = 0
  window:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 0.1 then return end
    elapsed = 0
    window.Light()
  end)
  window.ShowConfig(false)
end

function Olegverso_Toggle()
  if not window then Build() end
  window:SetShown(not window:IsShown())
end

SLASH_OLEGVERSO1 = "/olegverso"
SLASH_OLEGVERSO2 = "/oleg"
SlashCmdList.OLEGVERSO = function(text)
  if text == "teste" then ns.PrintVitals() else Olegverso_Toggle() end
end

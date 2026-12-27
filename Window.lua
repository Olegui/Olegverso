-- Janela do Olegverso: a mesa de som. A arte vem de Art/ e as medidas dela de Art.lua.
local _, ns = ...

local ART = "Interface\\AddOns\\Olegverso\\Art\\"
local GOLD, CREAM, DIM, INK = { 1, 0.82, 0.35 }, { 1, 0.95, 0.85 }, { 0.82, 0.73, 0.6 }, { 0.12, 0.06, 0.01 }
-- off e on: peças de Art.lua, apagado e aceso. Aceso é sempre dourado: o que está escolhido ou tocando.
local TAB, PAD, SLOT = { off = "tab", on = "tabOn" }, { off = "pad", on = "padOn" }, { off = "key", on = "keyOn" }
local SMALL, RED, CLOSE = { off = "button", on = "buttonOn" }, { off = "buttonRed" }, { off = "close" }
local MINUS, PLUS = { off = "minus" }, { off = "plus" }
local CHECK = { off = "check", on = "checkOn" }

local ALL = "Todos"
local LEFT, TOP, WIDTH, HEIGHT = 34, 110, 768, 334 -- o painel do meio
local PEOPLE_ROWS, PAD_COLUMNS, PAD_ROWS = 10, 2, 5
local TARGETS = { { "SELF", "Só eu" }, { "GROUP", "Grupo" }, { "GUILD", "Guilda" } }
local MIN_SCALE, MAX_SCALE = 0.6, 1.6
local TOAST_FADE = 0.25 -- segundos para a mini janela aparecer ou sumir
local GAPS = { 2, 3, 5, 10, 20, 30 }

local window, sounds, config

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

-- Uma peça da arte, em três partes: só o meio estica, e as pontas ficam inteiras em qualquer largura.
local function Piece(parent, layer, name, w, h)
  local p, parts = ns.PIECES[name], {}
  local left, right, scale = p[5], p[6], h / p[4]
  local a, b = left * scale, right * scale
  for _, part in ipairs({ { 0, left, 0, a }, { left, p[3] - left - right, a, w - a - b }, { p[3] - right, right, w - b, b } }) do
    if part[2] > 0 then
      local texture = parent:CreateTexture(nil, layer)
      texture:SetTexture(ART .. "Pieces.tga")
      texture:SetTexCoord((p[1] + part[1]) / 1024, (p[1] + part[1] + part[2]) / 1024, p[2] / 512, (p[2] + p[4]) / 512)
      Place(texture, part[3], 0, part[4], h)
      parts[#parts + 1] = texture
    end
  end
  return parts
end

local function Glow(parent, name, w, h, alpha)
  for _, texture in ipairs(Piece(parent, "HIGHLIGHT", name, w, h)) do
    texture:SetBlendMode("ADD")
    texture:SetAlpha(alpha)
  end
end

-- O brilho do mouse é a própria peça, então tem sempre o formato dela.
local function Button(parent, style, x, y, w, h)
  local button = CreateFrame("Button", nil, parent)
  Place(button, x, y, w, h)
  local off = Piece(button, "BACKGROUND", style.off, w, h)
  local on = style.on and Piece(button, "BACKGROUND", style.on, w, h) or {}
  local dark = style == TAB or style == PAD -- miolo escuro: somar a própria cor quase não aparece
  Glow(button, dark and style.on or style.off, w, h, dark and 0.2 or 0.45)
  function button:SetLit(lit)
    self.lit = lit
    for _, texture in ipairs(off) do texture:SetShown(not lit) end
    for _, texture in ipairs(on) do texture:SetShown(lit) end
    for _, text in ipairs({ self.text, self.note }) do
      text:SetTextColor(unpack(lit and INK or text == self.note and DIM or CREAM))
      text:SetShadowColor(0, 0, 0, lit and 0 or 1)
    end
  end
  if style.on then button:SetLit(false) end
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
  if ns.db.target == "SELF" then
    GameTooltip:AddLine("Clique: só você ouve")
  else
    GameTooltip:AddLine("Clique: toca para " .. (ns.db.target == "GUILD" and "a guilda" or "o grupo"))
    GameTooltip:AddLine("Shift + clique: só você ouve")
  end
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
local function Scroll(tray, x, h, step, onChange)
  local bar = CreateFrame("Slider", nil, tray)
  Place(bar, x, 0, 9, h)
  bar:SetOrientation("VERTICAL")
  local thumb = Piece(bar, "ARTWORK", "thumb", 9, 52)[1]
  thumb:ClearAllPoints()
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

-- Mini janela de quem recebe um áudio: quem mandou, quanto falta e o Parar. Aparece e some sozinha.
local toast
local function BuildToast()
  toast = CreateFrame("Frame", nil, UIParent)
  toast:SetSize(260, 58)
  local at = ns.db.toastAt
  if at then toast:SetPoint("CENTER", UIParent, "BOTTOMLEFT", at.x, at.y) else toast:SetPoint("TOP", 0, -160) end
  toast:SetFrameStrata("HIGH")
  toast:SetClampedToScreen(true)
  toast:SetMovable(true)
  toast:EnableMouse(true)
  toast:RegisterForDrag("LeftButton")
  toast:SetScript("OnDragStart", function(self)
    self.moving = true -- não some no meio do arrasto
    self:StartMoving()
  end)
  toast:SetScript("OnDragStop", function(self)
    self.moving = nil
    self:StopMovingOrSizing()
    local x, y = self:GetCenter()
    ns.db.toastAt = { x = x, y = y }
  end)
  Piece(toast, "BACKGROUND", "pad", 260, 58)
  toast.name = Text(toast, "GameFontNormal", 17, 10, 156, 18)
  toast.name:SetWordWrap(false)
  toast.name:SetTextColor(unpack(GOLD))
  local bar = CreateFrame("StatusBar", nil, toast)
  Place(bar, 17, 33, 156, 11)
  local back = bar:CreateTexture(nil, "BACKGROUND")
  back:SetColorTexture(0, 0, 0, 0.55)
  back:SetAllPoints()
  bar:SetStatusBarTexture(ART .. "Fill.tga")
  bar:SetMinMaxValues(0, 1)
  local stop = Button(toast, RED, 180, 14, 66, 30)
  stop.text = Text(stop, "GameFontNormal", 0, 0, 66, 30, "CENTER")
  stop.text:SetText("Parar")
  stop.text:SetTextColor(unpack(GOLD))
  stop:SetScript("OnClick", function()
    if toast.sample then toast.sample = nil else ns.StopHere() end
  end)
  toast.stop = stop
  toast:SetScript("OnUpdate", function(self, delta)
    local current = ns.db.toast and ns.current
    local playing = current and current.from and current.ends > GetTime()
    if playing then
      self.name:SetText(Ambiguate(current.from, "short"))
      bar:SetValue(1 - (current.ends - GetTime()) / ns.sounds[current.ref].seconds)
    elseif self.sample then
      self.name:SetText("Quem mandou")
      bar:SetValue(0.5)
    end
    local on = playing or self.sample or self.moving
    local alpha = math.max(0, math.min(1, self:GetAlpha() + (on and delta or -delta) / TOAST_FADE))
    self:SetAlpha(alpha)
    if alpha == 0 and not on then self:Hide() end
  end)
  toast:SetAlpha(0)
  toast:Hide()
end

-- sample: fica parada na tela, para escolher o lugar dela.
local function ShowToast(sample)
  if not toast then BuildToast() end
  toast.sample = sample
  toast:Show()
end

function ns.OnReceive()
  if ns.db.toast then ShowToast(toast and toast.sample) end
end

local function BuildSearch(page)
  local search = CreateFrame("EditBox", "OlegversoSearch", page)
  Place(search, LEFT, TOP, 360, 28)
  local field = Piece(search, "BACKGROUND", "search", 360, 28)
  search:SetFontObject("GameFontHighlight")
  search:SetTextInsets(16, 38, 0, 0)
  search:SetAutoFocus(false)
  search:SetMaxLetters(40)
  local hint = Text(search, "GameFontHighlight", 16, 0, 290, 28)
  hint:SetText("Buscar áudio")
  hint:SetTextColor(unpack(DIM))
  search:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    page.Search()
  end)
  local function Focus(...)
    for _, texture in ipairs(field) do texture:SetVertexColor(...) end
  end
  Focus(0.8, 0.8, 0.8) -- acende enquanto se digita
  search:SetScript("OnEditFocusGained", function() Focus(1, 1, 1) end)
  search:SetScript("OnEditFocusLost", function() Focus(0.8, 0.8, 0.8) end)
  search:SetScript("OnEnterPressed", search.ClearFocus)
  search:SetScript("OnEscapePressed", function(self)
    self:SetText("")
    self:ClearFocus()
  end)
  window.search = search
end

local function BuildTargets(page)
  Text(page, "GameFontHighlight", 410, TOP, 108, 28, "RIGHT"):SetText("Quem ouve")
  local targets = {}
  local function ShowTarget()
    for value, button in pairs(targets) do button:SetLit(ns.db.target == value) end
  end
  for index, option in ipairs(TARGETS) do
    local button = Button(page, SMALL, 530 + (index - 1) * 92, TOP - 1, 88, 30)
    button.text = Text(button, "GameFontHighlight", 4, 0, 80, 30, "CENTER")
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
end

local function BuildSounds()
  local page = CreateFrame("Frame", nil, window)
  page:SetAllPoints()
  BuildSearch(page)
  BuildTargets(page)

  local tabs, pads, matches = {}, {}, {}
  local people, seen = { { label = ALL, count = #ns.list } }, {}
  for _, sound in ipairs(ns.list) do
    local key = sound.pack .. ": " .. sound.group
    if not seen[key] then
      seen[key] = { key = key, label = sound.group, count = 0 }
      people[#people + 1] = seen[key]
    end
    seen[key].count = seen[key].count + 1
  end
  local chosen -- a pessoa escolhida; nil = todos

  local peopleTray = CreateFrame("Frame", nil, page)
  Place(peopleTray, LEFT, 146, 146, 300)
  local soundTray = CreateFrame("Frame", nil, page)
  Place(soundTray, 190, 146, 612, 300)
  local peopleBar, padBar

  local function DrawPeople()
    for index, tab in ipairs(tabs) do
      local person = people[index + peopleBar:Offset()]
      tab:SetShown(person ~= nil)
      if person then
        tab.person = person
        tab.text:SetText(person.label)
        tab.note:SetText(tostring(person.count))
        tab:SetLit(person.key == chosen and window.search:GetText() == "")
      end
    end
  end

  local function DrawPads()
    local searching = window.search:GetText() ~= ""
    for index, pad in ipairs(pads) do
      local sound = matches[index + padBar:Offset() * PAD_COLUMNS]
      pad.sound = sound
      pad:SetShown(sound ~= nil)
      if sound then
        pad.text:SetText(sound.title)
        local owner = (searching or not chosen) and sound.group ~= "Outros"
        pad.note:SetText(owner and sound.group or "")
        pad.text:SetWidth(owner and 176 or 255) -- o nome da pessoa ocupa a direita
      end
    end
    window.Light()
  end

  peopleBar = Scroll(peopleTray, 137, 294, 3, DrawPeople)
  padBar = Scroll(soundTray, 603, 294, 1, function()
    GameTooltip:Hide() -- o áudio debaixo do mouse mudou
    DrawPads()
  end)

  for index = 1, PEOPLE_ROWS do
    local tab = Button(peopleTray, TAB, 0, (index - 1) * 29.7, 133, 27)
    tab.text = Text(tab, "GameFontHighlight", 12, 0, 82, 27)
    tab.text:SetWordWrap(false)
    tab.note = Text(tab, "GameFontHighlightSmall", 96, 0, 25, 27, "RIGHT")
    tab:SetScript("OnClick", function(self)
      chosen = self.person.key
      window.search:SetText("")
      window.search:ClearFocus()
      page.Search()
    end)
    tabs[index] = tab
  end
  for index = 1, PAD_COLUMNS * PAD_ROWS do
    local column, row = (index - 1) % PAD_COLUMNS, math.floor((index - 1) / PAD_COLUMNS)
    local pad = Button(soundTray, PAD, column * 300, row * 59.4, 295, 57)
    pad:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pad.text = Text(pad, "GameFontHighlightMedium", 20, 0, 255, 57)
    pad.note = Text(pad, "GameFontHighlightSmall", 200, 0, 75, 57, "RIGHT")
    pad.note:SetWordWrap(false)
    pad:SetLit(false)
    pad:SetScript("OnClick", function(self, mouse) ClickSound(self, self.sound, mouse) end)
    Tip(pad, function(self) SoundTip(self.sound) end)
    pads[index] = pad
  end
  local empty = Text(soundTray, "GameFontHighlight", 60, 120, 480, 60, "CENTER")

  function page.Light(lit)
    for _, pad in ipairs(pads) do
      local on = pad.sound ~= nil and lit(pad.sound.ref)
      if on ~= pad.lit then pad:SetLit(on) end
    end
  end

  function page.Refresh()
    local query = ns.Fold(window.search:GetText())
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

  function page.Reset()
    chosen = nil
    window.search:SetText("")
    window.search:ClearFocus()
    peopleBar:SetValue(0)
    page.Search()
  end
  return page
end

local function BuildConfig()
  local page = CreateFrame("Frame", nil, window)
  page:SetAllPoints()
  local refresh, y = {}, 0

  local tray = CreateFrame("Frame", nil, page)
  Place(tray, LEFT, TOP, WIDTH, HEIGHT)
  local view = CreateFrame("ScrollFrame", nil, tray)
  Place(view, 0, 0, 745, HEIGHT)
  local section = CreateFrame("Frame", nil, view)
  view:SetScrollChild(section)
  local bar
  bar = Scroll(tray, 759, HEIGHT, 35, function() view:SetVerticalScroll(bar:Offset()) end)

  local function Section(text)
    if y > 0 then y = y + 12 end
    local title = Text(section, "GameFontNormalLarge", 9, y, 500, 26)
    title:SetText(text)
    title:SetTextColor(unpack(GOLD))
    y = y + 34
  end

  local function Label(text)
    Text(section, "GameFontHighlight", 9, y, 280, 28):SetText(text)
  end

  local function Dropdown(text, build)
    local dropdown = CreateFrame("DropdownButton", nil, section)
    Place(dropdown, 300, y - 1, 240, 30)
    dropdown:EnableMouseWheel(false) -- a roda é da página
    Piece(dropdown, "BACKGROUND", "drop", 240, 30)
    Glow(dropdown, "drop", 240, 30, 0.45)
    local label = Text(dropdown, "GameFontHighlight", 14, 0, 190, 30)
    label:SetWordWrap(false)
    refresh[#refresh + 1] = function() label:SetText(text()) end
    dropdown:SetupMenu(function(_, root) build(root) end)
  end

  local function Check(x, text, get, set, width, tip)
    width = width or 120
    local check = Button(section, CHECK, x, y + 3, 24, 24)
    Text(check, "GameFontHighlight", 30, 0, width, 24):SetText(text)
    check:SetHitRectInsets(0, -6 - width, 0, 0)
    refresh[#refresh + 1] = function() check:SetLit(get() and true or false) end
    if tip then
      Tip(check, function()
        GameTooltip:SetText(text)
        GameTooltip:AddLine(tip, 1, 1, 1, true)
      end)
    end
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

  local function TriggerRow(trigger)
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
    if not trigger.fight then
      Check(566, trigger.healer and "Grupo, se healer" or "Para o grupo", function() return Entry().group end,
        function(on) Entry().group = on end, nil, trigger.healer
        and "O grupo ouve só em masmorra e se a sua função no grupo for de healer. Em raid e nos outros casos, toca só para você.")
    end
    y = y + 35
  end

  Section("Automáticos")
  for _, trigger in ipairs(ns.TRIGGERS) do
    if not trigger.fight then TriggerRow(trigger) end
  end
  Label("Mana baixa é")
  Dropdown(function() return ns.db.manaPercent .. "% ou menos" end, function(root)
    for percent = 5, 90, 5 do
      Radio(root, percent .. "%", function() return ns.db.manaPercent == percent end, function() ns.db.manaPercent = percent end)
    end
  end)
  y = y + 35
  Section("Fim da luta")
  for _, trigger in ipairs(ns.TRIGGERS) do
    if trigger.fight then TriggerRow(trigger) end
  end
  local function Option(x, key, text, width)
    Check(x, text, function() return ns.db[key] end, function(on) ns.db[key] = on end, width)
  end
  Option(9, "fightBoss", "Tocar em chefes", 190)
  Option(300, "fightAll", "Tocar em todos os combates", 260)
  y = y + 35
  Option(9, "fightShare", "Nos chefes, tocar também para o grupo ou a raid", 420)
  y = y + 40
  Text(section, "GameFontHighlightSmall", 9, y, 670, 34):SetText("O som só toca se o top for você. Só vale em grupo, e lutas comuns de menos de 10 segundos não contam. "
    .. "Os números vêm do medidor de dano do próprio jogo, que precisa estar ligado nas opções dele.")

  y = y + 34
  Section("Geral")
  Check(9, "Ouvir o grupo", function() return ns.db.listen end, function(on) ns.db.listen = on end)
  Check(300, "Ouvir a guilda", function() return ns.db.listenGuild end, function(on) ns.db.listenGuild = on end)
  y = y + 35
  Check(9, "Mini janela ao receber um áudio", function() return ns.db.toast end, function(on) ns.db.toast = on end, 230,
    "Mostra quem mandou, quanto falta e um botão para parar o som só para você.")
  local move = Button(section, SMALL, 300, y - 1, 150, 30)
  move.text = Text(move, "GameFontHighlight", 0, 0, 150, 30, "CENTER")
  move.text:SetText("Mudar a posição")
  move:SetScript("OnClick", function()
    ShowToast(true)
    Say("Arraste a mini janela para o lugar que quiser. O Parar dela, ou fechar esta janela, termina.")
  end)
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
  Text(section, "GameFontHighlightSmall", 9, y, 670, 28):SetText("Para dar uma tecla a um favorito, clique nele com o botão direito.")
  section:SetSize(745, y + 34)
  bar:SetHidden(y + 34 - HEIGHT)
  function page.Top() bar:SetValue(0) end
  return page
end

-- Janela separada: quem do grupo e da guilda está com o addon ligado agora.
local ONLINE_ROWS, ONLINE_AGAIN = 10, 30 -- pessoas por vez; segundos entre uma pergunta e outra
local people
local function BuildOnline()
  local art = ns.ONLINE
  people = CreateFrame("Frame", "OlegversoOnline", UIParent)
  people:Hide()
  people:SetSize(art.w, art.h)
  people:SetPoint("TOPLEFT", window, "TOPRIGHT", 4, 0) -- acompanha a principal até ser arrastada
  people:SetFrameStrata("HIGH")
  people:SetToplevel(true)
  people:SetMovable(true)
  people:EnableMouse(true)
  people:SetClampedToScreen(true)
  people:RegisterForDrag("LeftButton")
  people:SetScript("OnDragStart", people.StartMoving)
  people:SetScript("OnDragStop", people.StopMovingOrSizing)
  tinsert(UISpecialFrames, "OlegversoOnline")
  local back = people:CreateTexture(nil, "BACKGROUND")
  back:SetTexture(ART .. "Online.tga")
  back:SetTexCoord(0, art.right, 0, art.bottom)
  back:SetAllPoints()
  local title = Text(people, "GameFontNormalLarge", 26, 18, 190, 30)
  title:SetText("Quem está online")
  title:SetTextColor(unpack(GOLD))
  local close = Button(people, CLOSE, 221, 18, 30, 30)
  close:SetScript("OnClick", function() people:Hide() end)
  Tip(close, function() GameTooltip:SetText("Fechar") end)

  local tray = CreateFrame("Frame", nil, people)
  Place(tray, 32, 66, 210, 216)
  local rows, bar, problem, searching = {}, nil, nil, nil
  local count = Text(people, "GameFontHighlightSmall", 26, 300, 218, 16)
  local function Draw()
    local list = ns.Online()
    bar:SetHidden(#list - ONLINE_ROWS)
    for index, row in ipairs(rows) do
      local person = list[index + bar:Offset()]
      row.text:SetText(person and person.name or "")
      row.note:SetText(person and person.version or "")
    end
    count:SetText(problem or searching and "Procurando..." or #list == 1 and "Ninguém mais com o addon ligado."
      or #list .. " pessoas com o addon ligado")
  end
  for index = 1, ONLINE_ROWS do
    local y = (index - 1) * 21.6
    local row = { text = Text(tray, "GameFontHighlight", 0, y, 142, 21), note = Text(tray, "GameFontHighlightSmall", 146, y, 44, 21, "RIGHT") }
    row.text:SetWordWrap(false)
    row.note:SetTextColor(unpack(DIM))
    rows[index] = row
  end
  bar = Scroll(tray, 201, 216, 3, Draw)

  function ns.OnOnline(done)
    if done then searching = nil end
    if people:IsShown() then Draw() end
  end
  local elapsed
  local function Ask()
    elapsed = 0
    problem = ns.AskOnline()
    Draw()
  end
  people:SetScript("OnShow", function()
    people:SetScale(window:GetScale())
    window.online:SetLit(true)
    searching = true
    Ask()
  end)
  people:SetScript("OnHide", function() window.online:SetLit(false) end)
  people:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed >= ONLINE_AGAIN then Ask() end
  end)
end

local function BuildTop()
  local title = Text(window, "GameFontNormalHuge", 111, 34, 200, 42, "CENTER")
  title:SetText("Olegverso")
  title:SetTextColor(unpack(GOLD))

  local close = Button(window, CLOSE, 780, 40, 30, 30)
  close:SetScript("OnClick", function() window:Hide() end)
  Tip(close, function() GameTooltip:SetText("Fechar") end)

  local function Tab(x, label, on)
    local tab = Button(window, TAB, x, 38, 150, 34)
    tab.text = Text(tab, "GameFontNormal", 0, 0, 150, 34, "CENTER")
    tab.text:SetText(label)
    tab:SetScript("OnClick", function() window.ShowConfig(on) end)
    return tab
  end
  local soundsTab, configTab = Tab(464, "Sons", false), Tab(620, "Configurações", true)

  local online = Button(window, SMALL, 354, 39, 100, 32)
  online.text = Text(online, "GameFontHighlight", 0, 0, 100, 32, "CENTER")
  online.text:SetText("Online")
  online:SetScript("OnClick", function()
    if not people then BuildOnline() end
    people:SetShown(not people:IsShown())
  end)
  Tip(online, function() GameTooltip:SetText("Quem do grupo e da guilda está com o Olegverso ligado") end)
  window.online = online

  function window.ShowConfig(on)
    config:SetShown(on)
    sounds:SetShown(not on)
    soundsTab:SetLit(not on)
    configTab:SetLit(on)
    if on then config.Refresh(); config.Top() else sounds.Refresh() end
  end
end

local function BuildKeys()
  local keys = {}
  window.keys = keys
  for slot = 1, ns.SLOTS do
    local key = Button(window, SLOT, 22 + (slot - 1) * 79.7, 461, 74.7, 51)
    key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    key.binding = Text(key, "GameFontHighlightSmall", 11, 7, 52.7, 11, "CENTER")
    key.binding:SetWordWrap(false)
    key.text = Text(key, "GameFontHighlightSmall", 7, 20, 60.7, 25, "CENTER")
    key.text:SetMaxLines(2)
    key:SetLit(false)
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
end

-- A barra do som, como a de lançar magia: enche até o áudio acabar.
local function BuildPlaying()
  local bar = CreateFrame("StatusBar", nil, window)
  Place(bar, 331, 520, 363, 22)
  bar:SetStatusBarTexture(ART .. "Fill.tga")
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  local name = Text(bar, "GameFontHighlight", 8, 0, 300, 22)
  name:SetWordWrap(false)
  local left = Text(bar, "GameFontHighlight", 311, 0, 44, 22, "RIGHT")
  window.playing = name

  local stop = Button(window, RED, 706, 515, 108, 32)
  stop.text = Text(stop, "GameFontNormal", 0, 0, 108, 32, "CENTER")
  stop.text:SetText("Parar")
  stop.text:SetTextColor(unpack(GOLD))
  stop:SetScript("OnClick", Olegverso.StopAll)
  Tip(stop, function()
    GameTooltip:SetText("Parar")
    GameTooltip:AddLine("Para o som aqui. Se foi você que mandou, para também para quem recebeu.", 1, 1, 1, true)
  end)

  local function Current()
    local current = ns.current
    return current and current.ends > GetTime() and current or nil
  end
  function window.Progress()
    local current = Current()
    bar:SetValue(current and 1 - (current.ends - GetTime()) / ns.sounds[current.ref].seconds or 0)
  end

  -- Acende o que está tocando e escreve o nome na barra.
  function window.Light()
    local current = Current()
    local function Lit(ref) return current ~= nil and current.ref == ref end
    sounds.Light(Lit)
    for slot, key in ipairs(window.keys) do
      local lit = Lit(ns.db.slots[slot])
      if lit ~= key.lit then key:SetLit(lit) end
    end
    name:SetText(current and SoundLabel(current.ref)
      .. (current.from and ", enviado por " .. Ambiguate(current.from, "short") or "") or "Clique em um áudio para tocar")
    name:SetTextColor(unpack(current and CREAM or DIM))
    left:SetText(current and math.ceil(current.ends - GetTime()) .. " s" or "")
  end
end

-- Volume: arrasta a barra ou usa os botões. Cada passo é um dos volumes que o pacote tem.
local function BuildVolume()
  local WIDE, HIGH, KNOB = 132, 16, 24
  Text(window, "GameFontHighlight", 26, 521, 54, 20):SetText("Volume")
  local percent = Text(window, "GameFontHighlight", 282, 521, 40, 20)
  local slider = CreateFrame("Slider", nil, window)
  Place(slider, 113, 523, WIDE, HIGH)
  slider:SetHitRectInsets(0, 0, -5, -5)
  slider:SetOrientation("HORIZONTAL")
  Piece(slider, "BACKGROUND", "rail", WIDE, HIGH)
  Glow(slider, "rail", WIDE, HIGH, 0.45)
  local fill = slider:CreateTexture(nil, "BORDER")
  fill:SetTexture(ART .. "Fill.tga")
  fill:SetTexCoord(0, 1, 0, 1)
  local knob = Piece(slider, "OVERLAY", "disc", KNOB, KNOB)[1]
  knob:ClearAllPoints()
  slider:SetThumbTexture(knob)
  slider:SetMinMaxValues(0, #ns.VOLUMES - 1)
  slider:SetValueStep(1)
  slider:SetObeyStepOnDrag(true)
  local function Step() return math.floor(slider:GetValue() + 0.5) end
  local function Draw()
    percent:SetText(ns.Percent())
    Place(fill, 6, 5, KNOB / 2 - 6 + (WIDE - KNOB) * Step() / (#ns.VOLUMES - 1), HIGH - 10) -- até o meio do botão
  end
  for index, volume in ipairs(ns.VOLUMES) do
    if volume == ns.db.volume then slider:SetValue(index - 1) end
  end
  Draw()
  slider:SetScript("OnValueChanged", function()
    local volume = ns.VOLUMES[Step() + 1]
    if volume == ns.db.volume then return end
    ns.SetVolume(volume)
    Draw()
  end)
  local function Explain(title)
    return function()
      GameTooltip:SetText(title)
      GameTooltip:AddLine("Só dos áudios do Olegverso, e só para você.", 1, 1, 1, true)
      GameTooltip:AddLine("Acima de 50%, compensa um volume geral do jogo baixo. Com o geral alto, quase não muda.", 1, 1, 1, true)
    end
  end
  Tip(slider, Explain("Volume"))
  slider.less, slider.more = Button(window, MINUS, 81, 517, 28, 28), Button(window, PLUS, 249, 517, 28, 28)
  slider.less:SetScript("OnClick", function() slider:SetValue(Step() - 1) end)
  slider.more:SetScript("OnClick", function() slider:SetValue(Step() + 1) end)
  Tip(slider.less, Explain("Diminuir o volume"))
  Tip(slider.more, Explain("Aumentar o volume"))
  window.volume = slider
end

-- Muda o tamanho da janela inteira, sem deformar a arte. Nunca passa da altura da tela.
local function Resize(scale)
  local limit = math.min(MAX_SCALE, UIParent:GetHeight() / ns.WINDOW.h)
  window:SetScale(math.max(math.min(scale, limit), MIN_SCALE))
end

local function BuildGrip()
  local grip = CreateFrame("Button", nil, window)
  grip:SetPoint("BOTTOMRIGHT", -4, 4)
  grip:SetSize(18, 18)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  Tip(grip, function()
    GameTooltip:SetText("Mudar o tamanho")
    GameTooltip:AddLine("Arraste para aumentar ou diminuir. Botão direito: tamanho normal.", 1, 1, 1, true)
  end)
  local left, top, startScale, startReach
  local function Reach() -- distância do mouse até o canto de cima, à esquerda, que fica parado
    local x, y = GetCursorPosition()
    local ui = UIParent:GetEffectiveScale()
    return x / ui - left + top - y / ui
  end
  local function Anchor()
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / window:GetScale(), top / window:GetScale())
  end
  local function Stop()
    if not startScale then return end
    startScale = nil
    grip:SetScript("OnUpdate", nil)
    ns.db.scale = window:GetScale()
  end
  grip:SetScript("OnMouseDown", function(_, mouse)
    left, top = window:GetLeft() * window:GetScale(), window:GetTop() * window:GetScale()
    if mouse == "RightButton" then
      Stop()
      Resize(1)
      ns.db.scale = window:GetScale()
      return Anchor()
    end
    startScale, startReach = window:GetScale(), Reach()
    grip:SetScript("OnUpdate", function()
      Resize(startScale * Reach() / startReach)
      Anchor()
    end)
  end)
  grip:SetScript("OnMouseUp", Stop)
  grip:SetScript("OnHide", Stop)
  window.grip = grip
end

local function Build()
  window = CreateFrame("Frame", "OlegversoFrame", UIParent)
  local art = ns.WINDOW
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
  BuildKeys()
  BuildPlaying()
  sounds, config = BuildSounds(), BuildConfig()
  BuildTop()
  BuildVolume()
  BuildGrip()

  local status = Text(window, "GameFontHighlightSmall", 26, 549, 780, 16)
  status:SetWordWrap(false)
  local notice = Text(window, "GameFontNormalSmall", 566, 549, 240, 16, "RIGHT")
  notice:SetWordWrap(false)
  notice:SetTextColor(unpack(GOLD))
  function ns.OnStatus()
    local outdated = ns.Outdated()
    for index, entry in ipairs(outdated) do outdated[index] = entry.name .. " " .. entry.newest end
    notice:SetText("Atualize: " .. table.concat(outdated, ", "))
    notice:SetShown(#outdated > 0)
    status:SetWidth(#outdated > 0 and 530 or 780)
    status:SetText(ns.status or "Shift + clique toca só para você. O botão direito abre as opções.")
  end
  ns.OnStatus()

  window:SetScript("OnShow", function() -- as teclas e a escala da interface podem ter mudado
    window.RefreshKeys()
    Resize(ns.db.scale)
  end)
  window:SetScript("OnHide", function() -- abre sempre no começo: a tela de sons, com todos
    window.ShowConfig(false)
    sounds.Reset()
    if toast then toast.sample = nil end
  end)
  local elapsed = 0
  window:SetScript("OnUpdate", function(_, delta)
    window.Progress()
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
SLASH_OLEGVERSO3 = "/ov"
SlashCmdList.OLEGVERSO = function(text)
  if text == "teste" then ns.PrintVitals(); ns.PrintTop() else Olegverso_Toggle() end
end

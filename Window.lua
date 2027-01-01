-- Janela do Olegverso: a mesa de som. A arte vem de Art/ e as medidas dela de Art.lua.
local _, ns = ...
local L = ns.L

local ART = "Interface\\AddOns\\Olegverso\\Art\\"
local GOLD, CREAM, DIM, INK = { 1, 0.82, 0.35 }, { 1, 0.95, 0.85 }, { 0.82, 0.73, 0.6 }, { 0.12, 0.06, 0.01 }
-- off e on: peças de Art.lua, apagado e aceso. Aceso é sempre dourado: o que está escolhido ou tocando.
local TAB, PAD = { off = "tab", on = "tabOn" }, { off = "pad", on = "padOn" }
local SMALL, RED, CLOSE = { off = "button", on = "buttonOn" }, { off = "buttonRed" }, { off = "close" }
local MINUS, PLUS = { off = "minus" }, { off = "plus" }
local POPOUT, DOCK = { off = "popout" }, { off = "dock" } -- da janela para o soundpad, e de volta
local GEAR, NOTES = { off = "gear" }, { off = "notes" }
local PLAY = { off = "play", on = "stop" } -- ouvir um áudio das notas; aceso, para
local BLANK = { off = "blank" } -- o disco liso dos pacotes
local CHECK = { off = "check", on = "checkOn" }

local ALL = "Todos" -- chave salva; na tela, L["Todos"]
local LEFT, TOP, WIDTH, HEIGHT = 34, 110, 768, 334 -- o painel do meio
local RAIL_ROWS, RAIL_WIDTH, RAIL_STEP = 8, 44, 37.4 -- a coluna dos pacotes
local PEOPLE_ROWS, PAD_COLUMNS, PAD_ROWS = 10, 2, 5
local TARGETS = { { "SELF", L["Só eu"] }, { "GROUP", L["Grupo"] }, { "GUILD", L["Guilda"] } }
local MIN_SCALE, MAX_SCALE = 0.6, 1.6
local TOAST_FADE = 0.25 -- segundos para a mini janela aparecer ou sumir
local AUTHOR, SITE = "Oleg", "assantech.com.br"
local GAPS = { 2, 3, 5, 10, 20, 30 }

local PAD_W, PAD_H, PAD_MIN_W, PAD_MIN_H = 340, 200, 236, 144 -- soundpad: tamanho inicial e o menor
local CELL_W, CELL_H = 75, 18 -- o menor espaço de um botão do soundpad; se não couberem todos, ele rola
local PAD_FADE = 0.2 -- segundos para o soundpad mudar de opacidade

local window, sounds, config, pad, news

-- "Outros" é o grupo de quem não tem grupo: a chave é a mesma em todos os idiomas.
local function GroupName(group) return group == "Outros" and L["Outros"] or group end

local function SoundLabel(ref)
  local sound = ns.sounds[ref]
  if not sound then return L["%s (não instalado)"]:format(ref) end
  return sound.group == "Outros" and sound.title or sound.group .. " - " .. sound.title
end

-- Com a janela fechada, só o chat mostra o recado.
local function Say(text)
  ns.status = text
  if ns.OnStatus then ns.OnStatus() end
  if not window or not window:IsShown() then ns.Chat(text) end
end

local function FavoriteName(slot)
  local sound = ns.sounds[ns.db.slots[slot]]
  return sound and sound.title or L["favorito %d"]:format(slot)
end

-- Dá a tecla ao favorito no lugar da que ele tinha; sem tecla, só tira. O jogo não deixa mudar em combate.
local function Bind(slot, key)
  if InCombatLockdown() then return Say(L["O jogo não deixa mudar teclas em combate."]) end
  local action = "OLEGVERSO_SLOT_" .. slot
  for _, old in ipairs({ GetBindingKey(action) }) do SetBinding(old) end
  if key and not SetBinding(key, action) then
    Say(L["O jogo não aceitou a tecla %s."]:format(GetBindingText(key)))
  else
    Say(key and L["Tecla de %s: %s."]:format(FavoriteName(slot), GetBindingText(key)) or L["Sem tecla: %s."]:format(FavoriteName(slot)))
  end
  SaveBindings(GetCurrentBindingSet())
  if pad then pad.Refresh() end
end

StaticPopupDialogs.OLEGVERSO_KEY = {
  text = L["A tecla %s já é usada para \"%s\". Usar no Olegverso mesmo assim?"],
  button1 = L["Usar"], button2 = L["Cancelar"],
  OnAccept = function(_, data) Bind(data.slot, data.key) end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- Enquanto espera a tecla, cobre a tela e segura o teclado: qualquer clique comum, Esc ou combate cancela.
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local capture
local function CaptureKey(slot)
  if InCombatLockdown() then return Say(L["O jogo não deixa mudar teclas em combate."]) end
  if not capture then
    capture = CreateFrame("Frame", nil, UIParent)
    capture:SetAllPoints()
    capture:SetFrameStrata("DIALOG")
    capture:EnableMouse(true)
    capture:EnableKeyboard(true)
    capture:RegisterEvent("PLAYER_REGEN_DISABLED")
    local shade = capture:CreateTexture(nil, "BACKGROUND")
    shade:SetColorTexture(0, 0, 0, 0.6)
    shade:SetAllPoints()
    capture.text = capture:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    capture.text:SetPoint("CENTER")
    local function Finish(key)
      local target = capture.slot
      capture:Hide()
      if not key then return Say(L["Nenhuma tecla mudou."]) end
      key = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
      local used = GetBindingAction(key)
      if used and used ~= "" and used ~= "OLEGVERSO_SLOT_" .. target then
        Say(L["A tecla %s já está em uso."]:format(GetBindingText(key)))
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
  end
  capture.slot = slot
  if window then window.search:ClearFocus() end
  capture:Show()
  capture.text:SetText(L["Aperte a tecla de %s. Pode usar Alt, Ctrl e Shift. Esc cancela."]:format(FavoriteName(slot)))
end

local function KeyOptions(root, slot)
  root:CreateButton(L["Definir tecla"], function() CaptureKey(slot) end)
  if GetBindingKey("OLEGVERSO_SLOT_" .. slot) then
    root:CreateButton(L["Tirar a tecla"], function() Bind(slot) end)
  end
end

-- A tecla sai junto, para não cair no próximo favorito que ocupar a vaga.
local function RemoveFavorite(slot)
  if GetBindingKey("OLEGVERSO_SLOT_" .. slot) and not InCombatLockdown() then Bind(slot) end
  ns.db.slots[slot] = nil
  if pad then pad.Refresh() end
end

-- Põe na primeira vaga ou, se já for favorito, tira.
local function ToggleFavorite(ref)
  local slots, free, found = ns.db.slots, nil, false
  for slot = 1, ns.SLOTS do
    if slots[slot] == ref then
      RemoveFavorite(slot)
      found = true
    end
    if not slots[slot] then free = free or slot end
  end
  if not found then
    if not free then return Say(L["Os %d favoritos já estão ocupados."]:format(ns.SLOTS)) end
    slots[free] = ref
  end
  if pad then pad.Refresh() end
end

-- slot: o favorito em que se clicou, se foi em um.
local function OpenSoundMenu(owner, sound, slot)
  local db, ref = ns.db, sound.ref
  MenuUtil.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(sound.title)
    if slot then KeyOptions(root, slot) end
    root:CreateButton(L["Ouvir só eu"], function() ns.PlayLocal(ref) end)
    root:CreateButton(L["Tocar para o grupo"], function() ns.Send(ref, "GROUP") end)
    root:CreateButton(L["Tocar para a guilda"], function() ns.Send(ref, "GUILD") end)
    if slot then
      root:CreateButton(L["Tirar dos favoritos"], function() RemoveFavorite(slot) end)
    else
      root:CreateCheckbox(L["Favorito"], function()
        for index = 1, ns.SLOTS do
          if db.slots[index] == ref then return true end
        end
        return false
      end, function() ToggleFavorite(ref) end)
    end
    local triggers = root:CreateButton(L["Tocar sozinho"])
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

-- As peças têm as duas pontas ou nenhuma.
local function Fit(parts, name, w, h)
  if #parts == 1 then return Place(parts[1], 0, 0, w, h) end
  local p = ns.PIECES[name]
  local a, b = p[5] * h / p[4], p[6] * h / p[4]
  Place(parts[1], 0, 0, a, h)
  Place(parts[2], a, 0, w - a - b, h)
  Place(parts[3], w - b, 0, b, h)
end

-- Uma peça da arte, em três partes: só o meio estica, e as pontas ficam inteiras em qualquer largura.
local function Piece(parent, layer, name, w, h)
  local p, parts = ns.PIECES[name], {}
  local left, right = p[5], p[6]
  for _, part in ipairs({ { 0, left }, { left, p[3] - left - right }, { p[3] - right, right } }) do
    if part[2] > 0 then
      local texture = parent:CreateTexture(nil, layer)
      texture:SetTexture(ART .. "Pieces.tga")
      texture:SetTexCoord((p[1] + part[1]) / 1024, (p[1] + part[1] + part[2]) / 1024, p[2] / 512, (p[2] + p[4]) / 512)
      parts[#parts + 1] = texture
    end
  end
  Fit(parts, name, w, h)
  return parts
end

local function Glow(parent, name, w, h, alpha)
  local parts = Piece(parent, "HIGHLIGHT", name, w, h)
  for _, texture in ipairs(parts) do
    texture:SetBlendMode("ADD")
    texture:SetAlpha(alpha)
  end
  return parts
end

-- O brilho do mouse é a própria peça, então tem sempre o formato dela.
local function Button(parent, style, x, y, w, h)
  local button = CreateFrame("Button", nil, parent)
  Place(button, x, y, w, h)
  local off = Piece(button, "BACKGROUND", style.off, w, h)
  local on = style.on and Piece(button, "BACKGROUND", style.on, w, h) or {}
  local dark = style == TAB or style == PAD -- miolo escuro: somar a própria cor quase não aparece
  local shine = dark and style.on or style.off
  local glow = Glow(button, shine, w, h, dark and 0.2 or 0.45)
  function button:Fit(width, height)
    self:SetSize(width, height)
    Fit(off, style.off, width, height)
    if style.on then Fit(on, style.on, width, height) end
    Fit(glow, shine, width, height)
  end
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
  GameTooltip:AddLine(GroupName(sound.group) .. ", " .. L["%d s"]:format(math.ceil(sound.seconds)), 1, 1, 1)
  if ns.db.target == "SELF" then
    GameTooltip:AddLine(L["Clique: só você ouve"])
  else
    GameTooltip:AddLine(ns.db.target == "GUILD" and L["Clique: toca para a guilda"] or L["Clique: toca para o grupo"])
    GameTooltip:AddLine(L["Shift + clique: só você ouve"])
  end
  GameTooltip:AddLine(slot and L["Botão direito: tecla, tirar dos favoritos e som automático"] or L["Botão direito: favoritos e som automático"])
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

-- Quem ouve: o mesmo seletor na janela e no soundpad.
local selectors = {}
local function SetTarget(target)
  ns.db.target = target
  for _, buttons in ipairs(selectors) do
    for value, button in pairs(buttons) do button:SetLit(value == target) end
  end
end

StaticPopupDialogs.OLEGVERSO_TARGET = {
  text = L["Os áudios que você tocar, por clique ou tecla, vão ser enviados para %s. Quer mesmo mudar?"],
  button1 = L["Mudar"], button2 = L["Cancelar"],
  OnAccept = function(_, target) SetTarget(target) end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

local function TargetButtons(parent, font, w, h)
  local buttons = {}
  for _, option in ipairs(TARGETS) do
    local target = option[1]
    local button = Button(parent, SMALL, 0, 0, w, h)
    button.text = Text(button, font, 0, 0, w, h, "CENTER")
    button.text:SetText(option[2])
    button:SetScript("OnClick", function()
      if target == ns.db.target then return end
      if target == "SELF" then return SetTarget(target) end
      StaticPopup_Show("OLEGVERSO_TARGET", target == "GUILD" and L["a guilda"] or L["o grupo"], nil, target)
    end)
    Tip(button, function()
      GameTooltip:SetText(option[2])
      GameTooltip:AddLine(L["Quem ouve quando você clica em um áudio"], 1, 1, 1)
    end)
    buttons[target] = button
  end
  selectors[#selectors + 1] = buttons
  SetTarget(ns.db.target)
  return buttons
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

-- O som que toca agora, se ainda não acabou.
local function Current()
  local current = ns.current
  return current and current.ends > GetTime() and current or nil
end

-- Canto de arrastar para mudar o tamanho.
local function Grip(parent, explain)
  local grip = CreateFrame("Button", nil, parent)
  grip:SetPoint("BOTTOMRIGHT", -4, 4)
  grip:SetSize(18, 18)
  grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
  grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
  grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
  Tip(grip, function()
    GameTooltip:SetText(L["Mudar o tamanho"])
    GameTooltip:AddLine(explain, 1, 1, 1, true)
  end)
  return grip
end

-- Campo de busca. left e right: a folga até as pontas da peça; a da direita tem a lupa.
local function SearchBox(parent, name, font, label, left, right, onChange)
  local search = CreateFrame("EditBox", name, parent)
  local field = Piece(search, "BACKGROUND", "search", 100, 22)
  search:SetFontObject(font)
  search:SetTextInsets(left, right, 0, 0)
  search:SetAutoFocus(false)
  search:SetMaxLetters(40)
  local hint = Text(search, font, left, 0, 10, 10)
  hint:SetText(label)
  hint:SetTextColor(unpack(DIM))
  hint:SetWordWrap(false)
  function search:Fit(w, h)
    Fit(field, "search", w, h)
    hint:SetSize(w - left - right, h)
  end
  search:SetScript("OnTextChanged", function(self)
    hint:SetShown(self:GetText() == "")
    onChange()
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
  return search
end

-- O fundo do soundpad, em nove partes: os cantos ficam redondos em qualquer tamanho. Os cantos têm 7 unidades, 14 pixels da peça.
local function Panel(parent)
  local p, cut = ns.PIECES.panel, { 0, 14, 50, 64 }
  local across = { { "LEFT", 0 }, { "LEFT", 7 }, { "RIGHT", -7 }, { "RIGHT", 0 } }
  local down = { { "TOP", 0 }, { "TOP", -7 }, { "BOTTOM", 7 }, { "BOTTOM", 0 } }
  for i = 1, 3 do
    for j = 1, 3 do
      local texture = parent:CreateTexture(nil, "BACKGROUND")
      texture:SetTexture(ART .. "Pieces.tga")
      texture:SetTexCoord((p[1] + cut[i]) / 1024, (p[1] + cut[i + 1]) / 1024, (p[2] + cut[j]) / 512, (p[2] + cut[j + 1]) / 512)
      texture:SetPoint("TOPLEFT", parent, down[j][1] .. across[i][1], across[i][2], down[j][2])
      texture:SetPoint("BOTTOMRIGHT", parent, down[j + 1][1] .. across[i + 1][1], across[i + 1][2], down[j + 1][2])
    end
  end
end

-- Quantas colunas deixam os botões mais perto de 5 por 1, que é bom para ler o nome, em qualquer formato de janela.
local function PadColumns(count, w, h)
  local best, columns = math.huge, 1
  for try = 1, math.min(count, math.max(1, math.floor(w / CELL_W))) do
    local off = math.abs(math.log((w / try) / (h / math.ceil(count / try)) / 5))
    if off < best then best, columns = off, try end
  end
  return columns
end

-- Soundpad: os favoritos e uma busca numa janela pequena, que fica na tela durante o jogo. O Esc não fecha.
local function BuildPad()
  local db, at = ns.db, ns.db.padAt
  local HEAD, EDGE, GAP = 54, 6, 4 -- cada botão tem mais meio GAP em volta: a margem é de 8 em todos os lados
  pad = CreateFrame("Frame", nil, UIParent)
  ns.pad = pad
  pad:Hide()
  pad:SetSize(math.max(at and at.w or PAD_W, PAD_MIN_W), math.max(at and at.h or PAD_H, PAD_MIN_H))
  if at then pad:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at.x, at.y) else pad:SetPoint("CENTER") end
  pad:SetFrameStrata("MEDIUM")
  pad:SetClampedToScreen(true)
  pad:SetMovable(true)
  pad:SetResizable(true)
  pad:SetResizeBounds(PAD_MIN_W, PAD_MIN_H)
  pad:EnableMouse(true)
  pad:RegisterForDrag("LeftButton")
  Panel(pad)

  local stop = Button(pad, RED, 0, 6, 58, 22)
  stop.text = Text(stop, "GameFontNormalSmall", 0, 0, 58, 22, "CENTER")
  stop.text:SetText(L["Parar"])
  stop.text:SetTextColor(unpack(GOLD))
  stop:SetScript("OnClick", Olegverso.StopAll)
  stop:Hide()
  pad.stop = stop
  local close = Button(pad, CLOSE, 0, 6, 22, 22)
  close:SetScript("OnClick", function() ns.ShowPad(false) end)
  Tip(close, function() GameTooltip:SetText(L["Fechar"]) end)
  local dock = Button(pad, DOCK, 0, 6, 22, 22)
  dock:SetScript("OnClick", function()
    ns.ShowPad(false)
    ns.ShowWindow(true)
  end)
  Tip(dock, function() GameTooltip:SetText(L["Voltar para a janela do Olegverso"]) end)
  pad.dock = dock
  local gear = Button(pad, GEAR, 0, 6, 22, 22)
  gear:SetScript("OnClick", function()
    ns.ShowWindow(true)
    window.ShowConfig(true, true)
  end)
  Tip(gear, function() GameTooltip:SetText(L["Configurar o soundpad"]) end)
  pad.gear = gear
  local targets = TargetButtons(pad, "GameFontHighlightSmall", 60, 20)
  pad.targets = targets
  local empty = Text(pad, "GameFontHighlightSmall", EDGE, HEAD, 10, 10, "CENTER")

  local buttons, used = {}, 0
  for index = 1, ns.SLOTS do
    local button = Button(pad, PAD, 0, 0, 100, 34)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button.text = Text(button, "GameFontHighlightSmall", 0, 0, 100, 34, "CENTER")
    button.note = Text(button, "GameFontHighlightSmall", 0, 0, 100, 12, "CENTER") -- a tecla, quando cabe
    button.note:SetWordWrap(false)
    button:SetLit(false)
    button:SetScript("OnClick", function(self, mouse)
      pad.search:ClearFocus() -- o teclado volta para o jogo
      ClickSound(self, self.sound, mouse, self.slot)
    end)
    Tip(button, function(self) SoundTip(self.sound, self.slot) end)
    buttons[index] = button
  end
  pad.buttons = buttons

  local bar
  local search = SearchBox(pad, nil, "GameFontHighlightSmall", L["Buscar"], 11, 24, function()
    bar:SetValue(0)
    pad.Refresh()
  end)
  pad.search = search
  local function Layout()
    local w, h = pad:GetWidth(), pad:GetHeight()
    local room = w - 8 - 8 - 3 * (22 + GAP) - (stop:IsShown() and 58 + GAP or 0)
    Place(search, 8, 5, room, 22)
    search:Fit(room, 22)
    Place(stop, w - 8 - 3 * (22 + GAP) - 58, 5, 58, 22)
    Place(gear, w - 8 - 3 * 22 - 2 * GAP, 5, 22, 22)
    Place(dock, w - 8 - 2 * 22 - GAP, 5, 22, 22)
    Place(close, w - 8 - 22, 5, 22, 22)
    local third = (w - 16 - 2 * GAP) / #TARGETS
    for index, option in ipairs(TARGETS) do
      local button = targets[option[1]]
      button:SetPoint("TOPLEFT", 8 + (index - 1) * (third + GAP), -31)
      button:Fit(third, 20)
      Place(button.text, 0, 0, third, 20)
    end
    local wide, high = w - 2 * EDGE, h - HEAD - EDGE
    empty:SetSize(wide, high)
    Place(bar, w - 8 - 9, HEAD + 2, 9, high - 8) -- termina acima do canto de arrastar
    local columns = PadColumns(math.max(used, 1), wide, high)
    local rows = math.ceil(used / columns)
    local visible = rows
    if high / math.max(rows, 1) < CELL_H then -- não cabem todos: o máximo de colunas e, se ainda faltar, rola
      wide = wide - 12
      columns = math.floor(wide / CELL_W)
      rows = math.ceil(used / columns)
      visible = math.min(rows, math.floor(high / CELL_H))
    end
    bar:SetHidden(rows - visible)
    local first = bar:Offset() * columns
    local cellW, cellH = wide / columns, high / math.max(visible, 1)
    local bw = cellW - GAP
    local bh = math.min(cellH - GAP, bw) -- mais alto que largo, as pontas da peça se cruzariam
    for index, button in ipairs(buttons) do
      local at = index - first - 1
      local shown = index <= used and at >= 0 and at < visible * columns
      button:SetShown(shown)
      if shown then
        button:SetPoint("TOPLEFT", EDGE + GAP / 2 + at % columns * cellW, -(HEAD + GAP / 2 + math.floor(at / columns) * cellH))
        button:Fit(bw, bh)
        local top = button.key and bh >= 36 and 12 or 0
        button.note:SetShown(top > 0)
        Place(button.note, 5, 5, bw - 10, 12)
        Place(button.text, 5, 2 + top, bw - 10, bh - 4 - top)
        button.text:SetMaxLines(math.max(1, math.floor((bh - 4 - top) / 12)))
      end
    end
  end
  bar = Scroll(pad, 0, 100, 1, function()
    GameTooltip:Hide() -- o áudio debaixo do mouse mudou
    Layout()
  end)

  function pad.Refresh()
    used = 0
    local query, favorite = ns.Fold(search:GetText()), {}
    local function Add(sound, slot)
      if used == #buttons or not sound.search:find(query, 1, true) then return end
      used = used + 1
      local button, key = buttons[used], slot and GetBindingKey("OLEGVERSO_SLOT_" .. slot)
      button.sound, button.slot, button.key = sound, slot, key
      button.text:SetText(sound.title)
      button.note:SetText(key and GetBindingText(key) or "")
    end
    for slot = 1, ns.SLOTS do
      local sound = ns.sounds[db.slots[slot]]
      if sound then
        favorite[sound] = true
        Add(sound, slot)
      end
    end
    if query ~= "" then -- os favoritos na frente, depois os outros, até acabarem os botões
      for _, sound in ipairs(ns.list) do
        if not favorite[sound] then Add(sound) end
      end
    end
    empty:SetText(query ~= "" and L["Nenhum áudio com esse nome."] or L["Nenhum favorito. Busque um áudio, clique nele com o botão direito e marque Favorito."])
    empty:SetShown(used == 0)
    Layout()
  end
  pad:RegisterEvent("UPDATE_BINDINGS")
  pad:SetScript("OnEvent", pad.Refresh)
  pad:SetScript("OnSizeChanged", Layout)

  local busy -- arrastando ou mudando de tamanho: o mouse pode sair de cima
  local function Done()
    if not busy then return end
    busy = nil
    pad:StopMovingOrSizing()
    db.padAt = { x = pad:GetLeft(), y = pad:GetTop(), w = pad:GetWidth(), h = pad:GetHeight() }
  end
  local function Drag()
    busy = true
    search:ClearFocus()
    pad:StartMoving()
  end
  search:RegisterForDrag("LeftButton") -- a busca ocupa o alto da janela, por onde se arrasta
  for _, region in ipairs({ pad, search }) do
    region:SetScript("OnDragStart", Drag)
    region:SetScript("OnDragStop", Done)
  end
  pad:SetScript("OnHide", function()
    Done()
    search:SetText("")
    search:ClearFocus()
  end)
  local grip = Grip(pad, L["Arraste para aumentar ou diminuir. Os botões se ajustam."])
  grip:ClearAllPoints()
  grip:SetPoint("BOTTOMRIGHT", -2, 2)
  grip:SetSize(11, 11) -- cabe na margem, sem cobrir o último botão
  grip:SetHitRectInsets(-3, 0, -3, 0)
  grip:SetScript("OnMouseDown", function()
    busy = true
    pad:StartSizing("BOTTOMRIGHT")
  end)
  grip:SetScript("OnMouseUp", Done)
  pad.grip = grip

  -- Em 0% o mouse sempre mostra: sem isso, o soundpad sumiria de vez e ainda pegaria os cliques.
  local function Goal() return (db.padHover or db.padAlpha == 0) and (busy or search:HasFocus() or pad:IsMouseOver()) and 1 or db.padAlpha / 100 end
  pad:SetAlpha(Goal())
  pad:SetScript("OnUpdate", function(_, delta)
    local alpha, goal, step = pad:GetAlpha(), Goal(), delta / PAD_FADE
    if alpha ~= goal then pad:SetAlpha(alpha < goal and math.min(goal, alpha + step) or math.max(goal, alpha - step)) end
    local current = Current()
    if stop:IsShown() ~= (current ~= nil) then
      stop:SetShown(current ~= nil)
      Layout()
    end
    for index = 1, used do
      local button = buttons[index]
      local lit = current ~= nil and current.ref == button.sound.ref
      if lit ~= button.lit then button:SetLit(lit) end
    end
  end)
end

function ns.ShowPad(on)
  if on and not pad then BuildPad() end
  ns.db.padShown = on
  if pad then
    pad.Refresh()
    pad:SetShown(on)
  end
end

function Olegverso.TogglePad() ns.ShowPad(not ns.db.padShown) end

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
  stop.text:SetText(L["Parar"])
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
      self.name:SetText(L["Quem mandou"])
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
  window.search = SearchBox(page, "OlegversoSearch", "GameFontHighlight", L["Buscar áudio"], 16, 38, function() page.Search() end)
  Place(window.search, LEFT, TOP, 360, 28)
  window.search:Fit(360, 28)
end

local function BuildTargets(page)
  Text(page, "GameFontHighlight", 410, TOP, 108, 28, "RIGHT"):SetText(L["Quem ouve"])
  window.targets = TargetButtons(page, "GameFontHighlight", 88, 30)
  for index, option in ipairs(TARGETS) do
    window.targets[option[1]]:SetPoint("TOPLEFT", 530 + (index - 1) * 92, 1 - TOP)
  end
end

-- Uma janela no papel das novidades, com título, fechar e um miolo que rola.
local function Paper(name, step)
  local art = ns.NEWS_WINDOW
  local paper = CreateFrame("Frame", name, UIParent)
  paper:Hide()
  paper:SetSize(art.w, art.h)
  paper:SetPoint("CENTER")
  paper:SetFrameStrata("DIALOG")
  paper:SetMovable(true)
  paper:EnableMouse(true)
  paper:SetClampedToScreen(true)
  paper:RegisterForDrag("LeftButton")
  paper:SetScript("OnDragStart", paper.StartMoving)
  paper:SetScript("OnDragStop", paper.StopMovingOrSizing)
  tinsert(UISpecialFrames, name)
  local back = paper:CreateTexture(nil, "BACKGROUND")
  back:SetTexture(ART .. "News.tga")
  back:SetTexCoord(0, art.right, 0, art.bottom)
  back:SetAllPoints()
  paper.title = Text(paper, "GameFontNormalLarge", 28, 18, 320, 30)
  paper.title:SetWordWrap(false)
  paper.title:SetTextColor(unpack(GOLD))
  local close = Button(paper, CLOSE, art.w - 49, 18, 30, 30)
  close:SetScript("OnClick", function() paper:Hide() end)
  Tip(close, function() GameTooltip:SetText(L["Fechar"]) end)
  paper.tray = CreateFrame("Frame", nil, paper)
  Place(paper.tray, 34, 70, art.w - 64, art.h - 128)
  paper.bar = Scroll(paper.tray, art.w - 73, art.h - 128, step, function() paper.Draw() end)
  return paper
end

-- Ícones dos pacotes: primeiro estes, que combinam com áudio e existem em qualquer versão do jogo; depois os das macros.
local ICONS = { "INV_Misc_Horn_01", "INV_Misc_Horn_02", "INV_Misc_Bell_01", "INV_Misc_Drum_01", "Ability_Warrior_BattleShout", "Ability_Warrior_WarCry", "Spell_Holy_Silence",
  "INV_Misc_Head_Dragon_01", "INV_Misc_Head_Murloc_01", "INV_Misc_Bone_HumanSkull_01", "INV_Misc_Coin_01", "INV_Misc_Food_15", "INV_Drink_05", "INV_Misc_Gem_Diamond_01",
  "INV_Misc_Map_01", "INV_Misc_Book_09", "INV_Misc_PocketWatch_01", "INV_Misc_Bomb_08", "INV_Shield_04", "INV_Sword_04", "INV_Potion_51",
  "Spell_Holy_HolyBolt", "Spell_Fire_FireBolt02", "Spell_Frost_FrostBolt02", "Spell_Nature_Lightning", "Spell_Shadow_DeathCoil", "Spell_Nature_Polymorph", "Ability_Stealth",
  "Ability_Hunter_BeastCall", "Ability_Mount_RidingHorse", "Ability_Druid_CatForm", "Ability_Racial_BearForm", "INV_Misc_Bandage_12", "INV_Misc_Key_03", "INV_Misc_Gift_01" }
local ICON_COLUMNS, ICON_ROWS = 7, 6

local function SetIcon(texture, icon)
  texture:SetTexture(type(icon) == "string" and "Interface\\Icons\\" .. icon or icon)
  texture:SetTexCoord(0.07, 0.93, 0.07, 0.93) -- sem a borda do ícone
end

local picker
local function PickIcon(name, onPick)
  if not picker then
    picker = Paper("OlegversoIcons", 1)
    local list, cells = { unpack(ICONS) }, {}
    for _, source in ipairs({ GetMacroIcons or false, GetMacroItemIcons or false }) do
      if source then source(list) end -- põe os dele no fim da lista
    end
    function picker.Draw()
      for index, cell in ipairs(cells) do
        local icon = list[index + picker.bar:Offset() * ICON_COLUMNS]
        cell.icon = icon
        cell:SetShown(icon ~= nil)
        if icon then SetIcon(cell.texture, icon) end
      end
    end
    for index = 1, ICON_COLUMNS * ICON_ROWS do
      local cell = CreateFrame("Button", nil, picker.tray)
      Place(cell, (index - 1) % ICON_COLUMNS * 48, math.floor((index - 1) / ICON_COLUMNS) * 48, 42, 42)
      cell.texture = cell:CreateTexture(nil, "ARTWORK")
      cell.texture:SetAllPoints()
      local glow = cell:CreateTexture(nil, "HIGHLIGHT") -- quadrado como o ícone
      glow:SetColorTexture(1, 0.82, 0.35, 0.3)
      glow:SetAllPoints()
      cell:SetScript("OnClick", function(self)
        picker.onPick(self.icon)
        picker:Hide()
      end)
      cells[index] = cell
    end
    picker.cells = cells
    picker.bar:SetHidden(math.ceil(#list / ICON_COLUMNS) - ICON_ROWS)
  end
  picker.onPick = onPick
  picker.title:SetText(L["Ícone: %s"]:format(name))
  picker.bar:SetValue(0)
  picker.Draw()
  picker:Show()
end

-- O nome que a pessoa deu ao pacote, só na tela dela: a pasta e o nome original não mudam, e as atualizações seguem valendo.
local function PackName(pack) return pack.id and ns.db.packNames[pack.id] or pack.name end

-- O campo do aviso do jogo muda de nome conforme a versão.
local function PopupField(dialog) return dialog.GetEditBox and dialog:GetEditBox() or dialog.editBox or dialog.EditBox end

local function RenamePack(pack, name)
  name = strtrim((name:gsub("|", ""))) -- a barra é código de cor no texto do jogo
  ns.db.packNames[pack.id] = name ~= "" and name ~= pack.name and name or nil
  window.rail.Draw()
end

StaticPopupDialogs.OLEGVERSO_PACK = {
  text = L["Novo nome de \"%s\". Só muda na sua tela; vazio volta ao original."],
  button1 = L["Salvar"], button2 = L["Cancelar"],
  hasEditBox = true, maxLetters = 30,
  OnAccept = function(dialog, pack) RenamePack(pack, PopupField(dialog):GetText()) end,
  EditBoxOnEnterPressed = function(field, pack)
    RenamePack(pack, field:GetText())
    field:GetParent():Hide()
  end,
  EditBoxOnEscapePressed = function(field) field:GetParent():Hide() end,
  timeout = 0, whileDead = true, hideOnEscape = true,
}

-- Coluna de ícones, um por pacote, antes das pessoas. O primeiro junta todos.
local function BuildRail(page, current, onPick)
  local icons = ns.db.packIcons
  local rail, buttons, bar = CreateFrame("Frame", nil, page), {}, nil
  Place(rail, LEFT, 146, RAIL_WIDTH - 2, 300)
  local entries = { { name = L["Todos os pacotes"], count = #ns.list } }
  -- Na ordem em que a pessoa deixou; um pacote novo vai para o fim.
  local rank, dragged = {}, nil
  for index, pack in ipairs(ns.packs) do
    entries[#entries + 1] = pack
    rank[pack] = #ns.db.packOrder + index
    for place, id in ipairs(ns.db.packOrder) do
      if id == pack.id then rank[pack] = place end
    end
  end
  table.sort(entries, function(a, b) return (rank[a] or 0) < (rank[b] or 0) end) -- "Todos os pacotes" fica em cima

  function rail.Draw()
    for index, button in ipairs(buttons) do
      local pack = entries[index + bar:Offset()]
      button.pack = pack
      button:SetShown(pack ~= nil)
      if pack then
        local icon = icons[pack.id or ALL]
        button.icon:SetShown(icon ~= nil)
        if icon then SetIcon(button.icon, icon) end
        button.layers:SetShown(not icon and not pack.id)
        button.text:SetText(not icon and pack.id and PackName(pack):match("^[%z\1-\127\194-\244][\128-\191]*"):upper() or "")
        button.ring:SetShown(pack.id == current())
        button:SetAlpha(pack == dragged and 0.6 or 1)
      end
    end
  end
  bar = Scroll(rail, RAIL_WIDTH - 11, 294, 1, function()
    GameTooltip:Hide() -- o pacote debaixo do mouse mudou
    rail.Draw()
  end)

  -- Arrastando, o ícone já troca de lugar com o que está debaixo do mouse.
  local function Follow()
    local _, y = GetCursorPosition()
    local row = math.floor((rail:GetTop() - y / rail:GetEffectiveScale()) / RAIL_STEP) + 1
    row = math.max(1, math.min(row, RAIL_ROWS)) + bar:Offset()
    row = math.max(2, math.min(row, #entries))
    if entries[row] == dragged then return end
    for index, pack in ipairs(entries) do
      if pack == dragged then table.remove(entries, index) break end
    end
    tinsert(entries, row, dragged)
    GameTooltip:Hide()
    rail.Draw()
  end
  local function Drop()
    if not dragged then return end
    dragged = nil
    rail:SetScript("OnUpdate", nil)
    wipe(ns.db.packOrder)
    for index = 2, #entries do ns.db.packOrder[index - 1] = entries[index].id end
    rail.Draw()
  end
  rail:SetScript("OnHide", Drop)

  for index = 1, RAIL_ROWS do
    local button = Button(rail, BLANK, 0, (index - 1) * RAIL_STEP, 32, 32)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
      if not self.pack.id then return end
      dragged = self.pack
      GameTooltip:Hide()
      rail:SetScript("OnUpdate", Follow)
      rail.Draw()
    end)
    button:SetScript("OnDragStop", Drop)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    Place(button.icon, 3, 3, 26, 26)
    local mask = button:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(button.icon)
    button.icon:AddMaskTexture(mask)
    button.layers = Piece(button, "ARTWORK", "layers", 32, 32)[1]
    button.ring = Piece(button, "OVERLAY", "ring", 32, 32)[1]
    button.text = Text(button, "GameFontHighlight", 0, 0, 32, 32, "CENTER")
    button:SetScript("OnClick", function(self, mouse)
      local pack = self.pack
      if mouse ~= "RightButton" then return onPick(pack.id) end
      MenuUtil.CreateContextMenu(self, function(_, root)
        local key = pack.id or ALL
        local function Set(icon)
          icons[key] = icon
          rail.Draw()
        end
        root:CreateTitle(PackName(pack))
        if pack.id then -- "Todos os pacotes" não é um deles
          root:CreateButton(L["Renomear"], function()
            local dialog = StaticPopup_Show("OLEGVERSO_PACK", pack.name, nil, pack)
            if not dialog then return end
            PopupField(dialog):SetText(PackName(pack))
            PopupField(dialog):HighlightText()
          end)
          if ns.db.packNames[key] then root:CreateButton(L["Voltar ao nome original"], function() RenamePack(pack, "") end) end
        end
        root:CreateButton(L["Escolher ícone"], function() PickIcon(PackName(pack), Set) end)
        if icons[key] then root:CreateButton(L["Tirar o ícone"], function() Set(nil) end) end
      end)
    end)
    Tip(button, function(self)
      GameTooltip:SetText(PackName(self.pack))
      GameTooltip:AddLine(L["%d áudios"]:format(self.pack.count), 1, 1, 1)
      if self.pack.id then GameTooltip:AddLine(L["Arraste: mudar a ordem"]) end
      GameTooltip:AddLine(self.pack.id and L["Botão direito: renomear e trocar o ícone"] or L["Botão direito: trocar o ícone"])
    end)
    buttons[index] = button
  end
  bar:SetHidden(#entries - RAIL_ROWS)
  rail.buttons = buttons
  return rail
end

local function BuildSounds()
  local page = CreateFrame("Frame", nil, window)
  page:SetAllPoints()
  BuildSearch(page)
  BuildTargets(page)

  local tabs, pads, matches = {}, {}, {}
  local db, people = ns.db, {}
  local shift = #ns.packs > 1 and RAIL_WIDTH or 0 -- com um pacote só, a coluna não teria o que escolher
  local packId, chosen -- o pacote e a pessoa escolhidos; nil = todos
  for _, pack in ipairs(shift > 0 and ns.packs or {}) do
    if pack.id == db.packId then packId = pack.id end -- pode ter sido removido
  end

  -- As pessoas do pacote, em ordem alfabética, com "Outros" no fim. Em todos os pacotes, a mesma pessoa aparece uma vez.
  local function ListPeople()
    wipe(people)
    local seen, count = {}, 0
    for _, sound in ipairs(ns.list) do
      if not packId or sound.packId == packId then
        local person = seen[sound.group]
        if not person then
          person = { key = sound.group, label = GroupName(sound.group), count = 0 }
          seen[sound.group] = person
          people[#people + 1] = person
        end
        person.count = person.count + 1
        count = count + 1
      end
    end
    table.sort(people, function(a, b)
      if (a.key == "Outros") ~= (b.key == "Outros") then return b.key == "Outros" end
      return ns.Fold(a.label) < ns.Fold(b.label)
    end)
    tinsert(people, 1, { label = L["Todos"], count = count })
    return seen
  end
  if ListPeople()[db.person or ALL] then chosen = db.person end

  local peopleTray = CreateFrame("Frame", nil, page)
  Place(peopleTray, LEFT + shift, 146, 146, 300)
  local soundTray = CreateFrame("Frame", nil, page)
  Place(soundTray, 190 + shift, 146, 612 - shift, 300)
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
        pad.text:SetWidth((owner and 176 or 255) - shift / 2) -- o nome da pessoa ocupa a direita
      end
    end
    window.Light()
  end

  peopleBar = Scroll(peopleTray, 137, 294, 3, DrawPeople)
  padBar = Scroll(soundTray, 603 - shift, 294, 1, function()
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
      db.person = chosen
      window.search:SetText("")
      window.search:ClearFocus()
      page.Search()
    end)
    tabs[index] = tab
  end
  for index = 1, PAD_COLUMNS * PAD_ROWS do
    local column, row = (index - 1) % PAD_COLUMNS, math.floor((index - 1) / PAD_COLUMNS)
    local pad = Button(soundTray, PAD, column * (300 - shift / 2), row * 59.4, 295 - shift / 2, 57)
    pad:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pad.text = Text(pad, "GameFontHighlightMedium", 20, 0, 255 - shift / 2, 57)
    pad.note = Text(pad, "GameFontHighlightSmall", 200 - shift / 2, 0, 75, 57, "RIGHT")
    pad.note:SetWordWrap(false)
    pad:SetLit(false)
    pad:SetScript("OnClick", function(self, mouse) ClickSound(self, self.sound, mouse) end)
    Tip(pad, function(self) SoundTip(self.sound) end)
    pads[index] = pad
  end
  local empty = Text(soundTray, "GameFontHighlight", 60, 120, 480 - shift, 60, "CENTER")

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
        match = sound.search:find(query, 1, true)
      else
        match = not chosen or chosen == sound.group
      end
      if match and (not packId or sound.packId == packId) then matches[#matches + 1] = sound end
    end
    peopleBar:SetHidden(#people - PEOPLE_ROWS)
    padBar:SetHidden(math.ceil(#matches / PAD_COLUMNS) - PAD_ROWS)
    empty:SetText(#ns.list == 0 and L["Nenhum pacote de áudios instalado."] or packId and L["Nenhum áudio com esse nome neste pacote."] or L["Nenhum áudio com esse nome."])
    empty:SetShown(#matches == 0)
    DrawPeople()
    DrawPads()
  end

  function page.Search()
    padBar:SetValue(0)
    page.Refresh()
  end

  -- Sem busca, com a pessoa escolhida à vista.
  function page.Reset()
    window.search:SetText("")
    window.search:ClearFocus()
    page.Search()
    for index, person in ipairs(people) do
      if person.key == chosen then peopleBar:SetValue(index - PEOPLE_ROWS) end
    end
  end

  if shift > 0 then
    window.rail = BuildRail(page, function() return packId end, function(id)
      if id == packId then return end
      packId, chosen = id, nil
      db.packId, db.person = id, nil
      ListPeople()
      peopleBar:SetValue(0)
      page.Search()
      window.rail.Draw()
    end)
    window.rail.Draw()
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
    Dropdown(function() return Entry().ref and SoundLabel(Entry().ref) or L["Nenhum"] end, function(root)
      Radio(root, L["Nenhum"], function() return not Entry().ref end, function() Entry().ref = nil end)
      local groups = {}
      for _, sound in ipairs(ns.list) do
        local name = sound.pack .. ": " .. sound.group
        groups[name] = groups[name] or root:CreateButton(GroupName(sound.group))
        Radio(groups[name], sound.title, function() return Entry().ref == sound.ref end, function()
          Entry().ref = sound.ref
          ns.PlayLocal(sound.ref)
        end)
      end
    end)
    if trigger.healer then
      Check(566, L["Grupo, se healer"], function() return Entry().group end, function(on) Entry().group = on end, nil,
        L["O grupo ouve só em masmorra e se você for o healer. Em grupo sem funções definidas, vale para sacerdote, druida, paladino e xamã. Em raid e nos outros casos, toca só para você."])
    end
    y = y + 35
  end

  Section(L["Automáticos"])
  for _, trigger in ipairs(ns.TRIGGERS) do
    if not trigger.fight then TriggerRow(trigger) end
  end
  Label(L["Mana baixa é"])
  Dropdown(function() return L["%d%% ou menos"]:format(ns.db.manaPercent) end, function(root)
    for percent = 5, 90, 5 do
      Radio(root, percent .. "%", function() return ns.db.manaPercent == percent end, function() ns.db.manaPercent = percent end)
    end
  end)
  y = y + 35
  Section(L["Fim da luta"])
  for _, trigger in ipairs(ns.TRIGGERS) do
    if trigger.fight then TriggerRow(trigger) end
  end
  local function Option(x, key, text, width)
    Check(x, text, function() return ns.db[key] end, function(on) ns.db[key] = on end, width)
  end
  Option(9, "fightBoss", L["Tocar em chefes"], 190)
  Option(300, "fightAll", L["Tocar em todos os combates"], 260)
  y = y + 35
  Option(9, "fightShare", L["Nos chefes, tocar também para o grupo ou a raid"], 420)
  y = y + 40
  Text(section, "GameFontHighlightSmall", 9, y, 670, 34):SetText(
    L["O som só toca se o top for você. Só vale em grupo, e lutas comuns de menos de 10 segundos não contam. Os números vêm do medidor de dano do próprio jogo, que precisa estar ligado nas opções dele."])

  y = y + 34
  page.soundpad = y + 12
  Section(L["Soundpad"])
  Label(L["Opacidade com o mouse fora"])
  Dropdown(function() return ns.db.padAlpha .. "%" end, function(root)
    for percent = 0, 100, 10 do
      Radio(root, percent .. "%", function() return ns.db.padAlpha == percent end, function() ns.db.padAlpha = percent end)
    end
  end)
  y = y + 35
  Check(9, L["Opacidade de 100% com o mouse em cima"], function() return ns.db.padHover end, function(on) ns.db.padHover = on end, 300,
    L["Desmarcado, o soundpad fica sempre na opacidade escolhida acima. Em 0%, ele aparece com o mouse em cima mesmo assim."])
  y = y + 35
  Section(L["Geral"])
  Check(9, L["Ouvir o grupo"], function() return ns.db.listen end, function(on) ns.db.listen = on end)
  Check(300, L["Ouvir a guilda"], function() return ns.db.listenGuild end, function(on) ns.db.listenGuild = on end)
  y = y + 35
  Check(9, L["Mini janela ao receber um áudio"], function() return ns.db.toast end, function(on) ns.db.toast = on end, 230,
    L["Mostra quem mandou, quanto falta e um botão para parar o som só para você."])
  local move = Button(section, SMALL, 300, y - 1, 150, 30)
  move.text = Text(move, "GameFontHighlight", 0, 0, 150, 30, "CENTER")
  move.text:SetText(L["Mudar a posição"])
  move:SetScript("OnClick", function()
    ShowToast(true)
    Say(L["Arraste a mini janela para o lugar que quiser. O Parar dela, ou fechar esta janela, termina."])
  end)
  y = y + 35
  Check(9, L["Tocar com o jogo em segundo plano"], function() return ns.db.playAway end, function(on) ns.db.playAway = on end, 260,
    L["Os áudios tocam mesmo com você em outra janela (Alt+Tab). Enquanto um toca, os outros sons do jogo também tocam."])
  y = y + 35
  Label(L["Pessoas silenciadas"])
  Dropdown(function()
    local count = 0
    for _ in pairs(ns.db.muted) do count = count + 1 end
    return count == 0 and L["Ninguém"] or count == 1 and L["1 pessoa"] or L["%d pessoas"]:format(count)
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
    if #names == 0 then root:CreateTitle(L["Quem tocar um som aparece aqui"]) end
    for _, name in ipairs(names) do
      root:CreateCheckbox(name, function() return ns.db.muted[name] end, function()
        ns.db.muted[name] = not ns.db.muted[name] or nil
        page.Refresh()
      end)
    end
  end)
  y = y + 35
  Label(L["Intervalo entre sons da mesma pessoa"])
  Dropdown(function() return L["%d segundos"]:format(ns.db.gap) end, function(root)
    for _, gap in ipairs(GAPS) do
      Radio(root, L["%d segundos"]:format(gap), function() return ns.db.gap == gap end, function() ns.db.gap = gap end)
    end
  end)
  y = y + 35
  Text(section, "GameFontHighlightSmall", 9, y, 670, 28):SetText(L["Para dar uma tecla a um favorito, clique nele com o botão direito, no soundpad."])
  section:SetSize(745, y + 34)
  bar:SetHidden(y + 34 - HEIGHT)
  function page.Top(soundpad) bar:SetValue(soundpad and page.soundpad or 0) end
  return page
end

-- Janela separada: quem do grupo e da guilda está com o addon ligado agora.
local ONLINE_ROWS, ONLINE_AGAIN = 10, 30 -- pessoas por vez; segundos entre uma pergunta e outra
local people
-- O que a pessoa usa e, dos meus pacotes, o que ela não tem. Um pacote que eu não tenho aparece pelo id.
local function PersonTip(person)
  GameTooltip:SetText(person.name)
  if not person.packs then return GameTooltip:AddLine(L["Não dá para saber os pacotes: o addon desta pessoa é anterior à 1.3.8."], 1, 1, 1, true) end
  local has, lacks, mine = {}, {}, {}
  for _, pack in ipairs(ns.packs) do
    mine[pack.id] = true
    tinsert(person.packs[pack.id] and has or lacks, PackName(pack))
  end
  local others = {}
  for id in pairs(person.packs) do if not mine[id] then others[#others + 1] = id end end
  table.sort(others)
  for _, id in ipairs(others) do has[#has + 1] = id end
  GameTooltip:AddLine(#has > 0 and L["Usa: %s"]:format(table.concat(has, ", ")) or L["Nenhum pacote de áudios instalado."], 1, 1, 1, true)
  if #lacks > 0 then GameTooltip:AddLine(L["Não tem: %s"]:format(table.concat(lacks, ", ")), DIM[1], DIM[2], DIM[3], true) end
end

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
  title:SetText(L["Quem está online"])
  title:SetTextColor(unpack(GOLD))
  local close = Button(people, CLOSE, 221, 18, 30, 30)
  close:SetScript("OnClick", function() people:Hide() end)
  Tip(close, function() GameTooltip:SetText(L["Fechar"]) end)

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
      row.person = person
      row.spot:SetShown(person ~= nil)
      if person and GameTooltip:IsOwned(row.spot) then row.spot:GetScript("OnEnter")(row.spot) end -- a resposta chegou, ou a lista rolou
    end
    count:SetText(problem or searching and L["Procurando..."] or #list == 1 and L["Ninguém mais com o addon ligado."]
      or L["%d pessoas com o addon ligado"]:format(#list))
  end
  for index = 1, ONLINE_ROWS do
    local y = (index - 1) * 21.6
    local row = { text = Text(tray, "GameFontHighlight", 0, y, 142, 21), note = Text(tray, "GameFontHighlightSmall", 146, y, 44, 21, "RIGHT") }
    row.text:SetWordWrap(false)
    row.note:SetTextColor(unpack(DIM))
    row.spot = CreateFrame("Frame", nil, tray)
    Place(row.spot, 0, y, 192, 21)
    Tip(row.spot, function() PersonTip(row.person) end)
    row.spot:SetMouseClickEnabled(false) -- o clique passa: a janela continua sendo arrastada pela lista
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
  local title = Text(window, "GameFontNormalLarge", 109, 34, 145, 42, "CENTER")
  title:SetText("Olegverso")
  title:SetTextColor(unpack(GOLD))

  local close = Button(window, CLOSE, 780, 40, 30, 30)
  window.close = close
  close:SetScript("OnClick", function() window:Hide() end)
  Tip(close, function() GameTooltip:SetText(L["Fechar"]) end)

  local function Tab(x, label, on)
    local tab = Button(window, TAB, x, 38, 132, 34)
    tab.text = Text(tab, "GameFontNormal", 0, 0, 132, 34, "CENTER")
    tab.text:SetText(label)
    tab:SetScript("OnClick", function() window.ShowConfig(on) end)
    return tab
  end
  local soundsTab, configTab = Tab(430, L["Sons"], false), Tab(568, L["Configurações"], true)

  local online = Button(window, SMALL, 322, 39, 100, 32)
  online.text = Text(online, "GameFontHighlight", 0, 0, 100, 32, "CENTER")
  online.text:SetText(L["Online"])
  online:SetScript("OnClick", function()
    if not people then BuildOnline() end
    people:SetShown(not people:IsShown())
  end)
  Tip(online, function() GameTooltip:SetText(L["Quem do grupo e da guilda está com o Olegverso ligado"]) end)
  window.online = online

  local popout = Button(window, POPOUT, 708, 40, 30, 30)
  popout:SetScript("OnClick", function()
    window:Hide()
    ns.ShowPad(true)
  end)
  Tip(popout, function()
    GameTooltip:SetText(L["Abrir o soundpad"])
    GameTooltip:AddLine(L["Fecha esta janela e deixa só os favoritos na tela."], 1, 1, 1, true)
  end)
  window.popout = popout

  local notes = Button(window, NOTES, 744, 40, 30, 30)
  notes:SetScript("OnClick", function()
    if news and news:IsShown() then news:Hide() else ns.ShowNews() end
  end)
  Tip(notes, function() GameTooltip:SetText(L["Notas da versão %s"]:format(ns.NEWS.version)) end)
  window.notes = notes

  function window.ShowConfig(on, soundpad)
    config:SetShown(on)
    sounds:SetShown(not on)
    soundsTab:SetLit(not on)
    configTab:SetLit(on)
    if on then config.Refresh(); config.Top(soundpad) else sounds.Refresh() end
  end
end

-- A barra do som, como a de lançar magia: enche até o áudio acabar.
local function BuildPlaying()
  local bar = CreateFrame("StatusBar", nil, window)
  Place(bar, 331, 464, 363, 22)
  bar:SetStatusBarTexture(ART .. "Fill.tga")
  bar:SetMinMaxValues(0, 1)
  bar:SetValue(0)
  local name = Text(bar, "GameFontHighlight", 8, 0, 300, 22)
  name:SetWordWrap(false)
  local left = Text(bar, "GameFontHighlight", 311, 0, 44, 22, "RIGHT")
  window.playing = name

  local stop = Button(window, RED, 706, 459, 108, 32)
  stop.text = Text(stop, "GameFontNormal", 0, 0, 108, 32, "CENTER")
  stop.text:SetText(L["Parar"])
  stop.text:SetTextColor(unpack(GOLD))
  stop:SetScript("OnClick", Olegverso.StopAll)
  Tip(stop, function()
    GameTooltip:SetText(L["Parar"])
    GameTooltip:AddLine(L["Para o som aqui. Se foi você que mandou, para também para quem recebeu."], 1, 1, 1, true)
  end)

  function window.Progress()
    local current = Current()
    bar:SetValue(current and 1 - (current.ends - GetTime()) / ns.sounds[current.ref].seconds or 0)
  end

  -- Acende o que está tocando e escreve o nome na barra.
  function window.Light()
    local current = Current()
    local function Lit(ref) return current ~= nil and current.ref == ref end
    sounds.Light(Lit)
    name:SetText(current and (current.from
      and L["%s, enviado por %s"]:format(SoundLabel(current.ref), Ambiguate(current.from, "short")) or SoundLabel(current.ref)) or L["Clique em um áudio para tocar"])
    name:SetTextColor(unpack(current and CREAM or DIM))
    left:SetText(current and L["%d s"]:format(math.ceil(current.ends - GetTime())) or "")
  end
end

-- Volume: arrasta a barra ou usa os botões. Cada passo é um dos volumes que o pacote tem.
local function BuildVolume()
  local WIDE, HIGH, KNOB = 132, 16, 24
  Text(window, "GameFontHighlight", 26, 465, 54, 20):SetText(L["Volume"])
  local percent = Text(window, "GameFontHighlight", 282, 465, 40, 20)
  local slider = CreateFrame("Slider", nil, window)
  Place(slider, 113, 467, WIDE, HIGH)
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
      GameTooltip:AddLine(L["Só dos áudios do Olegverso, e só para você."], 1, 1, 1, true)
      GameTooltip:AddLine(L["Acima de 50%, compensa um volume geral do jogo baixo. Com o geral alto, quase não muda."], 1, 1, 1, true)
    end
  end
  Tip(slider, Explain(L["Volume"]))
  slider.less, slider.more = Button(window, MINUS, 81, 461, 28, 28), Button(window, PLUS, 249, 461, 28, 28)
  slider.less:SetScript("OnClick", function() slider:SetValue(Step() - 1) end)
  slider.more:SetScript("OnClick", function() slider:SetValue(Step() + 1) end)
  Tip(slider.less, Explain(L["Diminuir o volume"]))
  Tip(slider.more, Explain(L["Aumentar o volume"]))
  window.volume = slider
end

-- Muda o tamanho da janela inteira, sem deformar a arte. Nunca passa da altura da tela.
local function Resize(scale)
  local limit = math.min(MAX_SCALE, UIParent:GetHeight() / ns.WINDOW.h)
  window:SetScale(math.max(math.min(scale, limit), MIN_SCALE))
end

local function BuildGrip()
  local grip = Grip(window, L["Arraste para aumentar ou diminuir. Botão direito: tamanho normal."])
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
  BuildPlaying()
  sounds, config = BuildSounds(), BuildConfig()
  BuildTop()
  BuildVolume()
  BuildGrip()

  local status = Text(window, "GameFontHighlightSmall", 26, 493, 480, 16)
  status:SetWordWrap(false)
  local footer = CreateFrame("Frame", nil, window)
  Place(footer, 516, 493, 290, 16)
  footer:EnableMouse(true)
  footer.text = Text(footer, "GameFontHighlightSmall", 0, 0, 290, 16, "RIGHT")
  footer.text:SetWordWrap(false)
  footer.text:SetTextColor(unpack(DIM))
  Tip(footer, function()
    GameTooltip:SetText(L["Versões"])
    for _, entry in ipairs(ns.Versions()) do
      local text = entry.name .. " " .. entry.mine
      if entry.newest then GameTooltip:AddLine(L["%s: saiu a %s"]:format(text, entry.newest), unpack(GOLD)) else GameTooltip:AddLine(text, 1, 1, 1) end
    end
    GameTooltip:AddLine(#ns.Outdated() > 0 and L["Atualize pelo CurseForge ou pelo GitHub."]
      or L["Nenhuma versão mais nova encontrada. O aviso vem quando alguém do grupo ou da guilda já tem a nova."], 1, 1, 1, true)
  end)
  window.footer = footer
  function ns.OnStatus()
    local outdated = ns.Outdated()
    for index, entry in ipairs(outdated) do outdated[index] = entry.name .. " " .. entry.newest end
    footer.text:SetText("v" .. ns.Versions()[1].mine .. "  •  " .. (#outdated > 0 and "|cffffd159" .. L["Atualize: %s"]:format(table.concat(outdated, ", ")) .. "|r"
      or L["Desenvolvido por %s"]:format(AUTHOR) .. "  •  |cffffd159" .. SITE .. "|r"))
    status:SetText(ns.status or L["Shift + clique toca só para você. O botão direito abre as opções e os favoritos."])
  end
  ns.OnStatus()

  window:SetScript("OnShow", function() -- a escala da interface pode ter mudado
    Resize(ns.db.scale)
  end)
  window:SetScript("OnHide", function() -- abre sempre na tela de sons, sem busca
    window.ShowConfig(false)
    sounds.Reset()
    if toast then toast.sample = nil end
    if picker then picker:Hide() end
    if not window:IsShown() then -- somem junto só ao fechar, não ao esconder a interface (Alt+Z)
      if people then people:Hide() end
      if news then news:Hide() end
    end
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
  sounds.Reset()
end

-- Novidades da versão: aparece ao entrar no jogo até ser fechada uma vez.
local function BuildNews()
  local art = ns.NEWS_WINDOW
  news = Paper("OlegversoNews", 30)
  news:SetScript("OnHide", ns.SawNews)
  news.title:SetText(L["Novidades do Olegverso %s"]:format(ns.NEWS.version))
  local view = CreateFrame("ScrollFrame", nil, news.tray)
  Place(view, 0, 0, art.w - 84, art.h - 128)
  local page = CreateFrame("Frame", nil, view)
  view:SetScrollChild(page)
  function news.Draw() view:SetVerticalScroll(news.bar:Offset()) end
  local y, rows = 0, {}
  local function Head(text)
    local head = Text(page, "GameFontNormal", 0, y, art.w - 88, 16)
    head:SetText(text)
    head:SetTextColor(unpack(GOLD))
  end
  for _, pack in ipairs(ns.packs) do
    if #pack.new > 0 then
      Head(L["Áudios novos: %s %s"]:format(PackName(pack), ns.Mine(pack.folder)))
      y = y + 22
      for _, sound in ipairs(pack.new) do
        local play = Button(page, PLAY, 0, y, 26, 26)
        play.ref = sound.ref
        play:SetScript("OnClick", function(self)
          if self.lit then ns.StopHere() else ns.PlayLocal(self.ref) end
        end)
        Tip(play, function(self) GameTooltip:SetText(self.lit and L["Parar"] or L["Ouvir: só você ouve"]) end)
        local name = Text(page, "GameFontHighlight", 34, y, art.w - 164, 26)
        name:SetWordWrap(false)
        name:SetText(SoundLabel(sound.ref))
        Text(page, "GameFontHighlightSmall", art.w - 126, y, 34, 26, "RIGHT"):SetText(L["%d s"]:format(math.ceil(sound.seconds)))
        rows[#rows + 1] = play
        y = y + 30
      end
      y = y + 10
    end
  end
  news:SetScript("OnUpdate", function()
    local current = Current()
    for _, play in ipairs(rows) do
      local on = current ~= nil and current.ref == play.ref
      if on ~= play.lit then play:SetLit(on) end
    end
  end)
  for _, entry in ipairs(ns.NEWS) do
    Head(entry[1])
    local body = Text(page, "GameFontHighlight", 0, y + 18, art.w - 88, 0) -- altura 0: a do próprio texto
    body:SetText(entry[2])
    y = y + 18 + math.ceil(body:GetStringHeight()) + 12
  end
  page:SetSize(art.w - 84, y)
  news.bar:SetHidden(y - 12 - (art.h - 128))
end

function ns.ShowNews()
  if not news then BuildNews() end
  news:Show()
end

function ns.ShowWindow(on)
  if not window then Build() end
  window:SetShown(on)
end

function Olegverso_Toggle() ns.ShowWindow(not (window and window:IsShown())) end

SLASH_OLEGVERSO1 = "/olegverso"
SLASH_OLEGVERSO2 = "/oleg"
SLASH_OLEGVERSO3 = "/ov"
SlashCmdList.OLEGVERSO = function(text)
  if text == "teste" then ns.PrintVitals(); ns.PrintTop() elseif text == "novidades" then ns.ShowNews() else Olegverso_Toggle() end
end

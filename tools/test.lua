-- Testa o addon e o pacote Contrato (pasta ao lado) fora do jogo, com funções falsas do cliente. Uso: luajit tools/test.lua
local now, played, sent, printed, stopped = 100, {}, {}, {}, 0
local channel, locked, result, dead = "PARTY", false, 0, false
local SECRET = {}

wipe = function(t) for k in pairs(t) do t[k] = nil end end
tinsert = table.insert
GetTime = function() return now end
issecretvalue = function(v) return v == SECRET end
PlaySoundFile = function(file) played[#played + 1] = file; return true, #played end
StopSound = function() stopped = stopped + 1 end
LE_PARTY_CATEGORY_INSTANCE = 2
IsInGroup = function(category) return category and channel == "INSTANCE_CHAT" or not category and channel ~= nil end
local inGuild = true
IsInGuild = function() return inGuild end
IsInRaid = function() return channel == "RAID" end
GetNormalizedRealmName = function() return "Reino" end
UnitName = function() return "Eu" end
UnitIsDeadOrGhost = function() return dead end
Ambiguate = function(name) return name:match("^[^-]+") end
C_ChatInfo = {
  InChatMessagingLockdown = function() return locked end,
  RegisterAddonMessagePrefix = function() end,
  SendAddonMessage = function(prefix, text, to) sent[#sent + 1] = to .. " " .. text; return result end,
}
Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 }, PowerType = { Mana = 0 } }
local mana, manaMax, hidden, combat, cvars = 1000, 1000, false, false, {}
local popup
C_Spell = {
  -- magia 1 custa 100, 4 custa 200; a 2 gasta raiva e a 3 não gasta nada
  IsSpellUsable = function(id) local cost = id == 4 and 200 or 100; return mana >= cost, mana < cost end,
  GetSpellPowerCost = function(id) return id ~= 3 and { { type = id == 2 and 1 or 0, cost = id == 4 and 200 or 100 } } or nil end,
}
UnitPower = function() if hidden then return SECRET end return mana end
UnitPowerMax = function() return manaMax end
GetManaRegen = function() if hidden then return SECRET, SECRET end return 10, 0 end
InCombatLockdown = function() return combat end
C_CVar = {
  GetCVar = function(name) return cvars[name] end,
  GetCVarBool = function(name) return cvars[name] == "1" end,
  SetCVar = function(name, value) cvars[name] = value end,
}
hooksecurefunc = function(object, name, fn)
  local original = object[name]
  object[name] = function(...) original(...); fn(...) end
end
CombatAudioAlertManager = { SetHealthPulseSoundKit = function() end }
LowHealthFrame = { scripts = {}, HookScript = function(self, name, fn) self.scripts[name] = fn end }
local fullscreen
GetUIPanel = function() return fullscreen end
StaticPopupDialogs, StaticPopup_Show = {}, function(name, ...) popup = { StaticPopupDialogs[name], ... }; assert(popup[1]) end
C_SpellBook = {
  GetNumSpellBookSkillLines = function() return 1 end,
  GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 4 } end,
  GetSpellBookItemInfo = function(slot) return { itemType = 1, spellID = slot } end,
}
IsShiftKeyDown = function() return false end
local keymap = { ["ALT-2"] = "JUMP" }
GetBindingKey = function(action)
  local found = {}
  for key, bound in pairs(keymap) do if bound == action then found[#found + 1] = key end end
  return unpack(found)
end
GetBindingAction = function(key) return keymap[key] or "" end
GetBindingName = function(action) return "nome de " .. action end
SetBinding = function(key, action) assert(not combat); keymap[key] = action; return true end
local saved = 0
SaveBindings, GetCurrentBindingSet = function() saved = saved + 1 end, function() return 1 end
local alt = false
IsAltKeyDown, IsControlKeyDown = function() return alt end, function() return false end
GetBindingText = function(key) return key end
print_ = print
print = function(text) printed[#printed + 1] = text end
UISpecialFrames, SlashCmdList = {}, {}

-- Peça de janela falsa. Um método fora desta lista é erro, para pegar nome digitado errado.
local METHODS = {}
for name in ([[SetSize SetWidth SetHeight SetPoint SetAllPoints SetFrameStrata SetToplevel SetMovable EnableMouse
  EnableKeyboard SetClampedToScreen RegisterForDrag SetJustifyH SetJustifyV SetWordWrap SetAutoFocus SetMaxLetters SetFontObject
  RegisterForClicks SetHitRectInsets RegisterEvent RegisterUnitEvent UnregisterEvent ClearFocus ClearAllPoints
  StartMoving StopMovingOrSizing CreateTitle SetTexture SetTexCoord SetBlendMode SetAlpha SetVertexColor SetTextColor
  SetShadowColor SetOrientation SetThumbTexture SetValueStep SetObeyStepOnDrag EnableMouseWheel SetOwner AddLine]]):gmatch("%S+") do METHODS[name] = function() end end
local menus, frames = {}, {}
local function Widget(kind)
  local w = setmetatable({ kind = kind, shown = true, scripts = {}, items = {}, label = "" }, { __index = METHODS })
  frames[#frames + 1] = w
  return w
end
function METHODS:SetText(text) assert(type(text) == "string"); self.label = text end
function METHODS:GetText() return self.label end
function METHODS:GetValue() return self.value or 0 end
function METHODS:SetValue(value)
  value = math.max(0, math.min(value, self.max or 0))
  if value == self.value then return end
  self.value = value
  if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function METHODS:SetMinMaxValues(_, max) self.max = max; self:SetValue(self:GetValue()) end
function METHODS:Show() self.shown = true end
function METHODS:Hide() if self.shown then self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function METHODS:SetShown(on) self.shown = on and true or false end
function METHODS:IsShown() return self.shown end
function METHODS:SetScript(name, fn) self.scripts[name] = assert(fn) end
function METHODS:CreateTexture() return Widget("Texture") end
function METHODS:CreateFontString() return Widget("FontString") end
local function Item(self, text, a, b)
  assert(type(text) == "string")
  local item = Widget("Item"); item.label = text
  if b then a(); item.pick = b else item.pick = a end
  self.items[text] = item
  return item
end
METHODS.CreateButton, METHODS.CreateCheckbox, METHODS.CreateRadio = Item, Item, Item
function METHODS:SetupMenu(build)
  local root = Widget("Menu"); build(self, root); menus[#menus + 1] = { button = self, build = build }
end
MenuUtil = { CreateContextMenu = function(owner, build) local root = Widget("Menu"); build(owner, root); menus.context = root end }
CreateFrame = function(kind, name)
  local w = Widget(kind)
  if name then _G[name] = w end
  return w
end
GameTooltip = Widget("GameTooltip"); wipe(frames)

local ns = {}
assert(loadfile("Core.lua"))("Olegverso", ns)
local events = frames[1]
local function Event(...) events.scripts.OnEvent(events, ...) end
local before = #frames
assert(loadfile("Vitals.lua"))("Olegverso", ns)
local vitals = frames[before + 1]
local function Vital(event, ...) vitals.scripts.OnEvent(vitals, event, "player", ...) end
assert(loadfile("Art.lua"))("Olegverso", ns)
assert(loadfile("Window.lua"))("Olegverso", ns)
assert(loadfile("../Olegverso_contrato/Pack.lua"))()
Event("CHAT_MSG_ADDON", "Olegverso", "contrato/babuino", "PARTY", "Ana-Reino") -- antes de carregar: ignora
Event("ADDON_LOADED", "Outro")
assert(not ns.db)
Event("ADDON_LOADED", "Olegverso")
local db = ns.db
Vital("PLAYER_LOGIN")

local function Reset() wipe(played); wipe(sent); wipe(printed); now = now + 1000 end
local function Is(list, ...)
  local want = { ... }
  assert(#list == #want, "esperava " .. #want .. ", veio " .. #list .. ": " .. table.concat(list, " | "))
  for i, text in ipairs(want) do assert(list[i]:find(text, 1, true), list[i]) end
end
local A, B = "contrato/babuino", "contrato/domek-opa"

-- Todo som do pacote tem o arquivo no lugar que o addon vai pedir, e o id passa na validação.
assert(#ns.list > 0)
for _, sound in ipairs(ns.list) do
  local path = sound.file:gsub("^Interface\\AddOns\\", "../"):gsub("\\", "/")
  assert(io.open(path, "rb"), path):close()
  assert(sound.ref:find("^[%w%-]+/[%w%-]+$") and #sound.ref <= 255, sound.ref)
end

-- Enviar: grupo, intervalo, bloqueio, recusa e sem grupo.
ns.Send(A); ns.Send(B)
Is(sent, "PARTY " .. A); Is(played, "babuino")
assert(ns.status:find("Espere 3 s"))
now = now + 3; ns.Send(B); Is(sent, A, B)
Reset(); channel = "RAID"; ns.Send(A); Is(sent, "RAID ")
Reset(); channel = "INSTANCE_CHAT"; ns.Send(A); Is(sent, "INSTANCE_CHAT ")
Reset(); locked = true; ns.Send(A); Is(sent); Is(played, "babuino"); assert(ns.status:find("bloqueou"))
locked = false; ns.Send(A); Is(sent, A) -- um envio bloqueado não gasta o intervalo
Reset(); result = 11; ns.Send(A); Is(played, "babuino"); assert(ns.status:find("bloqueou")); result = 0
Reset(); channel = nil; ns.Send(A); ns.Send(A); Is(sent); Is(played, "babuino", "babuino")
channel = "PARTY"

-- Guilda: escolhida na janela, ou por fora dela; o intervalo é um só para os dois.
Reset(); db.target = "GUILD"; ns.Send(A); ns.Send(B, "GROUP"); Is(sent, "GUILD " .. A); assert(ns.status:find("Espere"))
Reset(); ns.Send(A, "GROUP"); Is(sent, "PARTY "); Reset(); inGuild = false; ns.Send(A); Is(sent); Is(played, "babuino")
assert(ns.status:find("Sem guilda")); inGuild = true
db.triggers.level = { ref = A, group = true }; Reset(); Event("PLAYER_LEVEL_UP"); Is(sent, "PARTY "); db.target = "GROUP"

-- Receber: outro jogador, eu mesmo, insistência, lixo, valor escondido, silenciado e som que falta.
local function From(who, text, to) Event("CHAT_MSG_ADDON", "Olegverso", text, to or "PARTY", who) end
Reset(); From("Ana-Reino", A); From("Ana-Reino", A); From("Bia-Outro", B); Is(played, "babuino", "domek-opa")
now = now + 2.6; From("Ana-Reino", A); assert(#played == 3)
-- O servidor devolve o meu envio. No Forever o nome tem sobrenome, e o formato varia: ouço uma vez só.
for _, me in ipairs({ "Eu", "Eu-Reino", "Eu Sobrenome", "Eu-Sobrenome", "Eu Sobrenome-Reino" }) do
  for _, to in ipairs({ "PARTY", "GUILD" }) do
    Reset(); ns.Send(A, to == "GUILD" and "GUILD" or "GROUP"); now = now + 1; From(me, A, to); Is(sent, to); Is(played, "babuino")
  end
end
assert(ns.status:find("Você tocou")); for who in pairs(ns.heard) do assert(who:sub(1, 2) ~= "Eu") end
From("Ana-Reino", A); assert(#played == 2); From("Eu Outro", B); assert(#played == 3) -- outra pessoa, mesmo com o meu primeiro nome
Reset(); From("Ana-Reino", "|Hitem:1|h/x"); From("Ana-Reino", "../x"); From("Ana-Reino", A, "WHISPER"); From(SECRET, A); From("Ana-Reino", SECRET)
Event("CHAT_MSG_ADDON", SECRET, A, "PARTY", "Ana-Reino"); Event("CHAT_MSG_ADDON", "Outro", A, "PARTY", "Ana-Reino")
Is(played); Is(printed)
From("Ana-Reino", "outra/x"); Is(played); Is(printed, "Ana enviou: outra/x (você não tem")
-- O chat diz quem enviou; som só para mim e pessoa silenciada não aparecem.
Reset(); From("Ana-Reino", A); Is(printed, "Ana enviou: " .. ns.sounds[A].title); ns.PlayLocal(B); assert(#printed == 1)
Reset(); ns.Send(A); From("Eu Sobrenome", A); Is(printed, "Você enviou: " .. ns.sounds[A].title)
Reset(); db.muted["Ana-Reino"] = true; From("Ana-Reino", A); Is(played); Is(printed); db.muted["Ana-Reino"] = nil
db.listen = false; From("Ana-Reino", A); Is(played); From("Ana-Reino", A, "GUILD"); Is(played, "babuino"); db.listen = true
Reset(); db.listenGuild = false; From("Ana-Reino", A, "GUILD"); Is(played); From("Ana-Reino", A); Is(played, "babuino"); db.listenGuild = true

-- Sons automáticos: só para mim por padrão, para o grupo se marcado, e local dentro do intervalo.
Reset(); Event("PLAYER_DEAD"); Is(played)
db.triggers.dead = { ref = A }; Event("PLAYER_DEAD"); Is(played, "babuino"); Is(sent)
db.triggers.dead.group = true; Event("PLAYER_DEAD"); Event("PLAYER_DEAD"); Is(sent, A); assert(#played == 3)

-- Mana legível: toca ao chegar no limite, rearma 5 pontos acima e respeita os 15 s.
Reset(); db.triggers.mana = { ref = B }; db.manaPercent = 20
local function Mana(value) mana = value; Vital("UNIT_POWER_UPDATE", "MANA") end
Mana(150); Is(played) -- já entrou sem mana
Mana(260); Mana(201); Is(played); Mana(200); Mana(150); Is(played, "domek-opa")
now = now + 20; Mana(240); Mana(190); assert(#played == 1) -- oscilou perto do limite
Mana(260); Mana(190); assert(#played == 2); Mana(500); Mana(100); assert(#played == 2)
now = now + 20; Mana(500); dead = true; Mana(100); dead = false; assert(#played == 2)
Vital("UNIT_POWER_UPDATE", "RAGE"); Vital("UNIT_POWER_UPDATE", SECRET)

-- Mana escondida: a conta segue os gastos e o limite é cruzado no mesmo ponto.
local function Percent() local percent, exact = ns.ManaPercent(); return math.floor(percent + 0.5), exact end
now = now + 60; Mana(1000); hidden, combat = true, true
local function Cast(id) mana = mana - ns.ManaCost(id); Vital("UNIT_POWER_UPDATE", "MANA"); Vital("UNIT_SPELLCAST_SUCCEEDED", "guid", id); now = now + 1 end
Reset(); now = now - 1000
Cast(4); local percent, exact = Percent(); assert(percent == 80 and exact == false, percent)
Cast(3); Cast(2); assert(Percent() == 80) -- raiva e magia grátis não contam
Cast(4); Cast(4); assert(Percent() == 40); Is(played)
Cast(4); assert(Percent() == 20, Percent()); Is(played, "domek-opa")
-- Poção que o addon não vê: o grimório corrige a conta para cima; e para baixo quando a mana some.
Cast(1); mana = 900; now = now + 1; Vital("SPELL_UPDATE_USABLE"); assert(Percent() >= 20)
mana = 50; now = now + 1; Vital("SPELL_UPDATE_USABLE"); assert(Percent() <= 10)
-- Regenera 10/s só depois de 5 s sem gastar, e parada fora de combate quer dizer cheia.
mana = 199; now = now + 10; Vital("UNIT_POWER_UPDATE", "MANA"); assert(Percent() > 10 and Percent() <= 20)
combat = false; now = now + 11; mana = 1000; Vital("UNIT_POWER_UPDATE", "MANA"); assert(Percent() == 100, Percent())
manaMax = 0; assert(ns.ManaPercent() == nil); Vital("SPELL_UPDATE_USABLE"); manaMax = 1000; hidden = false

-- Vida: 35% pelo aviso vermelho; com o alerta do jogo configurado, só ele vale.
Reset(); db.triggers.health = { ref = A }
local red = LowHealthFrame.scripts
fullscreen = true; red.OnShow(); Is(played); fullscreen = nil
red.OnShow(); Is(played, "babuino"); red.OnHide(); red.OnShow(); assert(#played == 1); red.OnHide()
cvars = { CAAEnabled = "0", CAAVolume = "100", CAAPulsePlayerHealthPercent = "0", CAAPulsePlayerHealthVolume = "70" }
assert(ns.HealthLimit() == nil); ns.SetHealthLimit(40); assert(ns.HealthLimit() == 40 and cvars.CAAVolume == "0")
now = now + 20; red.OnShow(); assert(#played == 1)
local function Pulse(kit) CombatAudioAlertManager:SetHealthPulseSoundKit(kit) end
Pulse(359349); Pulse(359352); assert(#played == 2); Pulse(nil); now = now + 20; Pulse(359349); assert(#played == 3); Pulse(nil)
ns.SetHealthLimit(20); ns.SetHealthLimit(nil) -- volta ao que o jogador tinha, não ao 40
assert(cvars.CAAEnabled == "0" and cvars.CAAVolume == "100" and cvars.CAAPulsePlayerHealthPercent == "0" and cvars.CAAPulsePlayerHealthVolume == "70")
cvars.CAAEnabled = "1"; ns.SetHealthLimit(30); assert(cvars.CAAVolume == "100"); ns.SetHealthLimit(nil) -- quem já usava a narração continua ouvindo
Reset(); SlashCmdList.OLEGVERSO("teste"); Is(printed, "mana")

-- Parar para tudo uma vez só.
Olegverso.StopAll(); assert(stopped > 0); stopped = 0; Olegverso.StopAll(); assert(stopped == 0)

-- Um som por vez: o novo corta o anterior, meu ou dos outros.
Reset(); ns.PlayLocal(A); stopped = 0; ns.PlayLocal(B); assert(stopped == 1 and ns.playing[B] and not ns.playing[A])
From("Ana-Reino", A); assert(stopped == 2 and ns.playing[A] and not ns.playing[B])

-- Parar avisa quem recebeu, no mesmo destino e só enquanto o som ainda tocaria.
Olegverso.StopAll(); Reset(); Olegverso.StopAll(); Is(sent)
ns.Send(A); Olegverso.StopAll(); Is(sent, A, "PARTY stop"); Olegverso.StopAll(); assert(#sent == 2)
From("Eu Sobrenome", "stop"); assert(ns.status:find("Você parou")) -- o eco do meu aviso
Reset(); ns.Send(A, "GUILD"); Olegverso.StopAll(); Is(sent, "GUILD ", "GUILD stop")
Reset(); ns.Send(A); now = now + 1000; Olegverso.StopAll(); Is(sent, A)
Reset(); ns.Send(A); locked = true; Olegverso.StopAll(); locked = false; Is(sent, A); assert(ns.status:find("bloqueou"))
Reset(); ns.Send(A); channel = nil; Olegverso.StopAll(); channel = "PARTY"; Is(sent, A) -- saí do grupo

-- O parar de alguém só corta o que ele mandou.
Reset(); From("Ana-Reino", A); From("Bia-Reino", "stop"); assert(ns.playing[A]); From("Ana-Reino", "stop"); assert(not ns.playing[A] and ns.status:find("Ana parou"))
Reset(); From("Ana-Reino", A); ns.PlayLocal(B); From("Ana-Reino", "stop"); assert(ns.playing[B]); Olegverso.StopAll()
Reset()

-- Atalho vazio avisa; cheio toca.
Reset(); Olegverso.PlaySlot(1); Is(printed, "O favorito 1 está vazio"); db.slots[1] = A; Olegverso.PlaySlot(1); Is(sent, A)

assert(ns.Fold(" VOCÊ é, Ruim! ") == "voce-e-ruim" and ns.Fold("ÇÃÕÍÚ") == "caoiu")

-- Janela: monta, escolhe pessoa, rola, busca sem acento, acende, enche os favoritos e abre todos os menus.
SlashCmdList.OLEGVERSO(""); assert(OlegversoFrame:IsShown())
local function Pads()
  local count, first = 0, nil
  for _, w in ipairs(frames) do if w.sound and w.shown then count = count + 1; first = first or w end end
  return count, first
end
local function Click(w, mouse) w.scripts.OnClick(w, mouse or "LeftButton") end
local function Named(text, group) -- botão visível com esse texto
  for _, w in ipairs(frames) do
    if w.kind == "Button" and w.shown and w.text and w.text.label == text and (not group or w.person) then return w end
  end
  error("sem botão " .. text)
end
local bars = {}
for _, w in ipairs(frames) do if w.kind == "Slider" then bars[#bars + 1] = w end end
local total = #ns.list
assert(Pads() == 10)
local _, first = Pads(); local top = first.sound
bars[2]:SetValue(1); assert(first.sound == ns.list[3]); bars[2]:SetValue(999)
assert(bars[2]:GetValue() == math.ceil(total / 2) - 5 and Pads() == 10 - total % 2)
bars[2]:SetValue(0); assert(first.sound == top)
local group = ns.list[1].group; Click(Named(group, true))
for _, w in ipairs(frames) do if w.sound and w.shown then assert(w.sound.group == group) end end
assert(Named(group, true).lit and not Named("Todos", true).lit)

local function Search(text) OlegversoSearch:SetText(text); OlegversoSearch.scripts.OnTextChanged(OlegversoSearch) end
Search("CÉREBRO") -- procura em todos, mesmo com uma pessoa escolhida
local count, pad = Pads(); assert(count == 1 and pad.sound.id == "tem-que-bater-no-cerebro")
Olegverso.StopAll(); Reset(); Click(pad); Is(sent, "cerebro")
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(pad.lit) -- aceso enquanto toca
now = now + pad.sound.seconds + 1; OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(not pad.lit)
IsShiftKeyDown = function() return true end; Click(pad); assert(#sent == 1 and #played == 2)
IsShiftKeyDown = function() return false end
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(pad.lit); Olegverso.StopAll()
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(not pad.lit) -- Parar apaga
Click(pad, "RightButton")
local pick = menus.context.items
pick["Tocar sozinho"].items["Quando eu morrer"].pick(); assert(db.triggers.dead.ref == pad.sound.ref)
pick["Colocar nos favoritos"].items["Favorito 2 (sem tecla)"].pick(); assert(db.slots[2] == pad.sound.ref)
local key = Named(pad.sound.title); for _, w in ipairs(frames) do if w.binding and w.binding.label == "2" then key = w end end
assert(key.text.label == pad.sound.title); Reset(); Click(key); Is(sent, "cerebro")
for _, w in ipairs(frames) do if w.binding and w.binding.label == "3" then Reset(); Click(w); Is(sent); Is(printed, "favorito 3") end end

-- Definir tecla pela janela: nova, troca, em uso (pergunta antes), Esc, botão do mouse, combate e tirar.
local function Slot(n) return OlegversoFrame.keys[n] end
local function Capture(n)
  Click(Slot(n), "RightButton"); menus.context.items["Definir tecla"].pick()
  for i = #frames, 1, -1 do if frames[i].scripts.OnKeyDown then return frames[i] end end
end
local cap = Capture(3); assert(cap.shown and Slot(3).binding.label == "...")
cap.scripts.OnKeyDown(cap, "LALT"); assert(cap.shown); alt = true; cap.scripts.OnKeyDown(cap, "1")
assert(not cap.shown and keymap["ALT-1"] == "OLEGVERSO_SLOT_3" and saved == 1 and Slot(3).binding.label == "ALT-1")
Capture(3).scripts.OnKeyDown(cap, "3"); assert(not keymap["ALT-1"] and keymap["ALT-3"] == "OLEGVERSO_SLOT_3")
Capture(3).scripts.OnKeyDown(cap, "2"); assert(keymap["ALT-2"] == "JUMP" and keymap["ALT-3"]) -- só troca se confirmar
assert(popup[3] == "nome de JUMP"); popup[1].OnAccept(nil, popup[4]); assert(keymap["ALT-2"] == "OLEGVERSO_SLOT_3" and not keymap["ALT-3"])
alt = false; Capture(2).scripts.OnKeyDown(cap, "ESCAPE"); assert(not cap.shown and not GetBindingKey("OLEGVERSO_SLOT_2") and Slot(2).binding.label == "2")
Capture(2).scripts.OnMouseDown(cap, "LeftButton"); assert(not cap.shown and not GetBindingKey("OLEGVERSO_SLOT_2"))
Capture(2).scripts.OnMouseDown(cap, "Button4"); assert(keymap.BUTTON4 == "OLEGVERSO_SLOT_2")
Capture(2); combat = true; cap.scripts.OnEvent(cap); assert(not cap.shown); Capture(2); assert(not cap.shown and ns.status:find("combate")); combat = false
Click(Slot(2), "RightButton"); menus.context.items["Tirar a tecla"].pick(); assert(not keymap.BUTTON4 and Slot(2).binding.label == "2")
Search("nada disso"); assert(Pads() == 0); Search("")
Click(Named("Guilda")); assert(db.target == "GUILD" and Named("Guilda").lit and not Named("Grupo").lit); Click(Named("Grupo"))
for _, w in ipairs(frames) do if w.scripts.OnEnter and (w.sound or w.binding or w.kind ~= "Button") then w.scripts.OnEnter(w) end end

OlegversoFrame.ShowConfig(true); Click(Named("Geral")); assert(Named("Geral").lit)
for _, menu in ipairs(menus) do menu.build(menu.button, Widget("Menu")) end
local listen; for index, w in ipairs(frames) do if w.label == "Ouvir o grupo" then listen = frames[index - 4] end end
assert(listen.lit); Click(listen); assert(not db.listen and not listen.lit); Click(listen); assert(db.listen)
Search("babuino"); assert(Pads() >= 1); Search("") -- buscar volta para os áudios
SlashCmdList.OLEGVERSO(""); assert(not OlegversoFrame:IsShown())

-- Bindings.xml cobre todos os atalhos, e cada um tem nome na tela do jogo.
local xml = io.open("Bindings.xml"):read("*a")
for name in xml:gmatch('name="([^"]+)"') do assert(_G["BINDING_NAME_" .. name], name) end
for slot = 1, ns.SLOTS do assert(xml:find("PlaySlot(" .. slot .. ")", 1, true)) end
print_("ok: " .. #ns.list .. " sons")

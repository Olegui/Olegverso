-- Testa o addon e o pacote Contrato (pasta ao lado) fora do jogo, com funções falsas do cliente. Uso: luajit tools/test.lua
local now, played, sent, printed, stopped = 100, {}, {}, {}, 0
local channel, locked, result, dead = "PARTY", false, 0, false
local SECRET = {}

wipe = function(t) for k in pairs(t) do t[k] = nil end end
tinsert = table.insert
GetTime = function() return now end
issecretvalue = function(v) return v == SECRET end
local handles = 0
PlaySoundFile = function(file, channel) assert(channel == "Master", channel); played[#played + 1] = file; handles = handles + 1; return true, handles end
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
local sentBy, registered = {}, {}
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(prefix) registered[prefix] = true end,
  SendAddonMessage = function(prefix, text, to) if locked then return 11 end sentBy[text] = prefix; sent[#sent + 1] = to .. " " .. text; return result end,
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
  GetCVarDefault = function(name) return ({ CAAEnabled = "0", CAAPulsePlayerHealthPercent = "0" })[name] or "100" end,
}
hooksecurefunc = function(object, name, fn)
  local original = object[name]
  object[name] = function(...) original(...); fn(...) end
end
CombatAudioAlertManager = { SetHealthPulseSoundKit = function() end }
LowHealthFrame = { scripts = {}, HookScript = function(self, name, fn) self.scripts[name] = fn end }
local fullscreen
GetUIPanel = function() return fullscreen end
StaticPopupDialogs, StaticPopup_Show = {}, function(name, ...) popup = { StaticPopupDialogs[name], ... }; assert(popup[1]); return popup[1].hasEditBox and Dialog or nil end
strtrim = function(text) return text:match("^%s*(.-)%s*$") end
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
  RegisterForClicks SetHitRectInsets HasFocus RegisterEvent RegisterUnitEvent UnregisterEvent ClearFocus ClearAllPoints
  StartMoving StopMovingOrSizing CreateTitle SetTexture SetTexCoord SetBlendMode SetAlpha SetVertexColor SetTextColor
  SetShadowColor SetColorTexture SetRotation SetTextInsets SetMaxLines SetNormalTexture SetPushedTexture SetHighlightTexture SetStatusBarTexture SetStatusBarColor SetOrientation SetGradient SetScrollChild SetThumbTexture SetValueStep SetObeyStepOnDrag EnableMouseWheel SetOwner AddLine SetResizable SetResizeBounds StartSizing AddMaskTexture SetMouseClickEnabled]]):gmatch("%S+") do METHODS[name] = function() end end
local menus, frames = {}, {}
local function Widget(kind)
  local w = setmetatable({ kind = kind, shown = true, scripts = {}, items = {}, label = "" }, { __index = METHODS })
  frames[#frames + 1] = w
  return w
end
function METHODS:SetText(text) assert(type(text) == "string"); self.label = text end
function METHODS:GetText() if self.kind == "FontString" and self.label == "" then return nil end return self.label end -- como no jogo
function METHODS:GetValue() return self.value or 0 end
function METHODS:SetValue(value)
  value = math.max(0, math.min(value, self.max or 0))
  if value == self.value then return end
  self.value = value
  if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function METHODS:SetMinMaxValues(_, max) self.max = max; self:SetValue(self:GetValue()) end
function METHODS:SetVerticalScroll(offset) self.scroll = offset end
CreateColor = function(...) return { ... } end
function METHODS:Show() if not self.shown then self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end end
function METHODS:Hide() if self.shown then self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end end
function METHODS:SetShown(on) if on then self:Show() else self:Hide() end end
function METHODS:IsShown() return self.shown end
function METHODS:GetScript(name) return self.scripts[name] end
function METHODS:IsOwned(frame) return self.owner == frame end
function METHODS:SetScript(name, fn) assert(fn or name == "OnUpdate"); self.scripts[name] = fn end
function METHODS:CreateTexture() return Widget("Texture") end
function METHODS:CreateMaskTexture() return Widget("Mask") end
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
function METHODS:SetAlpha(alpha) self.alpha = alpha end
function METHODS:GetAlpha() return self.alpha or 1 end
local over = false
function METHODS:IsMouseOver() return over end
function METHODS:SetSize(w, h) self.w, self.h = w, h; if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self) end end
function METHODS:GetStringHeight() return 14 * math.ceil(#self.label / 60) end
function METHODS:GetWidth() return self.w end
function METHODS:GetHeight() return self.h end
function METHODS:SetPoint(_, x, y) self.x, self.y = x, y end
function METHODS:GetCenter() return 300, 400 end
function METHODS:SetScale(scale) self.scale = scale end
function METHODS:GetScale() return self.scale or 1 end
function METHODS:GetLeft() return 100 / self:GetScale() end
function METHODS:GetEffectiveScale() return self:GetScale() end
function METHODS:GetTop() return 900 / self:GetScale() end
local cursor = { 900, 200 }
UIParent = { GetHeight = function() return 1000 end, GetEffectiveScale = function() return 1 end }
GetCursorPosition = function() return cursor[1], cursor[2] end
GameTooltip = Widget("GameTooltip"); wipe(frames)

local timers = {}
C_Timer = { After = function(seconds, fn) timers[#timers + 1] = { at = now + seconds, fn = fn } end }
local function Tick(seconds) -- anda o relógio e roda, em ordem, o que venceu
  local stop = now + seconds
  while true do
    local first
    for i, timer in ipairs(timers) do if timer.at <= stop and (not first or timer.at < timers[first].at) then first = i end end
    if not first then break end
    local timer = table.remove(timers, first)
    now = math.max(now, timer.at); timer.fn()
  end
  now = stop
end
local version = { Olegverso = "1.1.0", Olegverso_contrato = "1.0.0" }
C_AddOns = { GetAddOnMetadata = function(folder) return version[folder] end }
BreakUpLargeNumbers = tostring
local meter, allyFighting = {}, false
Enum.DamageMeterSessionType, Enum.DamageMeterType = { Current = 1 }, { DamageDone = 0, HealingDone = 2 }
C_DamageMeter = { GetCombatSessionFromType = function(session, kind) assert(session == 1); return { combatSources = meter[kind] or {} } end }
GetNumGroupMembers = function() return 2 end
UnitIsVisible = function(unit) return unit == "party1" end
UnitAffectingCombat = function() return allyFighting end

local place, role, class = "none", "NONE", "PRIEST"
UnitClass = function() return "Classe", class end
IsInInstance = function() return place ~= "none", place end
UnitGroupRolesAssigned = function() return role end

local locale = "ptBR"
GetLocale = function() return locale end
local function LoadLocales(ns) for file in io.open("Olegverso.toc"):read("*a"):gmatch("Locales\\(%w+)%.lua") do assert(loadfile("Locales/" .. file .. ".lua"))("Olegverso", ns) end end
local ns = {}
LoadLocales(ns)
assert(loadfile("Core.lua"))("Olegverso", ns)
local events = frames[1]
local function Event(...) events.scripts.OnEvent(events, ...) end
local before = #frames
assert(loadfile("Vitals.lua"))("Olegverso", ns)
local vitals = frames[before + 1]
local function Vital(event, ...) vitals.scripts.OnEvent(vitals, event, "player", ...) end
before = #frames
assert(loadfile("Fight.lua"))("Olegverso", ns)
local fight = frames[before + 1]
assert(loadfile("Art.lua"))("Olegverso", ns)
assert(loadfile("News.lua"))("Olegverso", ns)
assert(loadfile("Window.lua"))("Olegverso", ns)
assert(SLASH_OLEGVERSO1 == "/olegverso" and SLASH_OLEGVERSO2 == "/oleg" and SLASH_OLEGVERSO3 == "/ov")
assert(loadfile("../Olegverso_contrato/Pack.lua"))()
Event("CHAT_MSG_ADDON", "Olegverso", "contrato/babuino", "PARTY", "Ana-Reino") -- antes de carregar: ignora
Event("ADDON_LOADED", "Outro")
assert(not ns.db)
OlegversoDB = { channel = "SFX", seenNews = ns.NEWS.version } -- channel: opção que existiu até a 1.1.5, não vale mais
local minimap = {}
LibStub = function(lib) return {
  NewDataObject = function(_, name, object) assert(lib == "LibDataBroker-1.1" and name == "Olegverso"); return object end,
  Register = function(_, name, object, saved) assert(lib == "LibDBIcon-1.0" and name == "Olegverso"); minimap.object, minimap.saved = object, saved end,
} end
Event("ADDON_LOADED", "Olegverso")
local db = ns.db
-- Botão do minimapa: abre e fecha a janela, guarda onde foi deixado e não nasce em cima do lugar padrão (225) dos outros addons.
assert(minimap.saved == db.minimap and db.minimap.minimapPos ~= 225)
do
  local toggle, clicks = Olegverso_Toggle, 0
  Olegverso_Toggle = function() clicks = clicks + 1 end
  minimap.object.OnClick(); Olegverso_Toggle = toggle; assert(clicks == 1)
end
for line in io.lines("Olegverso.toc") do -- tudo o que o .toc carrega existe
  local file = line:match("^[^#%s].*%.lua"); if file then assert(io.open((file:gsub("\\", "/"))), file):close() end
end
Event("PLAYER_LOGIN")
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
  assert(io.open((path:gsub("%.ogg$", "_baixo.ogg")), "rb"), path):close()
  assert(sound.ref:find("^[%w%-]+/[%w%-]+$") and #sound.ref <= 255, sound.ref)
end

-- Volume: abaixo do normal toca cópias do arquivo baixo, com qualquer volume geral; um pacote antigo, sem ele, toca normal.
assert(db.volume == 100); ns.PlayLocal(A); Is(played, "babuino.ogg")
for volume, copies in pairs({ [20] = 1, [40] = 3, [60] = 6, [80] = 10 }) do
  Olegverso.StopAll(); Reset(); ns.SetVolume(volume); ns.PlayLocal(A); assert(#played == copies, volume)
  for _, file in ipairs(played) do assert(file:find("babuino_baixo.ogg", 1, true)) end
end
Olegverso.StopAll(); Reset(); ns.SetVolume(80); ns.sounds[A].quiet = nil; ns.PlayLocal(A); Is(played, "babuino.ogg"); ns.sounds[A].quiet = true
Olegverso.StopAll(); Reset(); stopped = 0; ns.PlayLocal(A); ns.SetVolume(40); assert(stopped == 7 and #played == 10 and ns.status == "Volume em 20%."); Olegverso.StopAll()
ns.SetVolume(100)
-- Mudar o volume nunca recomeça o áudio: abaixar para cópias na hora, e o resto fica para o próximo.
cvars.Sound_MasterVolume = "0.1"; Reset(); stopped = 0; ns.SetVolume(200); Is(played); ns.PlayLocal(A, "Ana-Reino"); assert(#played == 4)
local first, ends = ns.current, ns.current.ends
ns.SetVolume(150); assert(stopped == 2 and ns.status == "Volume em 60%.")
ns.SetVolume(300); assert(stopped == 2 and ns.status == "Volume em 80%. Vale a partir do próximo áudio.")
ns.SetVolume(150); assert(stopped == 2 and ns.status == "Volume em 60%.")
ns.SetVolume(40); assert(stopped == 3 and ns.status == "Volume em 20%. Vale a partir do próximo áudio.")
ns.SetVolume(100); assert(stopped == 3 and ns.status == "Volume em 50%.")
assert(#played == 4 and ns.current == first and first.ends == ends); Is(sent); Olegverso.StopAll(); assert(stopped == 4 and not ns.current)
ns.SetVolume(40); assert(ns.status == "Volume em 20%.")
-- Quanto mais alto o volume geral do jogo, menos cópias.
for master, copies in pairs({ ["0"] = 46, ["0.10000000149012"] = 46, ["0.20000000298023"] = 26, ["0.5"] = 8, ["1"] = 2 }) do
  cvars.Sound_MasterVolume = master; Olegverso.StopAll(); Reset(); ns.SetVolume(1000); ns.PlayLocal(A); assert(#played == copies, master .. ": " .. #played)
end
-- Trocar de áudio no máximo: o anterior inteiro sai antes da primeira cópia. Uma pausa entre as cópias soaria como eco.
cvars.Sound_MasterVolume = "0.1"; Olegverso.StopAll(); ns.PlayLocal(A); Reset(); stopped = 0
local play, most = PlaySoundFile, 0
function PlaySoundFile(...) local ok, id = play(...); most = math.max(most, 46 + #played - stopped); return ok, id end
ns.PlayLocal(A); PlaySoundFile = play; assert(#played == 46 and stopped == 46 and most == 46, most)
-- Na fila, um som que o jogo recusa é pulado na hora, mesmo com outro tocando antes.
function PlaySoundFile(file, ...) if file:find("babuino", 1, true) then return false end return play(file, ...) end
Reset(); ns.PlayQueue({ A, B }); PlaySoundFile = play; assert(#played == 46 and ns.current.ref == B)
-- Fora da janela, o jogo corta o áudio e não retoma: o som em segundo plano fica ligado só enquanto um toca.
do
  local BG = "Sound_EnableSoundWhenGameIsInBG"
  local function Is(value, saved) assert(cvars[BG] == value and db.background == saved, tostring(cvars[BG]) .. " " .. tostring(db.background)) end
  Olegverso.StopAll(); cvars[BG] = "0"
  ns.PlayLocal(A); Is("1", "0"); Tick(ns.sounds[A].seconds + 1); Is("0") -- acabou
  ns.PlayLocal(A); Olegverso.StopAll(); Is("0") -- parou
  ns.PlayLocal(A); Tick(ns.sounds[A].seconds - 0.1); ns.PlayLocal(A); Tick(1); Is("1", "0"); Olegverso.StopAll(); Is("0") -- o fim do anterior não desliga o do novo
  PlaySoundFile = function() return false end; ns.PlayLocal(A); PlaySoundFile = play; Is("0") -- o jogo recusou
  ns.PlayLocal(A); Event("PLAYER_LOGOUT"); Is("0")
  -- Com a opção ligada, o som em segundo plano liga antes de tocar: vale para o áudio que chega com o jogo fora da tela.
  local at; PlaySoundFile = function(...) at = at or cvars[BG]; return play(...) end
  ns.PlayLocal(A, "Ana-Reino"); assert(at == "0" and not db.playAway); Olegverso.StopAll()
  db.playAway, at = true, nil; ns.PlayLocal(A, "Ana-Reino"); assert(at == "1"); Is("1", "0"); Tick(ns.sounds[A].seconds + 1); Is("0")
  PlaySoundFile = function() return false end; ns.PlayLocal(A); Is("0"); PlaySoundFile, db.playAway = play, false
  cvars[BG], db.background = "1", "0"; Event("ADDON_LOADED", "Olegverso"); Is("0") -- o jogo fechou no meio
  cvars[BG] = "1"; ns.PlayLocal(A); Is("1"); Olegverso.StopAll(); Is("1") -- quem já deixa ligado
  cvars[BG] = nil
end
-- Um volume salvo que não existe mais volta ao normal.
db.volume = 400; ns.FixVolume(); assert(db.volume == 100); db.volume = 1000; ns.FixVolume(); assert(db.volume == 1000)
Olegverso.StopAll(); ns.SetVolume(200); cvars.Sound_MasterVolume = "0.5"
Reset(); ns.PlayLocal(A)
now = now + 100; ns.SetVolume(100); assert(#played == 4); Olegverso.StopAll(); Reset(); stopped = 0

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
db.target = "GROUP"

-- Receber: outro jogador, eu mesmo, insistência, lixo, valor escondido, silenciado e som que falta.
-- Sons e Parar vêm no canal novo; versões e Online, no de sempre.
local function From(who, text, to)
  local sound = type(text) == "string" and (text == "stop" or text:find("/", 1, true))
  Event("CHAT_MSG_ADDON", sound and "Olegverso2" or "Olegverso", text, to or "PARTY", who)
end
-- Da 1.0.0 à 1.1.3 o som vem no canal antigo: não toca, não aparece no chat nem na lista de pessoas. O Parar deles também não vale.
Reset(); Event("CHAT_MSG_ADDON", "Olegverso", A, "PARTY", "Velho-Reino"); Is(played); Is(printed); assert(not ns.heard["Velho-Reino"])
From("Ana-Reino", A); Event("CHAT_MSG_ADDON", "Olegverso", "stop", "PARTY", "Ana-Reino"); assert(ns.current)
-- E eles não ouvem os meus, mas recebem o aviso de versão.
Reset(); ns.Send(A); Olegverso.StopAll(); Event("GROUP_JOINED"); Tick(10); ns.AskOnline(); Tick(10)
assert(sentBy[A] == "Olegverso2" and sentBy.stop == "Olegverso2" and sentBy.who == "Olegverso" and sentBy["version Olegverso 1.1.0"] == "Olegverso")
Event("CHAT_MSG_ADDON", "Olegverso2", "version Olegverso 1.5.0", "PARTY", "Ana-Reino"); assert(#ns.Outdated() == 0)
assert(registered.Olegverso and registered.Olegverso2)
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
Reset(); ns.Send(A); From("Eu Sobrenome", A); Is(printed, "Você enviou para o grupo: " .. ns.sounds[A].title)
Reset(); ns.Send(A, "GUILD"); From("Eu Sobrenome", A, "GUILD"); Is(sent, "GUILD " .. A); Is(printed, "Você enviou para a guilda: " .. ns.sounds[A].title)
Reset(); db.muted["Ana-Reino"] = true; From("Ana-Reino", A); Is(played); Is(printed); db.muted["Ana-Reino"] = nil
db.listen = false; From("Ana-Reino", A); Is(played); From("Ana-Reino", A, "GUILD"); Is(played, "babuino"); db.listen = true
Reset(); db.listenGuild = false; From("Ana-Reino", A, "GUILD"); Is(played); From("Ana-Reino", A); Is(played, "babuino"); db.listenGuild = true

-- Sons automáticos: só para mim, mesmo com o "Para o grupo" que versões antigas deixaram salvo.
Reset(); Event("PLAYER_DEAD"); Is(played)
db.triggers.dead = { ref = A }; Event("PLAYER_DEAD"); Is(played, "babuino"); Is(sent)
db.triggers.dead.group = true; Event("PLAYER_DEAD"); Is(sent); assert(#played == 2)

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

-- Vida: 35%, pelo aviso vermelho do jogo.
Reset(); db.triggers.health = { ref = A }
local red = LowHealthFrame.scripts
fullscreen = true; red.OnShow(); Is(played); fullscreen = nil
red.OnShow(); Is(played, "babuino"); red.OnHide(); red.OnShow(); assert(#played == 1); red.OnHide()
-- A 1.0.0 e as 1.1.x ligavam o assistente de áudio do jogo: ao entrar, desfaz só o que foi o addon que ligou.
local function Login(saved, enabled, volume, percent, pulse, ...)
  db.savedCVars = saved
  cvars = { CAAEnabled = enabled, CAAVolume = volume, CAAPulsePlayerHealthPercent = percent, CAAPulsePlayerHealthVolume = pulse }
  Vital("PLAYER_LOGIN")
  local got = table.concat({ cvars.CAAEnabled, cvars.CAAVolume, cvars.CAAPulsePlayerHealthPercent, cvars.CAAPulsePlayerHealthVolume }, " ")
  assert(got == ..., got)
end
local before = { CAAEnabled = "0", CAAVolume = "80", CAAPulsePlayerHealthPercent = "0", CAAPulsePlayerHealthVolume = "70" }
Login(before, "1", "0", "6", "0", "0 80 0 70"); Login(db.savedCVars, "1", "0", "6", "0", "0 80 0 70") -- e no outro personagem também
Login(before, "0", "0", "6", "0", "0 80 0 70") -- desligou na mão: o volume mudo também volta
Login({ CAAEnabled = "1", CAAPulsePlayerHealthPercent = "3", CAAPulsePlayerHealthVolume = "90" }, "1", "55", "6", "0", "1 55 3 90") -- já usava o assistente
Login(nil, "1", "0", "6", "0", "0 100 0 100") -- apagou as configurações do addon
Login(nil, "1", "100", "6", "50", "1 100 6 50"); Login(nil, "1", "100", "6", "0", "1 100 6 0"); Login(before, "1", "60", "0", "100", "1 60 0 100") -- escolha do jogador
db.savedCVars, cvars = nil, {}
Reset(); SlashCmdList.OLEGVERSO("teste"); Is(printed, "Mana", "Top")

-- Mana baixa vai para o grupo só com o healer em masmorra; nos outros casos toca só aqui.
db.triggers.mana = { ref = B, group = true }
for _, case in ipairs({ { "party", "HEALER", "PARTY", true }, { "party", "HEALER", "INSTANCE_CHAT", true }, { "party", "HEALER", "RAID" },
  { "raid", "HEALER", "RAID" }, { "none", "HEALER", "PARTY" }, { "party", "DAMAGER", "PARTY" }, { "party", "TANK", "PARTY" },
  { "party", "NONE", "PARTY", true }, { "party", SECRET, "PARTY", true }, { "party", "NONE", "PARTY", false, "WARRIOR" }, { "party", "HEALER", "PARTY", true, "WARRIOR" } }) do
  Reset(); place, role, channel, class = case[1], case[2], case[3], case[5] or "PRIEST"; ns.Fire("mana"); assert(#sent == (case[4] and 1 or 0)); Is(played, "domek-opa")
end
-- O motivo de o grupo não ter ouvido aparece na janela.
Reset(); place, role, channel, class = "party", "DAMAGER", "PARTY", "PRIEST"; ns.Fire("mana"); assert(ns.status:find("Mana baixa: só você ouviu, sua função"))
-- Nunca para a guilda, e só aqui dentro do intervalo entre sons.
Reset(); place, role, channel, db.target = "party", "HEALER", "PARTY", "GUILD"; ns.Fire("mana"); ns.Fire("mana"); Is(sent, "PARTY "); assert(#played == 2)
place, role, channel, db.target = "none", "NONE", "PARTY", "GROUP"

-- Versão: ao entrar, diz a minha; quem tem a mais nova responde uma vez, e quem está atrás é avisado e lembrado.
Reset(); Tick(0); wipe(sent)
Event("GROUP_JOINED"); Tick(10); Is(sent, "PARTY version Olegverso 1.1.0", "PARTY version Olegverso_contrato 1.0.0")
Reset(); From("Ana-Reino", "version Olegverso 1.0.0", "GUILD"); From("Bia-Reino", "version Olegverso 1.0.9", "GUILD"); Is(sent)
Tick(10); Is(sent, "GUILD version Olegverso 1.1.0"); Is(printed); Is(played)
Reset(); From("Ana-Reino", "version Olegverso 1.0.0"); From("Bia-Reino", "version Olegverso 1.1.0"); Tick(10); Is(sent) -- outro já respondeu
From("Ana-Reino", "version Olegverso 9"); From("Ana-Reino", "version Outro 9.0.0"); From("Ana-Reino", "version Olegverso 9999.0.0"); Is(printed); assert(#ns.Outdated() == 0)
From("Ana-Reino", "version Olegverso 1.10.0"); From("Ana-Reino", "version Olegverso 1.10.0"); From("Ana-Reino", "version Olegverso 1.9.0"); Is(printed, "1.10.0")
assert(not printed[1]:find("Olegverso:|r", 1, true) and #ns.Outdated() == 1)
Reset(); Event("PLAYER_LOGIN"); Tick(10); Is(printed, "1.10.0"); Is(sent, "PARTY v", "PARTY v", "GUILD v", "GUILD v")
version.Olegverso = "1.10.0"; Reset(); Event("PLAYER_LOGIN"); Tick(10); Is(printed); assert(#ns.Outdated() == 0) -- atualizou
From("Ana-Reino", "version Olegverso_contrato 1.0.1"); Is(printed, "Contrato") -- fica atrasado para o teste da janela

-- Fim da luta: toca só se o top sou eu, o de dano e depois o de cura, só em grupo, em luta de verdade e quando o jogo libera os números.
local function Combat(on) combat = on; fight.scripts.OnEvent(fight, on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
local me = { ["Bia Sobrenome"] = true, Bia = true, Cris = true } -- quem o medidor diz que sou eu
local function Source(name, amount) return { name = name, totalAmount = amount, amountPerSecond = 12.6, isLocalPlayer = me[name] or false } end
local function Battle(seconds, damage) meter[0] = { Source("Ana", 5), Source("Bia Sobrenome", damage) }; Combat(true); Tick(seconds); Combat(false) end
meter[2] = { Source("Cris", 70), Source("Ana", 0) }
Reset(); Battle(30, 100); Tick(20); Is(played); Is(printed) -- nenhum som escolhido
db.triggers.topDamage, db.triggers.topHeal = { ref = A }, { ref = B }
Reset(); Battle(30, 101); Is(played); Tick(1); Is(played, "babuino"); Is(printed, "Bia Sobrenome", "Cris")
Tick(20); Is(played, "babuino", "domek-opa"); Is(sent)
Reset(); Battle(30, 102); Tick(1); Olegverso.StopAll(); Tick(20); Is(played, "babuino") -- parar também cancela o segundo
Reset(); Battle(3, 103); Tick(20); Is(played) -- curta demais
Reset(); Battle(30, 103); Tick(20); Is(played) -- o medidor ainda mostra a luta anterior
Reset(); channel = nil; Battle(30, 104); Tick(20); channel = "PARTY"; Is(played)
Reset(); allyFighting = true; Battle(30, 105); Tick(20); Is(played); Combat(true); Tick(2); Combat(false); Tick(5); allyFighting = false; Tick(1); Is(played, "babuino") -- a luta só acaba para todos
Tick(20)
Reset(); Battle(30, SECRET); Tick(5); Is(played); meter[0] = { Source("Ana", 9) }; Tick(1); Is(printed, "Ana", "Cris"); Tick(20)
Reset(); meter[2] = {}; Battle(30, 106); Tick(20); Is(played, "babuino"); Is(printed, "Bia") -- ninguém curou
-- Chefes: só eles, curtos também; e para o grupo, se marcado.
local function Encounter(name) fight.scripts.OnEvent(fight, "ENCOUNTER_" .. name) end
local function Boss(seconds, damage)
  meter[0] = { Source("Bia", damage) }; Encounter("START"); Combat(true); Tick(seconds); Encounter("END"); Combat(false)
end
meter[2] = { Source("Cris", 70) }; db.fightAll = false
Reset(); Battle(30, 200); Tick(20); Is(played); Is(printed)
Reset(); Boss(5, 201); Tick(20); Is(played, "babuino", "domek-opa"); Is(sent)
Reset(); Battle(30, 202); Tick(20); Is(played) -- a marca de chefe não passa para a luta seguinte
db.fightShare = true
Reset(); Boss(30, 203); Tick(30); Is(sent, "PARTY " .. A, "PARTY " .. B); Is(played, "babuino", "domek-opa")
-- O top é outro: não toca nem manda nada, mesmo que ele não tenha o addon. O chat ainda diz quem foi.
me = {}; meter[2] = { Source("Cris", 70) }; Reset(); Boss(30, 208); Tick(30); Is(sent); Is(played); Is(printed, "Bia", "Cris")
-- Só o de cura é meu: espera acabar o som de quem foi o top de dano.
me = { Cris = true }; meter[2] = { Source("Cris", 70) }; Reset(); Boss(30, 204); Tick(1.5); From("Ana-Reino", A)
Tick(ns.sounds[A].seconds - 0.2); Is(played, "babuino"); Tick(30); Is(played, "babuino", "domek-opa"); Is(sent, "PARTY " .. B)
me = { Bia = true, Cris = true, ["Bia Sobrenome"] = true }; meter[2] = { Source("Cris", 70) }
db.fightAll = true; Reset(); Battle(30, 205); Tick(30); Is(sent); assert(#played == 2) -- luta comum nunca vai para o grupo
db.fightBoss, db.fightAll = false, false; Reset(); Boss(30, 206); Tick(30); Is(played)
db.fightBoss, db.fightAll, db.fightShare = true, true, false
Encounter("START"); Encounter("END"); Reset(); db.fightAll = false; Battle(30, 207); Tick(20); Is(played); db.fightAll = true

local api = C_DamageMeter; C_DamageMeter = nil; Reset(); Battle(30, 107); Tick(400); Is(played); assert(#timers == 0); C_DamageMeter = api
db.triggers.topDamage, db.triggers.topHeal = nil, nil

-- Parar para tudo uma vez só.
Olegverso.StopAll(); assert(stopped > 0); stopped = 0; Olegverso.StopAll(); assert(stopped == 0)

-- Um som por vez: o novo corta o anterior, meu ou dos outros.
Reset(); ns.PlayLocal(A); stopped = 0; ns.PlayLocal(B); assert(stopped == 1 and ns.current.ref == B)
From("Ana-Reino", A); assert(stopped == 2 and ns.current.ref == A and ns.current.from == "Ana-Reino")

-- Automático espera o som de outra pessoa acabar, sem cortar nem mandar por cima; se houver vários, toca o último.
Olegverso.StopAll(); Reset(); stopped = 0; db.triggers.level, db.triggers.dead = { ref = B }, { ref = B }
From("Ana-Reino", A); Event("PLAYER_DEAD"); Event("PLAYER_LEVEL_UP"); assert(stopped == 0); Is(played, "babuino")
Tick(ns.sounds[A].seconds + 0.1); Is(played, "babuino", "domek-opa"); Tick(30); assert(#played == 2)
db.triggers.mana, place, role = { ref = B, group = true }, "party", "HEALER"
Reset(); From("Ana-Reino", A); ns.Fire("mana"); Is(sent); Tick(ns.sounds[A].seconds + 0.1); Is(sent, "PARTY " .. B); Is(played, "babuino", "domek-opa"); place, role = "none", "NONE"
Olegverso.StopAll(); Reset(); From("Ana-Reino", A); now = now + 0.1; Event("PLAYER_DEAD"); From("Bia-Reino", A); Tick(ns.sounds[A].seconds - 0.05); assert(#played == 2); Tick(1); assert(#played == 3) -- chegou outro no meio
Olegverso.StopAll(); Tick(30); Reset(); From("Ana-Reino", A); Event("PLAYER_DEAD"); ns.StopHere(); Tick(30); Is(played, "babuino") -- parar cancela a espera
Reset(); From("Ana-Reino", A); Event("PLAYER_DEAD"); Olegverso.StopAll(); Tick(30); Is(played, "babuino")
-- O top da luta também espera, mesmo quando o de dano sou eu.
db.triggers.topDamage = { ref = B }; me = { ["Bia Sobrenome"] = true }; meter[2] = {}
Reset(); Battle(30, 900); From("Ana-Reino", A); Tick(1); Is(played, "babuino"); Tick(ns.sounds[A].seconds + 1); Is(played, "babuino", "domek-opa")
Tick(30); db.triggers.level, db.triggers.dead, db.triggers.topDamage, db.triggers.mana = nil, nil, nil, nil; Olegverso.StopAll(); stopped = 0

-- Parar avisa quem recebeu, no mesmo destino e só enquanto o som ainda tocaria.
Olegverso.StopAll(); Reset(); Olegverso.StopAll(); Is(sent)
ns.Send(A); Olegverso.StopAll(); Is(sent, A, "PARTY stop"); Olegverso.StopAll(); assert(#sent == 2)
From("Eu Sobrenome", "stop"); assert(ns.status:find("Você parou")) -- o eco do meu aviso
Reset(); ns.Send(A, "GUILD"); Olegverso.StopAll(); Is(sent, "GUILD ", "GUILD stop")
Reset(); ns.Send(A); now = now + 1000; Olegverso.StopAll(); Is(sent, A)
Reset(); ns.Send(A); locked = true; Olegverso.StopAll(); locked = false; Is(sent, A); assert(ns.status:find("bloqueou"))
Reset(); ns.Send(A); channel = nil; Olegverso.StopAll(); channel = "PARTY"; Is(sent, A) -- saí do grupo

-- O parar de alguém só corta o que ele mandou.
Reset(); From("Ana-Reino", A); From("Bia-Reino", "stop"); assert(ns.current.ref == A); From("Ana-Reino", "stop"); assert(not ns.current and ns.status:find("Ana parou"))
Reset(); From("Ana-Reino", A); ns.PlayLocal(B); From("Ana-Reino", "stop"); assert(ns.current.ref == B); Olegverso.StopAll()
Reset()

-- Atalho vazio avisa; cheio toca.
Reset(); Olegverso.PlaySlot(1); Is(printed, "O favorito 1 está vazio"); db.slots[1] = A; Olegverso.PlaySlot(1); Is(sent, A)

assert(ns.Fold(" VOCÊ é, Ruim! ") == "voce-e-ruim" and ns.Fold("ÇÃÕÍÚ") == "caoiu")
assert(ns.Fold("Привет, МИР Ё") == "привет-мир-ё" and ns.Fold("소리 “팩”") == "소리-팩" and ns.Fold("音效") == "音效") -- a busca também vale em outros alfabetos

-- Janela: monta, escolhe pessoa, rola, busca sem acento, acende, enche os favoritos e abre todos os menus.
SlashCmdList.OLEGVERSO(""); assert(OlegversoFrame:IsShown())
-- Rodapé: a versão sempre à vista, e o aviso no lugar dos créditos quando há uma nova.
local footer = OlegversoFrame.footer; assert(footer.text.label:find("^v1.10.0  •  .*Atualize: pacote Contrato 1.0.1"))
do
  local lines, set, add = {}, GameTooltip.SetText, GameTooltip.AddLine
  GameTooltip.SetText = function(_, text) lines = { text } end; GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
  footer.scripts.OnEnter(footer); assert(lines[2] == "Olegverso 1.10.0" and lines[3] == "pacote Contrato 1.0.0: saiu a 1.0.1" and lines[#lines]:find("CurseForge"))
  local newest = db.newest; db.newest = {}; ns.OnStatus(); assert(footer.text.label == "v1.10.0  •  Desenvolvido por Oleg  •  |cffffd159assantech.com.br|r")
  footer.scripts.OnEnter(footer); assert(lines[3] == "pacote Contrato 1.0.0" and lines[#lines]:find("Nenhuma"))
  db.newest = newest; ns.OnStatus(); GameTooltip.SetText, GameTooltip.AddLine = set, add
end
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
assert(Named("Todos").note.label == tostring(#ns.list))
local _, first = Pads(); local top = first.sound; assert(top == ns.list[1])
local shown, step = {}, 0 -- rolando até o fim, passa por todos os áudios
while true do
  bars[2]:SetValue(step)
  for _, w in ipairs(frames) do if w.sound and w.shown then shown[w.sound.ref] = true end end
  if bars[2]:GetValue() < step then break end
  step = step + 1
end
for _, sound in ipairs(ns.list) do assert(shown[sound.ref], sound.ref) end
bars[2]:SetValue(0); assert(first.sound == top)
local group = ns.list[1].group; Click(Named(group, true))
for _, w in ipairs(frames) do if w.sound and w.shown then assert(w.sound.group == group) end end
assert(Pads() == math.min(10, tonumber(Named(group, true).note.label)))
assert(Named(group, true).lit and not Named("Todos", true).lit)

local function Search(text) OlegversoSearch:SetText(text); OlegversoSearch.scripts.OnTextChanged(OlegversoSearch) end
Search("CÉREBRO") -- procura em todos, mesmo com uma pessoa escolhida
local count, pad = Pads(); assert(count == 1 and pad.sound.id == "tem-que-bater-no-cerebro")
Olegverso.StopAll(); Reset(); Click(pad); Is(sent, "cerebro")
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(pad.lit) -- aceso enquanto toca, com o nome na barra
assert(OlegversoFrame.playing.label:find(pad.sound.title, 1, true))
now = now + pad.sound.seconds + 1; OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(not pad.lit)
IsShiftKeyDown = function() return true end; Click(pad); assert(#sent == 1 and #played == 2)
IsShiftKeyDown = function() return false end
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(pad.lit); Olegverso.StopAll()
OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); assert(not pad.lit and OlegversoFrame.playing.label:find("^Clique")) -- Parar apaga
Reset(); From("Ana-Reino", pad.sound.ref); OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1)
assert(OlegversoFrame.playing.label:find("enviado por Ana")); Olegverso.StopAll(); OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1)
Click(pad, "RightButton")
local pick = menus.context.items
pick["Tocar sozinho"].items["Quando eu morrer"].pick(); assert(db.triggers.dead.ref == pad.sound.ref)
wipe(db.slots); db.slots[1] = A; pick.Favorito.pick(); assert(db.slots[2] == pad.sound.ref) -- a primeira vaga
pick.Favorito.pick(); assert(not db.slots[2] and db.slots[1] == A) -- de novo, tira
for slot = 1, ns.SLOTS do db.slots[slot] = A end; pick.Favorito.pick(); assert(ns.status:find("ocupados")); wipe(db.slots)

Search("nada disso"); assert(Pads() == 0); Search("")
Olegverso.RegisterPack("busca", "Busca", "Interface\\AddOns\\Olegverso_busca\\Sounds\\", { { "nome-antigo", "Tropa Ágil", "Título novo", 1 } }, true) -- o id não muda quando o áudio é renomeado
Search("tropa agil"); assert(Pads() == 1); Search("titulo NOVO"); assert(Pads() == 1); Search("nome antigo"); assert(Pads() == 0); Search("")
ns.sounds["busca/nome-antigo"] = nil; table.remove(ns.list); table.remove(ns.packs)
-- Quem ouve: grupo e guilda pedem confirmação; "Só eu" e o que já está escolhido, não.
local function Accept() popup[1].OnAccept(nil, popup[4]); popup = nil end
popup = nil; Click(Named("Grupo")); assert(not popup and db.target == "GROUP")
Click(Named("Guilda")); assert(popup[2] == "a guilda" and db.target == "GROUP" and Named("Grupo").lit) -- cancelar não muda nada
Accept(); assert(db.target == "GUILD" and Named("Guilda").lit and not Named("Grupo").lit); Click(Named("Grupo")); Accept()
Click(Named("Só eu")); Reset(); ns.Send(A); Is(sent); Is(played, "babuino"); ns.Send(A, "GROUP"); Is(sent, "PARTY "); assert(not popup and db.target == "SELF"); Click(Named("Grupo")); Accept(); assert(db.target == "GROUP")
for _, w in ipairs(frames) do if w.scripts.OnEnter and (w.sound or w.binding or w.kind ~= "Button") then w.scripts.OnEnter(w) end end

OlegversoFrame.ShowConfig(true)
local soundsTab, configTab = Named("Sons"), Named("Configurações"); assert(configTab.lit and not soundsTab.lit)
local view; for _, w in ipairs(frames) do if w.kind == "ScrollFrame" then view = w end end
bars[3]:SetValue(999); assert(view.scroll > 50 and view.scroll < 600, view.scroll)
OlegversoFrame.ShowConfig(true); assert(view.scroll == 0) -- abre sempre no topo
for _, menu in ipairs(menus) do menu.build(menu.button, Widget("Menu")) end
local listen; for index, w in ipairs(frames) do if w.label == "Ouvir o grupo" then listen = frames[index - 4] end end
assert(listen.lit); Click(listen); assert(not db.listen and not listen.lit); Click(listen); assert(db.listen)
Click(soundsTab); assert(soundsTab.lit and not configTab.lit)
-- Redimensionar: segue o mouse, respeita os limites, guarda ao soltar, e o botão direito volta ao normal.
local grip = OlegversoFrame.grip
grip.scripts.OnMouseDown(grip, "LeftButton"); cursor = { 1020, 20 }; grip.scripts.OnUpdate(grip)
assert(math.abs(OlegversoFrame:GetScale() - 1.2) < 0.001 and db.scale == 1)
grip.scripts.OnMouseUp(grip); assert(math.abs(db.scale - 1.2) < 0.001 and not grip.scripts.OnUpdate)
grip.scripts.OnMouseDown(grip, "LeftButton"); cursor = { 9000, -9000 }; grip.scripts.OnUpdate(grip); assert(OlegversoFrame:GetScale() == math.min(1.6, 1000 / ns.WINDOW.h))
cursor = { 0, 2000 }; grip.scripts.OnUpdate(grip); assert(OlegversoFrame:GetScale() == 0.6); grip.scripts.OnHide(grip); assert(db.scale == 0.6)
grip.scripts.OnMouseDown(grip, "RightButton"); assert(OlegversoFrame:GetScale() == 1 and db.scale == 1 and not grip.scripts.OnUpdate)
-- Fechar volta à tela de sons, sem busca, com a mesma pessoa.
Click(Named(group, true)); Search("babuino"); Click(configTab); assert(configTab.lit)
SlashCmdList.OLEGVERSO(""); assert(not OlegversoFrame:IsShown() and soundsTab.lit)
assert(OlegversoSearch.label == "" and Named(group, true).lit and first.sound == top and db.person == group and not OlegversoFrame.rail)

-- Mini janela: aparece para quem recebe, para só aqui, some sozinha, guarda o lugar e pode ser desligada.
local mini; for _, w in ipairs(frames) do if w.name and w.stop then mini = w end end
local function Frame(seconds) now = now + seconds; mini.scripts.OnUpdate(mini, seconds) end
Olegverso.StopAll(); mini.sample = nil; mini:Hide(); mini:SetAlpha(0)
Reset(); ns.PlayLocal(A); assert(not mini.shown); Olegverso.StopAll() -- o meu não abre
Reset(); ns.Send(B); ns.PlayLocal(A, "Ana-Reino"); assert(mini.shown)
Frame(0.1); assert(mini:GetAlpha() > 0 and mini:GetAlpha() < 1 and mini.name.label == "Ana"); Frame(0.2); assert(mini:GetAlpha() == 1)
wipe(sent); Click(mini.stop); assert(not ns.current); Is(sent) -- não manda parar para ninguém
Frame(0.1); assert(mini.shown and mini:GetAlpha() < 1); Frame(0.2); assert(not mini.shown)
Reset(); From("Ana-Reino", A); Frame(0.3); Frame(ns.sounds[A].seconds); Frame(0.3); assert(not mini.shown) -- acabou o som
Reset(); From("Ana-Reino", A); mini.scripts.OnDragStart(mini); Frame(1000); assert(mini.shown)
mini.scripts.OnDragStop(mini); assert(db.toastAt.x == 300 and db.toastAt.y == 400); Frame(1); assert(not mini.shown)
Reset(); db.toast = false; From("Ana-Reino", A); assert(not mini.shown and ns.current); db.toast = true; Olegverso.StopAll()
SlashCmdList.OLEGVERSO(""); Click(Named("Mudar a posição")); Frame(60); assert(mini.shown and mini:GetAlpha() == 1)
Click(mini.stop); Frame(1); assert(not mini.shown); Click(Named("Mudar a posição")); SlashCmdList.OLEGVERSO(""); Frame(1); assert(not mini.shown)

-- Online: pergunta aos dois canais, responde uma vez só, ignora o próprio eco e tira quem não responde mais.
local function Written(text) for _, w in ipairs(frames) do if w.kind == "FontString" and w.label == text then return true end end end
Reset(); Tick(20); wipe(sent); From("Ana-Reino", "who", "GUILD"); From("Bia-Reino", "who", "GUILD"); Tick(4); Is(sent, "GUILD here 1.10.0", "GUILD packs contrato")
From("Ana-Reino", "who"); Tick(4); Is(sent, "GUILD here", "GUILD packs", "PARTY here", "PARTY packs"); Tick(20); From("Ana-Reino", "who", "GUILD"); Tick(4); assert(#sent == 6)
Reset(); Tick(0); From("Ana-Reino", "here x"); From("Ana-Reino", "here "); assert(#ns.Online() == 1); Is(played); Is(printed)
SlashCmdList.OLEGVERSO(""); local volume = OlegversoFrame.volume; assert(volume:GetValue() == 4 and Written("50%"))
Click(volume.less); assert(db.volume == 80 and Written("40%") and ns.status == "Volume em 40%."); volume:SetValue(0); assert(db.volume == 20 and Written("10%"))
Click(volume.less); assert(db.volume == 20); for _ = 1, 9 do Click(volume.more) end; assert(db.volume == 1000 and Written("100%")); volume:SetValue(4); assert(db.volume == 100)
Click(Named("Online")); Is(sent, "PARTY who", "GUILD who"); assert(OlegversoOnline.shown and Written("Procurando..."))
From("Eu Sobrenome", "who"); From("Eu Sobrenome", "who", "GUILD"); Tick(1); From("Bia-Reino", "here 1.1.1", "GUILD"); From("Bia-Reino", "here 1.1.1"); From("Ana-Reino", "here 1.1.2")
do -- Com o cursor no nome: o que a pessoa usa e, dos meus, o que ela não tem. Quem tem o addon antigo não diz.
  local lines, set, add = {}, GameTooltip.SetText, GameTooltip.AddLine
  GameTooltip.SetText = function(_, text) lines = { text } end; GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
  local function Hover(name) -- a linha de quem está online com esse nome
    for index, w in ipairs(frames) do if w.kind == "FontString" and w.label == name and frames[index + 2] and frames[index + 2].scripts.OnEnter then
      GameTooltip.owner = frames[index + 2]; GameTooltip.owner.scripts.OnEnter(GameTooltip.owner); return table.concat(lines, " | ") end end
    error(name)
  end
  assert(Hover("Ana"):find("anterior à 1.3.8", 1, true)); From("Ana-Reino", "packs memes contrato")
  assert(table.concat(lines, " | ") == "Ana | Usa: Contrato, memes") -- o balão aberto se atualiza
  From("Ana-Reino", "packs memes", "GUILD"); From("Ana-Reino", "here 1.1.2"); assert(Hover("Ana") == "Ana | Usa: memes | Não tem: Contrato")
  From("Ana-Reino", "packs"); assert(Hover("Ana") == "Ana | Nenhum pacote de áudios instalado. | Não tem: Contrato")
  From("Ana-Reino", "packs |cff"); From("Zeca-Reino", "packs memes"); assert(Hover("Ana"):find("Nenhum") and #ns.Online() == 3) -- lixo, e quem não respondeu antes
  assert(Hover("Você") == "Você | Usa: Contrato"); Is(played); Is(printed)
  GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.owner = set, add, nil
end
Tick(4); assert(#sent == 2 and Written("3 pessoas com o addon ligado") and Written("1.1.2"))
local list = ns.Online(); assert(#list == 3 and list[1].name == "Você" and list[2].name == "Ana" and list[3].version == "1.1.1")
Tick(25); OlegversoOnline.scripts.OnUpdate(OlegversoOnline, 31); assert(#sent == 4); From("Bia-Reino", "here 1.1.1"); Tick(5)
assert(#ns.Online() == 2 and Written("2 pessoas com o addon ligado")) -- a Ana saiu
Tick(25); locked = true; OlegversoOnline.scripts.OnUpdate(OlegversoOnline, 31); Tick(5); assert(#ns.Online() == 2 and Written("O jogo bloqueou a consulta agora.")); locked = false
channel, inGuild = nil, false; OlegversoOnline.scripts.OnUpdate(OlegversoOnline, 31); Tick(5); assert(#ns.Online() == 1 and Written("Você está sem grupo e sem guilda.")); channel, inGuild = "PARTY", true
for i = 1, 15 do From("P" .. i .. "-Reino", "here 1.1.1") end; assert(#ns.Online() == 16)
Click(Named("Online")); assert(not OlegversoOnline.shown); Click(Named("Online")); assert(OlegversoOnline.shown)
SlashCmdList.OLEGVERSO(""); assert(not OlegversoFrame.shown and not OlegversoOnline.shown) -- fechar a principal fecha a de quem está online
do -- a resposta do Online também mostra que saiu uma versão nova
  local newest = db.newest; db.newest = {}; From("Ana-Reino", "here 1.11.0"); assert(OlegversoFrame.footer.text.label:find("Atualize: Olegverso 1.11.0", 1, true))
  db.newest = newest; ns.OnStatus()
end
 Tick(60)

-- Soundpad: volta ao entrar no jogo, mostra os favoritos, cabe em qualquer formato e segue o mouse na opacidade.
wipe(db.slots); Reset(); assert(not ns.pad); db.padShown = true; Event("PLAYER_LOGIN"); local pad = ns.pad
assert(pad.shown and not pad.buttons[1].shown)
db.slots[2], db.slots[5], db.slots[7] = A, B, "outra/x"; ns.ShowPad(true)
assert(pad.buttons[1].sound.ref == A and pad.buttons[2].sound.ref == B and pad.buttons[2].shown and not pad.buttons[3].shown)
Reset(); Click(pad.buttons[2]); Is(sent, "PARTY " .. B); pad.scripts.OnUpdate(pad, 0.01); assert(pad.buttons[2].lit and not pad.buttons[1].lit)
assert(pad.stop.shown); Olegverso.StopAll(); pad.scripts.OnUpdate(pad, 0.01); assert(not pad.stop.shown); -- o Parar só aparece com algo tocando
 Reset(); Olegverso.PlaySlot(3); Is(sent); Is(printed, "favorito 3")

-- A busca do soundpad acha qualquer áudio pelo nome e pelo grupo, com os favoritos na frente. Vazia, mostra só os favoritos.
do
  local function Find(text) pad.search:SetText(text); pad.search.scripts.OnTextChanged(pad.search) end
  local function Shown() local n = 0; for _, button in ipairs(pad.buttons) do if button.shown then n = n + 1 end end; return n end
  pad:SetSize(900, 900); db.slots[9] = ns.list[#ns.list].ref
  Find("e"); assert(pad.buttons[1].slot and #pad.buttons == ns.SLOTS and Shown() == ns.SLOTS)
  Find("CÉREBRO"); local found = pad.buttons[1]; assert(Shown() == 1 and not found.slot and found.note.label == "" and found.sound.title:find("érebro"))
  Reset(); Click(found); Is(sent, "cerebro"); Olegverso.StopAll()
  Click(found, "RightButton"); assert(menus.context.items.Favorito)
  local group = ns.list[3].group
  Find(group); assert(pad.buttons[1].sound.group == group)
  Find("nada disso"); assert(Shown() == 0 and Written("Nenhum áudio com esse nome."))
  pad.search.scripts.OnEscapePressed(pad.search); pad.search.scripts.OnTextChanged(pad.search); assert(Shown() == 3 and pad.buttons[1].slot == 2)
  for _, w in ipairs({ 236, 340, 900 }) do -- a busca não passa por cima dos botões ao lado
    pad:SetSize(w, 200); pad.stop:Hide(); pad.Refresh(); assert(pad.search.x + pad.search.w <= pad.gear.x and pad.gear.x + pad.gear.w <= pad.dock.x)
    ns.PlayLocal(A); pad.scripts.OnUpdate(pad, 0.01); assert(pad.stop.shown and pad.search.w >= 70 and pad.search.x + pad.search.w <= pad.stop.x); Olegverso.StopAll(); pad.scripts.OnUpdate(pad, 0.01)
  end
  db.slots[9] = nil; pad:SetSize(340, 200); pad.Refresh()
end

-- Definir tecla pelo soundpad: nova, troca, em uso (pergunta antes), Esc, botão do mouse, combate e tirar. Com a janela fechada, o recado vai ao chat.
db.slots[3] = A; pad.Refresh() -- os botões 1, 2 e 3 são as vagas 2, 3 e 5
local function Slot(n) for _, button in ipairs(pad.buttons) do if button.shown and button.slot == n then return button end end end
local function Capture(n)
  Click(Slot(n), "RightButton"); menus.context.items["Definir tecla"].pick()
  for i = #frames, 1, -1 do if frames[i].scripts.OnKeyDown then return frames[i] end end
end
assert(not OlegversoFrame.shown); Reset()
local cap = Capture(3); assert(cap.shown and cap.text.label:find("Babuíno"))
cap.scripts.OnKeyDown(cap, "LALT"); assert(cap.shown); alt = true; cap.scripts.OnKeyDown(cap, "1")
assert(not cap.shown and keymap["ALT-1"] == "OLEGVERSO_SLOT_3" and saved == 1 and Slot(3).note.label == "ALT-1"); Is(printed, "Tecla de Babuíno: ALT-1")
Capture(3).scripts.OnKeyDown(cap, "3"); assert(not keymap["ALT-1"] and keymap["ALT-3"] == "OLEGVERSO_SLOT_3")
Capture(3).scripts.OnKeyDown(cap, "2"); assert(keymap["ALT-2"] == "JUMP" and keymap["ALT-3"]) -- só troca se confirmar
assert(popup[3] == "nome de JUMP"); popup[1].OnAccept(nil, popup[4]); assert(keymap["ALT-2"] == "OLEGVERSO_SLOT_3" and not keymap["ALT-3"])
alt = false; Capture(2).scripts.OnKeyDown(cap, "ESCAPE"); assert(not cap.shown and not GetBindingKey("OLEGVERSO_SLOT_2") and Slot(2).note.label == "")
Capture(2).scripts.OnMouseDown(cap, "LeftButton"); assert(not cap.shown and not GetBindingKey("OLEGVERSO_SLOT_2"))
Capture(2).scripts.OnMouseDown(cap, "Button4"); assert(keymap.BUTTON4 == "OLEGVERSO_SLOT_2")
Capture(2); combat = true; cap.scripts.OnEvent(cap); assert(not cap.shown); Capture(2); assert(not cap.shown and ns.status:find("combate")); combat = false
Click(Slot(2), "RightButton"); menus.context.items["Tirar a tecla"].pick(); assert(not keymap.BUTTON4 and Slot(2).note.label == "")
Click(Slot(3), "RightButton"); menus.context.items["Tirar dos favoritos"].pick(); assert(not db.slots[3] and not keymap["ALT-2"] and not Slot(3)) -- a tecla sai junto

-- O texto fica no meio do botão; só desce se houver tecla em cima.
pad:SetSize(210, 200); keymap["ALT-9"] = "OLEGVERSO_SLOT_5"; pad.Refresh()
local function Middle(button) return -button.text.y + button.text.h / 2 - button.h / 2 end
assert(Slot(2).h >= 36 and Middle(Slot(2)) == 0 and not Slot(2).note.shown); assert(Middle(Slot(5)) == 6 and Slot(5).note.shown); keymap["ALT-9"] = nil

-- O mesmo seletor no soundpad: um acompanha o outro.
popup = nil; Click(pad.targets.GUILD); assert(popup and pad.targets.GROUP.lit); popup[1].OnAccept(nil, popup[4])
assert(db.target == "GUILD" and pad.targets.GUILD.lit and not pad.targets.GROUP.lit and OlegversoFrame.targets.GUILD.lit)
popup = nil; Click(pad.targets.SELF); assert(not popup and db.target == "SELF" and OlegversoFrame.targets.SELF.lit)
Click(OlegversoFrame.targets.GROUP); popup[1].OnAccept(nil, popup[4]); assert(pad.targets.GROUP.lit)

-- Formatos: ninguém fora da janela nem por cima do outro; o que não cabe aparece ao rolar.
for _, count in ipairs({ 1, 3, 10, ns.SLOTS }) do
  wipe(db.slots); for slot = 1, count do db.slots[slot] = A end; pad.Refresh()
  for _, size in ipairs({ { 210, 144 }, { 210, 900 }, { 1200, 144 }, { 340, 200 }, { 900, 900 } }) do
    pad:SetSize(size[1], size[2])
    local seen = {}
    for offset = 0, count do
      pad.scripts.OnMouseWheel(pad, offset == 0 and 999 or -1)
      local shown = {}
      for i, button in ipairs(pad.buttons) do if button.shown then shown[#shown + 1] = button; seen[i] = true end end
      for i, one in ipairs(shown) do
        assert(one.w >= 60 and one.h >= 14 and one.x >= 0 and one.x + one.w <= size[1] and -one.y >= 54 and -one.y + one.h <= size[2] - 7.9, count .. " " .. size[1])
        for j = 1, i - 1 do
          local two = shown[j]
          assert(two.x + two.w <= one.x + 0.01 or one.x + one.w <= two.x + 0.01 or two.y - two.h >= one.y - 0.01 or one.y - one.h >= two.y - 0.01)
        end
      end
    end
    assert(#seen == count, #seen .. " de " .. count)
  end
end
pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 0.4); over = true; pad.scripts.OnUpdate(pad, 0.1); assert(pad.alpha > 0.4 and pad.alpha < 1)
pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 1); over = false; pad.grip.scripts.OnMouseDown(pad.grip); pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 1)
pad.grip.scripts.OnMouseUp(pad.grip); assert(db.padAt.w == 900 and db.padAt.x == 100); pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 0.4)
db.padHover, over = false, true; db.padAlpha = 70; pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 0.7)
-- De 0% a 100%. Em 0% o mouse sempre mostra: sem isso, o soundpad sumiria de vez e ainda pegaria os cliques.
db.padAlpha, over = 0, false; pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 0); over = true; pad.scripts.OnUpdate(pad, 9); assert(pad.alpha == 1)
local opacity; for _, menu in ipairs(menus) do local root = Widget("Menu"); menu.build(menu.button, root); if root.items["0%"] then assert(not opacity and root.items["100%"]); opacity = root.items["0%"] end end
db.padAlpha = 70; opacity.pick(); assert(db.padAlpha == 0); db.padAlpha = 70
-- A engrenagem abre as configurações na parte do soundpad, sem fechá-lo.
OlegversoFrame:Hide(); view.scroll = 0; Click(pad.gear); assert(pad.shown and OlegversoFrame.shown and configTab.lit and view.scroll > 0)
Click(configTab); assert(view.scroll == 0); OlegversoFrame:Hide()
-- Um botão troca a janela pelo soundpad, e o outro faz o contrário. Só o que estava aberto volta ao entrar.
Click(pad.dock); assert(not pad.shown and not db.padShown and OlegversoFrame.shown)
Event("PLAYER_LOGIN"); assert(not pad.shown)
Click(OlegversoFrame.popout); assert(pad.shown and db.padShown and not OlegversoFrame.shown)

-- Novidades: a versão é a do .toc; quem instala agora não vê, quem atualiza vê até fechar uma vez.
local toc = io.open("Olegverso.toc"):read("*a"); assert(toc:match("## Version: (%S+)") == ns.NEWS.version, "News.lua está com outra versão")
for file in toc:gmatch("[%w%-%.\\]+%.lua") do assert(io.open((file:gsub("\\", "/"))), file) end
assert(not OlegversoNews)
local old = OlegversoDB; OlegversoDB = nil; Event("ADDON_LOADED", "Olegverso"); assert(OlegversoDB.seenNews == ns.NEWS.version)
OlegversoDB = old; Event("ADDON_LOADED", "Olegverso"); assert(ns.db == db)
do -- Áudios novos de um pacote: recém-instalado não abre as notas; atualizado abre, e cada um toca só para mim.
  version.Olegverso_nov = "1.0.0"
  Olegverso.RegisterPack("nov", "Nov", "Interface\\AddOns\\Olegverso_nov\\Sounds\\", { { "velho", "Ana", "Velho", 2 }, { "novo", "Ana", "Novo", 2, true } })
  Event("PLAYER_LOGIN"); Tick(10); assert(not OlegversoNews and db.seenPacks.nov == "1.0.0")
  version.Olegverso_nov = "1.0.1"; Event("PLAYER_LOGIN"); Tick(10); assert(OlegversoNews.shown and db.seenPacks.nov == "1.0.0")
  assert(Written("Áudios novos: Nov 1.0.1") and Written("Ana - Novo") and not Written("Ana - Velho"))
  local play; for _, w in ipairs(frames) do if w.ref == "nov/novo" then play = w end end
  local function Draw() OlegversoNews.scripts.OnUpdate(OlegversoNews, 0.01) end
  Reset(); Click(play); Is(played, "novo.ogg"); assert(#sent == 0); Draw(); assert(play.lit)
  Click(play); Draw(); assert(not play.lit and #sent == 0 and #played == 1)
  OlegversoNews:Hide(); assert(db.seenPacks.nov == "1.0.1"); Event("PLAYER_LOGIN"); Tick(10); assert(not OlegversoNews.shown)
  for _, id in ipairs({ "novo", "velho" }) do ns.sounds["nov/" .. id] = nil; ns.list[#ns.list] = nil end
  ns.packs[#ns.packs] = nil; db.seenPacks.nov = nil
end
db.seenNews = nil; Event("PLAYER_LOGIN"); Tick(10); assert(OlegversoNews.shown and Written(ns.NEWS[1][1])); assert(db.seenNews == nil)
OlegversoNews:Hide(); assert(db.seenNews == ns.NEWS.version); Event("PLAYER_LOGIN"); Tick(10); assert(not OlegversoNews.shown)
SlashCmdList.OLEGVERSO("novidades"); assert(OlegversoNews.shown); OlegversoNews:Hide()
do -- O botão das notas, entre o soundpad e o fechar, abre e fecha. Fechar a principal fecha as notas também.
  local notes = OlegversoFrame.notes; assert(notes.x >= OlegversoFrame.popout.x + 30 and notes.x + 30 <= OlegversoFrame.close.x and configTab.x + configTab.w <= OlegversoFrame.popout.x)
  OlegversoFrame:Show(); Click(notes); assert(OlegversoNews.shown); Click(notes); assert(not OlegversoNews.shown)
  Click(notes); OlegversoFrame:Hide(); assert(not OlegversoNews.shown)
end

-- Bindings.xml cobre todos os atalhos, e cada um tem nome na tela do jogo.
local xml = io.open("Bindings.xml"):read("*a")
for name in xml:gmatch('name="([^"]+)"') do assert(_G["BINDING_NAME_" .. name], name) end
for slot = 1, ns.SLOTS do assert(xml:find("PlaySlot(" .. slot .. ")", 1, true)) end
-- Dois pacotes: a coluna separa um do outro, junta a mesma pessoa em "todos", guarda a escolha e aceita ícone.
local total = #ns.list
Olegverso.RegisterPack("outro", "Óutro", "Interface\\AddOns\\Olegverso_outro\\Sounds\\", {
  { "boba-nova", "Boba", "Nova", 1 }, { "zeca-um", "Zeca", "Um", 1 }, { "solto", "Outros", "Solto", 1 } }, true)
local function Reopen() -- como entrar no jogo de novo
  for i = #frames, 1, -1 do frames[i] = nil end
  assert(loadfile("Window.lua"))("Olegverso", ns); SlashCmdList.OLEGVERSO(""); return OlegversoFrame.rail.buttons
end
local function Ref() local count, one = Pads(); return count, one and one.sound.ref end
db.person, db.packId = nil, "sumiu"
local rail = Reopen(); assert(rail[1].ring.shown and rail[1].layers.shown and rail[2].text.label == "C" and rail[3].text.label == "Ó" and not rail[4].shown)
assert(Named("Todos", true).note.label == tostring(total + 3) and Named("Boba", true).note.label == "7")
Click(rail[3]); assert(rail[3].ring.shown and not rail[1].ring.shown and db.packId == "outro" and Named("Todos", true).note.label == "3" and Pads() == 3)
Search("cerebro"); assert(Pads() == 0 and Written("Nenhum áudio com esse nome neste pacote.")); Search("")
Click(Named("Zeca", true)); assert(select(2, Ref()) == "outro/zeca-um" and Pads() == 1)
rail = Reopen(); assert(rail[3].ring.shown and Named("Zeca", true).lit and Pads() == 1) -- a escolha voltou
Click(rail[2]); assert(db.person == nil and Named("Todos", true).note.label == tostring(total))
bars = {}; for _, w in ipairs(frames) do if w.kind == "Slider" then bars[#bars + 1] = w end end
bars[1]:SetValue(99); Click(Named("Zoé", true)); SlashCmdList.OLEGVERSO(""); SlashCmdList.OLEGVERSO(""); assert(Named("Zoé", true).lit) -- a escolhida fica à vista
for _, pad in ipairs(frames) do if pad.sound and pad.shown then assert(pad.x + pad.w <= bars[2].x and pad.text.x + pad.text.w <= pad.w) end end
-- Ícone: escolhe na grade, fica salvo e pode ser tirado.
GetMacroIcons = function(list) for id = 1, 100 do list[#list + 1] = id end end
Click(rail[3], "RightButton"); assert(not menus.context.items["Tirar o ícone"]); menus.context.items["Escolher ícone"].pick()
assert(OlegversoIcons.shown and OlegversoIcons.title.label == "Ícone: Óutro" and OlegversoIcons.cells[1].icon == "INV_Misc_Horn_01")
OlegversoIcons.bar:SetValue(99); local last; for _, cell in ipairs(OlegversoIcons.cells) do if cell.shown then last = cell end end; assert(last.icon == 100)
Click(last); assert(db.packIcons.outro == 100 and not OlegversoIcons.shown and rail[3].icon.shown and rail[3].text.label == "" and not rail[3].ring.shown)
rail = Reopen(); assert(rail[3].icon.shown); Click(rail[3], "RightButton"); menus.context.items["Tirar o ícone"].pick(); assert(not rail[3].icon.shown and rail[3].text.label == "Ó")
-- Renomear um pacote: só na tela. O que fica salvo e as versões usam o id e o nome do pacote.
do
  local text; local field = { SetText = function(_, value) text = value end, GetText = function() return text end, HighlightText = function() end }
  Dialog = { editBox = field, Hide = function(self) self.hidden = true end }; field.GetParent = function() return Dialog end
  local tip; GameTooltip.SetText = function(_, value) tip = value end
  Click(rail[1], "RightButton"); assert(not menus.context.items.Renomear and menus.context.items["Escolher ícone"])
  Click(rail[3], "RightButton"); assert(not menus.context.items["Voltar ao nome original"])
  menus.context.items.Renomear.pick(); assert(popup[2] == "Óutro" and text == "Óutro")
  text = " |Raid  "; popup[1].OnAccept(Dialog, popup[4]); rail[3].scripts.OnEnter(rail[3]); assert(db.packNames.outro == "Raid" and tip == "Raid" and rail[3].text.label == "R")
  Click(rail[3]); assert(db.packId == "outro" and Pads() == 3)
  rail = Reopen(); assert(rail[3].text.label == "R" and rail[3].ring.shown) -- continua ao voltar
  Click(rail[3], "RightButton"); menus.context.items.Renomear.pick(); text = "Zum"; popup[1].EditBoxOnEnterPressed(field, popup[4]); assert(Dialog.hidden and db.packNames.outro == "Zum")
  Click(rail[3], "RightButton"); menus.context.items["Voltar ao nome original"].pick(); assert(next(db.packNames) == nil and rail[3].text.label == "Ó")
end
-- Arrastar muda a ordem na hora, salva ao soltar ou fechar, e "Todos os pacotes" não sai de cima.
do
  Olegverso.RegisterPack("terceiro", "Três", "Interface\\AddOns\\Olegverso_terceiro\\Sounds\\", { { "tres", "Outros", "Tres", 1 } }, true)
  rail = Reopen()
  local function Order() local s = ""; for i = 1, 4 do s = s .. (rail[i].pack.id or "*"):sub(1, 1) end; return s end
  local function Drag(from, y) rail[from].scripts.OnDragStart(rail[from]); cursor = { 0, 900 - y }; local f = OlegversoFrame.rail.scripts.OnUpdate; if f then f(OlegversoFrame.rail) end end
  assert(Order() == "*cot"); Drag(4, 50); assert(Order() == "*tco" and rail[2]:GetAlpha() < 1 and #db.packOrder == 0)
  rail[4].scripts.OnDragStop(rail[4]); assert(table.concat(db.packOrder, " ") == "terceiro contrato outro" and rail[2]:GetAlpha() == 1 and not OlegversoFrame.rail.scripts.OnUpdate)
  Drag(1, 100); assert(Order() == "*tco"); Drag(2, -500); assert(Order() == "*tco"); Drag(2, 9999); assert(Order() == "*cot")
  OlegversoFrame.rail.scripts.OnHide(OlegversoFrame.rail); assert(db.packOrder[3] == "terceiro") -- fechou no meio
  Click(rail[4]); assert(db.packId == "terceiro" and rail[4].ring.shown); db.packOrder = { "terceiro", "sumiu", "outro" }
  rail = Reopen(); assert(Order() == "*toc" and rail[2].ring.shown) -- o que não está na ordem salva vai para o fim
end
-- Idiomas: cada um tem todas as frases do código, com os mesmos campos na mesma ordem, e nenhuma sobrando; e o addon abre inteiro.
do
  local keys, count = {}, 0
  for _, file in ipairs({ "Core", "Vitals", "Fight", "News", "Window" }) do
    for key in io.open(file .. ".lua"):read("*a"):gmatch('L(%b[])') do
      if key:sub(2, 2) == '"' then key = loadstring("return " .. key:sub(2, -2))(); if not keys[key] then keys[key], count = true, count + 1 end end
    end
  end
  assert(count > 190, count)
  local function Fields(text) local list = {}; for field in text:gsub("%%%%", ""):gmatch("%%[sd]") do list[#list + 1] = field end; return table.concat(list) end
  for _, name in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ruRU", "zhCN", "zhTW" }) do
    locale = name
    assert(toc:find("## Notes-" .. name .. ": ", 1, true) or name == "enUS", name)
    local own = { L = {} }
    for _, file in ipairs(name == "esMX" and { "esES", "esMX" } or { name }) do
      local env = setmetatable({ setmetatable = function(t) return t end }, { __index = _G }) -- sem a volta para o português
      setfenv(assert(loadfile("Locales/" .. file .. ".lua")), env)("Olegverso", own)
    end
    for key in pairs(keys) do assert(own.L[key], name .. " sem: " .. key); assert(Fields(key) == Fields(own.L[key]), name .. ": " .. own.L[key]) end
    for key in pairs(own.L) do assert(keys[key], name .. " sobrando: " .. key) end

    local other = {}
    for i = #frames, 1, -1 do frames[i] = nil end
    wipe(menus); OlegversoOnline, OlegversoNews, OlegversoIcons = nil, nil, nil
    LoadLocales(other)
    for _, file in ipairs({ "Core", "Vitals", "Fight", "Art", "News", "Window" }) do assert(loadfile(file .. ".lua"))("Olegverso", other) end
    assert(loadfile("../Olegverso_contrato/Pack.lua"))()
    Olegverso.RegisterPack("outro", "Outro", "Interface\\AddOns\\Olegverso_outro\\Sounds\\", { { "solto", "Outros", "Solto", 1 } }) -- sem o arquivo baixo
    OlegversoDB = { slots = { A } }
    frames[1].scripts.OnEvent(frames[1], "ADDON_LOADED", "Olegverso")
    SlashCmdList.OLEGVERSO(""); SlashCmdList.OLEGVERSO("novidades"); SlashCmdList.OLEGVERSO("teste"); other.ShowPad(true)
    Click(OlegversoFrame.rail.buttons[2], "RightButton"); Click(Named(other.L["Online"])); Tick(6)
    other.Receive("Olegverso2", A, "PARTY", "Ana-Reino"); OlegversoFrame.scripts.OnUpdate(OlegversoFrame, 1); Olegverso.StopAll(); Tick(20)
    other.Send(A, "GROUP"); other.Send(B, "GROUP"); other.SetVolume(200); Olegverso.PlaySlot(4); Olegverso.StopAll()
    OlegversoFrame.ShowConfig(true)
    for _, menu in ipairs({ unpack(menus) }) do menu.build(menu.button, Widget("Menu")) end
    for _, w in ipairs({ unpack(frames) }) do if w.shown and w.scripts.OnEnter then w.scripts.OnEnter(w) end end
    if Measure then Measure(name, frames) end
  end
end
print_("ok: " .. total .. " sons")

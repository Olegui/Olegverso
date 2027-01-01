-- Lógica do Olegverso: pacotes de áudio, envio para o grupo ou a guilda e sons automáticos.
-- O áudio não viaja pelo jogo: só vai o nome do som, e cada um toca o arquivo que tem.
local ADDON_NAME, ns = ...
local L = ns.L

local PREFIX = "Olegverso" -- versões e Online: todas as versões do addon se entendem aqui
local SOUND_PREFIX = "Olegverso2" -- sons e Parar: até a 1.1.3 iam no outro, sem as regras do top e do healer, e são ignorados
local WHO, HERE = "who", "here " -- "quem está com o addon ligado?" e a resposta, com a versão
local STOP = "stop" -- aviso para parar; sem barra, nunca se confunde com um som
local LATENCY = 0.5 -- folga (s) para a rede não derrubar quem respeitou o intervalo
local ECHO = 10 -- por quanto tempo (s) um envio meu pode voltar do servidor
local GROUP_CHANNELS = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

ns.SLOTS = 40 -- favoritos; cada um tem um atalho no Bindings.xml
-- Dez passos, que a tela mostra de 10% a 100%. Aqui o 100 é o áudio como está no pacote, no meio da barra.
ns.VOLUMES = { 20, 40, 60, 80, 100, 150, 200, 300, 500, 1000 }
-- O jogo não muda o volume de um som, mas o mesmo arquivo tocado várias vezes junto se soma. Abaixo de 100, o arquivo é o "_baixo" do pacote.
local QUIET_COPIES = { [20] = 1, [40] = 3, [60] = 6, [80] = 10 }
local COPIES = { [150] = 2, [200] = 4, [300] = 8, [500] = 16, [1000] = 46 }
ns.TRIGGERS = {
  { key = "dead", event = "PLAYER_DEAD", label = L["Quando eu morrer"] },
  { key = "level", event = "PLAYER_LEVEL_UP", label = L["Quando eu subir de nível"] },
  { key = "combat", event = "PLAYER_REGEN_DISABLED", label = L["Quando eu entrar em combate"] },
  { key = "invite", event = "PARTY_INVITE_REQUEST", label = L["Quando me convidarem para um grupo"] },
  { key = "mana", label = L["Quando a mana ficar baixa"], healer = true },
  { key = "health", label = L["Quando a vida cair a 35%"] },
  { key = "topDamage", label = L["Quando eu for o top de dano"], fight = true },
  { key = "topHeal", label = L["Quando eu for o top de cura"], fight = true },
}

ns.sounds = {} -- "pacote/som" -> som
ns.list = {} -- os mesmos sons, na ordem dos pacotes
ns.packs = {} -- { id, name, count }, na mesma ordem
-- ns.current: o som que toca agora, para a janela: { ref, from (nil = eu), ends, file }
ns.heard = {} -- quem já tocou algo nesta sessão, para poder silenciar

local db
local layers = {} -- as outras cópias do som que toca agora
local handle, playingFrom -- o som que toca agora e quem mandou (nil = eu); é sempre um só
local sentUntil = {} -- "GROUP"/"GUILD" -> hora em que termina o último som que mandei para lá
local nextSend = 0
local lastFrom = {}
local sentAt = {} -- som -> hora do meu último envio
local names = { [ADDON_NAME] = ADDON_NAME } -- pasta do addon e dos pacotes -> nome na tela
local replies = {} -- pasta e destino -> resposta de versão que ainda vai sair

-- O jogo esconde alguns valores dos addons; comparar um deles dá erro.
function ns.NotSecret(value)
  if issecretvalue and issecretvalue(value) then return nil end
  return value
end
local NotSecret = ns.NotSecret

local function Status(text)
  ns.status = text
  if ns.OnStatus then ns.OnStatus() end
end

-- Só aparece no chat de quem lê: nada é escrito no chat do grupo ou da guilda.
local function Chat(text) print("|cffffd100Olegverso|r " .. text) end
ns.Chat = Chat

Olegverso = {}

-- Chamado pelo Pack.lua de cada pacote. sounds = { { id, grupo, título, segundos, novo }, ... }; novo: entrou nesta versão
-- do pacote; quiet: tem os arquivos "_baixo".
function Olegverso.RegisterPack(packId, packName, path, sounds, quiet)
  local folder, new = path:match("AddOns\\([^\\]+)"), {}
  names[folder] = packName
  ns.packs[#ns.packs + 1] = { id = packId, name = packName, count = #sounds, folder = folder, new = new }
  for _, row in ipairs(sounds) do
    local sound = {
      ref = packId .. "/" .. row[1], id = row[1], packId = packId, pack = packName,
      group = row[2], title = row[3], seconds = row[4], file = path .. row[1] .. ".ogg", quiet = quiet,
      search = ns.Fold(row[2] .. " " .. row[3]), -- o nome na tela: o id não muda quando o áudio é renomeado
    }
    ns.sounds[sound.ref] = sound
    ns.list[#ns.list + 1] = sound
    if row[5] then new[#new + 1] = sound end
  end
end

-- Fora da janela, o jogo corta o áudio e não retoma na volta. Por isso o som em segundo plano fica ligado enquanto
-- um áudio toca. db.background guarda a escolha do jogador, para desfazer mesmo se o jogo fechar no meio.
local BACKGROUND = "Sound_EnableSoundWhenGameIsInBG"
local function KeepInBackground()
  if C_CVar.GetCVar(BACKGROUND) ~= "0" then return end
  db.background = "0"
  C_CVar.SetCVar(BACKGROUND, "1")
end

local function RestoreBackground()
  if not db.background then return end
  C_CVar.SetCVar(BACKGROUND, db.background)
  db.background = nil
end

local function StopLocal()
  RestoreBackground()
  if handle then StopSound(handle) end
  for _, layer in ipairs(layers) do StopSound(layer) end
  wipe(layers)
  handle, playingFrom, ns.current = nil, nil, nil
end

function ns.Percent()
  for index, volume in ipairs(ns.VOLUMES) do
    if volume == db.volume then return index * 10 .. "%" end
  end
end

-- Um volume salvo que saiu da lista volta ao normal.
function ns.FixVolume()
  if not ns.Percent() then db.volume = 100 end
end

-- O arquivo e quantas cópias tocar. Acima de 100, só compensam um volume geral baixo: com ele alto, estourariam o som e o ouvido.
local function Mix(sound)
  if db.volume < 100 then
    if not sound.quiet then return sound.file, 1 end
    return (sound.file:gsub("%.ogg$", "_baixo.ogg")), QUIET_COPIES[db.volume]
  end
  local master = tonumber(C_CVar.GetCVar("Sound_MasterVolume")) or 1
  return sound.file, math.min(COPIES[db.volume] or 1, math.floor(6 / math.max(master, 0.05) - 3.5))
end

-- O jogo não muda o volume de um som que já toca. Abaixar dá, parando cópias; aumentar ou trocar de arquivo fica para o próximo.
function ns.SetVolume(volume)
  db.volume = volume
  for _, sound in ipairs(ns.list) do
    if volume < 100 and not sound.quiet then return Status(L["Atualize o pacote %s para o volume valer nele."]:format(sound.pack)) end
  end
  local current, later = ns.current, false
  if current and current.ends > GetTime() then
    local file, copies = Mix(ns.sounds[current.ref])
    if file ~= current.file then
      later = true
      copies = volume < 100 and 1 or #layers + 1 -- do normal para o baixo: fica o mais perto que dá
    end
    while #layers + 1 > copies do StopSound(table.remove(layers)) end
    later = later or #layers + 1 < copies
  end
  Status((later and L["Volume em %s. Vale a partir do próximo áudio."] or L["Volume em %s."]):format(ns.Percent()))
end

-- Um som novo corta o anterior. from: quem mandou, se não fui eu.
function ns.PlayLocal(ref, from)
  local sound = ns.sounds[ref]
  if not sound then return false end
  local file, copies = Mix(sound)
  StopLocal() -- antes da primeira cópia: uma pausa entre elas soaria como eco
  if db.playAway then KeepInBackground() end -- antes de tocar: fora da tela, o jogo não toca com ele desligado
  local ok, new = PlaySoundFile(file, "Master")
  if ok then
    local extra = {}
    for _ = 2, copies do
      local played, layer = PlaySoundFile(file, "Master")
      if played then extra[#extra + 1] = layer end
    end
    handle, playingFrom, layers = new, from, extra
    ns.current = { ref = ref, from = from, ends = GetTime() + sound.seconds, file = file }
    KeepInBackground() -- sem db.playAway, só depois: um áudio que chega com o jogo fora da tela segue a escolha do jogador
    C_Timer.After(sound.seconds + 0.5, function() if handle == new then RestoreBackground() end end)
    if from then ns.OnReceive() end
  else
    RestoreBackground()
    Status(L["O jogo não tocou o áudio. Reinicie o jogo se o pacote for novo, ou confira o volume."])
  end
  return ok
end

-- Um som automático não corta o de outra pessoa: espera acabar. Se vários esperarem, só o último toca.
local pending
function ns.WhenFree(play)
  local current = ns.current
  local left = current and current.from and current.ends - GetTime() or 0
  if left <= 0 then
    pending = nil
    return play()
  end
  pending = play
  C_Timer.After(left, function()
    if pending == play then ns.WhenFree(play) end -- pode ter chegado outro no meio
  end)
end

-- Toca um depois do outro, só aqui ou também para target. Para no meio se alguém parar o som ou tocar outro.
function ns.PlayQueue(refs, target, index)
  index = index or 1
  local ref = refs[index]
  if not ref then return end
  local before = handle
  local send = target and nextSend <= GetTime()
  if send then ns.Send(ref, target) else ns.PlayLocal(ref) end
  if not handle or handle == before then return ns.PlayQueue(refs, target, index + 1) end -- este não tocou
  local mine, seconds = handle, ns.sounds[ref].seconds
  C_Timer.After(send and math.max(seconds, db.gap) or seconds, function()
    if handle == mine then ns.PlayQueue(refs, target, index + 1) end
  end)
end

local function Channel(target)
  if target == "GUILD" then return IsInGuild() and "GUILD" or nil end
  if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
  if IsInRaid() then return "RAID" end
  if IsInGroup() then return "PARTY" end
end

-- Só os sons (pacote/som) têm barra.
local function PrefixOf(text)
  return (text == STOP or text:find("/", 1, true)) and SOUND_PREFIX or PREFIX
end

-- Avisa os outros. Devolve se o aviso saiu. Tenta sempre: quem sabe se o jogo bloqueou é a resposta do envio,
-- e InChatMessagingLockdown fala do chat, não dos avisos entre addons.
local function Notify(text, channel)
  sentAt[text] = GetTime()
  local result = C_ChatInfo.SendAddonMessage(PrefixOf(text), text, channel)
  return result == true or result == 0 -- 0 = Enum.SendAddonMessageResult.Success
end

-- Para só aqui: quem recebeu não quer ouvir, mas os outros continuam ouvindo.
function ns.StopHere()
  pending = nil
  StopLocal()
  Status(L["Você parou o som, só para você."])
end

-- Para tudo aqui e, nos outros, só o que eu mandei e ainda estaria tocando.
function Olegverso.StopAll()
  pending = nil
  StopLocal()
  for target, ends in pairs(sentUntil) do
    local channel = ends > GetTime() and Channel(target)
    if channel then
      Status(Notify(STOP, channel) and L["Você parou o som, aqui e para quem recebeu."]
        or L["O jogo bloqueou o aviso agora: quem recebeu ouve o som até o fim."])
    end
  end
  wipe(sentUntil)
end

-- Toca aqui e, se der, para os outros. target: "GROUP", "GUILD" ou "SELF"; sem ele, o escolhido na janela.
function ns.Send(ref, target)
  local sound = ns.sounds[ref]
  if not sound then return end
  target = target or db.target
  if target == "SELF" then
    if ns.PlayLocal(ref) then Status(L["Só você ouviu %s."]:format(sound.title)) end
    return
  end
  local guild, channel = target == "GUILD", Channel(target)
  if not channel then
    if ns.PlayLocal(ref) then Status((guild and L["Sem guilda: só você ouviu %s."] or L["Sem grupo: só você ouviu %s."]):format(sound.title)) end
    return
  end
  local wait = nextSend - GetTime()
  if wait > 0 then
    Status(L["Espere %d s para mandar outro som."]:format(math.ceil(wait)))
    return
  end
  local sent = Notify(ref, channel)
  if sent then
    nextSend = GetTime() + db.gap
    sentUntil[target] = GetTime() + sound.seconds
    Chat((guild and L["Você enviou para a guilda: %s"] or L["Você enviou para o grupo: %s"]):format(sound.title))
  end
  if ns.PlayLocal(ref) then
    Status((not sent and L["O jogo bloqueou o envio agora: só você ouviu %s."]
      or guild and L["Você tocou %s para a guilda."] or L["Você tocou %s para o grupo."]):format(sound.title))
  end
end

function Olegverso.PlaySlot(slot)
  if db.slots[slot] then
    ns.Send(db.slots[slot])
  else
    Chat(L["O favorito %d está vazio. Clique com o botão direito em um áudio e marque Favorito."]:format(slot))
  end
end

-- Grupo e guilda devolvem o aviso a quem mandou. O nome completo não serve para reconhecer: no Forever
-- ele tem sobrenome, em formato diferente do UnitName. Basta o primeiro nome e um envio recente do som.
local function IsEcho(text, sender)
  return sentAt[text] and GetTime() - sentAt[text] < ECHO and sender:find((UnitName("player")), 1, true) == 1
end

local function FullName(name)
  return name:find("-", 1, true) and name or name .. "-" .. GetNormalizedRealmName()
end

-- Versões. O jogo não deixa o addon olhar a internet: a versão nova é descoberta por quem já a tem.
local function Number(version)
  local a, b, c = (version or ""):match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
  return a and a * 1e6 + b * 1e3 + c
end

local function Mine(folder) return C_AddOns.GetAddOnMetadata(folder, "Version") end
ns.Mine = Mine

-- Há notas a mostrar: o addon mudou de versão, ou um pacote mudou e trouxe áudios. Um pacote recém-instalado não conta.
local function Unseen()
  local unseen = db.seenNews ~= ns.NEWS.version
  for _, pack in ipairs(ns.packs) do
    local seen, mine = db.seenPacks[pack.id], Mine(pack.folder)
    if seen and seen ~= mine and #pack.new > 0 then unseen = true else db.seenPacks[pack.id] = mine end
  end
  return unseen
end

function ns.SawNews()
  db.seenNews = ns.NEWS.version
  for _, pack in ipairs(ns.packs) do db.seenPacks[pack.id] = Mine(pack.folder) end
end

-- O addon e os pacotes daqui: { { name, mine, newest }, ... }, o addon primeiro. newest: só se houver uma mais nova.
function ns.Versions()
  local list = {}
  for folder, name in pairs(names) do
    local mine, newest = Number(Mine(folder)), Number(db.newest[folder])
    if mine then
      if folder ~= ADDON_NAME then name = L["pacote %s"]:format(name) end -- há um pacote com o nome do addon
      list[#list + 1] = { name = name, mine = Mine(folder), newest = newest and newest > mine and db.newest[folder] or nil, first = folder == ADDON_NAME }
    end
  end
  table.sort(list, function(a, b)
    if a.first ~= b.first then return a.first end
    return a.name < b.name
  end)
  return list
end

function ns.Outdated()
  local list = {}
  for _, entry in ipairs(ns.Versions()) do
    if entry.newest then list[#list + 1] = entry end
  end
  return list
end

local function ChatOutdated()
  for _, entry in ipairs(ns.Outdated()) do
    Chat(L["Versão nova: %s %s (a sua é %s). Atualize pelo CurseForge ou pelo GitHub (github.com/Olegui)."]:format(entry.name, entry.newest, entry.mine))
  end
end

local function SayVersion(folder, target)
  local channel = Channel(target)
  if channel and Number(Mine(folder)) then Notify("version " .. folder .. " " .. Mine(folder), channel) end
end

local function SayVersions(target)
  SayVersion(ADDON_NAME, target)
  for folder in pairs(names) do
    if folder ~= ADDON_NAME then SayVersion(folder, target) end
  end
end

-- shortcut: acredita no número que os outros dizem; se alguém forjar um, conferir de quantas pessoas ele veio.
local function Newer(folder, version)
  local theirs = Number(version)
  if theirs <= Number(Mine(folder)) or theirs <= (Number(db.newest[folder]) or 0) then return end
  db.newest[folder] = version
  ChatOutdated()
  if ns.OnStatus then ns.OnStatus() end
end

local function ReceiveVersion(folder, version, target)
  local mine, theirs = names[folder] and Number(Mine(folder)), Number(version)
  if not mine or not theirs then return end
  local key = folder .. target
  if theirs < mine then
    if replies[key] then return end
    local reply = {}
    replies[key] = reply
    -- Espera ao acaso: basta um responder, e os outros desistem ao ouvir.
    C_Timer.After(1 + math.random() * 4, function()
      if replies[key] ~= reply then return end
      replies[key] = nil
      SayVersion(folder, target)
    end)
    return
  end
  replies[key] = nil
  Newer(folder, version)
end

-- Quem está com o addon ligado. Um pergunta e todos ouvem as respostas; quem acabou de responder não repete.
local REPLY_GAP, REPLY_DELAY, REPLY_WAIT = 15, 3, 5 -- segundos
local online, answered = {}, {} -- nome completo -> { version, at, packs }; "GROUP"/"GUILD" -> hora da última resposta

-- Os ids dos pacotes daqui. Vai à parte da versão: até a 1.3.7, o addon só entende o "here" com o número e mais nada.
local function MyPacks()
  local text = "packs"
  for _, pack in ipairs(ns.packs) do
    if pack.id:find("^[%w%-]+$") and #text + 1 + #pack.id <= 255 then text = text .. " " .. pack.id end -- 255: limite do jogo
  end
  return text
end

local function Answer(target)
  if answered[target] and GetTime() - answered[target] < REPLY_GAP then return end
  local delay = math.random() * REPLY_DELAY -- ao acaso, para a guilda não responder toda no mesmo instante
  answered[target] = GetTime() + delay
  C_Timer.After(delay, function()
    local channel = Channel(target)
    if channel then
      Notify(HERE .. Mine(ADDON_NAME), channel)
      Notify(MyPacks(), channel)
    end
  end)
end

-- Pergunta de novo. Devolve por que não deu, se for o caso; quem não responder sai da lista.
function ns.AskOnline()
  local group, guild = Channel("GROUP"), Channel("GUILD")
  local since = GetTime() - REPLY_GAP
  -- "or": um canal bloqueado não apaga quem já apareceu.
  if group and not Notify(WHO, group) or guild and not Notify(WHO, guild) then return L["O jogo bloqueou a consulta agora."] end
  C_Timer.After(REPLY_WAIT, function()
    for name, seen in pairs(online) do
      if seen.at < since then online[name] = nil end
    end
    if ns.OnOnline then ns.OnOnline(true) end
  end)
  if not group and not guild then return L["Você está sem grupo e sem guilda."] end
end

local function PackSet(text)
  local set = {}
  for id in text:gmatch("[%w%-]+") do set[id] = true end
  return set
end

-- { { name, version, packs }, ... }: eu primeiro, os outros por nome. packs: id -> true; nil se a pessoa não disse (addon até a 1.3.7).
function ns.Online()
  local list = {}
  for name, seen in pairs(online) do list[#list + 1] = { name = Ambiguate(name, "short"), version = seen.version, packs = seen.packs } end
  table.sort(list, function(a, b) return a.name < b.name end)
  tinsert(list, 1, { name = L["Você"], version = Mine(ADDON_NAME), packs = PackSet(MyPacks():sub(7)) })
  return list
end

-- Aviso de outro jogador: nada nele é confiável além de escolher um som que já temos.
function ns.Receive(prefix, text, channel, sender)
  prefix, text, channel, sender = NotSecret(prefix), NotSecret(text), NotSecret(channel), NotSecret(sender)
  local guild = channel == "GUILD"
  if not text or prefix ~= PrefixOf(text) or not sender or not (guild or GROUP_CHANNELS[channel or ""]) then return end
  local folder, version = text:match("^version ([%w_]+) ([%d%.]+)$")
  if folder then return ReceiveVersion(folder, version, guild and "GUILD" or "GROUP") end
  local here = text:sub(1, #HERE) == HERE and text:sub(#HERE + 1)
  if text == WHO or Number(here or nil) then
    if IsEcho(text, sender) then return end
    if not here then return Answer(guild and "GUILD" or "GROUP") end
    local name = FullName(sender)
    online[name] = { version = here, at = GetTime(), packs = online[name] and online[name].packs }
    Newer(ADDON_NAME, here)
    if ns.OnOnline then ns.OnOnline() end
    return
  end
  local packs = text:match("^packs([ %w%-]*)$")
  if packs then
    local seen = not IsEcho(text, sender) and online[FullName(sender)]
    if seen then
      seen.packs = PackSet(packs)
      if ns.OnOnline then ns.OnOnline() end
    end
    return
  end
  if text ~= STOP and not text:find("^[%w%-]+/[%w%-]+$") then return end
  if IsEcho(text, sender) then return end
  sender = FullName(sender)
  if text == STOP then
    if playingFrom == sender then
      StopLocal()
      Status(L["%s parou o som."]:format(Ambiguate(sender, "short")))
    end
    return
  end
  ns.heard[sender] = true
  if not (guild and db.listenGuild or not guild and db.listen) or db.muted[sender] then return end
  local now = GetTime()
  if lastFrom[sender] and now - lastFrom[sender] < db.gap - LATENCY then return end
  lastFrom[sender] = now

  local who = Ambiguate(sender, "short")
  local sound = ns.sounds[text]
  if not sound then
    Chat(L["%s enviou: %s (você não tem este áudio)"]:format(who, text))
  elseif ns.PlayLocal(text, sender) then
    Status(L["%s tocou %s."]:format(who, sound.title))
    Chat(L["%s enviou: %s"]:format(who, sound.title))
  end
end

-- Mana baixa só interessa ao grupo quando é a do healer, e em masmorra: em raid seria um aviso atrás do outro.
-- Devolve o motivo de não avisar o grupo, se houver.
local HEALERS = { PRIEST = true, DRUID = true, PALADIN = true, SHAMAN = true }
function ns.HealerBlock()
  local _, place = IsInInstance()
  if place ~= "party" or IsInRaid() then return L["fora de masmorra"] end
  local role = NotSecret(UnitGroupRolesAssigned("player"))
  if role == "HEALER" then return end
  if role == "TANK" or role == "DAMAGER" then return L["sua função no grupo não é de healer"] end
  -- Grupo montado na mão não tem função definida: vale a opção marcada, se a classe cura.
  local _, class = UnitClass("player")
  if not HEALERS[class] then return L["sua classe não cura"] end
end

function ns.Fire(key)
  local trigger = db.triggers[key]
  if not trigger or not trigger.ref then return end
  ns.WhenFree(function()
    if not trigger.ref then return end -- tirado enquanto esperava
    if key ~= "mana" or not trigger.group then return ns.PlayLocal(trigger.ref) end
    -- Só a mana do healer vai para o grupo. Dentro do intervalo entre sons, ela ainda toca para você.
    local block = ns.HealerBlock() or nextSend > GetTime() and L["ainda no intervalo entre sons"]
    if not block then return ns.Send(trigger.ref, "GROUP") end -- automático nunca toca para a guilda inteira
    if ns.PlayLocal(trigger.ref) then Status(L["Mana baixa: só você ouviu, %s."]:format(block)) end
  end)
end

-- "Você é" -> "voce-e", igual aos ids do pack.mjs, para a busca ignorar acento.
local PLAIN = {}
for plain, accented in pairs({ a = "áàâãä", e = "éèêë", i = "íìîï", o = "óòôõö", u = "úùûü", c = "ç", n = "ñ" }) do
  for char in accented:gmatch("[\195][\128-\191]") do
    PLAIN[char] = plain
    PLAIN["\195" .. string.char(char:byte(2) - 32)] = plain -- a maiúscula fica 32 antes
  end
end
-- Cirílico: a busca não diferencia maiúscula. Os outros alfabetos ficam como estão.
for i = 0, 31 do
  PLAIN["\208" .. string.char(144 + i)] = i < 16 and "\208" .. string.char(176 + i) or "\209" .. string.char(112 + i)
end
PLAIN["\208\129"] = "\209\145" -- Ё
function ns.Fold(text)
  text = text:gsub("[\195\208][\128-\191]", PLAIN):gsub("\226[\128\129].", "-"):lower():gsub("[^%w\128-\255]+", "-"):gsub("^%-", ""):gsub("%-$", "")
  return text
end

BINDING_NAME_OLEGVERSO_TOGGLE = L["Olegverso: abrir a janela"]
BINDING_NAME_OLEGVERSO_PAD = L["Olegverso: mostrar o soundpad"]
BINDING_NAME_OLEGVERSO_STOP = L["Olegverso: parar os sons"]
for slot = 1, ns.SLOTS do
  _G["BINDING_NAME_OLEGVERSO_SLOT_" .. slot] = L["Olegverso: favorito %d"]:format(slot)
end

local eventTrigger = {}
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("CHAT_MSG_ADDON")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("GROUP_JOINED")
frame:RegisterEvent("PLAYER_LOGOUT")
for _, trigger in ipairs(ns.TRIGGERS) do
  if trigger.event then
    eventTrigger[trigger.event] = trigger.key
    frame:RegisterEvent(trigger.event)
  end
end

frame:SetScript("OnEvent", function(self, event, ...)
  if event == "ADDON_LOADED" then
    if ... ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    OlegversoDB = OlegversoDB or { seenNews = ns.NEWS.version } -- quem instala agora não tem novidade a ver
    db = OlegversoDB
    for key, default in pairs({ volume = 100, gap = 3, manaPercent = 20, listen = true, listenGuild = true, target = "GROUP", scale = 1, toast = true, playAway = false, padShown = false, padHover = true, padAlpha = 40, minimap = { minimapPos = 195 }, slots = {}, packIcons = {}, packNames = {}, packOrder = {}, seenPacks = {}, triggers = {}, muted = {}, newest = {}, fightBoss = true, fightAll = true, fightShare = false }) do
      if db[key] == nil then db[key] = default end
    end
    ns.db = db
    ns.FixVolume()
    RestoreBackground()
    LibStub("LibDBIcon-1.0"):Register("Olegverso", LibStub("LibDataBroker-1.1"):NewDataObject("Olegverso", {
      type = "launcher",
      icon = "Interface\\AddOns\\Olegverso\\Art\\Icon.tga",
      iconCoords = { 0.217, 0.783, 0.143, 0.709 }, -- só o bigode e os botões: a mesa inteira some no tamanho do minimapa
      OnClick = function() Olegverso_Toggle() end,
      OnTooltipShow = function(tip)
        tip:AddLine("Olegverso")
        tip:AddLine(L["Clique para abrir ou fechar. Arraste para mudar de lugar."], 1, 1, 1)
      end,
    }), db.minimap)
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    C_ChatInfo.RegisterAddonMessagePrefix(SOUND_PREFIX)
  elseif not db then
    return
  elseif event == "CHAT_MSG_ADDON" then
    ns.Receive(...)
  elseif event == "PLAYER_LOGIN" then
    if db.padShown then ns.ShowPad(true) end
    C_Timer.After(8, function() -- a guilda e o chat demoram um pouco a ficar prontos
      ChatOutdated()
      SayVersions("GROUP")
      SayVersions("GUILD")
      if Unseen() then ns.ShowNews() end
    end)
  elseif event == "PLAYER_LOGOUT" then
    RestoreBackground()
  elseif event == "GROUP_JOINED" then
    C_Timer.After(3, function() SayVersions("GROUP") end)
  else
    ns.Fire(eventTrigger[event])
  end
end)

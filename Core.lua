-- Lógica do Olegverso: pacotes de áudio, envio para o grupo ou a guilda e sons automáticos.
-- O áudio não viaja pelo jogo: só vai o nome do som, e cada um toca o arquivo que tem.
local ADDON_NAME, ns = ...

local PREFIX = "Olegverso"
local STOP = "stop" -- aviso para parar; sem barra, nunca se confunde com um som
local LATENCY = 0.5 -- folga (s) para a rede não derrubar quem respeitou o intervalo
local ECHO = 10 -- por quanto tempo (s) um envio meu pode voltar do servidor
local GROUP_CHANNELS = { PARTY = true, RAID = true, INSTANCE_CHAT = true }

ns.SLOTS = 10
ns.TRIGGERS = {
  { key = "dead", event = "PLAYER_DEAD", label = "Quando eu morrer" },
  { key = "level", event = "PLAYER_LEVEL_UP", label = "Quando eu subir de nível" },
  { key = "combat", event = "PLAYER_REGEN_DISABLED", label = "Quando eu entrar em combate" },
  { key = "invite", event = "PARTY_INVITE_REQUEST", label = "Quando me convidarem para um grupo" },
  { key = "mana", label = "Quando a mana ficar baixa" },
  { key = "health", label = "Quando a vida ficar baixa" },
}

ns.sounds = {} -- "pacote/som" -> som
ns.list = {} -- os mesmos sons, na ordem dos pacotes
ns.playing = {} -- som -> hora em que termina, para a janela acender o botão
ns.heard = {} -- quem já tocou algo nesta sessão, para poder silenciar

local db
local handle, playingFrom -- o som que toca agora e quem mandou (nil = eu); é sempre um só
local sentUntil = {} -- "GROUP"/"GUILD" -> hora em que termina o último som que mandei para lá
local nextSend = 0
local lastFrom = {}
local sentAt = {} -- som -> hora do meu último envio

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
local function Chat(text) print("|cffffd100Olegverso:|r " .. text) end

Olegverso = {}

-- Chamado pelo Pack.lua de cada pacote. sounds = { { id, grupo, título, segundos }, ... }
function Olegverso.RegisterPack(packId, packName, path, sounds)
  for _, row in ipairs(sounds) do
    local sound = {
      ref = packId .. "/" .. row[1], id = row[1], pack = packName,
      group = row[2], title = row[3], seconds = row[4], file = path .. row[1] .. ".ogg",
    }
    ns.sounds[sound.ref] = sound
    ns.list[#ns.list + 1] = sound
  end
end

local function StopLocal()
  if handle then StopSound(handle) end
  handle, playingFrom = nil, nil
  wipe(ns.playing)
end

-- Um som novo corta o anterior. from: quem mandou, se não fui eu.
function ns.PlayLocal(ref, from)
  local sound = ns.sounds[ref]
  if not sound then return false end
  local ok, new = PlaySoundFile(sound.file, db.channel)
  if ok then
    StopLocal()
    handle, playingFrom = new, from
    ns.playing[ref] = GetTime() + sound.seconds
  else
    Status("O jogo não tocou o áudio. Reinicie o jogo se o pacote for novo, ou confira o volume.")
  end
  return ok
end

local function Channel(target)
  if target == "GUILD" then return IsInGuild() and "GUILD" or nil end
  if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return "INSTANCE_CHAT" end
  if IsInRaid() then return "RAID" end
  if IsInGroup() then return "PARTY" end
end

-- Avisa os outros. Devolve se o aviso saiu.
local function Notify(text, channel)
  if C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then return false end
  sentAt[text] = GetTime()
  local result = C_ChatInfo.SendAddonMessage(PREFIX, text, channel)
  return result == true or result == 0 -- 0 = Enum.SendAddonMessageResult.Success
end

-- Para tudo aqui e, nos outros, só o que eu mandei e ainda estaria tocando.
function Olegverso.StopAll()
  StopLocal()
  for target, ends in pairs(sentUntil) do
    local channel = ends > GetTime() and Channel(target)
    if channel then
      Status(Notify(STOP, channel) and "Você parou o som, aqui e para quem recebeu."
        or "O jogo bloqueou o aviso agora: quem recebeu ouve o som até o fim.")
    end
  end
  wipe(sentUntil)
end

-- Toca aqui e, se der, para os outros. target: "GROUP" ou "GUILD"; sem ele, o escolhido na janela.
function ns.Send(ref, target)
  local sound = ns.sounds[ref]
  if not sound then return end
  target = target or db.target
  local guild, channel = target == "GUILD", Channel(target)
  if not channel then
    if ns.PlayLocal(ref) then Status((guild and "Sem guilda" or "Sem grupo") .. ": só você ouviu " .. sound.title .. ".") end
    return
  end
  local wait = nextSend - GetTime()
  if wait > 0 then
    Status(string.format("Espere %d s para mandar outro som.", math.ceil(wait)))
    return
  end
  local sent = Notify(ref, channel)
  if sent then
    nextSend = GetTime() + db.gap
    sentUntil[target] = GetTime() + sound.seconds
    Chat("Você enviou: " .. sound.title)
  end
  if ns.PlayLocal(ref) then
    Status(sent and "Você tocou " .. sound.title .. (guild and " para a guilda." or " para o grupo.")
      or "O jogo bloqueou o envio agora: só você ouviu " .. sound.title .. ".")
  end
end

function Olegverso.PlaySlot(slot)
  if db.slots[slot] then
    ns.Send(db.slots[slot])
  else
    Chat("O favorito " .. slot .. " está vazio. Clique com o botão direito em um áudio para colocá-lo ali.")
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

-- Aviso de outro jogador: nada nele é confiável além de escolher um som que já temos.
function ns.Receive(prefix, text, channel, sender)
  prefix, text, channel, sender = NotSecret(prefix), NotSecret(text), NotSecret(channel), NotSecret(sender)
  local guild = channel == "GUILD"
  if prefix ~= PREFIX or not text or not sender or not (guild or GROUP_CHANNELS[channel or ""]) then return end
  if text ~= STOP and not text:find("^[%w%-]+/[%w%-]+$") then return end
  if IsEcho(text, sender) then return end
  sender = FullName(sender)
  if text == STOP then
    if playingFrom == sender then
      StopLocal()
      Status(Ambiguate(sender, "short") .. " parou o som.")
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
    Chat(who .. " enviou: " .. text .. " (você não tem este áudio)")
  elseif ns.PlayLocal(text, sender) then
    Status(who .. " tocou " .. sound.title .. ".")
    Chat(who .. " enviou: " .. sound.title)
  end
end

function ns.Fire(key)
  local trigger = db.triggers[key]
  if not trigger or not trigger.ref then return end
  -- Dentro do intervalo entre sons, o automático ainda toca para você.
  if trigger.group and nextSend <= GetTime() then
    ns.Send(trigger.ref, "GROUP") -- automático nunca toca para a guilda inteira
  else
    ns.PlayLocal(trigger.ref)
  end
end

-- "Você é" -> "voce-e", igual aos ids do pack.mjs, para a busca ignorar acento.
local PLAIN = {}
for plain, accented in pairs({ a = "áàâãä", e = "éèêë", i = "íìîï", o = "óòôõö", u = "úùûü", c = "ç", n = "ñ" }) do
  for char in accented:gmatch("[\195][\128-\191]") do
    PLAIN[char] = plain
    PLAIN["\195" .. string.char(char:byte(2) - 32)] = plain -- a maiúscula fica 32 antes
  end
end
function ns.Fold(text)
  text = text:gsub("[\195][\128-\191]", PLAIN):lower():gsub("[^%w]+", "-"):gsub("^%-", ""):gsub("%-$", "")
  return text
end

BINDING_NAME_OLEGVERSO_TOGGLE = "Olegverso: abrir a janela"
BINDING_NAME_OLEGVERSO_STOP = "Olegverso: parar os sons"
for slot = 1, ns.SLOTS do
  _G["BINDING_NAME_OLEGVERSO_SLOT_" .. slot] = "Olegverso: favorito " .. slot
end

local eventTrigger = {}
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("CHAT_MSG_ADDON")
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
    OlegversoDB = OlegversoDB or {}
    db = OlegversoDB
    for key, default in pairs({ channel = "Master", gap = 3, manaPercent = 20, listen = true, listenGuild = true, target = "GROUP", slots = {}, triggers = {}, muted = {} }) do
      if db[key] == nil then db[key] = default end
    end
    ns.db = db
    C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
  elseif not db then
    return
  elseif event == "CHAT_MSG_ADDON" then
    ns.Receive(...)
  else
    ns.Fire(eventTrigger[event])
  end
end)

-- Mana e vida em x%. O jogo esconde os dois valores dos addons, então cada um tem o seu caminho:
-- mana: a leitura direta quando o jogo deixa; senão uma conta feita com o custo das magias,
--   corrigida pelo que o jogo diz abertamente (se a mana paga ou não cada magia do grimório).
-- vida: o alerta sonoro de vida do próprio jogo, feito para addons trocarem o som, com o limite
--   que o jogador escolhe; sem ele, o aviso vermelho de vida baixa, fixo em 35%.
local _, ns = ...

local MANA = 0 -- Enum.PowerType.Mana
local REARM = 5 -- pontos acima do limite para poder tocar de novo
local GAP = 15 -- s entre dois avisos do mesmo tipo
local QUIET = 10 -- s sem a mana mudar, fora de combate: está cheia
local CAST_RULE = 5 -- s depois de gastar mana em que o espírito não regenera
local POLL = 0.25 -- s entre duas voltas pelo grimório

local isLow = { health = false } -- a mana começa sem estado: entrar no jogo já sem mana não toca
local lastFired = {}
local spent, lastChange, lastCost, lastTick, lastPoll = 0, nil, nil, nil, 0
local baseRegen, castRegen = 0, 0
local book, bookDirty = {}, true

local NotSecret = ns.NotSecret

local function Cross(kind, low)
  local fired = low and isLow[kind] == false
  isLow[kind] = low
  if not fired or UnitIsDeadOrGhost("player") then return end
  local now = GetTime()
  if lastFired[kind] and now - lastFired[kind] < GAP then return end
  lastFired[kind] = now
  ns.Fire(kind)
end

-- Magias do grimório que gastam mana, com o custo.
local function ReadBook()
  local spells, seen = {}, {}
  local bank = Enum.SpellBookSpellBank.Player
  for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
    local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
    for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
      local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
      local id = item and item.itemType == Enum.SpellBookItemType.Spell and item.spellID
      if id and not seen[id] then
        seen[id] = true
        local cost = ns.ManaCost(id)
        if cost > 0 then spells[#spells + 1] = { id = id, cost = cost } end
      end
    end
  end
  return spells
end

function ns.ManaCost(id)
  for _, cost in ipairs(C_Spell.GetSpellPowerCost(id) or {}) do
    if cost.type == MANA then return NotSecret(cost.cost) or 0 end
  end
  return 0
end

-- A mana mudou. Parada há um tempo fora de combate, ela estava cheia até agora.
local function Touch()
  local now = GetTime()
  if lastChange and now - lastChange >= QUIET and not InCombatLockdown() then spent = 0 end
  lastChange = now
end

local function Estimate(max)
  local now = GetTime()
  if lastTick then
    local resting = not lastCost or now - lastCost >= CAST_RULE
    spent = spent - (now - lastTick) * (resting and baseRegen or castRegen)
  end
  lastTick = now
  spent = math.max(0, math.min(spent, max))

  if now - lastPoll >= POLL then
    lastPoll = now
    if bookDirty then book, bookDirty = ReadBook(), false end
    for _, spell in ipairs(book) do
      local usable, short = C_Spell.IsSpellUsable(spell.id)
      usable, short = NotSecret(usable), NotSecret(short)
      if short then
        spent = math.max(spent, max - spell.cost)
      elseif usable then
        spent = math.min(spent, max - spell.cost)
      end
    end
    spent = math.max(0, spent)
  end
  return (max - spent) / max * 100
end

-- Porcentagem da mana e se ela é exata; nil para quem não usa mana.
function ns.ManaPercent()
  local max = NotSecret(UnitPowerMax("player", MANA))
  if not max or max <= 0 then return end
  -- lida sempre: em combate ela também pode sumir, e aí vale a última
  local base, cast = GetManaRegen()
  baseRegen, castRegen = NotSecret(base) or baseRegen, NotSecret(cast) or castRegen
  local current = NotSecret(UnitPower("player", MANA))
  if not current then return Estimate(max), false end
  spent, lastTick = max - current, GetTime()
  return current / max * 100, true
end

local function CheckMana()
  local percent = ns.ManaPercent()
  if not percent then return end
  local limit = ns.db.manaPercent
  if percent <= limit then
    Cross("mana", true)
  elseif percent > limit + REARM or isLow.mana == nil then
    Cross("mana", false)
  end
end

-- Limite do alerta de vida do jogo, ou nil se ele está desligado (1 = 90% ... 9 = 10%).
function ns.HealthLimit()
  local step = tonumber(C_CVar.GetCVar("CAAPulsePlayerHealthPercent"))
  if not C_CVar.GetCVarBool("CAAEnabled") or not step or step < 1 or step > 9 then return end
  return 100 - step * 10
end

-- Ajusta o alerta do jogo; percent nil volta ao aviso de 35%. As opções que o jogador tinha
-- ficam guardadas e voltam. Mudar por addon só vale direito depois de recarregar a interface.
function ns.SetHealthLimit(percent)
  local db = ns.db
  if percent then
    local wasOn = C_CVar.GetCVarBool("CAAEnabled")
    local set = { CAAEnabled = "1", CAAPulsePlayerHealthPercent = tostring((100 - percent) / 10), CAAPulsePlayerHealthVolume = "0" }
    if not wasOn then set.CAAVolume = "0" end -- ligado só por nossa causa: a narração fica muda
    db.savedCVars = db.savedCVars or {}
    for name, value in pairs(set) do
      if db.savedCVars[name] == nil then db.savedCVars[name] = C_CVar.GetCVar(name) end
      C_CVar.SetCVar(name, value)
    end
  elseif db.savedCVars then
    for name, value in pairs(db.savedCVars) do C_CVar.SetCVar(name, value) end
    db.savedCVars = nil
  else
    C_CVar.SetCVar("CAAPulsePlayerHealthPercent", "0")
  end
end

local function HookHealth()
  if CombatAudioAlertManager and CombatAudioAlertManager.SetHealthPulseSoundKit then
    hooksecurefunc(CombatAudioAlertManager, "SetHealthPulseSoundKit", function(_, soundKit)
      if ns.HealthLimit() then Cross("health", soundKit ~= nil) end
    end)
  end
  if LowHealthFrame then
    LowHealthFrame:HookScript("OnShow", function()
      -- com uma janela de tela cheia, a borda vermelha só quer dizer "em combate"
      if not ns.HealthLimit() and not GetUIPanel("fullscreen") then Cross("health", true) end
    end)
    LowHealthFrame:HookScript("OnHide", function()
      if not ns.HealthLimit() then Cross("health", false) end
    end)
  end
end

-- Para conferir no jogo o que o addon está enxergando.
function ns.PrintVitals()
  local percent, exact = ns.ManaPercent()
  print("|cffffd100Olegverso:|r mana " .. (percent and string.format("%d%% (%s)", percent, exact and "exata" or "estimada") or "não usada")
    .. ", toca em " .. ns.db.manaPercent .. "%. Vida: toca em " .. (ns.HealthLimit() or 35) .. "%"
    .. (ns.HealthLimit() and "." or ", pelo aviso vermelho do jogo."))
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("SPELL_UPDATE_USABLE")
frame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(_, event, _, arg2, spellId)
  if event == "PLAYER_LOGIN" then
    HookHealth()
  elseif event == "SPELLS_CHANGED" then
    bookDirty = true
  elseif event == "UNIT_POWER_UPDATE" then
    if NotSecret(arg2) ~= "MANA" then return end
    Touch()
    CheckMana()
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    spellId = NotSecret(spellId)
    local cost = spellId and ns.ManaCost(spellId) or 0
    if cost <= 0 then return end
    Touch()
    lastPoll = GetTime() -- o grimório pode já contar este gasto: olhar agora somaria duas vezes
    ns.ManaPercent() -- põe a regeneração em dia antes de somar o gasto
    spent, lastCost = spent + cost, GetTime()
    CheckMana()
  else
    CheckMana()
  end
end)

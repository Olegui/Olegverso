-- Fim da luta: quem foi o top de dano e o de cura. No Forever o registro de combate é proibido para
-- addons; os números vêm do medidor do próprio jogo, que os esconde enquanto a luta dura.
local _, ns = ...
local NotSecret = ns.NotSecret

local MIN_FIGHT = 10 -- lutas mais curtas (s) não contam, a não ser as de chefe
local GIVE_UP = 300 -- desiste de esperar o grupo sair de combate ou o jogo liberar os números

local boss -- a luta de agora é de chefe
local began, waiting -- começo da luta e a espera em andamento pelo fim dela
local lastTop -- o medidor segue mostrando a última luta: não anunciar a mesma duas vezes

-- Devolve se deu para ler e, se alguém pontuou, o primeiro colocado.
local function Top(kind)
  if not C_DamageMeter then return false end
  local session = NotSecret(C_DamageMeter.GetCombatSessionFromType(Enum.DamageMeterSessionType.Current, Enum.DamageMeterType[kind]))
  local sources = session and NotSecret(session.combatSources)
  if not sources then return false end
  local top, best = nil, 0
  for _, source in ipairs(sources) do
    local name, amount = NotSecret(source.name), NotSecret(source.totalAmount)
    if not name or not amount then return false end
    if amount > best then
      top, best = { name = name, amount = amount, rate = NotSecret(source.amountPerSecond) or 0, mine = NotSecret(source.isLocalPlayer) }, amount
    end
  end
  return true, top
end

local function Describe(label, top)
  return label .. ": " .. top.name .. " (" .. BreakUpLargeNumbers(math.floor(top.rate + 0.5)) .. " por segundo)"
end

-- Quem morre sai de combate antes dos outros: a luta só acaba quando ninguém por perto está nela.
local function GroupFighting()
  if InCombatLockdown() then return true end
  local prefix = IsInRaid() and "raid" or "party"
  for index = 1, GetNumGroupMembers() do
    local unit = prefix .. index
    if NotSecret(UnitIsVisible(unit)) and NotSecret(UnitAffectingCombat(unit)) then return true end
  end
  return false
end

local function Ref(key)
  local trigger = ns.db.triggers[key]
  return trigger and trigger.ref
end

-- O chat diz quem foi; o som é só de quem ficou no topo, e é ele quem manda para o grupo.
local function Announce(damage, heal, isBoss)
  local refs = {}
  for _, entry in ipairs({ { "topDamage", "Top de dano", damage }, { "topHeal", "Top de cura", heal } }) do
    local ref, top = Ref(entry[1]), entry[3]
    if ref and top then
      ns.Chat(Describe(entry[2], top))
      if top.mine then refs[#refs + 1] = ref end
    end
  end
  if #refs == 0 then return end
  local target = isBoss and ns.db.fightShare and "GROUP" or nil
  if not isBoss or damage.mine then return ns.PlayQueue(refs, target) end
  -- Só a cura é minha: o top de dano pode mandar o som dele agora, então espero ele chegar e acabar.
  C_Timer.After(2, function()
    local current = ns.current
    C_Timer.After(current and current.from and math.max(current.ends - GetTime(), 0) or 0, function() ns.PlayQueue(refs, target) end)
  end)
end

local function Finish()
  waiting, began, boss = nil, nil, nil
end

local function Wait()
  local mine, since = {}, GetTime()
  waiting = mine
  local ended
  local function Check()
    if waiting ~= mine then return end
    if GroupFighting() then
      ended = nil
    else
      ended = ended or GetTime()
      local damageOk, damage = Top("DamageDone")
      local healOk, heal = Top("HealingDone")
      if damageOk and healOk then
        local isBoss, db = boss, ns.db
        local wanted = db.fightAll and (isBoss or ended - began >= MIN_FIGHT) or db.fightBoss and isBoss
        Finish()
        local id = damage and damage.name .. damage.amount
        if wanted and id and id ~= lastTop then Announce(damage, heal, isBoss) end
        lastTop = id
        return
      end
    end
    if GetTime() - since < GIVE_UP then C_Timer.After(1, Check) else Finish() end
  end
  C_Timer.After(1, Check)
end

-- Para conferir no jogo o que o medidor entrega.
function ns.PrintTop()
  local damageOk, damage = Top("DamageDone")
  local healOk, heal = Top("HealingDone")
  if not damageOk or not healOk then return ns.Chat("Top da última luta: o jogo não liberou os números agora.") end
  ns.Chat("Top da última luta. " .. (damage and Describe("Dano", damage) or "Dano: ninguém")
    .. ". " .. (heal and Describe("Cura", heal) or "Cura: ninguém") .. ".")
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterEvent("ENCOUNTER_START")
frame:RegisterEvent("ENCOUNTER_END")
frame:SetScript("OnEvent", function(_, event)
  if event == "ENCOUNTER_START" then
    boss = true -- pode vir antes de eu entrar em combate
  elseif event == "ENCOUNTER_END" then
    boss = began and true or nil
  elseif event == "PLAYER_REGEN_DISABLED" then
    began = began or GetTime() -- voltar ao combate com o grupo ainda lutando é a mesma luta
    waiting = nil
  elseif began and IsInGroup() and (Ref("topDamage") or Ref("topHeal")) then
    Wait()
  else
    Finish()
  end
end)

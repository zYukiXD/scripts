-- Kaiju Farm FIXED - Standalone Portuguese
-- Combined from the Portuguese loader + fixed Kaiju Farm module.
-- The disabled background injection was omitted.

local L = {
    ["Suggestions"] = "Sugestões",
    ["Farm"] = "Farm",
    ["Island"] = "Ilha",
    ["Teleport"] = "Teleportar",
    ["You are not spawned"] = "Você não está spawnado",
    ["Teleported to "] = "Teleportado para ",
    ["Spawned at "] = "Spawnado em ",
    ["Suicide"] = "Suicídio",
    ["Type"] = "Tipo",
    ["Auto Farm"] = "Auto Farm",
    ["Buildings"] = "Prédios",
    ["Attacks"] = "Ataques",
    ["Attack Distance"] = "Distância de Ataque",
    ["Auto Farm on"] = "Auto Farm ligado",
    ["Auto Farm off"] = "Auto Farm desligado",
    ["Auto Revive"] = "Auto Reviver",
    ["Auto Fix Skills"] = "Auto Corrigir Skills",
    ["Auto Beam"] = "Auto Beam",
    ["Reset At Energy %"] = "Resetar em Energia %",
    ["Low energy, resetting skills"] = "Energia baixa, resetando skills",
    ["Avoid Players"] = "Evitar Jogadores",
    ["Targeting"] = "Mira",
    ["Target"] = "Alvo",
    ["Specific Player"] = "Jogador Específico",
    ["Only Kaiju"] = "Apenas Kaiju",
    ["Empty = any kaiju. Pick some to only hunt those."] = "Vazio = qualquer kaiju. Escolha alguns para caçar só eles.",
    ["Players here are never attacked"] = "Jogadores aqui nunca são atacados",
    ["Combat"] = "Combate",
    ["Which skills to use on players"] = "Quais habilidades usar em jogadores",
    ["Position"] = "Posição",
    ["Stand Distance"] = "Distância",
    ["Read First"] = "Leia Primeiro",
    ["Attacking other players is PvP.\nIt can get you reported and BANNED.\nUse at your own risk."] = "Atacar outros jogadores é PvP.\nVocê pode ser denunciado e BANIDO.\nUse por sua conta e risco.",
    ["Actions"] = "Ações",
    ["Farm Players"] = "Farmar Jogadores",
    ["PvP farm on"] = "Farm PvP ligado",
    ["PvP farm off"] = "Farm PvP desligado",
    ["Hopping after "] = "Trocando após ",
    [" downs"] = " quedas",
    ["Player ESP"] = "ESP de Jogador",
    ["Hop After X Downs"] = "Trocar após X quedas",
    ["After X downs, jump to a different populated server (spreads reports, fresh targets)"] = "Após X quedas, pula para outro servidor com jogadores (espalha denúncias, alvos novos)",
    ["Downs Before Hop"] = "Quedas antes de trocar",
    ["Status"] = "Status",
    ["Target: -"] = "Alvo: -",
    ["Downs: 0"] = "Quedas: 0",
    ["Players nearby: 0"] = "Jogadores por perto: 0",
    ["Target: "] = "Alvo: ",
    ["Downs: "] = "Quedas: ",
    ["Players nearby: "] = "Jogadores por perto: ",
    ["Statistics"] = "Estatísticas",
    ["Cells: 0"] = "Cells: 0",
    ["Buildings Destroyed: 0"] = "Prédios Destruídos: 0",
    ["Session Time: 00:00:00"] = "Tempo de Sessão: 00:00:00",
    ["Cells Earned: 0"] = "Cells Ganhas: 0",
    ["Reset Session"] = "Resetar Sessão",
    ["Session reset"] = "Sessão resetada",
    ["Cells: "] = "Cells: ",
    ["Buildings Destroyed: "] = "Prédios Destruídos: ",
    ["Session Time: "] = "Tempo de Sessão: ",
    ["Cells Earned: "] = "Cells Ganhas: ",
    ["Movement"] = "Movimento",
    ["Flight"] = "Voo",
    ["Flight Speed"] = "Velocidade de Voo",
    ["Fast Walk"] = "Caminhada Rápida",
    ["Walk Speed"] = "Velocidade de Caminhada",
    ["No Clip"] = "No Clip",
    ["no redeem remote"] = "sem remote de resgate",
    ["error"] = "erro",
    ["redeemed"] = "resgatado",
    ["Codes"] = "Códigos",
    ["Redeem Codes"] = "Resgatar Códigos",
    ["Press List Codes to see them"] = "Pressione Listar Códigos para vê-los",
    ["Redeem All Codes"] = "Resgatar Todos os Códigos",
    ["No codes found"] = "Nenhum código encontrado",
    ["Tried "] = "Tentou ",
    [" codes"] = " códigos",
    ["List Codes"] = "Listar Códigos",
    ["Codes: "] = "Códigos: ",
    ["Custom Code"] = "Código Personalizado",
    ["Code"] = "Código",
    ["Type a code"] = "Digite um código",
    ["Redeem Code"] = "Resgatar Código",
    ["Type a code first"] = "Digite um código primeiro",
    ["an Owner"] = "um Owner",
    ["a Co Owner"] = "um Co Owner",
    ["a Developer"] = "um Developer",
    ["a Special player"] = "um jogador Especial",
    ["a Content Creator"] = "um Criador de Conteúdo",
    ["Staff Watch: "] = "Vigia de Staff: ",
    [" is "] = " é ",
    [". You were removed so you do not get reported."] = ". Você foi removido para não ser reportado.",
    ["Joining emptiest server ("] = "Entrando no servidor mais vazio (",
    [" players)"] = " jogadores)",
    ["No low server found, try again"] = "Nenhum servidor vazio encontrado, tente de novo",
    ["PvP hop -> new server ("] = "Troca PvP -> novo servidor (",
    [" options)"] = " opções)",
    ["PvP hop: no populated server found"] = "Troca PvP: nenhum servidor com jogadores encontrado",
    ["Settings"] = "Configurações",
    ["Protection"] = "Proteção",
    ["Reduce Lag"] = "Reduzir Lag",
    ["Anti Idle"] = "Anti Inatividade",
    ["Leave When Staff Joins"] = "Sair Quando Staff Entra",
    ["Leaves the server if an owner, co owner,\ndeveloper, content creator or special\nplayer is present."] = "Sai do servidor se um owner, co owner,\ndeveloper, criador de conteúdo ou jogador\nespecial estiver presente.",
    ["Server"] = "Servidor",
    ["Join Emptiest Server"] = "Entrar no Servidor Mais Vazio",
    ["Leave Crowded Servers"] = "Sair de Servidores Cheios",
    ["Leave At Player Count"] = "Sair na Contagem de Jogadores",
    ["Menu"] = "Menu",
    ["Menu Toggle"] = "Alternar Menu",
    ["Unload"] = "Descarregar",
    ["The message is empty."] = "A mensagem está vazia.",
    ["Links are not allowed."] = "Links não são permitidos.",
    ["The message is too long (500 characters maximum)."] = "A mensagem é muito longa (máximo 500 caracteres).",
    ["You have reached the limit of 3 messages. Please try again later."] = "Você atingiu o limite de 3 mensagens. Tente novamente mais tarde.",
    ["The server is busy. Please try again."] = "O servidor está ocupado. Tente novamente.",
    ["You are not allowed to send feedback."] = "Você não tem permissão para enviar feedback.",
    ["Sending failed. Please try again."] = "Falha ao enviar. Tente novamente.",
    ["Network error."] = "Erro de rede.",
    ["Your executor cannot send requests."] = "Seu executor não consegue enviar requisições.",
    ["The server returned an unexpected response."] = "O servidor retornou uma resposta inesperada.",
    ["Your executor cannot reach the server (TLS error). Please try a different executor."] = "Seu executor não consegue alcançar o servidor (erro TLS). Tente um executor diferente.",
    ["Suggestions / Help"] = "Sugestões / Ajuda",
    ["Message"] = "Mensagem",
    ["Type your message (500 characters maximum, no links)"] = "Digite sua mensagem (máximo 500 caracteres, sem links)",
    ["Send"] = "Enviar",
    ["Please wait %d seconds before sending again."] = "Aguarde %d segundos antes de enviar novamente.",
    ["Sending..."] = "Enviando...",
    ["Sent. Thank you!"] = "Enviado. Obrigado!",
    ["Your feedback was sent. Thank you!"] = "Seu feedback foi enviado. Obrigado!",
    ["Failed to send: "] = "Falha ao enviar: ",
    ["Maximum 3 messages per hour. No links or mentions."] = "Máximo de 3 mensagens por hora. Sem links ou menções.",
    ["Help / FAQ"] = "Ajuda / FAQ",
    ["Join Discord"] = "Entrar no Discord",
    ["Discord link copied. Paste it into your browser."] = "Link do Discord copiado. Cole no seu navegador.",
    ["Have a suggestion or found a bug?\nChoose a type, type your message, and press Send."] = "Tem uma sugestão ou encontrou um bug?\nEscolha um tipo, digite sua mensagem e pressione Enviar.",
}

-- Original Script Below
-- Kaiju Farm Module
-- Script ID: 448356e92042ecc9682929a1e16f1bc6
-- Updated: 2026-09-15T03:05:59.622Z
-- Auto-generated by Lua Script Vault

local function __CW_KAIJU_MAIN(L)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local lp = Players.LocalPlayer

-- ANTI-LEAK: on re-execute, stop every background loop + disconnect every handler from the previous run.
-- Without this each run stacks duplicate `while true` loops and :Connect handlers (lag + handlers fighting).
if _G.__CW_KAIJU_CLEAN then pcall(_G.__CW_KAIJU_CLEAN) end
local RUNNING = true
local CONNS, CLEANERS = {}, {}
local function track(c) if c then CONNS[#CONNS + 1] = c end return c end
local function onClean(fn) if fn then CLEANERS[#CLEANERS + 1] = fn end end
_G.__CW_KAIJU_CLEAN = function()
    RUNNING = false
    for _, c in ipairs(CONNS) do pcall(function() c:Disconnect() end) end
    for _, fn in ipairs(CLEANERS) do pcall(fn) end
    CONNS, CLEANERS = {}, {}
end

local getcons = getconnections or (syn and syn.getconnections) or (getgenv and getgenv().getconnections)
local function killClamp()
    if not getcons then return 0 end
    local n, char = 0, lp.Character
    local hum = char and char:FindFirstChildWhichIsA("Humanoid")
    local fns = {}
    if hum then
        local ok, cons = pcall(getcons, hum:GetPropertyChangedSignal("WalkSpeed"))
        if ok and cons then
            for _, con in ipairs(cons) do
                if con.Function then fns[con.Function] = true end
                pcall(function() con:Disconnect() end); n = n + 1
            end
        end
    end
    if next(fns) then
        local ok, cons = pcall(getcons, RunService.PreSimulation)
        if ok and cons then
            for _, con in ipairs(cons) do
                if con.Function and fns[con.Function] then pcall(function() con:Disconnect() end); n = n + 1 end
            end
        end
    end
    return n
end
killClamp()
track(lp.CharacterAdded:Connect(function() task.wait(0.6); killClamp() end))

local Remotes = RS:WaitForChild("Remotes")
local FireServer = Remotes:WaitForChild("FireServer")
local CombatRemote = Remotes:WaitForChild("CombatRemote")
local BeamRemote = Remotes:WaitForChild("BeamRemote")

local ISLANDS = {
    { name = "Tokyo",        cf = CFrame.new(39.376, 107.442, -94.286) },
    { name = "Isla de Mara", cf = CFrame.new(1009.04, 184.507, -970.971) },
    { name = "Antarctica",   cf = CFrame.new(1035.79, 107.442, 783.853) },
    { name = "Desert",       cf = CFrame.new(-932.59, 107.442, 863.758) },
    { name = "Skull Island", cf = CFrame.new(-627.747, 107.442, -587.462) },
}
local islandNames, islandCF = {}, {}
for _, v in ipairs(ISLANDS) do islandNames[#islandNames + 1] = v.name; islandCF[v.name] = v.cf end

local SKILLS = { "Attack1", "Attack2", "Attack3", "Attack4" }

local function dataFolder()
    local d = RS:FindFirstChild("Data")
    return d and d:FindFirstChild(lp.UserId .. "_Data")
end
local function currentKaiju()
    local d = dataFolder()
    local ck = d and d:FindFirstChild("CurrentKaiju")
    return (ck and ck.Value ~= "" and ck.Value) or "Gojira 1954"
end
local function getCells()
    local d = dataFolder()
    local c = d and d:FindFirstChild("Cells")
    return c and math.floor(c.Value) or 0
end
local function liveModel() return Workspace:FindFirstChild("Live") and Workspace.Live:FindFirstChild(lp.Name) end
local function humanoid() local m = liveModel(); return m and m:FindFirstChildWhichIsA("Humanoid") end
local function isSpawned() local h = humanoid(); return h ~= nil and h.Health > 0 end
local function rootPart() local m = liveModel(); return m and (m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")) end
local function tpTo(cf) local rp = rootPart(); if rp then rp.CFrame = cf end end
local function hasShield() local m = liveModel(); return m and m:FindFirstChildOfClass("ForceField") ~= nil end

local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
if _G.__kaijuLib then pcall(function() _G.__kaijuLib:Unload() end) end
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
_G.__kaijuLib = Library
getgenv().Library = Library
Library.ShowCustomCursor = false

local Window = Library:CreateWindow({ Title = "COMBO_WICK", Footer = "v1", NotifySide = "Right", ShowCustomCursor = false, AutoShow = true, Size = UDim2.fromOffset(460, 360) })
_G.__kaijuWindow = Window
local SuggestTab = Window:AddTab(L["Suggestions"], "message-square")
local Tab = Window:AddTab(L["Farm"], "swords")
local PvpTab = Window:AddTab("PvP", "crosshair")
local Opt, Toggles = Library.Options, Library.Toggles

-- Safe option access:
-- Obsidian can briefly expose Library.Options before every option object exists.
-- Reading Opt.someOption.Value during that window caused the nil errors in
-- discoverTypes() and cframeFor().
local function optValue(name, fallback)
    local option = Opt and Opt[name]
    if option ~= nil then
        local ok, value = pcall(function()
            return option.Value
        end)
        if ok and value ~= nil then
            return value
        end
    end
    return fallback
end

local function selectedIsland()
    local name = tostring(optValue("k_island", "Tokyo"))
    if not islandCF[name] then
        name = "Tokyo"
    end
    return name
end

local function notify(m) Library:Notify({ Title = "COMBO_WICK", Description = tostring(m), Time = 3 }) end

local function waitUntil(pred, timeout)
    local t0 = os.clock()
    while not pred() and os.clock() - t0 < timeout do task.wait(0.1) end
    return pred()
end
local function doSpawn(island) FireServer:FireServer("Spawn", currentKaiju(), island) end
local function killSelf()
    pcall(function() CombatRemote:FireServer("Death") end)
    local h = humanoid(); if h then pcall(function() h.Health = 0 end) end
end
local function respawnAt(island)
    if isSpawned() then killSelf() end
    waitUntil(function() return liveModel() == nil end, 6)
    local t0 = os.clock()
    repeat
        doSpawn(island)
        waitUntil(isSpawned, 2)
    until isSpawned() or os.clock() - t0 > 10
    waitUntil(function() return not hasShield() end, 8)
end

local respawning = false
local function ensureRespawn(island)
    if respawning then return false end
    respawning = true
    local ok = pcall(respawnAt, island)
    respawning = false
    return ok
end

task.spawn(function()
    local wasAlive = false
    while RUNNING do
        if isSpawned() then
            wasAlive = true
        elseif wasAlive and Toggles.k_respawn and Toggles.k_respawn.Value then
            wasAlive = false
            ensureRespawn((Opt.k_island and Opt.k_island.Value) or "Tokyo")
        end
        task.wait(0.5)
    end
end)

local sessionSeconds, farmClock, earnedBase = 0, nil, nil
local function sessionStart()
    farmClock = os.clock()
    if earnedBase == nil then earnedBase = getCells() end
end
local function sessionPause()
    if farmClock then sessionSeconds = sessionSeconds + (os.clock() - farmClock); farmClock = nil end
end
local function sessionElapsed()
    return sessionSeconds + (farmClock and (os.clock() - farmClock) or 0)
end
local function fmtTime(s)
    s = math.floor(s)
    return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor((s % 3600) / 60), s % 60)
end

local MapBox = Tab:AddLeftGroupbox("Map")
MapBox:AddDropdown("k_island", { Values = islandNames, Default = "Isla de Mara", Text = L["Island"] })
MapBox:AddButton({ Text = L["Teleport"], Func = function()
    if not isSpawned() then notify(L["You are not spawned"]); return end
    local island = selectedIsland()
    tpTo(islandCF[island] + Vector3.new(0, 30, 0))
    notify(L["Teleported to "] .. island)
end })
MapBox:AddButton({ Text = "Spawn", Func = function()
    local island = selectedIsland()
    task.spawn(function() ensureRespawn(island); notify(L["Spawned at "] .. island) end)
end })
MapBox:AddButton({ Text = L["Suicide"], Func = function()
    if not isSpawned() then notify(L["You are not spawned"]); return end
    killSelf()
end })

local farming = false
local pvpFarming = false
local function buildingPos(m) local ok, p = pcall(function() return m:GetPivot().Position end); return ok and p or nil end
local function destroyed(m)
    if not m.Parent then return true end
    if m:GetAttribute("IsDestroying") == true then return true end
    local h = m:GetAttribute("Health")
    return h ~= nil and h <= 0
end

local TYPE_ATTRS = { L["Type"], "BuildingType", "Category", "Class", "Kind", "Model" }
local function typeOf(m)
    for _, a in ipairs(TYPE_ATTRS) do
        local v = m:GetAttribute(a)
        if type(v) == "string" and v ~= "" then return v end
    end
    local n = m.Name:gsub("[%s_%-]*%d+$", "")
    if n == "" then n = m.Name end
    return n
end

local function selectedTypeSet()
    local dd = Opt.k_types
    local v = dd and dd.Value
    if type(v) ~= "table" then return nil end
    local set, any = {}, false
    for k, val in pairs(v) do
        if val == true then set[k] = true; any = true
        elseif type(val) == "string" then set[val] = true; any = true end
    end
    return any and set or nil
end

local function getBuildings()
    local map = Workspace:FindFirstChild("Map")
    local city = map and map:FindFirstChild("CityFolder")
    if not city then return {} end
    local center = islandCF[selectedIsland()].Position
    local want = selectedTypeSet()
    local out = {}
    for _, m in ipairs(city:GetChildren()) do
        if m:IsA("Model") and m:GetAttribute("Health") ~= nil and not destroyed(m) then
            if (not want) or want[typeOf(m)] then
                local p = buildingPos(m)
                if p and (p - center).Magnitude < 900 then out[#out + 1] = { m = m, p = p } end
            end
        end
    end
    return out
end

local function discoverTypes()
    local map = Workspace:FindFirstChild("Map")
    local city = map and map:FindFirstChild("CityFolder")
    local counts = {}
    if city then
        local center = islandCF[selectedIsland()].Position
        for _, m in ipairs(city:GetChildren()) do
            if m:IsA("Model") and m:GetAttribute("Health") ~= nil then
                local p = buildingPos(m)
                if p and (p - center).Magnitude < 900 then
                    local t = typeOf(m)
                    counts[t] = (counts[t] or 0) + 1
                end
            end
        end
    end
    local list = {}
    for t in pairs(counts) do list[#list + 1] = t end
    table.sort(list)
    return list, counts
end

local function discoverSkills()
    local pg = lp:FindFirstChild("PlayerGui")
    local sl = pg and pg:FindFirstChild("Skill_List", true)
    local names = {}
    if sl then
        for _, b in ipairs(sl:GetChildren()) do
            if b:IsA("ImageButton") or b:IsA("TextButton") then names[#names + 1] = b.Name end
        end
    end
    if #names == 0 then names = { "Attack1", "Attack2", "Attack3", "Attack4", "Attack5", "Roar1", "Roar2", "Utility" } end
    table.sort(names)
    return names
end

local function selectedSkills(ddKey)
    local dd = Opt[ddKey or "k_skills"]
    local v = dd and dd.Value
    local out = {}
    if type(v) == "table" then
        for k, val in pairs(v) do
            if val == true then out[#out + 1] = k
            elseif type(val) == "string" then out[#out + 1] = val end
        end
    end
    if #out == 0 then out = SKILLS end
    table.sort(out)
    return out
end

local _sl
local function skillListFrame()
    if _sl and _sl.Parent then return _sl end
    local pg = lp:FindFirstChild("PlayerGui")
    local hud = pg and pg:FindFirstChild("Hud")
    local down = hud and hud:FindFirstChild("Down")
    _sl = down and down:FindFirstChild("Skill_List")
    return _sl
end
local firedAt = {}
local function skillReady(key)
    if _G.__kaijuSkills and _G.__kaijuSkills.cooldownOf then
        local exists, ready = _G.__kaijuSkills.cooldownOf(key)
        if exists and not ready then return false end
    else
        local sl = skillListFrame()
        local frame = sl and sl:FindFirstChild(key)
        if frame then
            local cd = frame:FindFirstChild("Cooldown")
            local txt = ((cd and cd:IsA("TextLabel") and cd.Text) or ""):gsub("%s", "")
            if txt ~= "" and txt:match("%d") then return false end
        end
    end
    if firedAt[key] and os.clock() - firedAt[key] < 0.35 then return false end
    return true
end

local rrIdx = 0
local sameKeyStreak, lastFiredKey = 0, nil
local function fireReadySkill(ddKey)
    local sk = selectedSkills(ddKey)
    for _ = 1, #sk do
        rrIdx = rrIdx % #sk + 1
        local key = sk[rrIdx]
        if skillReady(key) then
            firedAt[key] = os.clock()
            if key == lastFiredKey then sameKeyStreak = sameKeyStreak + 1 else sameKeyStreak, lastFiredKey = 1, key end
            pcall(function() CombatRemote:FireServer("UseSkill", key) end)
            return key
        end
    end
    return nil
end

local function cframeFor(b)
    if not b or not b.p then return nil end
    local offset = tonumber(optValue("k_offset", 5)) or 5
    return CFrame.new(b.p + Vector3.new(0, 0, offset), b.p)
end

local beamActive = false
track(CombatRemote.OnClientEvent:Connect(function(action, v)
    if action == "DoBeam" then beamActive = (v == true) end
end))
local function moveTo(cf)
    local rp = rootPart()
    if not rp then return end
    if (rp.Position - cf.Position).Magnitude > 4 then rp.CFrame = cf end
    rp.AssemblyLinearVelocity = Vector3.zero
end

local FarmBox = Tab:AddRightGroupbox(L["Auto Farm"])
local typesUserSet, suppressTypesCb = false, false
FarmBox:AddDropdown("k_types", { Values = {}, Default = {}, Multi = true, AllowNull = true, Text = L["Buildings"],
    Callback = function() if not suppressTypesCb then typesUserSet = true end end })
FarmBox:AddDropdown("k_skills", { Values = SKILLS, Default = { ["Attack1"] = true, ["Attack2"] = true, ["Attack3"] = true }, Multi = true, AllowNull = true, Text = L["Attacks"] })
FarmBox:AddSlider("k_offset", { Text = L["Attack Distance"], Default = 5, Min = 5, Max = 30, Rounding = 0 })
local lastScanKaiju, lastScanIsland
task.spawn(function()
    while RUNNING do
        task.wait(2)
        if isSpawned() then
            local k = currentKaiju()
            if k ~= lastScanKaiju then
                local names = discoverSkills()
                if #names > 0 then
                    lastScanKaiju = k
                    local prev = {}
                    local v = Opt.k_skills and Opt.k_skills.Value
                    if type(v) == "table" then
                        for kk, val in pairs(v) do
                            if val == true then prev[kk] = true elseif type(val) == "string" then prev[val] = true end
                        end
                    end
                    pcall(function() Opt.k_skills:SetValues(names) end)
                    local keep = {}
                    for _, n in ipairs(names) do if prev[n] then keep[n] = true end end
                    if next(keep) then pcall(function() Opt.k_skills:SetValue(keep) end) end
                    -- mirror onto the PvP attacks dropdown, preserving its own selection
                    if Opt.k_pvp_skills then
                        local pprev = {}
                        local pv = optValue("k_pvp_skills", nil)
                        if type(pv) == "table" then
                            for kk, val in pairs(pv) do
                                if val == true then pprev[kk] = true elseif type(val) == "string" then pprev[val] = true end
                            end
                        end
                        pcall(function() Opt.k_pvp_skills:SetValues(names) end)
                        local pkeep = {}
                        for _, n in ipairs(names) do if pprev[n] then pkeep[n] = true end end
                        if next(pkeep) then pcall(function() Opt.k_pvp_skills:SetValue(pkeep) end) end
                    end
                end
            end
            local isl = Opt.k_island and Opt.k_island.Value
            if isl ~= lastScanIsland then
                local list = discoverTypes()
                if #list > 0 then
                    lastScanIsland = isl
                    suppressTypesCb = true
                    pcall(function() Opt.k_types:SetValues(list) end)
                    if not typesUserSet then          -- default = every building selected, unless you changed it
                        local sel = {}; for _, t in ipairs(list) do sel[t] = true end
                        pcall(function() Opt.k_types:SetValue(sel) end)
                    end
                    suppressTypesCb = false
                end
            end
        end
    end
end)

FarmBox:AddToggle("k_farm", {
    Text = L["Auto Farm"], Default = false,
    Callback = function(on)
        farming = on
        if on and Toggles.k_pvp and Toggles.k_pvp.Value then Toggles.k_pvp:SetValue(false) end
        if on then sessionStart() else sessionPause() end
        notify(on and L["Auto Farm on"] or L["Auto Farm off"])
        if not on then return end
        task.spawn(function()
            while farming do
                if not isSpawned() then
                    if Toggles.k_respawn.Value then
                        if not ensureRespawn(selectedIsland()) then task.wait(0.5) end
                    else task.wait(1) end
                else
                    for _, b in ipairs(getBuildings()) do
                        if not farming or not isSpawned() then break end
                        local cf = cframeFor(b)
                        if not cf then
                            task.wait()
                            continue
                        end
                        local t0 = os.clock()
                        while farming and isSpawned() and not destroyed(b.m) and os.clock() - t0 < 20 do
                            moveTo(cf)
                            fireReadySkill()
                            task.wait(0.1)
                        end
                    end
                end
            end
        end)
    end,
})

FarmBox:AddToggle("k_respawn", { Text = L["Auto Revive"], Default = true })
FarmBox:AddToggle("k_autofix", { Text = L["Auto Fix Skills"], Default = true })
FarmBox:AddToggle("k_autobeam", { Text = L["Auto Beam"], Default = false })
FarmBox:AddSlider("k_energyfix", { Text = L["Reset At Energy %"], Default = 10, Min = 5, Max = 40, Rounding = 0 })
local function getEnergy()
    for _, c in ipairs({ lp.Character, liveModel() }) do
        if c then
            local e = c:GetAttribute("Energy")
            if e ~= nil then return e, (c:GetAttribute("MaxEnergy") or 100) end
        end
    end
    return nil, nil
end
task.spawn(function()
    while RUNNING do
        task.wait(1)
        if farming and isSpawned() and Toggles.k_autofix and Toggles.k_autofix.Value and #selectedSkills() >= 2 then
            local e, m = getEnergy()
            local thresholdPercent = tonumber(optValue("k_energyfix", 10)) or 10

            if e ~= nil and m ~= nil and m > 0 then
                local energyPercent = (tonumber(e) or 0) / m * 100

                -- Reset ONLY because of the configured energy threshold.
                -- The previous code also reset when the same skill fired 8 times,
                -- which could kill the player even with plenty of energy.
                if energyPercent <= thresholdPercent then
                    sameKeyStreak = 0
                    notify(
                        L["Low energy, resetting skills"]
                        .. string.format(" (%.1f%% / %.1f%%)", energyPercent, thresholdPercent)
                    )
                    killSelf()
                end
            end
        end
    end
end)
task.spawn(function()
    while RUNNING do
        if Toggles.k_autobeam and Toggles.k_autobeam.Value and farming and beamActive and isSpawned() then
            local swept = 0
            for _, b in ipairs(getBuildings()) do
                if not (Toggles.k_autobeam.Value and farming and beamActive and isSpawned()) then break end
                if not destroyed(b.m) then
                    local cf = cframeFor(b)
                    if cf then moveTo(cf) end
                    pcall(function() BeamRemote:FireServer(b.p) end)
                    swept = swept + 1
                    if swept >= 20 then break end
                    task.wait(0.15)
                end
            end
            task.wait(0.25)
        else
            task.wait(0.15)
        end
    end
end)

-- ============================================================================
-- PVP FARM (own tab). Damage is 100% server-authoritative: UseSkill sends only the skill NAME; the server
-- builds the hitbox from KaijuData at YOUR HRP*Offset and hits whoever is inside. No target/backstab logic
-- exists server-side, so "where" you stand is cosmetic for damage -- it only affects jitter/visuals. What
-- matters is: face the target, be close, same Y. We track the target PER FRAME (smooth) and spam skills.
-- ============================================================================
local pvpKills = 0
local pvpTargetName = "-"
local pvpHop   -- assigned later (needs httpGet, defined further down): hop to a different populated server
local function enemyList()
    local live = Workspace:FindFirstChild("Live")
    local out = {}
    if not live then return out end
    for _, m in ipairs(live:GetChildren()) do
        if m:IsA("Model") and m.Name ~= lp.Name and Players:FindFirstChild(m.Name) then   -- real players only, not NPCs
            local h = m:FindFirstChildWhichIsA("Humanoid")
            local rp = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart")
            if h and rp then out[#out + 1] = { m = m, rp = rp, h = h, name = m.Name, kaiju = m:GetAttribute("KaijuName") or "?" } end
        end
    end
    return out
end
local function enemyAlive(e)
    return e and e.m and e.m.Parent and e.rp and e.rp.Parent and e.h and e.h.Health > 0
end
local function shielded(e) return e and e.m and e.m:FindFirstChildOfClass("ForceField") ~= nil end
local function pvpSkipShield() return true end   -- always skip just-spawned/invuln targets (automatic)
-- ignore list: players picked in the L["Avoid Players"] multi-dropdown (never attack)
local function ignoreSet()
    local dd = Opt.k_pvp_ignore; local v = dd and dd.Value
    if type(v) ~= "table" then return nil end
    local set, any = {}, false
    for k, val in pairs(v) do
        if val == true then set[k:lower()] = true; any = true
        elseif type(val) == "string" then set[val:lower()] = true; any = true end
    end
    return any and set or nil
end
-- optional kaiju filter (empty = any kaiju)
local function kaijuFilter()
    local dd = Opt.k_pvp_kaiju; local v = dd and dd.Value
    if type(v) ~= "table" then return nil end
    local set, any = {}, false
    for k, val in pairs(v) do
        if val == true then set[k] = true; any = true elseif type(val) == "string" then set[val] = true; any = true end
    end
    return any and set or nil
end
local function allKaiju()
    local out = {}
    local kd = RS:FindFirstChild("Shared") and RS.Shared:FindFirstChild("KaijuData")
    if kd then for _, c in ipairs(kd:GetChildren()) do out[#out + 1] = c.Name end end
    table.sort(out)
    return out
end

local function pickEnemy()
    local kf = kaijuFilter()
    local ig = ignoreSet()
    local list = {}
    for _, e in ipairs(enemyList()) do
        if e.h.Health > 0 and not (pvpSkipShield() and shielded(e)) and (not kf or kf[e.kaiju]) and not (ig and ig[e.name:lower()]) then list[#list + 1] = e end
    end
    if #list == 0 then return nil end
    local mode = (Opt.k_pvp_mode and Opt.k_pvp_mode.Value) or "Nearest"
    if mode == "Specific" then
        local want = Opt.k_pvp_target and Opt.k_pvp_target.Value
        for _, e in ipairs(list) do if e.name == want then return e end end
        return nil
    elseif mode == "Lowest Health" then
        local best, bestH
        for _, e in ipairs(list) do if not bestH or e.h.Health < bestH then best, bestH = e, e.h.Health end end
        return best
    elseif mode == "Random" then
        return list[math.random(1, #list)]
    else -- Nearest
        local me = rootPart(); if not me then return list[1] end
        local best, bestD
        for _, e in ipairs(list) do
            local d = (e.rp.Position - me.Position).Magnitude
            if not bestD or d < bestD then best, bestD = e, d end
        end
        return best
    end
end

-- where to sit relative to the target (all modes FACE the target)
local function standCFrame(e)
    local pos = e.rp.Position
    local ecf = e.rp.CFrame
    local dist = (Opt.k_pvp_dist and Opt.k_pvp_dist.Value) or 4
    local mode = (Opt.k_pvp_pos and Opt.k_pvp_pos.Value) or "Front"
    local sp
    if mode == "Back" then sp = pos - ecf.LookVector * dist          -- behind their facing
    elseif mode == "Side" then sp = pos + ecf.RightVector * dist       -- to their right
    elseif mode == "Above" then sp = pos + Vector3.new(0, math.max(dist, 8), 0)
    else sp = pos + ecf.LookVector * dist end                          -- Front (in front of them)
    if mode ~= "Above" then sp = Vector3.new(sp.X, pos.Y, sp.Z) end    -- match Y so the box covers them
    return CFrame.lookAt(sp, pos)
end
local function pvpMove(cf)
    local rp = rootPart(); if not rp then return end
    rp.CFrame = cf
    rp.AssemblyLinearVelocity = Vector3.zero
    rp.AssemblyAngularVelocity = Vector3.zero
end
local function pvpNoclip()
    local c = liveModel(); if not c then return end
    for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end
end

local pvpCurrent = nil
-- per-frame positioning = smooth tracking (no 10Hz jitter); skill spam stays on the loop below
track(RunService.Heartbeat:Connect(function()
    if not (pvpFarming and isSpawned() and enemyAlive(pvpCurrent)) then return end
    pvpNoclip()
    pvpMove(standCFrame(pvpCurrent))
end))

-- ---- LEFT: targeting + combat ----
local PvpTargetBox = PvpTab:AddLeftGroupbox(L["Targeting"])
PvpTargetBox:AddDropdown("k_pvp_mode", { Values = { "Nearest", "Lowest Health", "Specific", "Random" }, Default = "Nearest", Text = L["Target"] })
PvpTargetBox:AddDropdown("k_pvp_target", { Values = {}, Default = "", AllowNull = true, Text = L["Specific Player"] })
PvpTargetBox:AddDropdown("k_pvp_kaiju", { Values = allKaiju(), Default = {}, Multi = true, AllowNull = true, Text = L["Only Kaiju"], Tooltip = L["Empty = any kaiju. Pick some to only hunt those."] })
PvpTargetBox:AddDropdown("k_pvp_ignore", { Values = {}, Default = {}, Multi = true, AllowNull = true, Text = L["Avoid Players"], Tooltip = L["Players here are never attacked"] })

local PvpCombatBox = PvpTab:AddLeftGroupbox(L["Combat"])
PvpCombatBox:AddDropdown("k_pvp_skills", { Values = SKILLS, Default = { ["Attack1"] = true, ["Attack2"] = true, ["Attack3"] = true }, Multi = true, AllowNull = true, Text = L["Attacks"], Tooltip = L["Which skills to use on players"] })
PvpCombatBox:AddDropdown("k_pvp_pos", { Values = { "Front", "Back", "Side", "Above" }, Default = "Front", Text = L["Position"] })
PvpCombatBox:AddSlider("k_pvp_dist", { Text = L["Stand Distance"], Default = 5, Min = 2, Max = 30, Rounding = 0 })

-- ---- RIGHT: warning + actions + status ----
local PvpWarn = PvpTab:AddRightGroupbox(L["Read First"])
PvpWarn:AddLabel(L["Attacking other players is PvP.\nIt can get you reported and BANNED.\nUse at your own risk."], true)

local PvpBox = PvpTab:AddRightGroupbox(L["Actions"])
PvpBox:AddToggle("k_pvp", {
    Text = L["Farm Players"], Default = false,
    Callback = function(on)
        pvpFarming = on
        if on and Toggles.k_farm and Toggles.k_farm.Value then Toggles.k_farm:SetValue(false) end
        if on then sessionStart() else sessionPause() end
        notify(on and L["PvP farm on"] or L["PvP farm off"])
        if not on then pvpCurrent = nil; pvpTargetName = "-"; return end
        task.spawn(function()
            while pvpFarming do
                if not isSpawned() then
                    pvpCurrent = nil; pvpTargetName = "-"
                    if Toggles.k_respawn.Value then
                        if not ensureRespawn(selectedIsland()) then task.wait(0.5) end
                    else task.wait(1) end
                else
                    local e = pickEnemy()
                    if not e then
                        pvpCurrent = nil; pvpTargetName = "-"; task.wait(0.5)
                    else
                        pvpCurrent = e; pvpTargetName = e.name
                        local t0 = os.clock()
                        while pvpFarming and isSpawned() and enemyAlive(e) and os.clock() - t0 < 25 do
                            local ig = ignoreSet()
                            if ig and ig[e.name:lower()] then break end   -- added to ignore mid-fight -> drop them
                            fireReadySkill("k_pvp_skills")        -- positioning handled per-frame on Heartbeat
                            task.wait(0.1)
                        end
                        if e.h and e.h.Health <= 0 then pvpKills = pvpKills + 1 end   -- target went down while locked
                        pvpCurrent = nil
                        -- kill X players -> hop to a fresh populated server
                        if Toggles.k_pvp_hop and Toggles.k_pvp_hop.Value and pvpHop then
                            local need = (Opt.k_pvp_hopn and Opt.k_pvp_hopn.Value) or 5
                            if pvpKills >= need then
                                notify(L["Hopping after "] .. pvpKills .. L[" downs"])
                                pvpKills = 0
                                pvpHop()
                                task.wait(3)
                            end
                        end
                    end
                end
            end
        end)
    end,
})
PvpBox:AddToggle("k_pvp_esp", { Text = L["Player ESP"], Default = false })
PvpBox:AddDivider()
PvpBox:AddToggle("k_pvp_hop", { Text = L["Hop After X Downs"], Default = false, Tooltip = L["After X downs, jump to a different populated server (spreads reports, fresh targets)"] })
PvpBox:AddSlider("k_pvp_hopn", { Text = L["Downs Before Hop"], Default = 5, Min = 1, Max = 50, Rounding = 0 })

local PvpInfo = PvpTab:AddRightGroupbox(L["Status"])
local pvpTargetLbl = PvpInfo:AddLabel(L["Target: -"])
local pvpKillsLbl = PvpInfo:AddLabel(L["Downs: 0"])
local pvpCountLbl = PvpInfo:AddLabel(L["Players nearby: 0"])

-- keep the Specific-player dropdown populated
task.spawn(function()
    local last = ""
    while RUNNING do
        local names = {}
        for _, e in ipairs(enemyList()) do names[#names + 1] = e.name end
        table.sort(names)
        local sig = table.concat(names, "|")
        if sig ~= last then
            last = sig
            pcall(function() Opt.k_pvp_target:SetValues(names) end)
            pcall(function() Opt.k_pvp_ignore:SetValues(names) end)   -- Avoid Players list, live
        end
        pcall(function()
            pvpTargetLbl:SetText(L["Target: "] .. pvpTargetName)
            pvpKillsLbl:SetText(L["Downs: "] .. pvpKills)
            pvpCountLbl:SetText(L["Players nearby: "] .. #names)
        end)
        task.wait(1)
    end
end)

-- Player ESP (name + health + distance), colored by remaining health
local pespCache = {}
local function clearPEsp(x) pcall(function() x.hl:Destroy() end); pcall(function() x.bb:Destroy() end) end
local function hpColor(frac)
    frac = math.clamp(frac or 1, 0, 1)
    return Color3.fromRGB(math.floor(255 * (1 - frac)), math.floor(200 * frac), 40)
end
local function makePEsp(m)
    local hl = Instance.new("Highlight")
    hl.FillColor = Color3.fromRGB(255, 60, 60); hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.FillTransparency = 0.65; hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Adornee = m; hl.Parent = m
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(210, 40); bb.StudsOffset = Vector3.new(0, 6, 0); bb.AlwaysOnTop = true
    bb.Adornee = m.PrimaryPart or m:FindFirstChild("HumanoidRootPart") or m:FindFirstChildWhichIsA("BasePart"); bb.Parent = m
    local tl = Instance.new("TextLabel")
    tl.Size = UDim2.fromScale(1, 1); tl.BackgroundTransparency = 1; tl.TextColor3 = Color3.fromRGB(255, 255, 255)
    tl.TextStrokeTransparency = 0.3; tl.Font = Enum.Font.GothamBold; tl.TextSize = 13; tl.Parent = bb
    return { hl = hl, bb = bb, tl = tl }
end
task.spawn(function()
    while RUNNING do
        if Toggles.k_pvp_esp and Toggles.k_pvp_esp.Value then
            local me = rootPart(); local myPos = me and me.Position
            local present = {}
            for _, e in ipairs(enemyList()) do
                if e.h.Health > 0 then
                    present[e.m] = true
                    local x = pespCache[e.m]
                    if not x or not (x.hl and x.hl.Parent) then
                        local ok, made = pcall(makePEsp, e.m)   -- one bad model can't kill the whole ESP loop
                        if ok and made then x = made; pespCache[e.m] = made else x = nil end
                    end
                    local frac = e.h.MaxHealth > 0 and (e.h.Health / e.h.MaxHealth) or 1
                    local dist = myPos and math.floor((e.rp.Position - myPos).Magnitude) or 0
                    if x then pcall(function()
                        x.tl.Text = string.format("%s  [%s]\nHP %d  |  %d studs", e.name, e.kaiju or "?", math.floor(e.h.Health), dist)
                        x.tl.TextColor3 = hpColor(frac)
                        x.hl.FillColor = hpColor(frac)
                    end) end
                end
            end
            for m, x in pairs(pespCache) do if not present[m] then clearPEsp(x); pespCache[m] = nil end end
        elseif next(pespCache) then
            for m, x in pairs(pespCache) do clearPEsp(x); pespCache[m] = nil end
        end
        task.wait(0.4)
    end
end)
-- destroy any ESP highlights/labels on unload or re-exec (they're parented to player models, not the GUI)
onClean(function() for m, x in pairs(pespCache) do clearPEsp(x) end; pespCache = {} end)

local InfoBox = Tab:AddLeftGroupbox(L["Statistics"])
local cellsLabel = InfoBox:AddLabel(L["Cells: 0"])
local buildLabel = InfoBox:AddLabel(L["Buildings Destroyed: 0"])
local timeLabel = InfoBox:AddLabel(L["Session Time: 00:00:00"])
local earnLabel = InfoBox:AddLabel(L["Cells Earned: 0"])
InfoBox:AddButton({ Text = L["Reset Session"], Func = function()
    sessionSeconds = 0
    earnedBase = getCells()
    farmClock = farming and os.clock() or nil
    notify(L["Session reset"])
end })
task.spawn(function()
    while RUNNING do
        local d = dataFolder()
        local bd
        if d then
            local inv = d:FindFirstChild("KaijuInventory")
            local kj = inv and inv:FindFirstChild(currentKaiju())
            local b = kj and kj:FindFirstChild("Building_Destroyed")
            bd = b and math.floor(b.Value)
        end
        pcall(function() cellsLabel:SetText(L["Cells: "] .. getCells()) end)
        pcall(function() buildLabel:SetText(L["Buildings Destroyed: "] .. (bd or 0)) end)
        pcall(function() timeLabel:SetText(L["Session Time: "] .. fmtTime(sessionElapsed())) end)
        pcall(function() earnLabel:SetText(L["Cells Earned: "] .. (earnedBase and (getCells() - earnedBase) or 0)) end)
        task.wait(1)
    end
end)

local flySpeed, walkSpeedVal = 120, 100
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local flyConn, flyVel, flyUp, flyDown, flyHover, flyGui = nil, Vector3.zero, false, false, false, nil
local function makeFlyButtons()
    if flyGui then return end
    flyGui = Instance.new("ScreenGui")
    flyGui.Name = "CW_Fly"
    flyGui.ResetOnSpawn = false
    flyGui.IgnoreGuiInset = true
    flyGui.Parent = lp:WaitForChild("PlayerGui")
    local function mk(text, yoff)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 72, 0, 72)
        b.AnchorPoint = Vector2.new(1, 1)
        b.Position = UDim2.new(1, -20, 1, yoff)
        b.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        b.BackgroundTransparency = 0.35
        b.TextColor3 = Color3.fromRGB(255, 255, 255)
        b.TextScaled = true
        b.Text = text
        b.Parent = flyGui
        return b
    end
    local up, down = mk("UP", -110), mk("DOWN", -28)
    local hover = mk("HOVER", -192)
    up.MouseButton1Down:Connect(function() flyUp = true end)
    up.MouseButton1Up:Connect(function() flyUp = false end)
    down.MouseButton1Down:Connect(function() flyDown = true end)
    down.MouseButton1Up:Connect(function() flyDown = false end)
    hover.MouseButton1Click:Connect(function()
        flyHover = not flyHover
        hover.BackgroundColor3 = flyHover and Color3.fromRGB(80, 140, 80) or Color3.fromRGB(25, 25, 25)
    end)
end
local function removeFlyButtons() if flyGui then flyGui:Destroy(); flyGui = nil end end
local function startFly()
    if flyConn then flyConn:Disconnect() end
    flyVel = Vector3.zero
    if isMobile then makeFlyButtons() end
    flyConn = track(RunService.RenderStepped:Connect(function(dt)
        local r, h = rootPart(), humanoid(); if not r then return end
        if h then h.PlatformStand = true end
        local c = liveModel()
        local sp = c and c:FindFirstChild("SwimmingPart")
        if sp then
            local bv = sp:FindFirstChild("SwimBv"); if bv then bv.MaxForce = Vector3.zero end
            local bg = sp:FindFirstChild("SwimBg"); if bg then bg.MaxTorque = Vector3.zero end
        end
        local cam = Workspace.CurrentCamera.CFrame
        local dir = Vector3.zero
        if isMobile then
            if not flyHover then dir += cam.LookVector end
            if flyUp then dir += Vector3.yAxis end
            if flyDown then dir -= Vector3.yAxis end
        else
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.Q) then dir -= Vector3.yAxis end
        end
        local target = (dir.Magnitude > 0) and dir.Unit * flySpeed or Vector3.zero
        flyVel = flyVel:Lerp(target, math.clamp(dt * 12, 0, 1))
        r.AssemblyLinearVelocity, r.AssemblyAngularVelocity = flyVel, Vector3.zero
    end))
end
local function stopFly()
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    local h = humanoid(); if h then h.PlatformStand = false end
    local r = rootPart(); if r then r.AssemblyLinearVelocity = Vector3.zero end
    removeFlyButtons()
end

local speedOn = false
local function swimPart() local c = liveModel(); return c and c:FindFirstChild("SwimmingPart") end
task.spawn(function()
    while RUNNING do
        if speedOn then
            local h = humanoid()
            if h then pcall(function() h.WalkSpeed = walkSpeedVal end) end
            local sp = swimPart()
            if sp and h and not flyConn then
                local bv = sp:FindFirstChild("SwimBv"); if bv then bv.MaxForce = Vector3.zero end
                local r = rootPart()
                if r then
                    local mv = h.MoveDirection
                    local horiz = (mv.Magnitude > 0) and (mv.Unit * walkSpeedVal) or Vector3.zero
                    r.AssemblyLinearVelocity = Vector3.new(horiz.X, 0, horiz.Z)
                end
            end
        end
        RunService.Heartbeat:Wait()
    end
end)

local noclipConn
local function setNoclip(on)
    if on then
        if noclipConn then noclipConn:Disconnect() end
        noclipConn = track(RunService.Stepped:Connect(function()
            local c = liveModel(); if not c then return end
            for _, p in ipairs(c:GetDescendants()) do if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end end
        end))
    elseif noclipConn then noclipConn:Disconnect(); noclipConn = nil end
end

local MoveTab = Window:AddTab(L["Movement"], "move")
local MoveBox = MoveTab:AddLeftGroupbox(L["Movement"])
MoveBox:AddToggle("k_fly", { Text = L["Flight"], Default = false, Callback = function(v) if v then startFly() else stopFly() end end })
MoveBox:AddSlider("k_flyspeed", { Text = L["Flight Speed"], Default = 120, Min = 20, Max = 250, Rounding = 0, Callback = function(v) flySpeed = v end })
MoveBox:AddToggle("k_speed", { Text = L["Fast Walk"], Default = false, Callback = function(v) speedOn = v end })
MoveBox:AddSlider("k_walkspeed", { Text = L["Walk Speed"], Default = 100, Min = 16, Max = 250, Rounding = 0, Callback = function(v) walkSpeedVal = v end })
MoveBox:AddToggle("k_noclip", { Text = L["No Clip"], Default = false, Callback = setNoclip })

local function antiLagOn() return Toggles.k_antilag and Toggles.k_antilag.Value end
local function applyAntiLag(o)
    if o:IsA("ParticleEmitter") or o:IsA("Trail") then
        pcall(function() o.Lifetime = NumberRange.new(0) end)
        pcall(function() o.Enabled = false end)
    elseif o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") or o:IsA("Beam") then
        pcall(function() o:Destroy() end)
    elseif o:IsA("BasePart") then
        pcall(function() o.CastShadow = false end)
        pcall(function() o.Material = Enum.Material.Plastic end)
        pcall(function() o.Reflectance = 0 end)
    elseif o:IsA("Decal") or o:IsA("Texture") then
        pcall(function() o.Transparency = 1 end)
    end
end
local antiLagConn
local function setAntiLag(on)
    if antiLagConn then antiLagConn:Disconnect(); antiLagConn = nil end
    if not on then return end
    local Lighting = game:GetService("Lighting")
    pcall(function() Lighting.GlobalShadows = false end)
    pcall(function() Lighting.FogEnd = 9e9 end)
    pcall(function() Lighting.FogStart = 9e9 end)
    pcall(function() settings().Rendering.QualityLevel = 1 end)
    for _, e in ipairs(Lighting:GetDescendants()) do
        if e:IsA("PostEffect") then pcall(function() e.Enabled = false end) end
    end
    pcall(function()
        local t = Workspace.Terrain
        t.WaterWaveSize = 0; t.WaterWaveSpeed = 0; t.WaterReflectance = 0; t.WaterTransparency = 1
    end)
    antiLagConn = track(Workspace.DescendantAdded:Connect(function(o)
        if antiLagOn() then applyAntiLag(o) end
    end))
    task.spawn(function()
        local n = 0
        for _, o in ipairs(Workspace:GetDescendants()) do
            if not antiLagOn() then break end
            applyAntiLag(o)
            n = n + 1
            if n % 400 == 0 then RunService.Heartbeat:Wait() end
        end
    end)
    task.spawn(function()
        while antiLagOn() do
            local terrain = Workspace:FindFirstChildOfClass("Terrain")
            if terrain then for _, o in ipairs(terrain:GetDescendants()) do applyAntiLag(o) end end
            task.wait(1)
        end
    end)
end

local _gd
local function gameData()
    if _gd ~= nil then return _gd or nil end
    local ok, d = pcall(function() return require(RS:WaitForChild("Shared"):WaitForChild("GameData")) end)
    _gd = (ok and type(d) == "table") and d or false
    return _gd or nil
end

local RedeemCode = Remotes:FindFirstChild("RedeemCode")
local function knownCodes()
    local list = {}
    local gd = gameData()
    if gd and type(gd.Code) == "table" then
        for code in pairs(gd.Code) do list[#list + 1] = code end
    end
    table.sort(list)
    return list
end
local function redeemOne(code)
    if not RedeemCode then return L["no redeem remote"] end
    local ok, a, b = pcall(function() return RedeemCode:InvokeServer("RedeemCode", code) end)
    if not ok then return L["error"] end
    return tostring(b or a or L["redeemed"])
end

local CodesTab = Window:AddTab(L["Codes"], "gift")
local CodesBox = CodesTab:AddLeftGroupbox(L["Redeem Codes"])
local codesLabel = CodesBox:AddLabel(L["Press List Codes to see them"], true)
CodesBox:AddButton({ Text = L["Redeem All Codes"], Func = function()
    task.spawn(function()
        local codes = knownCodes()
        if #codes == 0 then notify(L["No codes found"]); return end
        for _, code in ipairs(codes) do
            notify(code .. ": " .. redeemOne(code))
            task.wait(0.6)
        end
        notify(L["Tried "] .. #codes .. L[" codes"])
    end)
end })
CodesBox:AddButton({ Text = L["List Codes"], Func = function()
    local codes = knownCodes()
    pcall(function() codesLabel:SetText(#codes > 0 and (L["Codes: "] .. table.concat(codes, ", ")) or L["No codes found"]) end)
end })
local CustomBox = CodesTab:AddRightGroupbox(L["Custom Code"])
CustomBox:AddInput("k_code", { Text = L["Code"], Default = "", Placeholder = L["Type a code"] })
CustomBox:AddButton({ Text = L["Redeem Code"], Func = function()
    local c = optValue("k_code", "")
    if not c or c == "" then notify(L["Type a code first"]); return end
    notify(c .. ": " .. redeemOne(c))
end })

local STAFF_LISTS = { "Owner", "CoOwner", "Developer", "Special", "Youtuber" }
local _staff
local function staffSet()
    if _staff then return _staff end
    _staff = {}
    local gd = gameData()
    if gd then
        for _, key in ipairs(STAFF_LISTS) do
            local list = gd[key]
            if type(list) == "table" then
                for _, id in ipairs(list) do _staff[id] = key end
            end
        end
    end
    return _staff
end
local function staffRoleOf(plr) return staffSet()[plr.UserId] end
local ROLE_LABEL = { Owner = L["an Owner"], CoOwner = L["a Co Owner"], Developer = L["a Developer"], Special = L["a Special player"], Youtuber = L["a Content Creator"] }
local function kickSelf(name, role)
    pcall(function() lp:Kick(L["Staff Watch: "] .. name .. L[" is "] .. (ROLE_LABEL[role] or role) .. L[". You were removed so you do not get reported."]) end)
end
local staffConn
local function setStaffWatch(on)
    if staffConn then staffConn:Disconnect(); staffConn = nil end
    if not on then return end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local role = staffRoleOf(p)
            if role then kickSelf(p.Name, role); return end
        end
    end
    staffConn = track(Players.PlayerAdded:Connect(function(p)
        local role = staffRoleOf(p)
        if role then kickSelf(p.Name, role) end
    end))
end

local antiAfkCon
local function setAntiAfk(on)
    if getconnections then
        for _, c in getconnections(lp.Idled) do
            pcall(function() c:Disconnect() end)
        end
    end
    if antiAfkCon then antiAfkCon:Disconnect(); antiAfkCon = nil end
    if not on then return end
    antiAfkCon = track(lp.Idled:Connect(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.zero)
    end))
end

local function httpGet(url)
    local req = (syn and syn.request) or (http and http.request) or (fluxus and fluxus.request) or http_request or request
    if req then
        local ok, res = pcall(req, { Url = url, Method = "GET" })
        if ok and type(res) == "table" and res.Body then return res.Body end
    end
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok then return res end
    return nil
end
local hopping = false
local function joinLowest()
    if hopping then return end
    hopping = true
    local placeId = game.PlaceId
    local best, bestJob, cursor = nil, nil, ""
    for _ = 1, 12 do
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(placeId)
        if cursor ~= "" then url = url .. "&cursor=" .. cursor end
        local body = httpGet(url)
        if not body then break end
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok or type(data) ~= "table" then break end
        for _, s in ipairs(data.data or {}) do
            if type(s.playing) == "number" and s.id ~= game.JobId and s.playing < (s.maxPlayers or 999) then
                if not best or s.playing < best then best, bestJob = s.playing, s.id end
            end
        end
        if data.nextPageCursor and data.nextPageCursor ~= "" then cursor = data.nextPageCursor else break end
        task.wait(0.15)
    end
    if bestJob then
        notify(L["Joining emptiest server ("] .. tostring(best) .. L[" players)"])
        pcall(function() TeleportService:TeleportToPlaceInstance(placeId, bestJob, lp) end)
    else
        notify(L["No low server found, try again"])
    end
    hopping = false
end

-- PvP hop: jump to a DIFFERENT server that still has players to farm (not the emptiest)
pvpHop = function()
    if hopping then return end
    hopping = true
    local placeId = game.PlaceId
    local pool, cursor = {}, ""
    for _ = 1, 8 do
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100"):format(placeId)
        if cursor ~= "" then url = url .. "&cursor=" .. cursor end
        local body = httpGet(url)
        if not body then break end
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok or type(data) ~= "table" then break end
        for _, s in ipairs(data.data or {}) do
            if type(s.playing) == "number" and s.id ~= game.JobId
                and s.playing >= 2 and s.playing < (s.maxPlayers or 999) then
                pool[#pool + 1] = s.id                                  -- populated + not current + not full
            end
        end
        if #pool >= 40 then break end                                  -- enough to pick from
        if data.nextPageCursor and data.nextPageCursor ~= "" then cursor = data.nextPageCursor else break end
        task.wait(0.15)
    end
    if #pool > 0 then
        local job = pool[math.random(1, #pool)]                        -- random so we don't all pile into one
        notify(L["PvP hop -> new server ("] .. #pool .. L[" options)"])
        pcall(function() TeleportService:TeleportToPlaceInstance(placeId, job, lp) end)
    else
        notify(L["PvP hop: no populated server found"])
    end
    hopping = false
end

local SettingsTab = Window:AddTab(L["Settings"], "settings")
local StaffBox = SettingsTab:AddLeftGroupbox(L["Protection"])
StaffBox:AddToggle("k_antilag", { Text = L["Reduce Lag"], Default = false, Callback = setAntiLag })
StaffBox:AddToggle("k_antiafk", { Text = L["Anti Idle"], Default = true, Callback = setAntiAfk })
StaffBox:AddToggle("k_staffwatch", { Text = L["Leave When Staff Joins"], Default = true, Callback = setStaffWatch })
StaffBox:AddLabel(L["Leaves the server if an owner, co owner,\ndeveloper, content creator or special\nplayer is present."], true)

local ServerBox = SettingsTab:AddLeftGroupbox(L["Server"])
ServerBox:AddButton({ Text = L["Join Emptiest Server"], Func = function() task.spawn(joinLowest) end })
ServerBox:AddToggle("k_autohop", { Text = L["Leave Crowded Servers"], Default = false })
ServerBox:AddSlider("k_hopat", { Text = L["Leave At Player Count"], Default = 15, Min = 2, Max = 60, Rounding = 0 })
task.spawn(function()
    while RUNNING do
        if Toggles.k_autohop and Toggles.k_autohop.Value then
            if #Players:GetPlayers() >= ((Opt.k_hopat and Opt.k_hopat.Value) or 15) then
                joinLowest()
                task.wait(20)
            end
        end
        task.wait(5)
    end
end)

local function unload()
    farming = false
    pvpFarming = false
    pcall(function() if _G.__CW_KAIJU_CLEAN then _G.__CW_KAIJU_CLEAN() end end)   -- stop all loops + disconnect handlers
    pcall(function() Library:Unload() end)
end

local MenuBox = SettingsTab:AddRightGroupbox(L["Menu"])
MenuBox:AddLabel(L["Menu Toggle"]):AddKeyPicker("MenuKeybind", { Default = "RightShift", NoUI = true, Text = L["Menu Toggle"] })
MenuBox:AddButton(L["Unload"], unload)
Library.ToggleKeybind = Opt.MenuKeybind

local DISCORD_INVITE   = "https://discord.gg/YOUR_INVITE_HERE"
local FEEDBACK_URL     = "https://v0-secure-discord-proxy.vercel.app/api/v2sender"
local FEEDBACK_VERSION = "combowick-kaiju-2.0"
local _request = request or (syn and syn.request) or http_request
local function fbTrim(s) return (tostring(s or ""):gsub("^%s*(.-)%s*$", "%1")) end
local function fbHWID()
    local ok, id = pcall(function() return game:GetService("RbxAnalyticsService"):GetClientId() end)
    if ok and type(id) == "string" and id ~= "" then return id end
    return tostring(lp and lp.UserId or 0)
end
local FB_HWID = fbHWID()
local FB_ERRMAP = {
    empty = L["The message is empty."], no_links = L["Links are not allowed."],
    too_long = L["The message is too long (500 characters maximum)."],
    rate_limited = L["You have reached the limit of 3 messages. Please try again later."],
    busy = L["The server is busy. Please try again."], banned = L["You are not allowed to send feedback."],
    discord_error = L["Sending failed. Please try again."], network = L["Network error."],
    no_request = L["Your executor cannot send requests."], bad_response = L["The server returned an unexpected response."],
    unreachable = L["Your executor cannot reach the server (TLS error). Please try a different executor."],
}
local function sendFeedback(ftype, msg)
    if not _request then return false, "no_request" end
    local ok, res = pcall(function()
        return _request({
            Url = FEEDBACK_URL, Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = HttpService:JSONEncode({
                type = ftype, message = msg, hwid = FB_HWID,
                placeId = tostring(game.PlaceId), username = lp and lp.Name or "?",
                version = FEEDBACK_VERSION,
            }),
        })
    end)
    if not ok or not res then return false, "network" end
    if type(res) == "string" then return false, "unreachable" end
    if type(res) ~= "table" then return false, "network" end
    local code = res.StatusCode or res.status_code or res.Status or res.status
    if type(code) == "number" and code ~= 200 and code ~= 201 and code ~= 204 then return false, "http_" .. tostring(code) end
    local body = res.Body or res.body
    if type(body) ~= "string" or body == "" then return false, "bad_response" end
    local dok, data = pcall(function() return HttpService:JSONDecode(body) end)
    if not dok or type(data) ~= "table" then return false, "bad_response" end
    if data.success == true then return true end
    return false, tostring(data.error or "unknown")
end

local FG = SuggestTab:AddLeftGroupbox(L["Suggestions / Help"], "message-square")
FG:AddDropdown("FeedbackType", { Text = L["Type"], Values = { "Suggestion", "Bug", "Help" }, Default = "Suggestion", Callback = function() end })
FG:AddInput("FeedbackMsg", { Default = "", Numeric = false, Finished = false, ClearTextOnFocus = false, Text = L["Message"], Placeholder = L["Type your message (500 characters maximum, no links)"] })
local fbStatus = FG:AddLabel("", true)
local FEEDBACK_COOLDOWN, lastFeedback = 20, 0
FG:AddButton({
    Text = L["Send"],
    Func = function()
        local now = tick()
        if now - lastFeedback < FEEDBACK_COOLDOWN then
            pcall(function() fbStatus:SetText(string.format(L["Please wait %d seconds before sending again."], math.ceil(FEEDBACK_COOLDOWN - (now - lastFeedback)))) end)
            return
        end
        local ftype = tostring((Opt.FeedbackType and Opt.FeedbackType.Value) or "Suggestion"):lower()
        local msg = fbTrim((Opt.FeedbackMsg and Opt.FeedbackMsg.Value) or "")
        if msg == "" then pcall(function() fbStatus:SetText(L["The message is empty."]) end); return end
        if #msg > 500 then pcall(function() fbStatus:SetText(L["The message is too long (500 characters maximum)."]) end); return end
        local low = msg:lower()
        if low:find("http", 1, true) or low:find("discord.gg", 1, true) or low:find("www.", 1, true) or low:find(".gg/", 1, true) then
            pcall(function() fbStatus:SetText(L["Links are not allowed."]) end); return
        end
        pcall(function() fbStatus:SetText(L["Sending..."]) end)
        task.spawn(function()
            local sok, err = sendFeedback(ftype, msg)
            if sok then
                lastFeedback = tick()
                pcall(function() fbStatus:SetText(L["Sent. Thank you!"]) end)
                pcall(function() Opt.FeedbackMsg:SetValue("") end)
                notify(L["Your feedback was sent. Thank you!"])
            else
                pcall(function() fbStatus:SetText(FB_ERRMAP[err] or (L["Failed to send: "] .. tostring(err))) end)
            end
        end)
    end,
})
FG:AddLabel(L["Maximum 3 messages per hour. No links or mentions."], true)
local HelpGroup = SuggestTab:AddRightGroupbox(L["Help / FAQ"], "life-buoy")
HelpGroup:AddButton({ Text = L["Join Discord"], Tooltip = DISCORD_INVITE, Func = function()
    pcall(function() setclipboard(DISCORD_INVITE) end)
    notify(L["Discord link copied. Paste it into your browser."])
end })
HelpGroup:AddDivider()
HelpGroup:AddLabel(L["Have a suggestion or found a bug?\nChoose a type, type your message, and press Send."], true)

SaveManager:SetLibrary(Library)
ThemeManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind", "FeedbackType", "FeedbackMsg" })
ThemeManager:SetFolder("KaijuAlpha")
SaveManager:SetFolder("KaijuAlpha")
ThemeManager:ApplyToTab(SettingsTab)
SaveManager:BuildConfigSection(SettingsTab)
SaveManager:LoadAutoloadConfig()
setAntiAfk(Toggles.k_antiafk.Value)
setStaffWatch(Toggles.k_staffwatch.Value)
setAntiLag(Toggles.k_antilag.Value)

end


-- Execute the module immediately with Portuguese translations.
local __ok, __err = pcall(function()
    __CW_KAIJU_MAIN(L)
end)

if not __ok then
    warn("[COMBO_WICK] Falha ao iniciar a GUI:", __err)
end

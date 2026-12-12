-- Fearless Contract: local panel v4.7.0 (native buddy + linear camera aim + character ESP).
-- Runs locally. No server inventory writes, purchases, or remote equipment requests.
-- Native menu previews: skins, cards, sprays, buddies.
-- In-world application in this version: first-person weapons and gun buddies.
-- Local kill banner/chime and own weapon audio are adapted when the executor APIs are available.
-- World-space finisher effects still need the FinisherFx dispatcher source.
-- In-world card/spray replacement is not implemented.
-- World visuals: reversible night lighting and temporary tracers from native shot presentation.


local env: any = type(getgenv) == "function" and getgenv() or _G
do
    local previous=env.__CollectionVisual
    if type(previous)=="table" and type(previous.rigs)=="table" then
        env.__CollectionHitboxCatalog=type(env.__CollectionHitboxCatalog)=="table" and env.__CollectionHitboxCatalog or {}
        local universe=tostring(math.floor(tonumber(game.GameId) or 0))
        local keys=env.__CollectionHitboxCatalog[universe] or {}
        local seen={}; for _,key in ipairs(keys) do seen[key]=true end
        for _,rig in pairs(previous.rigs) do for _,point in ipairs(rig.points or {}) do
            local key=point.key
            if type(key)=="string" and #key<=160 and not seen[key] and #keys<384 then keys[#keys+1]=key; seen[key]=true end
        end end
        env.__CollectionHitboxCatalog[universe]=keys
    end
end
if env.__CollectionVisual and env.__CollectionVisual.destroy then
    assert(env.__CollectionVisual.version == 2,
        "Reentre na partida para limpar os modelos da v1 antes de atualizar.")
    assert(env.__CollectionVisual.destroy() ~= false,
        "A versao anterior ainda tem hooks pendentes de restauracao.")
end

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
assert(player, "Execute no cliente.")

local S: any = {
    version = 2,
    build = "4.7.0",
    active = false, installed = false, hooks = {}, patches = {},
    connections = {}, logs = {}, selections = {}, chromas = {},
    buddies = {}, wheel = {}, card = nil, revision = 0,
    metadata = setmetatable({}, {__mode = "k"}),
    stats = {renderCalls = 0, swaps = 0, selections = 0, buddyApplications = 0, cleanups = 0},
    cacheKeys = {}, allCacheKeys = {}, cacheSignatures = {},
    api = {}, original = {}, proxies = {},
    applied = {}, killEdits = setmetatable({}, {__mode = "k"}),
    buddyHandles = setmetatable({}, {__mode = "k"}),
    fallbackBuddies = setmetatable({}, {__mode = "k"}),
    killCallbackSources = {},
}
S.localChanged = Instance.new("BindableEvent")
env.__CollectionVisual = S

local gui = Instance.new("ScreenGui")
gui.Name = "CollectionVisualControl"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 150
gui.Parent = player:WaitForChild("PlayerGui")

S.aim = {enabled = false, showFov = true, teamCheck = true, visibleCheck = true,
    fov = 90, bone = "Todos", hitboxes = {"Todos"}, activation = "Always", smooth = 35,
    strength = 35, deadzone = 4, manualPriority = true, sticky = false,
    priority = "FOV", distance = 1500, minVisible = 0, switchDelay = 100, prediction = false, leadMs = 60,
    color = Color3.fromRGB(117, 224, 201)}
S.esp = {enabled = false, teamCheck = true, chams = true, visible = true, occluded = true,
    visibleMaterial = Enum.Material.SmoothPlastic, occludedMaterial = Enum.Material.SmoothPlastic,
    visibleColor = Color3.fromRGB(78, 232, 150), occludedColor = Color3.fromRGB(245, 83, 104),
    boxColor = Color3.fromRGB(155, 239, 211), nameColor = Color3.fromRGB(222, 230, 240), opacity = 0.88,
    name = true, box = true,
    details = false, distance = 1500, visibleOnly = false,
    boxStyle = "Full", thickness = 1, outline = true, filled = false, fillOpacity = 0.12,
    visibilityColors = false, hiddenBoxColor = Color3.fromRGB(241,132,149), textShadow = true,
    healthBar = false, healthNumbers = true, healthGradient = true, healthColor = Color3.fromRGB(91,227,136),
    snaplines = false, lineOrigin = "Bottom", offscreen = false, lineColor = Color3.fromRGB(190,203,216)}
S.appearance = {accent = Color3.fromRGB(165, 47, 59),keylist=true,keylistEmpty=false,keylistX=18,keylistY=170,reducedMotion=false}
S.trigger = {enabled = false, activation = "Always", teamCheck = true, delay = 120, interval = 150, distance = 1000}
S.rage={autowall=false,awMinDamage=15,silent=false,noRecoil=false,noSpread=false,autoFire=false,showFov=true,teamCheck=true,visibleCheck=true,
    fov=120,distance=1000,bone="Todos",hitboxes={"Todos"},fireDelay=80,fireInterval=150}
S.world={nightMode=false,nightStrength=.55,nightHour=0,nightColor=Color3.fromRGB(180,195,230),
    tracers=false,ownShots=true,otherShots=true,tracerTeamCheck=true,tracerWidth=.035,tracerDuration=.65,tracerRange=1500,
    ownColor=Color3.fromRGB(165,47,59),otherColor=Color3.fromRGB(245,190,96)}
S.rageHooks,S.rageContexts,S.rageMainThread={},setmetatable({},{__mode="k"}),{}
S.bhop={enabled=false,mode="Ambos"}
S.defaults = {aim = table.clone(S.aim), esp = table.clone(S.esp), appearance = table.clone(S.appearance), trigger = table.clone(S.trigger),rage=table.clone(S.rage),world=table.clone(S.world),bhop=table.clone(S.bhop)}
S.configOptions = {cosmetics = true, menu = true}
-- Native zones are usable before character rigs exist; specific bones are learned, cached and labelled by source.
S.hitboxLabels={Todos="Todas",["Hitbox/Head"]="Cabeça",["Hitbox/Body"]="Tronco",["Hitbox/Legs"]="Pernas"}
S.hitboxCatalog,S.hitboxLoaded={},{}
S.hitboxCatalogVersion=0
S.hitboxUniverse=tostring(math.floor(tonumber(game.GameId) or 0))

function S.hitboxLabel(key)
    return S.hitboxLabels[key] or key:gsub("^[^/]+/","")
end

function S.rememberHitboxKey(key)
    if type(key)~="string" or #key>160 or not key:match("^[%a]+/.+") then return false end
    local category=key:match("^([^/]+)/")
    if category~="Bone" and category~="Part" and category~="Joint" then return false end
    if S.hitboxCatalog[key] then return false end
    local count=0; for _ in pairs(S.hitboxCatalog) do count+=1 end
    if count>=384 then return false end
    S.hitboxCatalog[key]=true; S.hitboxCatalogDirty=true
    S.hitboxCatalogVersion+=1
    return true
end

function S.loadHitboxCatalog()
    if S.hitboxCatalogLoaded then return end
    S.hitboxCatalogLoaded=true
    env.__CollectionHitboxCatalog=type(env.__CollectionHitboxCatalog)=="table" and env.__CollectionHitboxCatalog or {}
    local cached=env.__CollectionHitboxCatalog[S.hitboxUniverse]
    if type(cached)=="table" then for _,key in ipairs(cached) do S.rememberHitboxKey(key) end end
    local read=env.readfile or readfile
    if type(read)=="function" then
        local ok,value=pcall(function()
            local text=read("CollectionVisual/Hitboxes-"..S.hitboxUniverse..".json")
            assert(type(text)=="string" and #text<=65536,"catálogo inválido")
            return game:GetService("HttpService"):JSONDecode(text)
        end)
        if ok and type(value)=="table" and value.schema==1 and tostring(value.gameId)==S.hitboxUniverse and type(value.keys)=="table" then
            for index,key in ipairs(value.keys) do if index>384 then break end; S.rememberHitboxKey(key) end
        end
    end
end

function S.flushHitboxCatalog(force)
    if not S.hitboxCatalogDirty or not force and os.clock()<(S.hitboxSaveAt or 0) then return end
    S.hitboxSaveAt=os.clock()+1
    local keys={}; for key in pairs(S.hitboxCatalog) do keys[#keys+1]=key end; table.sort(keys)
    env.__CollectionHitboxCatalog=type(env.__CollectionHitboxCatalog)=="table" and env.__CollectionHitboxCatalog or {}
    env.__CollectionHitboxCatalog[S.hitboxUniverse]=keys
    local write=env.writefile or writefile
    if type(write)~="function" then S.stats.hitboxStore="sessão"; S.hitboxCatalogDirty=false; return end
    local ok,err=pcall(function()
        local mkdir=env.makefolder or makefolder
        local isdir=env.isfolder or isfolder
        if type(mkdir)=="function" and (type(isdir)~="function" or not isdir("CollectionVisual")) then pcall(mkdir,"CollectionVisual") end
        local encoded=game:GetService("HttpService"):JSONEncode({schema=1,gameId=S.hitboxUniverse,keys=keys})
        local path="CollectionVisual/Hitboxes-"..S.hitboxUniverse..".json"
        write(path,encoded)
        local read=env.readfile or readfile
        if type(read)=="function" then assert(read(path)==encoded,"verificação do catálogo falhou") end
    end)
    S.stats.hitboxStore=ok and "arquivo" or "sessão"
    S.stats.hitboxCatalogError=not ok and tostring(err) or nil
    if ok then S.hitboxCatalogDirty=false end
end

function S.getNativeHitboxApi()
    if S.nativeHitboxApi then return S.nativeHitboxApi end
    if os.clock()<(S.hitboxApiRetry or 0) then return nil end
    S.hitboxApiRetry=os.clock()+1
    local ok,result=pcall(function()
        local shared=RS:FindFirstChild("Shared")
        local logic=shared and shared:FindFirstChild("Logic")
        local hitbox=logic and logic:FindFirstChild("Hitbox")
        local config=logic and logic:FindFirstChild("HitboxConfig")
        if not hitbox or not config then return nil end
        local api={logic=require(hitbox),config=require(config)}
        if type(api.logic.boxes)~="function" then return nil end
        return api
    end)
    if ok and result then S.nativeHitboxApi=result; S.nativeHitboxVersion=1 end
    return S.nativeHitboxApi
end

function S.nativeHitboxBoxes(character,root)
    local api=S.getNativeHitboxApi()
    if not api or not root or not root.Parent then return {} end
    local profile=workspace:GetAttribute("HitboxRig")=="Vane" and api.config or api.config.Slim
    return api.logic.boxes(root.CFrame,character:GetAttribute("Crouching")==true,profile)
end

function S.hitboxObjectAllowed(object,model)
    local current=object
    while current and current~=model do
        if current:IsA("Accessory") or current:IsA("Tool") then return false end
        local name=current.Name:lower()
        if name:find("weapon",1,true) or name:find("viewmodel",1,true) or name:find("buddy",1,true) or name=="gun" or name=="knife" then return false end
        current=current.Parent
    end
    return current==model
end

function S.catalogHitboxModel(model,loaded)
    if not loaded then
        local parent=model
        while parent do
            local name=parent.Name:lower()
            if parent:IsA("Tool") or parent:IsA("Accessory") or name:find("weapon",1,true) or name:find("viewmodel",1,true) or name:find("buddy",1,true) then return end
            parent=parent.Parent
        end
    end
    for index,object in ipairs(model:GetDescendants()) do
        if index>1200 then break end
        if S.hitboxObjectAllowed(object,model) then
            local category=object:IsA("Bone") and "Bone" or object:IsA("Motor6D") and "Joint" or object:IsA("BasePart") and object.Name~="HumanoidRootPart" and "Part" or nil
            if category then
                local key=category.."/"..object.Name
                S.rememberHitboxKey(key)
                if loaded then S.hitboxLoaded[key]=true end
            end
        end
    end
end

function S.collectHitboxCatalog(force)
    S.loadHitboxCatalog()
    local now=os.clock()
    if not force and now<(S.hitboxCollectAt or 0) then return end
    S.hitboxCollectAt=now+1
    S.getNativeHitboxApi()
    S.hitboxLoaded={}
    if S.refreshRigs then S.refreshRigs() end
    for _,rig in pairs(S.rigs or {}) do
        for _,point in ipairs(rig.points or {}) do S.rememberHitboxKey(point.key); S.hitboxLoaded[point.key]=true end
    end
    if player.Character then S.catalogHitboxModel(player.Character,true) end
    if now>=(S.hitboxTemplatesAt or 0) then
        S.hitboxTemplatesAt=now+15
        local roots={RS}
        local ok,starter=pcall(game.GetService,game,"StarterPlayer")
        if ok and starter then roots[#roots+1]=starter end
        local queue={}; for _,root in ipairs(roots) do queue[#queue+1]={object=root,depth=0} end
        local cursor,models=1,0
        while cursor<=#queue and cursor<=2500 do
            local record=queue[cursor]; cursor+=1
            local object=record.object
            local candidate=object:IsA("Model") and (object:FindFirstChildOfClass("Humanoid") or object:FindFirstChild("HumanoidRootPart"))
            if candidate and models<24 then S.catalogHitboxModel(object,false); models+=1
            elseif record.depth<7 then
                for _,child in ipairs(object:GetChildren()) do
                    if #queue>=2500 then break end
                    queue[#queue+1]={object=child,depth=record.depth+1}
                end
            end
        end
    end
end

function S.getHitboxEntries()
    S.collectHitboxCatalog(false)
    local entries,seen={},{}
    local function add(key,category,label,source)
        if seen[key] then return end
        seen[key]=true
        entries[#entries+1]={key=key,category=category,label=label or S.hitboxLabel(key),source=S.hitboxLoaded[key] and "carregado" or source}
    end
    add("Todos","native","Todas as hitboxes","sempre")
    for _,key in ipairs({"Hitbox/Head","Hitbox/Body","Hitbox/Legs"}) do add(key,"native",S.hitboxLabels[key],"nativo") end
    local keys={}; for key in pairs(S.hitboxCatalog) do keys[#keys+1]=key end
    for _,group in ipairs({"aim","rage"}) do
        for _,key in ipairs(S[group].hitboxes or {}) do if key~="Todos" and not S.hitboxLabels[key] then keys[#keys+1]=key end end
    end
    table.sort(keys)
    for _,key in ipairs(keys) do
        local kind=key:match("^([^/]+)/")
        add(key,kind=="Bone" and "bones" or kind=="Joint" and "joints" or "parts",nil,"salvo")
    end
    S.stats.bodyPointNames=#entries-1
    return entries
end

function S.getBoneNames()
    local names={}
    for _,entry in ipairs(S.getHitboxEntries()) do names[#names+1]=entry.key end
    return names
end

function S.normalizeHitboxes(values)
    local result, seen = {}, {}
    if type(values) ~= "table" then return {"Todos"} end
    for index, value in ipairs(values) do
        if index > 128 then break end
        if type(value) == "string" and #value > 0 and #value <= 160 then
            if value == "Todos" then return {"Todos"} end
            if not seen[value] then result[#result + 1] = value; seen[value] = true end
        end
    end
    return result
end

function S.isHitboxSelected(key,group)
    group=group or "aim"
    local settings=S[group]
    local values=settings.hitboxes
    if type(values)~="table" then return settings.bone=="Todos" or settings.bone==key end
    S.hitboxCaches=S.hitboxCaches or {}
    local cache=S.hitboxCaches[group]
    if not cache or cache.values~=values then
        cache={values=values,set={}}; S.hitboxCaches[group]=cache
        for _,value in ipairs(values) do cache.set[value]=true end
    end
    return cache.set.Todos==true or cache.set[key]==true
end

function S.hitboxSummary(group)
    local settings=S[group or "aim"]
    local values = settings.hitboxes
    if type(values) ~= "table" then return settings.bone or "Todos" end
    if table.find(values, "Todos") then return "Todas" end
    if #values == 0 then return "Nenhuma selecionada" end
    return #values == 1 and (S.hitboxLabel and S.hitboxLabel(values[1]) or values[1]) or (#values .. " selecionadas")
end

function S.toggleHitbox(name,group)
    local settings=S[group or "aim"]
    local values = S.normalizeHitboxes(settings.hitboxes or {settings.bone or "Todos"})
    local all = table.find(values, "Todos") ~= nil
    if name == "Todos" then values = all and {} or {"Todos"}
    else
        if all then values = {} end
        local index = table.find(values, name)
        if index then table.remove(values, index) else values[#values + 1] = name end
    end
    settings.hitboxes = S.normalizeHitboxes(values)
    settings.bone = #settings.hitboxes == 1 and settings.hitboxes[1] or "Multiplas"
    S.stopAim()
end


S.keybinds, S.bindTargets, S.heldBinds = {}, {}, {}
S.bindGroups = {aim = S.aim, trigger = S.trigger, esp = S.esp, options = S.configOptions,rage=S.rage,appearance=S.appearance,world=S.world,bhop=S.bhop}
function S.isPrimaryBind(id)
    return id=="aim.enabled" or id=="trigger.enabled" or id=="esp.enabled"
        or id=="rage.silent" or id=="rage.noRecoil" or id=="rage.noSpread" or id=="rage.autoFire"
end

function S.validBindKey(key)
    if type(key) ~= "string" or #key > 32 then return false end
    if key == "MouseButton1" or key == "MouseButton2" or key == "MouseButton3" then return true end
    if key == "" or key == "Insert" or key == "Escape" or key == "Backspace" or key == "Delete" or key == "Unknown" then return false end
    local ok, value = pcall(function() return Enum.KeyCode[key] end)
    return ok and value ~= nil
end
function S.bindKeyName(input)
    local kind = input.UserInputType
    if kind == Enum.UserInputType.Keyboard then return input.KeyCode.Name end
    for _, name in ipairs({"MouseButton1","MouseButton2","MouseButton3"}) do
        if kind == Enum.UserInputType[name] then return name end
    end
    return nil
end
function S.activationPressed(group)
    local bind=S.keybinds[group..".enabled"]
    if bind and (S.validBindKey(bind.key) or bind.mode=="Always") then return S[group].enabled end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
end
function S.setBoundValue(id, value)
    local entry = S.bindTargets[id]
    if not entry then return end
    if entry.change then entry.change(value) else entry.settings[entry.key] = value end
end
function S.manualBoundToggle(id)
    local entry,bind=S.bindTargets[id],S.keybinds[id]
    if not entry then return end
    if bind and bind.mode=="Always" then
        S.setBoundValue(id,true)
        S.log("Always mantém a função ligada. Escolha Toggle ou Hold para controlar a ativação.")
    elseif bind and bind.mode=="Hold" then
        S.log(S.validBindKey(bind.key) and "Hold: use a tecla definida para ativar." or "Hold: defina uma tecla para ativar ao segurar.")
    else S.setBoundValue(id,not entry.settings[entry.key]) end
end
function S.releaseKeybindHolds()
    for id in pairs(S.heldBinds) do S.setBoundValue(id, false) end
    table.clear(S.heldBinds)
    if S.refreshControls then S.refreshControls() end
end
function S.captureKeybind(id)
    if not S.isPrimaryBind(id) or not S.bindTargets[id] then return false end
    S.releaseKeybindHolds()
    local focused=UIS:GetFocusedTextBox()
    if focused then focused:ReleaseFocus() end
    S.hidePopups()
    S.capturingBind = id
    S.log("Pressione uma tecla ou botão do mouse. Esc cancela; Backspace remove. Insert fica reservado ao menu.")
    S.refreshControls()
    return true
end
function S.setBindMode(id,mode)
    if not S.isPrimaryBind(id) or not S.bindTargets[id] or mode~="Toggle" and mode~="Hold" and mode~="Always" then return end
    local wasHeld=S.heldBinds[id]~=nil
    S.heldBinds[id]=nil
    if wasHeld then S.setBoundValue(id,false) end
    local previous=S.keybinds[id] or {key=""}
    S.keybinds[id]={key=previous.key,mode=mode}
    if mode=="Always" then S.setBoundValue(id,true)
    elseif mode=="Hold" then S.setBoundValue(id,false) end
    S.refreshControls()
end
function S.handleBindBegan(input, processed)
    local key = S.bindKeyName(input)
    if S.capturingBind then
        local id = S.capturingBind
        if key == "Escape" then S.capturingBind=nil
        elseif key == "Backspace" or key == "Delete" then S.keybinds[id]=nil; S.capturingBind=nil
        elseif S.validBindKey(key) then
            local previous=S.keybinds[id]
            S.keybinds[id]={key=key,mode=previous and previous.mode or "Toggle"}
            if S.keybinds[id].mode=="Hold" then S.setBoundValue(id,false) end
            S.capturingBind=nil
        end
        S.refreshControls()
        return true
    end
    if not key or processed or S.menu.panel.Visible or not S.windowFocused or UIS:GetFocusedTextBox() or S.disposed then return false end
    local changed=false
    for id, bind in pairs(S.keybinds) do
        if bind.key == key and S.bindTargets[id] then
            local entry=S.bindTargets[id]
            if bind.mode == "Hold" and not S.heldBinds[id] then
                S.heldBinds[id]=key; S.setBoundValue(id,true); changed=true
            elseif bind.mode == "Toggle" then S.setBoundValue(id,not entry.settings[entry.key]); changed=true end
        end
    end
    if changed then S.refreshControls() end
    return changed
end
function S.handleBindEnded(input)
    local key = S.bindKeyName(input)
    local changed=false
    for id, held in pairs(S.heldBinds) do
        if held==key then S.setBoundValue(id,false); S.heldBinds[id]=nil; changed=true end
    end
    if changed then S.refreshControls() end
end
function S.encodeKeybinds(profile)
    local result={}
    for id, bind in pairs(S.keybinds) do
        local target=S.bindTargets[id]
        if target and S.isPrimaryBind(id) and (S.validBindKey(bind.key) or bind.key=="") then
            local mode: any = bind.mode
            result[id]={key=bind.key,mode=mode}
            if profile[target.group] then
                if mode=="Hold" then profile[target.group][target.key]=false
                elseif mode=="Always" then profile[target.group][target.key]=true end
            end
        end
    end
    return result
end
function S.applyKeybinds(values)
    S.releaseKeybindHolds()
    S.capturingBind=nil
    S.keybinds={}
    if type(values)~="table" then return end
    for id in pairs(S.bindTargets) do
        local value=values[id]
        if S.isPrimaryBind(id) and type(value)=="table" and (value.mode=="Toggle" or value.mode=="Hold" or value.mode=="Always")
            and (S.validBindKey(value.key) or value.key=="") then
            S.keybinds[id]={key=value.key,mode=value.mode}
            if value.mode=="Hold" then S.setBoundValue(id,false)
            elseif value.mode=="Always" then S.setBoundValue(id,true) end
        end
    end
end


S.palette = {
    {name = "Verde", color = Color3.fromRGB(78, 232, 150)},
    {name = "Vermelho", color = Color3.fromRGB(245, 83, 104)},
    {name = "Azul", color = Color3.fromRGB(83, 171, 255)},
    {name = "Roxo", color = Color3.fromRGB(183, 115, 255)},
    {name = "Branco", color = Color3.fromRGB(240, 244, 255)},
}
S.materials = {Enum.Material.SmoothPlastic, Enum.Material.DiamondPlate, Enum.Material.Granite}
S.chamsNames = {SmoothPlastic = "Liso", DiamondPlate = "Placas metálicas", Granite = "Granito"}
function S.chamsMaterial(value)
    local kind = typeof(value)
    local name = kind == "EnumItem" and value.Name or value
    for _, material in ipairs(S.materials) do if material.Name == name then return material end end
    return Enum.Material.SmoothPlastic
end
function S.chamsLabel(value)
    return S.chamsNames[S.chamsMaterial(value).Name]
end
function S.applyChamsAppearance(record, material, color, opacity, enabled)
    local part = record.copy
    material = S.chamsMaterial(material)
    if record.appearanceMaterial ~= material then
        part.MaterialVariant = ""
        part.Material, part.Reflectance = material, 0
        if part:IsA("MeshPart") then part.TextureID = "" end
        for _, mesh in ipairs(record.meshes or {}) do mesh.copy.TextureId = "" end
        record.appearanceMaterial = material
    end
    if record.appearanceColor ~= color then part.Color, record.appearanceColor = color, color end
    part.LocalTransparencyModifier = 0
    part.Transparency = enabled and 1 - math.clamp(opacity,0,1) or 1
end

function S.cloneChamPart(source)
    local archivable = source.Archivable
    local ok, result = pcall(function()
        source.Archivable = true
        return source:Clone()
    end)
    source.Archivable = archivable
    return ok and result or nil
end


-- Reference-inspired layout: charcoal, rose accents, two columns and bottom navigation.
local T = {
    bg = Color3.fromRGB(24, 24, 24), sidebar = Color3.fromRGB(29, 29, 29),
    header = Color3.fromRGB(33, 33, 33), card = Color3.fromRGB(33, 33, 33),
    field = Color3.fromRGB(26, 26, 26), border = Color3.fromRGB(46, 46, 46),
    text = Color3.fromRGB(226, 226, 226), muted = Color3.fromRGB(143, 143, 143), hover=Color3.fromRGB(40,40,40),
    rose = S.appearance.accent, roseLight = S.appearance.accent:Lerp(Color3.new(1, 1, 1), 0.24),
}
local themeLinks = {}
local function themed(object, property, light)
    themeLinks[#themeLinks + 1] = {object = object, property = property, light = light}
    return object
end
function S.applyAccent(color)
    S.appearance.accent, T.rose = color, color
    T.roseLight = color:Lerp(Color3.new(1, 1, 1), 0.24)
    for _, link in ipairs(themeLinks) do
        if link.object.Parent then
            if link.gradient then link.object.Color = ColorSequence.new(T.roseLight, T.rose)
            else link.object[link.property] = link.light and T.roseLight or T.rose end
        end
    end
    if S.menu then
        if S.refreshControls then S.refreshControls() end
        for _,record in pairs(S.menu.records or {}) do
            for id,entry in pairs(record.sectionButtons or {}) do
                entry.label.TextColor3=id==record.activeSubtab and T.roseLight or T.muted
                if entry.icon then entry.icon.setColor(id==record.activeSubtab and T.roseLight or T.muted) end
            end
        end
        for name, entry in pairs(S.menu.tabs) do
            entry.icon.setColor(name == S.menu.activeTab and T.roseLight or T.muted)
        end
    end
end

local function make(class, parent, properties)
    local object = Instance.new(class)
    for key, value in pairs(properties or {}) do object[key] = value end
    if parent and object:IsA("GuiObject") and not (properties and properties.LayoutOrder) then
        object.LayoutOrder = #parent:GetChildren() + 1
    end
    object.Parent = parent
    return object
end
local function round(object, radius)
    make("UICorner", object, {CornerRadius = UDim.new(0, radius or 5)})
end
local function outline(object, color, transparency)
    local border = make("UIStroke", object, {Color = color or T.border, Thickness = 1, Transparency = transparency or 0})
    if color == T.rose or color == T.roseLight then themed(border, "Color", color == T.roseLight) end
    return border
end
local function text(parent, value, position, size, fontSize)
    return make("TextLabel", parent, {Position = position, Size = size, BackgroundTransparency = 1,
        TextColor3 = T.text, Font = Enum.Font.Gotham, TextSize = fontSize or 12,
        TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Text = value})
end
local function bar(parent, position, size, color)
    local item = make("Frame", parent, {Position = position, Size = size, BackgroundColor3 = color or T.rose, BorderSizePixel = 0})
    if color == nil then themed(item, "BackgroundColor3") end
    return item
end

local function vectorIcon(parent, kind, position, size, color)
    local root = make("Frame", parent, {Position = position, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1})
    local unit, paint = size / 24, {}
    local function segment(x1, y1, x2, y2)
        local dx, dy = x2 - x1, y2 - y1
        local item = bar(root, UDim2.fromOffset((x1 + x2) * unit / 2, (y1 + y2) * unit / 2),
            UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) * unit, math.max(1, 1.6 * unit)), color)
        item.AnchorPoint, item.Rotation = Vector2.new(0.5, 0.5), math.deg(math.atan2(dy, dx))
        round(item, 1)
        paint[#paint + 1] = {object = item, property = "BackgroundColor3"}
        if kind == "hourglass" then themed(item, "BackgroundColor3", true) end
    end
    local function path(points)
        for index = 2, #points do segment(points[index - 1][1], points[index - 1][2], points[index][1], points[index][2]) end
    end
    local function ring(x, y, radius)
        local frame = make("Frame", root, {Position = UDim2.fromOffset((x - radius) * unit, (y - radius) * unit),
            Size = UDim2.fromOffset(radius * 2 * unit, radius * 2 * unit), BackgroundTransparency = 1})
        round(frame, radius * unit)
        local border = outline(frame, color)
        border.Thickness = math.max(1, 1.5 * unit)
        paint[#paint + 1] = {object = border, property = "Color"}
    end
    if kind == "aim" then
        ring(12, 12, 7); ring(12, 12, 2)
        segment(12, 1, 12, 6); segment(12, 18, 12, 23); segment(1, 12, 6, 12); segment(18, 12, 23, 12)
    elseif kind == "rage" then
        path({{12,2},{22,12},{12,22},{2,12},{12,2}})
        segment(12,6,12,18); segment(6,12,18,12)
    elseif kind == "eye" then
        path({{2,12},{6,7},{12,5},{18,7},{22,12},{18,17},{12,19},{6,17},{2,12}})
        ring(12, 12, 3.5)
    elseif kind == "gear" then
        ring(12, 12, 6.5); ring(12, 12, 2.5)
        for index = 0, 7 do
            local a = index * math.pi / 4
            segment(12 + math.cos(a) * 7, 12 + math.sin(a) * 7, 12 + math.cos(a) * 10, 12 + math.sin(a) * 10)
        end
    elseif kind == "folder" then
        path({{3,7},{3,20},{21,20},{21,6},{12,6},{10,3},{3,3},{3,7},{21,7}})
        segment(7, 12, 17, 12); segment(7, 16, 14, 16)
    elseif kind == "world" then
        ring(12,12,9); segment(3,12,21,12); path({{12,3},{8,7},{7,12},{8,17},{12,21},{16,17},{17,12},{16,7},{12,3}})
    elseif kind == "brush" then
        path({{8,14},{17,3},{21,7},{11,17},{8,14}}); path({{8,14},{4,16},{3,21},{8,20},{11,17}})
    elseif kind == "key" then
        ring(7,8,4); path({{10,11},{20,21},{22,19}}); segment(16,17,18,15)
    elseif kind == "hourglass" then
        path({{5,3},{5,5},{8,8},{16,16},{19,19},{19,21}})
        path({{19,3},{19,5},{16,8},{8,16},{5,19},{5,21}})
        segment(5, 3, 19, 3); segment(5, 21, 19, 21)
    elseif kind == "check" then path({{5,12},{10,17},{20,6}})
    elseif kind == "down" then path({{6,9},{12,15},{18,9}})
    elseif kind == "close" then segment(6, 6, 18, 18); segment(18, 6, 6, 18) end
    return {root = root, setColor = function(value)
        for _, item in ipairs(paint) do item.object[item.property] = value end
    end}
end

local menuDim=make("Frame",gui,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=90})
local panel = make("CanvasGroup", gui, {Name="CollectionPanel",Size=UDim2.fromOffset(960,660),
    Position=UDim2.fromOffset(20,20),BackgroundColor3=T.bg,BorderSizePixel=0,ZIndex=100,Visible=false,ClipsDescendants=true})
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
round(panel,7)
outline(panel,Color3.fromRGB(48,48,51))
local menuScale=make("UIScale",panel,{Scale=1})
S.menu={panel=panel,pages={},tabs={},records={},refresh={},scale=1,cardTargets={},searchEntries={},subtabs={}}
S.menu.motion=setmetatable({},{__mode="k"})
S.menu.open=false
S.menu.popupOrigins=setmetatable({},{__mode="k"})

function S.animateUI(object,goals,duration)
    if not object then return end
    local motions=S.menu.motion
    local immediate=S.appearance.reducedMotion or not S.menu.open and not panel.Visible
    if immediate or (duration or .16)<=0 then
        motions[object]=nil
        for key,value in pairs(goals) do object[key]=value end
        return
    end
    local old=motions[object]
    local same=old~=nil
    if old then for key,value in pairs(goals) do if old.goals[key]~=value then same=false; break end end end
    if same then return end
    local record={start={},goals={},elapsed=0,duration=duration or .16}
    if old then for key,value in pairs(old.goals) do record.goals[key]=value end end
    for key,value in pairs(goals) do record.goals[key]=value end
    for key in pairs(record.goals) do record.start[key]=object[key] end
    motions[object]=record
end

function S.tickMenuMotion(deltaTime)
    local dt=math.clamp(tonumber(deltaTime) or 0,0,.1)
    for object,record in pairs(S.menu.motion) do
        if not object.Parent then S.menu.motion[object]=nil
        else
            record.elapsed+=dt
            local progress=S.appearance.reducedMotion and 1 or math.clamp(record.elapsed/record.duration,0,1)
            local eased=1-(1-progress)^3
            for key,target in pairs(record.goals) do
                local start=record.start[key]
                if progress>=1 then object[key]=target
                elseif type(target)=="number" then object[key]=start+(target-start)*eased
                else object[key]=start:Lerp(target,eased) end
            end
            if progress>=1 then S.menu.motion[object]=nil end
        end
    end
    if not S.menu.open and panel.GroupTransparency>=.999 then panel.Visible=false end
    local help,ui=S.menu.help,S.menu.helpUI
    if S.refreshConfigButtons then S.refreshConfigButtons() end
    if S.menu.bonePicker and S.menu.bonePicker.Visible and S.refreshBoneList and S.menu.hitboxShownVersion~=S.hitboxCatalogVersion then S.refreshBoneList() end
    if S.menu.bindCount and os.clock()>=(S.menu.countAt or 0) then
        S.menu.countAt=os.clock()+.2
        local count=0
        for _,value in ipairs({S.aim.enabled,S.trigger.enabled,S.esp.enabled,S.rage.silent,S.rage.noRecoil,S.rage.noSpread,S.rage.autoFire,S.rage.autowall,S.world.nightMode,S.world.tracers,S.bhop.enabled}) do if value then count+=1 end end
        S.menu.bindCount.Text=count.." ligados · Insert"
    end
    if not ui then return end
    if not S.menu.open or not help or not help.anchor.Parent or os.clock()-help.since<.35 then ui.frame.Visible=false; return end
    local value=help.value()
    local height=math.clamp(math.ceil(#value/44)*14+24,42,164)
    ui.label.Text=value
    ui.frame.Size=UDim2.fromOffset(306,height)
    local mouse=UIS:GetMouseLocation()
    local x=(mouse.X-panel.AbsolutePosition.X)/S.menu.scale+12
    local y=(mouse.Y-panel.AbsolutePosition.Y)/S.menu.scale+16
    ui.frame.Position=UDim2.fromOffset(math.clamp(x,10,644),math.clamp(y,54,650-height))
    if not ui.frame.Visible then
        ui.frame.GroupTransparency=1; ui.frame.Visible=true
        S.animateUI(ui.frame,{GroupTransparency=0},.12)
    end
end

function S.bindMenuHelp(surface,value)
    surface.MouseEnter:Connect(function() S.menu.help={anchor=surface,value=value,since=os.clock()} end)
    surface.MouseLeave:Connect(function()
        if S.menu.help and S.menu.help.anchor==surface then S.menu.help=nil end
    end)
end

function S.bindMenuHover(button)
    button.AutoButtonColor=false
    button.MouseEnter:Connect(function() S.animateUI(button,{BackgroundColor3=T.hover},.12) end)
    button.MouseLeave:Connect(function() S.animateUI(button,{BackgroundColor3=T.field},.16) end)
end

function S.revealMenuPage(record,direction)
    if not record or not S.menu.open then return end
    local offset=(direction or 1)*28
    local baseX=record.baseX or 188
    S.menu.motion[record.frame]=nil
    record.frame.Position=UDim2.fromOffset(baseX+offset,64)
    record.frame.GroupTransparency=1
    S.animateUI(record.frame,{Position=UDim2.fromOffset(baseX,64),GroupTransparency=0},.22)
end

function S.revealMenuPopup(frame,freshPosition)
    local origin=S.menu.popupOrigins[frame]
    if not origin or freshPosition then origin=frame.Position; S.menu.popupOrigins[frame]=origin end
    S.menu.motion[frame]=nil
    frame.GroupTransparency=1
    frame.Position=UDim2.new(origin.X.Scale,origin.X.Offset,origin.Y.Scale,origin.Y.Offset+5)
    frame.Visible=true
    S.animateUI(frame,{GroupTransparency=0,Position=origin},.12)
end

local header=make("Frame",panel,{Size=UDim2.new(1,0,0,50),BackgroundColor3=T.header,BorderSizePixel=0,Active=true})
vectorIcon(header,"hourglass",UDim2.fromOffset(17,14),22,T.roseLight)
local title=text(header,"collection",UDim2.fromOffset(47,11),UDim2.fromOffset(115,27),19)
title.TextColor3=T.roseLight; themed(title,"TextColor3",true)
text(header,"v"..S.build,UDim2.fromOffset(163,16),UDim2.fromOffset(44,18),10).TextColor3=T.muted
local sectionTitle=text(header,"ASSISTÊNCIA",UDim2.fromOffset(227,14),UDim2.fromOffset(305,22),11)
sectionTitle.TextColor3=T.text
local contextHint=text(header,"CONFIGURAÇÃO GERAL",UDim2.new(1,-375,0,16),UDim2.fromOffset(200,18),9)
contextHint.TextXAlignment=Enum.TextXAlignment.Right
contextHint.TextColor3=T.muted
bar(header,UDim2.new(0,0,1,-1),UDim2.new(1,0,0,1)).BackgroundTransparency=.3
local strip=make("Frame",panel,{Position=UDim2.fromOffset(0,50),Size=UDim2.fromOffset(172,546),BackgroundColor3=T.sidebar,BorderSizePixel=0})
text(strip,"CATEGORIAS",UDim2.fromOffset(22,12),UDim2.fromOffset(130,19),9).TextColor3=T.muted
bar(strip,UDim2.new(1,-1,0,0),UDim2.new(0,1,1,0),T.border)
local previewButton=make("TextButton",header,{Position=UDim2.new(1,-211,0,12),Size=UDim2.fromOffset(128,26),
    BackgroundColor3=T.field,BorderSizePixel=0,Text="",Visible=false})
round(previewButton,3); outline(previewButton)
vectorIcon(previewButton,"eye",UDim2.fromOffset(8,5),16,T.muted)
text(previewButton,"Prévia do ESP",UDim2.fromOffset(30,0),UDim2.fromOffset(92,26),10)
S.menu.previewButton=previewButton
previewButton.Activated:Connect(function() S.toggleESPPreview() end)
local settingsButton=make("TextButton",header,{Position=UDim2.new(1,-72,0,12),Size=UDim2.fromOffset(26,26),BackgroundTransparency=1,Text="",AutoButtonColor=false})
vectorIcon(settingsButton,"gear",UDim2.fromOffset(4,4),18,T.muted)
S.menu.settingsButton=settingsButton
local status=text(panel,"Pronto. Insert abre e fecha o menu.",UDim2.fromOffset(16,565),UDim2.fromOffset(928,23),10)
status.TextColor3=T.muted
local footer=make("Frame",panel,{Position=UDim2.fromOffset(0,596),Size=UDim2.new(1,0,0,64),BackgroundColor3=T.header,BorderSizePixel=0})
bar(footer,UDim2.new(),UDim2.new(1,0,0,1)).BackgroundTransparency=.45
local userBadge=make("Frame",footer,{Position=UDim2.fromOffset(14,11),Size=UDim2.fromOffset(184,43),BackgroundColor3=T.card,BorderSizePixel=0})
userBadge.BackgroundTransparency=1
vectorIcon(userBadge,"aim",UDim2.fromOffset(9,10),21,T.roseLight)
text(userBadge,player.DisplayName or player.Name or "local",UDim2.fromOffset(39,5),UDim2.fromOffset(137,17),11)
S.menu.bindCount=text(userBadge,"Sessão local · Insert",UDim2.fromOffset(39,23),UDim2.fromOffset(137,14),9)
S.menu.bindCount.TextColor3=T.muted
S.menu.closingBlocker=make("TextButton",panel,{Size=UDim2.fromScale(1,1),Text="",BackgroundTransparency=1,AutoButtonColor=false,ZIndex=1000,Visible=false})
do
    local frame=make("CanvasGroup",panel,{Size=UDim2.fromOffset(306,80),BackgroundColor3=T.card,BorderSizePixel=0,ZIndex=600,Visible=false})
    round(frame,5); outline(frame)
    local label=text(frame,"",UDim2.fromOffset(12,10),UDim2.new(1,-24,1,-20),11)
    label.TextYAlignment=Enum.TextYAlignment.Top
    S.menu.helpUI={frame=frame,label=label}
end


local cursorModal = make("TextButton", panel, {Name = "MenuMouseRelease", Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Modal = true, ZIndex = 0, Visible = false})
local shade = make("TextButton", panel, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, ZIndex = 199, Visible = false})
S.menu.shade = shade
function S.hidePopups()
    S.menu.pointer = nil
    S.menu.help=nil
    if S.menu.helpUI then S.menu.helpUI.frame.Visible=false end
    shade.Visible = false
    for _, key in ipairs({"colorPicker", "bonePicker", "dropdown", "searchPopup","settingsSheet"}) do
        if S.menu[key] then S.menu[key].Visible = false end
    end
end
shade.Activated:Connect(S.hidePopups)
function S.refreshControls()
    if S.menu.bindCaptureOverlay then
        S.menu.bindCaptureOverlay.Visible=S.capturingBind~=nil
        local target=S.capturingBind and S.bindTargets[S.capturingBind]
        S.menu.bindCaptureLabel.Text="Pressione a tecla para "..(target and target.caption or "esta função").."\nEsc cancela · Backspace remove · Insert reservado"
    end
    for _, refresh in ipairs(S.menu.refresh) do refresh() end
    if S.menu.boneButton then S.menu.boneButton.Text = "Hitboxes: " .. S.hitboxSummary() end
    if S.menu.rageBoneButton then S.menu.rageBoneButton.Text="Hitboxes: "..S.hitboxSummary("rage") end
    if S.refreshESPPreview then S.refreshESPPreview() end
end
function S.fitMenu(viewport)
    if not viewport then
        local camera = workspace.CurrentCamera
        viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
    end
    if S.menu.viewport == viewport then return end
    if S.cancelMenuDrag then S.cancelMenuDrag() end
    S.menu.viewport = viewport
    local scale = math.max(0.1, math.min(1, (viewport.X - 24) / 960, (viewport.Y - 24) / 660))
    S.menu.scale, menuScale.Scale = scale, scale
    local position = panel.Position
    local x = S.menu.moved and position.X.Offset or (viewport.X - 960 * scale) * 0.5
    local y = S.menu.moved and position.Y.Offset or (viewport.Y - 660 * scale) * 0.5
    panel.Position = UDim2.fromOffset(math.clamp(x, 0, math.max(0, viewport.X - 960 * scale)),
        math.clamp(y, 0, math.max(0, viewport.Y - 660 * scale)))
end
function S.releaseMouse()
    cursorModal.Visible = false
    local previous = S.menu.mouseRestore
    S.menu.mouseRestore = nil
    if previous then UIS.MouseBehavior = previous.behavior; UIS.MouseIconEnabled = previous.icon end
end
function S.setMenuVisible(visible)
    visible=visible==true
    S.capturingBind=nil
    local focused=UIS:GetFocusedTextBox()
    if not visible and focused and focused:IsDescendantOf(panel) then focused:ReleaseFocus() end
    if visible and S.releaseKeybindHolds then S.releaseKeybindHolds() end
    if visible and S.releaseRageTrigger then S.releaseRageTrigger(); S.clearRageContexts() end
    if visible and S.stopTrigger then S.stopTrigger() end
    if S.cancelMenuDrag then S.cancelMenuDrag() end
    S.hidePopups()
    S.menu.open=visible
    S.menu.closingBlocker.Visible=not visible
    if visible then
        S.fitMenu()
        if not S.menu.mouseRestore then S.menu.mouseRestore={behavior=UIS.MouseBehavior,icon=UIS.MouseIconEnabled} end
        if not panel.Visible then panel.GroupTransparency=1 end
        panel.Visible,cursorModal.Visible=true,true
        UIS.MouseBehavior,UIS.MouseIconEnabled=Enum.MouseBehavior.Default,true
        S.animateUI(panel,{GroupTransparency=0},.18)
        S.animateUI(menuDim,{BackgroundTransparency=.6},.18)
        S.revealMenuPage(S.menu.records[S.menu.activeTab],1)
        if S.stopAim then S.stopAim() end
    else
        S.releaseMouse()
        S.animateUI(panel,{GroupTransparency=1},.14)
        S.animateUI(menuDim,{BackgroundTransparency=1},.14)
    end
end
local closeMenu = make("TextButton", header, {Position = UDim2.new(1, -36, 0, 12), Size = UDim2.fromOffset(25, 25),
    BackgroundTransparency = 1, Text = "", TextColor3 = T.muted, TextSize = 21, Font = Enum.Font.Gotham})
vectorIcon(closeMenu, "close", UDim2.fromOffset(4, 4), 17, T.muted)
closeMenu.Activated:Connect(function() S.setMenuVisible(false) end)

S.subtabDefinitions={
    Rage={{id="aim",label="General"},{id="weapon",label="Weapon"},{id="fire",label="Auto Fire"}},
    Aimbot={{id="aim",label="Aim Assist"},{id="trigger",label="Triggerbot"}},
    ESP={{id="player",label="Player"},{id="enemy",label="Enemy"},{id="world",label="World"}},
    Misc={{id="collection",label="Collection"},{id="movement",label="Movement"},{id="tools",label="Tools"}},
    Configs={{id="profiles",label="Local"}}}

function S.subtabForCard(pageName,caption)
    local groups={
        Rage={["Autowall"]="aim",["Silent aim"]="aim",["No recoil"]="weapon",["No Spread"]="weapon",["Auto Fire"]="fire"},
        Aimbot={["Triggerbot"]="trigger",["Acionamento"]="trigger"},
        ESP={["FOV da mira"]="player",["FOV Rage"]="player",["Cenário"]="world",["Nightmode"]="world",["Bullet tracers"]="world",["Cores dos tracers"]="world",["World"]="world"},
        Misc={["Bunnyhop"]="movement",["Direção e passiva"]="movement",["Diagnóstico"]="tools",["Menu"]="tools",["Keylist"]="tools"},
        Configs={}}
    local defaults={Rage="aim",Aimbot="aim",ESP="enemy",Misc="collection",Configs="profiles"}
    return (groups[pageName] or {})[caption] or defaults[pageName]
end

function S.showSubtab(pageName,id)
    local record=S.menu.records[pageName]
    if not record then return false end
    if not record.sections[id] then id=record.defaultSubtab end
    local changed=record.activeSubtab~=id
    record.activeSubtab=id
    S.menu.subtabs[pageName]=id
    for key,section in pairs(record.sections) do
        section.frame.Visible=key==id
        if key==id and changed and section.basePosition and S.menu.open then
            section.frame.GroupTransparency=1
            section.frame.Position=UDim2.fromOffset(0,8)
            S.animateUI(section.frame,{GroupTransparency=0,Position=section.basePosition},.16)
        end
    end
    for key,entry in pairs(record.sectionButtons) do
        local selected=key==id
        if S.animateUI then S.animateUI(entry.button,{BackgroundTransparency=selected and 0 or 1},.14)
        else entry.button.BackgroundTransparency=selected and 0 or 1 end
        entry.label.TextColor3=selected and T.roseLight or T.muted
        entry.marker.Visible=selected
        if entry.icon then entry.icon.setColor(selected and T.roseLight or T.muted) end
    end
    if pageName=="ESP" and id~="enemy" and S.menu.espPreview then S.menu.espPreview.Visible=false end
    if S.menu.activeTab==pageName and S.menu.previewButton then S.menu.previewButton.Visible=pageName=="ESP" and id=="enemy" end
    if S.menu.activeTab==pageName and sectionTitle then
        local titles={Rage="RAGE",Aimbot="AIMBOT",ESP="VISUALS",Misc="MISC",Configs="CONFIGS"}
        sectionTitle.Text=titles[pageName].."  /  "..(record.sections[id].label or id)
    end
    S.hidePopups()
    return true
end

function S.captureMenuSubtabs()
    local result={}
    for name,record in pairs(S.menu.records) do
        if record.sections[record.activeSubtab] then result[name]=record.activeSubtab end
    end
    return result
end

function S.restoreMenuSubtabs(values)
    if type(values)~="table" then return end
    for name,record in pairs(S.menu.records) do
        local id=values[name]
        if type(id)=="string" and record.sections[id] then S.showSubtab(name,id) end
    end
end


local function page(name)
    local baseX=name=="Configs" and 16 or 188
    local frame=make("CanvasGroup",panel,{Position=UDim2.fromOffset(baseX,64),Size=UDim2.fromOffset(name=="Configs" and 928 or 756,496),
        BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ClipsDescendants=true})
    local nav=make("ScrollingFrame",strip,{Position=UDim2.fromOffset(10,39),Size=UDim2.new(1,-20,1,-50),
        BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=T.rose,
        CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y,Visible=false})
    make("UIListLayout",nav,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
    themed(nav,"ScrollBarImageColor3")
    local record={name=name,baseX=baseX,frame=frame,nav=nav,cards={},cardMap={},sections={},sectionButtons={},activeSubtab="",defaultSubtab=name=="ESP" and "enemy" or S.subtabDefinitions[name][1].id}
    S.menu.pages[name],S.menu.records[name]=frame,record
    for _,spec in ipairs(S.subtabDefinitions[name]) do
        local content=make("CanvasGroup",frame,{Size=UDim2.fromScale(1,1),Position=UDim2.new(),BackgroundTransparency=1,BorderSizePixel=0,Visible=false})
        local section={frame=content,columns={},cards={},label=spec.label,basePosition=UDim2.new()}
        record.sections[spec.id]=section
        for index=1,2 do
            local column=make("ScrollingFrame",content,{Position=UDim2.new((index-1)/2,index==1 and 0 or 6,0,0),Size=UDim2.new(.5,-6,1,0),
                BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=T.rose,CanvasSize=UDim2.new(),
                AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollingDirection=Enum.ScrollingDirection.Y})
            themed(column,"ScrollBarImageColor3")
            make("UIPadding",column,{PaddingRight=UDim.new(0,4),PaddingBottom=UDim.new(0,12)})
            make("UIListLayout",column,{Padding=UDim.new(0,13),SortOrder=Enum.SortOrder.LayoutOrder})
            section.columns[index]=column
        end
        local button=make("TextButton",nav,{Size=UDim2.new(1,-2,0,38),BackgroundColor3=T.card,BackgroundTransparency=1,BorderSizePixel=0,Text="",AutoButtonColor=false})
        round(button,5)
        local icons={player="aim",enemy="eye",world="world",aim="aim",weapon="rage",fire="rage",trigger="aim",collection="brush",tools="gear",profiles="folder",menu="gear",binds="key"}
        local icon=vectorIcon(button,icons[spec.id] or "gear",UDim2.fromOffset(12,10),17,T.muted)
        local label=text(button,spec.label,UDim2.fromOffset(39,0),UDim2.new(1,-46,1,0),11)
        local marker=bar(button,UDim2.fromOffset(0,10),UDim2.fromOffset(2,18)); marker.Visible=false
        record.sectionButtons[spec.id]={button=button,label=label,marker=marker,icon=icon}
        button.Activated:Connect(function() S.showSubtab(name,spec.id) end)
        button.MouseEnter:Connect(function() if record.activeSubtab~=spec.id then S.animateUI(button,{BackgroundTransparency=.35},.12) end end)
        button.MouseLeave:Connect(function() if record.activeSubtab~=spec.id then S.animateUI(button,{BackgroundTransparency=1},.16) end end)
    end
    return record
end
local ragePage,aimPage,espPage,miscPage,configPage=page("Rage"),page("Aimbot"),page("ESP"),page("Misc"),page("Configs")

function S.focusCard(record,card)
    local target=record.cardMap and record.cardMap[card]
    local changed=target and record.activeSubtab~=target.section
    if changed then S.showSubtab(record.name,target.section) end
    local function scroll()
        if S.disposed or target and record.activeSubtab~=target.section then return end
        local column=card.Parent
        local offset=(card.AbsolutePosition.Y-column.AbsolutePosition.Y)/S.menu.scale
        local position=Vector2.new(0,math.max(0,column.CanvasPosition.Y+offset-2))
        if S.animateUI then S.animateUI(column,{CanvasPosition=position},.16) else column.CanvasPosition=position end
        record.activeCard=card
        if card.GetChildren then for _,item in ipairs(card:GetChildren()) do if item:IsA("UIStroke") then
            item.Color=T.rose; S.animateUI(item,{Color=T.border},.65); break
        end end end
    end
    if changed then task.defer(scroll) else scroll() end
end


function S.menuSearchFold(value)
    value=tostring(value):lower()
    for _,pair in ipairs({{"á","a"},{"à","a"},{"â","a"},{"ã","a"},{"é","e"},{"ê","e"},{"í","i"},{"ó","o"},{"ô","o"},{"õ","o"},{"ú","u"},{"ç","c"},
        {"Á","a"},{"À","a"},{"Â","a"},{"Ã","a"},{"É","e"},{"Ê","e"},{"Í","i"},{"Ó","o"},{"Ô","o"},{"Õ","o"},{"Ú","u"},{"Ç","c"}}) do value=value:gsub(pair[1],pair[2]) end
    return value
end
function S.registerMenuControl(parent,label)
    local target=S.menu.cardTargets[parent]
    if not target then return end
    local aliases={Rage="rage silent recoil auto fire",Aimbot="mira aim aimbot",ESP="visuais visuals esp",Misc="misc skins cosméticos movimento bunnyhop bhop wasd viewangles planar",Configs="configs perfis keybinds"}
    local fold=S.menuSearchFold(label)
    local identity=target.page.."/"..target.title.."/"..fold
    S.menu.searchSeen=S.menu.searchSeen or {}
    if S.menu.searchSeen[identity] then return end
    S.menu.searchSeen[identity]=true
    S.menu.searchEntries[#S.menu.searchEntries+1]={label=label,page=target.page,title=target.title,card=target.card,section=target.section,sectionLabel=target.sectionLabel,openSettings=target.openSettings,
        fold=fold,haystack=S.menuSearchFold(label.." "..target.title.." "..(target.sectionLabel or "").." "..(aliases[target.page] or target.page))}
end
function S.findMenuEntries(query)
    if type(query)~="string" or #query>96 then return {} end
    query=S.menuSearchFold(query):match("^%s*(.-)%s*$") or ""
    if query=="" then return {} end
    local result={}
    for index,entry in ipairs(S.menu.searchEntries) do
        local matches=true
        for word in query:gmatch("%S+") do if not entry.haystack:find(word,1,true) then matches=false; break end end
        if matches then result[#result+1]={entry=entry,score=entry.fold:find(query,1,true) and 0 or 1,index=index} end
    end
    table.sort(result,function(a,b) if a.score~=b.score then return a.score<b.score end; return a.index<b.index end)
    local entries={}
    for index=1,math.min(8,#result) do entries[index]=result[index].entry end
    return entries
end
local function card(record,columnIndex,caption,hint)
    local distribution={Rage={["Autowall"]=2,["Silent aim"]=1,["No recoil"]=2,["No Spread"]=1,["Auto Fire"]=1},
        Aimbot={["Assistência"]=1,["Filtragem"]=1,["Suavização"]=2,["Movimento"]=2,["Triggerbot"]=1,["Alvo e FOV"]=1,["Seleção avançada"]=2},
        ESP={["Jogadores"]=1,["Caixa"]=1,["Chams"]=2,["Materiais"]=2,["Vida"]=1,["Indicadores"]=2},
        Misc={["Coleção"]=1,["Aplicação"]=2,["Bunnyhop"]=1,["Direção e passiva"]=2,["Diagnóstico"]=1,["Menu"]=2,["Keylist"]=2},
        Configs={["Configs locais"]=1,["Overlay"]=2,["Conteúdo do perfil"]=2,["Keybinds"]=2}}
    columnIndex=math.min(2,(distribution[record.name] or {})[caption] or columnIndex)
    local sectionId=S.subtabForCard(record.name,caption)
    local section=assert(record.sections[sectionId],"Subaba ausente: "..tostring(sectionId))
    local frame=make("Frame",section.columns[columnIndex],{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=T.card,BorderSizePixel=0})
    round(frame,5); outline(frame,T.border)
    make("UIPadding",frame,{PaddingBottom=UDim.new(0,10)})
    local top=make("Frame",frame,{Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,BorderSizePixel=0})
    local heading=text(top,caption,UDim2.fromOffset(13,0),UDim2.new(1,-26,1,0),12)
    heading.Font=Enum.Font.GothamMedium
    bar(frame,UDim2.fromOffset(13,30),UDim2.new(1,-26,0,1)).BackgroundTransparency=.7
    local body=make("Frame",frame,{Position=UDim2.fromOffset(14,39),Size=UDim2.new(1,-28,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundTransparency=1})
    make("UIListLayout",body,{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder})
    local target={page=record.name,title=caption,card=frame,section=sectionId,sectionLabel=section.label}
    record.cards[#record.cards+1]=target
    record.cardMap[frame]=target
    section.cards[#section.cards+1]=frame
    S.menu.cardTargets[body]=target
    S.registerMenuControl(body,caption)
    return body
end


function S.showTab(name)
    local previous=S.menu.activeTab
    S.menu.activeTab = name
    strip.Visible=name~="Configs"
    previewButton.Visible, contextHint.Visible = name == "ESP", name ~= "ESP"
    contextHint.Text = name == "Configs" and "PERFIS LOCAIS" or "CONFIGURAÇÃO GERAL"
    if name ~= "ESP" and S.menu.espPreview then S.menu.espPreview.Visible = false end
    S.hidePopups()
    S.refreshControls()
    for key, record in pairs(S.menu.records) do record.frame.Visible = key == name; record.nav.Visible = key == name end
    for key, entry in pairs(S.menu.tabs) do
        local selected = key == name
        S.animateUI(entry.button,{BackgroundTransparency=selected and 0 or 1},.16)
        entry.label.TextColor3 = selected and T.text or T.muted
        entry.icon.setColor(selected and T.roseLight or T.muted)
        entry.marker.Visible = selected
    end
    sectionTitle.Text = name == "Rage" and "RAGE  /  ARMA" or name == "Aimbot" and "ASSISTÊNCIA  /  LINEAR" or name == "ESP" and "VISUALS" or name == "Misc" and "MISC  /  COLEÇÃO" or "CONFIGS  /  PERFIS"
    local record = S.menu.records[name]
    if record then
        S.showSubtab(name,S.menu.subtabs[name] or record.defaultSubtab)
        if previous~=name then
            local order={Rage=1,Aimbot=2,ESP=3,Misc=4,Configs=5}
            S.revealMenuPage(record,not previous and 1 or order[name]>=order[previous] and 1 or -1)
        end
    end
end
for index, data in ipairs({{"Rage","rage","Rage"},{"Aimbot", "aim", "Aimbot"}, {"ESP", "eye", "Visuais"}, {"Misc", "gear", "Misc"}, {"Configs", "folder", "Configs"}}) do
    local name = data[1]
    local button = make("TextButton", footer, {Position = UDim2.fromOffset(218 + (index - 1) * 88, 7), Size = UDim2.fromOffset(82, 50),
        BackgroundColor3 = Color3.fromRGB(45, 43, 44), BackgroundTransparency = 1, BorderSizePixel = 0, Text = "", AutoButtonColor = false})
    round(button, 8)
    local icon = vectorIcon(button, data[2], UDim2.fromOffset(33, 4), 20, T.muted)
    local label = text(button, data[3], UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 16), 10)
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.Font = Enum.Font.GothamBold
    local marker = bar(button, UDim2.fromOffset(25, 48), UDim2.fromOffset(36, 2))
    marker.Visible = false
    S.menu.tabs[name] = {button = button, icon = icon, label = label, marker = marker}
    button.Activated:Connect(function() S.showTab(name) end)
    button.MouseEnter:Connect(function() if S.menu.activeTab~=name then S.animateUI(button,{BackgroundTransparency=.4},.12) end end)
    button.MouseLeave:Connect(function() if S.menu.activeTab~=name then S.animateUI(button,{BackgroundTransparency=1},.16) end end)
end

local function row(parent, caption, height)
    S.registerMenuControl(parent,caption)
    local frame = make("Frame", parent, {Size = UDim2.new(1, 0, 0, height or 29), BackgroundTransparency = 1})
    local label = text(frame, caption, UDim2.new(), UDim2.new(1, -108, 1, 0), 12)
    return frame, label
end
local function note(parent,value,height)
    local frame=make("Frame",parent,{Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,Active=true})
    local dot=text(frame,"i",UDim2.fromOffset(0,3),UDim2.fromOffset(13,14),9)
    dot.TextXAlignment=Enum.TextXAlignment.Center; dot.TextColor3=T.muted
    round(dot,7); outline(dot,T.border)
    local label=text(frame,value,UDim2.fromOffset(21,0),UDim2.new(1,-21,1,0),10)
    label.TextColor3=T.muted; label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd
    S.bindMenuHelp(frame,function() return label.Text end)
    return label
end
local function statusPanel(parent,message)
    local frame=make("Frame",parent,{Size=UDim2.new(1,0,0,58),BackgroundColor3=T.field,BorderSizePixel=0})
    round(frame,5)
    bar(frame,UDim2.fromOffset(0,10),UDim2.new(0,2,1,-20)).BackgroundTransparency=.25
    local label=text(frame,message,UDim2.fromOffset(13,7),UDim2.new(1,-24,1,-14),10)
    label.TextColor3=T.muted; label.TextYAlignment=Enum.TextYAlignment.Center
    S.bindMenuHelp(frame,function() return label.Text end)
    return label
end

local function action(parent, caption, callback)
    S.registerMenuControl(parent,caption)
    local button = make("TextButton", parent, {Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = T.field,
        BorderSizePixel = 0, Text = caption, TextColor3 = T.text, TextSize = 11, Font = Enum.Font.GothamBold})
    round(button, 4)
    outline(button)
    if callback then button.Activated:Connect(callback) end
    S.bindMenuHover(button)
    return button
end
local function toggle(parent,caption,settings,key,onChanged)
    S.registerMenuControl(parent,caption)
    local group
    for name,values in pairs(S.bindGroups) do if values==settings then group=name; break end end
    assert(group,"Grupo de atalhos ausente: "..caption)
    local id=group.."."..key
    local bindable=S.isPrimaryBind(id)
    if bindable then S.bindTargets[id]={settings=settings,key=key,group=group,caption=caption,change=onChanged} end
    local frame=make("Frame",parent,{Size=UDim2.new(1,0,0,29),BackgroundTransparency=1})
    local button=make("TextButton",frame,{Size=UDim2.new(1,bindable and -128 or 0,1,0),BackgroundTransparency=1,Text="",AutoButtonColor=false})
    local box=make("Frame",button,{Position=UDim2.fromOffset(0,8),Size=UDim2.fromOffset(13,13),BorderSizePixel=0})
    round(box,3); outline(box)
    local check=vectorIcon(box,"check",UDim2.new(),13,Color3.fromRGB(28,26,27)).root
    local label=text(button,caption,UDim2.fromOffset(23,0),UDim2.new(1,-23,1,0),11)
    label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd
    local hovered=false
    local bindButton,modeButton,arrow
    if bindable then
        bindButton=make("TextButton",frame,{Position=UDim2.new(1,-122,0,4),Size=UDim2.fromOffset(54,21),
            BackgroundColor3=T.field,BorderSizePixel=0,Text="[—]",Font=Enum.Font.Gotham,TextSize=9,TextColor3=T.muted,AutoButtonColor=false})
        round(bindButton,3); outline(bindButton); S.bindMenuHover(bindButton)
        modeButton=make("TextButton",frame,{Position=UDim2.new(1,-64,0,4),Size=UDim2.fromOffset(64,21),
            BackgroundColor3=T.field,BorderSizePixel=0,Text="Toggle",Font=Enum.Font.Gotham,TextSize=9,TextColor3=T.muted,AutoButtonColor=false})
        round(modeButton,3); outline(modeButton); S.bindMenuHover(modeButton)
        arrow=vectorIcon(modeButton,"down",UDim2.new(1,-13,0,7),8,T.muted)
    end
    local function refresh()
        local color=settings[key] and T.rose or hovered and T.hover or T.field
        S.animateUI(box,{BackgroundColor3=color},.12)
        check.Visible=settings[key]
        S.animateUI(label,{TextColor3=(settings[key] or hovered) and T.text or T.muted},.12)
        if not bindable then return end
        local bind=S.keybinds[id]
        local mode=bind and bind.mode or "Toggle"
        local always=mode=="Always"
        local names={MouseButton1="M1",MouseButton2="M2",MouseButton3="M3",LeftControl="LCtrl",RightControl="RCtrl",LeftShift="LShift",RightShift="RShift",LeftAlt="LAlt",RightAlt="RAlt"}
        local name=bind and bind.key~="" and (names[bind.key] or bind.key) or "—"
        bindButton.Text=always and "Sempre" or S.capturingBind==id and "[...]" or ("["..name.."]")
        bindButton.TextColor3=S.capturingBind==id and T.roseLight or T.muted
        bindButton.Active=not always
        modeButton.Text=mode.."  "
        modeButton.TextColor3=bind and T.roseLight or T.muted
        arrow.setColor(bind and T.roseLight or T.muted)
    end
    button.MouseEnter:Connect(function() hovered=true; refresh() end)
    button.MouseLeave:Connect(function() hovered=false; refresh() end)
    button.Activated:Connect(function()
        if bindable then S.manualBoundToggle(id)
        elseif onChanged then onChanged(not settings[key]) else settings[key]=not settings[key] end
        S.refreshControls()
    end)
    if bindable then
        bindButton.Activated:Connect(function()
            local bind=S.keybinds[id]
            if not bind or bind.mode~="Always" then S.captureKeybind(id) end
        end)
        local function chooseBindMode()
            local bind=S.keybinds[id]
            S.openDropdown(modeButton,{"Toggle","Hold","Always"},bind and bind.mode or "Toggle",
                function(mode) return mode=="Toggle" and "Toggle · alternar" or mode=="Hold" and "Hold · segurar" or "Always · sempre" end,
                function(mode) S.setBindMode(id,mode) end)
        end
        modeButton.Activated:Connect(chooseBindMode)
        bindButton.MouseButton2Click:Connect(chooseBindMode)
        S.bindMenuHelp(modeButton,function() return "Toggle: pressione para alternar. Hold: ativo enquanto segura. Always: ligado sem tecla." end)
    end
    S.menu.refresh[#S.menu.refresh+1]=refresh
    refresh()
end




S.menu.bindCaptureOverlay=make("TextButton",panel,{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(12,12,12),
    BackgroundTransparency=0.12,BorderSizePixel=0,Text="",ZIndex=500,Visible=false,Active=true,Modal=true})
round(S.menu.bindCaptureOverlay,9)
S.menu.bindCaptureLabel=text(S.menu.bindCaptureOverlay,"Pressione uma tecla",UDim2.fromScale(0.08,0.36),UDim2.fromScale(0.84,0.25),15)
S.menu.bindCaptureLabel.TextXAlignment=Enum.TextXAlignment.Center
S.menu.bindCaptureLabel.ZIndex=501
local dropdown = make("CanvasGroup", panel, {BackgroundColor3 = T.card, BorderSizePixel = 0, ZIndex = 310, Visible = false, Active = true})
round(dropdown, 5)
outline(dropdown, T.rose, 0.3)
S.menu.dropdown = dropdown
local dropList = make("ScrollingFrame", dropdown, {Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageColor3 = T.rose,
    CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y})
themed(dropList, "ScrollBarImageColor3")
make("UIListLayout", dropList, {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder})
function S.openDropdown(anchor, values, selected, describe, onSelect)
    S.hidePopups()
    for _, child in ipairs(dropList:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
    local scale = S.menu.scale
    local width, height = math.clamp(anchor.AbsoluteSize.X / scale, 160, 330), math.min(220, #values * 28 + 8)
    local x = (anchor.AbsolutePosition.X - panel.AbsolutePosition.X) / scale
    local y = (anchor.AbsolutePosition.Y - panel.AbsolutePosition.Y + anchor.AbsoluteSize.Y) / scale + 4
    if y + height > 588 then y = (anchor.AbsolutePosition.Y - panel.AbsolutePosition.Y) / scale - height - 4 end
    dropdown.Position = UDim2.fromOffset(math.clamp(x, 8, 952 - width), math.clamp(y, 46, 588 - height))
    dropdown.Size = UDim2.fromOffset(width, height)
    for _, value in ipairs(values) do
        local button = action(dropList, describe(value), function() onSelect(value); S.hidePopups() end)
        button.Size = UDim2.new(1, -4, 0, 26)
        button.TextColor3 = value == selected and T.roseLight or T.text
    end
    dropList.CanvasPosition = Vector2.zero
    dropdown.Visible, shade.Visible = true, true
    S.revealMenuPopup(dropdown,true)
end
local function choice(parent, caption, settings, key, values, describe)
    S.registerMenuControl(parent,caption)
    local frame = make("Frame", parent, {Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1})
    text(frame, caption, UDim2.new(), UDim2.new(1, 0, 0, 18), 12)
    local button = make("TextButton", frame, {Position = UDim2.fromOffset(0, 23), Size = UDim2.new(1, 0, 0, 24),
        BackgroundColor3 = T.field, BorderSizePixel = 0, Text = ""})
    round(button, 3)
    outline(button)
    local label = text(button, "", UDim2.fromOffset(8, 0), UDim2.new(1, -28, 1, 0), 11)
    label.TextColor3 = T.muted
    vectorIcon(button, "down", UDim2.new(1, -22, 0, 5), 14, T.muted)
    local function refresh() label.Text = describe(settings[key]) end
    button.Activated:Connect(function()
        S.openDropdown(button, values, settings[key], describe, function(value) settings[key] = value; refresh() end)
    end)
    S.menu.refresh[#S.menu.refresh + 1] = refresh
    refresh()
end

local function bindPointer(surface, update)
    surface.Active = true
    surface.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            S.menu.pointer = {input = input, update = update}
            update(input.Position)
        end
    end)
end
S.connections[#S.connections + 1] = UIS.InputChanged:Connect(function(input)
    local pointer = S.menu.pointer
    if pointer and (input.UserInputType == Enum.UserInputType.MouseMovement or input == pointer.input) then pointer.update(input.Position) end
end)
S.connections[#S.connections + 1] = UIS.InputEnded:Connect(function(input)
    local pointer = S.menu.pointer
    if pointer and (input.UserInputType == Enum.UserInputType.MouseButton1 or input == pointer.input) then S.menu.pointer = nil end
end)
S.connections[#S.connections + 1] = UIS.WindowFocusReleased:Connect(function() S.menu.pointer = nil end)

local function slider(parent, caption, settings, key, minimum, maximum, step)
    local frame, label = row(parent, caption, 42)
    label.Size = UDim2.new(1, -59, 0, 18)
    local input = make("TextBox", frame, {Position = UDim2.new(1, -47, 0, 0), Size = UDim2.fromOffset(47, 18),
        BackgroundColor3 = T.field, BorderSizePixel = 0, TextColor3 = T.muted, Font = Enum.Font.Gotham,
        TextSize = 10, ClearTextOnFocus = false})
    round(input, 3)
    outline(input)
    local hit = make("Frame", frame, {Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1})
    local rail = bar(hit, UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 4), T.field)
    round(rail, 3)
    outline(rail)
    local fill = bar(rail, UDim2.new(), UDim2.fromScale(0, 1))
    round(fill, 3)

    local thumb = bar(hit, UDim2.fromScale(0, 0.5), UDim2.fromOffset(4, 12), Color3.fromRGB(176, 176, 178))
    thumb.AnchorPoint = Vector2.new(0.5, 0.5)
    round(thumb, 1)
    local function refresh()
        local alpha = math.clamp((settings[key] - minimum) / (maximum - minimum), 0, 1)
        local speed=S.menu.pointer and .04 or .1
        S.animateUI(fill,{Size=UDim2.fromScale(alpha,1)},speed)
        S.animateUI(thumb,{Position=UDim2.fromScale(alpha,.5)},speed)
        input.Text = string.format(step >= 1 and "%.0f" or step < .01 and "%.3f" or "%.2f", settings[key])
    end
    local function setValue(value)
        if value and value == value and math.abs(value) < math.huge then
            settings[key] = math.clamp(minimum + math.floor((value - minimum) / step + 0.5) * step, minimum, maximum)
        end
        refresh()
    end
    bindPointer(hit, function(position)
        if hit.AbsoluteSize.X > 0 then
            setValue(minimum + math.clamp((position.X - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1) * (maximum - minimum))
        end
    end)
    input.FocusLost:Connect(function() setValue(tonumber(input.Text)) end)
    S.menu.refresh[#S.menu.refresh + 1] = refresh
    refresh()
end
local function colorHex(color)
    return string.format("#%02X%02X%02X", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
end
local function colorControl(parent, caption, settings, key)
    local frame = row(parent, caption, 26)
    local button = make("TextButton", frame, {Position = UDim2.new(1, -101, 0, 4), Size = UDim2.fromOffset(101, 18),
        BackgroundTransparency = 1, Text = ""})
    local code = text(button, "", UDim2.new(), UDim2.fromOffset(69, 18), 10)
    code.TextColor3 = T.muted
    local swatch = bar(button, UDim2.fromOffset(75, 1), UDim2.fromOffset(26, 16), settings[key])
    round(swatch, 3)
    outline(swatch, Color3.fromRGB(10, 10, 10))
    local function refresh() code.Text = colorHex(settings[key]); swatch.BackgroundColor3 = settings[key] end
    button.Activated:Connect(function()
        S.openColorPicker(caption, settings[key], function(color)
            settings[key] = color
            refresh()
            if settings == S.appearance then S.applyAccent(color) end
        end)
    end)
    S.menu.refresh[#S.menu.refresh + 1] = refresh
    refresh()
end

local colorPanel = Instance.new("CanvasGroup")
colorPanel.Name = "HSVColorPicker"
colorPanel.Position = UDim2.fromOffset(203, 144)
colorPanel.Size = UDim2.fromOffset(434, 280)
colorPanel.BackgroundColor3 = T.card
colorPanel.BorderSizePixel = 0
colorPanel.ZIndex = 210
colorPanel.Visible = false
colorPanel.Active = true
round(colorPanel, 8)
colorPanel.Parent = panel
S.menu.colorPicker = colorPanel
local colorTitle = text(colorPanel, "Cor", UDim2.fromOffset(14, 9), UDim2.new(1, -70, 0, 24), 14)
colorTitle.Font = Enum.Font.GothamBold
local closeColor = Instance.new("TextButton")
closeColor.Position = UDim2.new(1, -43, 0, 8)
closeColor.Size = UDim2.fromOffset(30, 26)
closeColor.BackgroundColor3 = T.header
closeColor.TextColor3 = Color3.new(1, 1, 1)
closeColor.Text = ""
closeColor.BorderSizePixel = 0
round(closeColor, 4)
closeColor.Parent = colorPanel
vectorIcon(closeColor, "close", UDim2.fromOffset(7, 5), 16, T.muted)
closeColor.Activated:Connect(S.hidePopups)

local sv = Instance.new("Frame")
sv.Position = UDim2.fromOffset(14, 44)
sv.Size = UDim2.fromOffset(250, 164)
sv.BorderSizePixel = 0
sv.ClipsDescendants = true
sv.Parent = colorPanel
local function gradientLayer(parent, color, rotation, first, last)
    local layer = Instance.new("Frame")
    layer.Size = UDim2.fromScale(1, 1)
    layer.BackgroundColor3 = color
    layer.BorderSizePixel = 0
    layer.Parent = parent
    local gradient = Instance.new("UIGradient")
    gradient.Rotation = rotation
    gradient.Transparency = NumberSequence.new(first, last)
    gradient.Parent = layer
    return layer
end
gradientLayer(sv, Color3.new(1, 1, 1), 0, 0, 1)
gradientLayer(sv, Color3.new(0, 0, 0), 90, 1, 0)
local svDot = Instance.new("Frame")
svDot.AnchorPoint = Vector2.new(0.5, 0.5)
svDot.Size = UDim2.fromOffset(9, 9)
svDot.BackgroundColor3 = Color3.new(0, 0, 0)
svDot.BackgroundTransparency = 0.3
svDot.ZIndex = 5
round(svDot, 9)
svDot.Parent = sv
local dotStroke = Instance.new("UIStroke")
dotStroke.Color = Color3.new(1, 1, 1)
dotStroke.Thickness = 2
dotStroke.Parent = svDot

local hue = Instance.new("Frame")
hue.Position = UDim2.fromOffset(14, 220)
hue.Size = UDim2.fromOffset(250, 18)
hue.BackgroundColor3 = Color3.new(1, 1, 1)
hue.BorderSizePixel = 0
hue.Parent = colorPanel
local rainbow = Instance.new("UIGradient")
local keys = {}
for index = 0, 6 do keys[#keys + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1)) end
rainbow.Color = ColorSequence.new(keys)
rainbow.Parent = hue
local hueThumb = Instance.new("Frame")
hueThumb.AnchorPoint = Vector2.new(0.5, 0.5)
hueThumb.Position = UDim2.fromScale(0, 0.5)
hueThumb.Size = UDim2.fromOffset(3, 24)
hueThumb.BackgroundColor3 = Color3.new(1, 1, 1)
hueThumb.BorderSizePixel = 0
hueThumb.Parent = hue
text(colorPanel, "Saturação / brilho acima · matiz abaixo", UDim2.fromOffset(14, 246), UDim2.fromOffset(250, 20), 10)

local preview = Instance.new("Frame")
preview.Position = UDim2.fromOffset(280, 44)
preview.Size = UDim2.fromOffset(126, 44)
preview.BorderSizePixel = 0
round(preview, 5)
preview.Parent = colorPanel
local rgbInputs = {}
local function colorInput(x, y, width)
    local input = Instance.new("TextBox")
    input.Position = UDim2.fromOffset(x, y)
    input.Size = UDim2.fromOffset(width, 28)
    input.BackgroundColor3 = T.field
    input.TextColor3 = T.text
    input.BorderSizePixel = 0
    input.Font = Enum.Font.Gotham
    input.TextSize = 12
    input.ClearTextOnFocus = false
    round(input, 4)
    input.Parent = colorPanel
    return input
end
for index, name in ipairs({"R", "G", "B"}) do
    text(colorPanel, name, UDim2.fromOffset(280 + (index - 1) * 44, 91), UDim2.fromOffset(38, 15), 10)
    rgbInputs[index] = colorInput(280 + (index - 1) * 44, 108, 38)
end
text(colorPanel, "HEX", UDim2.fromOffset(280, 142), UDim2.fromOffset(126, 15), 10)
local hexInput = colorInput(280, 160, 126)
text(colorPanel, "Predefinidas", UDim2.fromOffset(280, 192), UDim2.fromOffset(126, 15), 10)
text(colorPanel, "Aplicação em tempo real", UDim2.fromOffset(280, 241), UDim2.fromOffset(126, 28), 10)

local colorState
local function renderColor()
    if not colorState then return end
    local color = Color3.fromHSV(colorState.h, colorState.s, colorState.v)
    sv.BackgroundColor3 = Color3.fromHSV(colorState.h, 1, 1)
    svDot.Position = UDim2.fromScale(colorState.s, 1 - colorState.v)
    hueThumb.Position = UDim2.fromScale(colorState.h, 0.5)
    preview.BackgroundColor3 = color
    hexInput.Text = colorHex(color)
    for index, value in ipairs({color.R, color.G, color.B}) do
        rgbInputs[index].Text = tostring(math.floor(value * 255 + 0.5))
    end
    colorState.apply(color)
end
local function setColor(color)
    if not colorState then return end
    colorState.h, colorState.s, colorState.v = color:ToHSV()
    renderColor()
end
bindPointer(sv, function(position)
    if not colorState then return end
    colorState.s = math.clamp((position.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, 0, 1)
    colorState.v = 1 - math.clamp((position.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, 0, 1)
    renderColor()
end)
bindPointer(hue, function(position)
    if not colorState then return end
    colorState.h = math.clamp((position.X - hue.AbsolutePosition.X) / hue.AbsoluteSize.X, 0, 1)
    renderColor()
end)
for _, input in ipairs(rgbInputs) do
    input.FocusLost:Connect(function()
        local values = {}
        for index, field in ipairs(rgbInputs) do
            local value = tonumber(field.Text)
            if not value or value ~= value or math.abs(value) == math.huge then renderColor(); return end
            values[index] = math.clamp(math.floor(value + 0.5), 0, 255)
        end
        setColor(Color3.fromRGB(values[1], values[2], values[3]))
    end)
end
hexInput.FocusLost:Connect(function()
    local value = hexInput.Text:gsub("%s", ""):gsub("^#", "")
    if #value == 6 and value:match("^%x+$") then
        setColor(Color3.fromRGB(tonumber(value:sub(1, 2), 16), tonumber(value:sub(3, 4), 16), tonumber(value:sub(5, 6), 16)))
    else renderColor() end
end)
for index, preset in ipairs(S.palette) do
    local button = Instance.new("TextButton")
    button.Position = UDim2.fromOffset(280 + (index - 1) * 26, 211)
    button.Size = UDim2.fromOffset(22, 23)
    button.BackgroundColor3 = preset.color
    button.BorderSizePixel = 0
    button.Text = ""
    round(button, 3)
    button.Parent = colorPanel
    button.Activated:Connect(function() setColor(preset.color) end)
end
function S.openColorPicker(caption, color, apply)
    S.hidePopups()
    local h, s, v = color:ToHSV()
    colorState = {h = h, s = s, v = v, apply = apply}
    colorTitle.Text = caption
    colorPanel.Visible, shade.Visible = true, true
    S.revealMenuPopup(colorPanel)
    renderColor()
end



outline(colorPanel, T.rose, 0.2)

local aimGeneral = card(aimPage, 1, "Assistência", "Ativação e controle")
toggle(aimGeneral, "Ativar aimbot", S.aim, "enabled")
choice(aimGeneral, "Sem keybind", S.aim, "activation", {"Always", "Hold"}, function(value) return value == "Always" and "Sempre" or "Botão direito" end)
toggle(aimGeneral, "Priorizar meu mouse", S.aim, "manualPriority")
note(aimGeneral, "A keybind tem prioridade sobre Sem keybind. Priorizar meu mouse e menu aberto pausam a assistência.", 48)

local aimFilters = card(aimPage, 1, "Filtragem", "Equipe e visibilidade")
toggle(aimFilters, "Ignorar mesma equipe", S.aim, "teamCheck")
toggle(aimFilters, "Exigir alvo visível", S.aim, "visibleCheck")
toggle(aimFilters, "Estabilizar troca de alvo", S.aim, "sticky")
slider(aimFilters, "Zona livre (pixels)", S.aim, "deadzone", 0, 20, 1)
note(aimFilters, "A estabilização evita trocas rápidas, sem manter alvos fora do FOV ou sem visibilidade.", 28)

local aimTarget = card(aimPage, 2, "Alvo e FOV", "Alcance da assistência")
local boneButton = action(aimTarget, "Hitboxes: Todas", function() S.openBonePicker() end)
S.menu.boneButton = boneButton
slider(aimTarget, "FOV (raio em pixels)", S.aim, "fov", 1, 600, 1)
toggle(aimTarget, "Exibir círculo FOV", S.aim, "showFov")
colorControl(aimTarget, "Cor do círculo", S.aim, "color")

local aimMotion = card(aimPage, 2, "Suavização", "Acompanhamento leve")
slider(aimMotion, "Smooth", S.aim, "smooth", 0, 100, 1)
slider(aimMotion, "Força (%)", S.aim, "strength", 0, 100, 1)
note(aimMotion, "Smooth maior e força menor reduzem a puxada. A zona livre evita centralização exata.", 28)
S.menu.aimStatus = statusPanel(aimMotion,"Mira desligada")

local aimSelection = card(aimPage, 1, "Seleção avançada", "Prioridade e alcance")
local priorities = {FOV = "Mais perto da mira", Distance = "Menor distância", Balanced = "Equilibrado", Health = "Menor vida"}
choice(aimSelection, "Prioridade", S.aim, "priority", {"FOV","Distance","Balanced","Health"}, function(value) return priorities[value] or priorities.FOV end)
slider(aimSelection, "Distância máxima (studs)", S.aim, "distance", 50, 5000, 10)
slider(aimSelection, "Tempo visível mínimo (ms)", S.aim, "minVisible", 0, 1000, 10)
slider(aimSelection, "Espera para trocar (ms)", S.aim, "switchDelay", 0, 500, 10)
note(aimSelection, "A espera vale com estabilização ligada. FOV, distância e visibilidade são reavaliados para todos os alvos.", 40)
local aimPredict = card(aimPage, 2, "Movimento", "Antecipação opcional")
toggle(aimPredict, "Antecipar movimento", S.aim, "prediction")
slider(aimPredict, "Antecipação (ms)", S.aim, "leadMs", 0, 150, 5)
note(aimPredict, "Usa a velocidade real do personagem. Descarta avanços fora do FOV ou atrás de obstáculos quando o filtro visível está ligado.", 48)

local triggerCard=card(aimPage,1,"Triggerbot","Ativação e alvo")
toggle(triggerCard,"Ativar Triggerbot",S.trigger,"enabled",function(value) S.trigger.enabled=value; if not value and S.stopTrigger then S.stopTrigger() end end)
choice(triggerCard,"Sem keybind",S.trigger,"activation",{"Always","Hold"},function(value) return value=="Always" and "Sempre" or "Botão direito" end)
toggle(triggerCard,"Ignorar mesma equipe",S.trigger,"teamCheck")
slider(triggerCard,"Distância máxima (studs)",S.trigger,"distance",50,1000,10)
note(triggerCard,"Atira quando um adversário cruza a mira e a arma está pronta. Funciona independentemente do Aimbot.",22)
local triggerTiming=card(aimPage,2,"Acionamento","Tempo e estado da arma")
slider(triggerTiming,"Atraso inicial (ms)",S.trigger,"delay",0,500,10)
slider(triggerTiming,"Intervalo mínimo (ms)",S.trigger,"interval",50,1000,10)
S.menu.triggerStatus=statusPanel(triggerTiming,"Ative o Triggerbot para iniciar")
action(triggerTiming,"Reverificar componentes",function()
    S.stopTrigger(); S.triggerRetryAt=0; local ready=S.prepareTrigger()
    S.log(ready and "Componentes da arma prontos." or "Aguardando componentes da partida.")
end)

local silentCard=card(ragePage,1,"Silent aim","Direção do disparo")
toggle(silentCard,"Ativar silent aim",S.rage,"silent",function(value) S.setRageOption("silent",value) end)
toggle(silentCard,"Ignorar mesma equipe",S.rage,"teamCheck")
toggle(silentCard,"Exigir alvo visível",S.rage,"visibleCheck")
slider(silentCard,"FOV (raio em pixels)",S.rage,"fov",1,600,1)
slider(silentCard,"Distância máxima (studs)",S.rage,"distance",50,1000,10)
toggle(silentCard,"Exibir FOV Rage",S.rage,"showFov")
S.menu.rageBoneButton=action(silentCard,"Hitboxes: Todas",function() S.openBonePicker("rage") end)
note(silentCard,"Seleciona a direção na leitura de mira do disparo. Mantém a câmera e os controles de mira atuais.",48)
do
    local wall=card(ragePage,2,"Autowall","Penetração e dano")
    toggle(wall,"Ativar Autowall",S.rage,"autowall",function(value) S.setRageOption("autowall",value) end)
    slider(wall,"Dano mínimo após parede",S.rage,"awMinDamage",1,150,1)
    S.menu.autowallStatus=statusPanel(wall,"Autowall desligado")
    note(wall,"Permite paredes elegíveis no Silent aim, Auto Fire e Triggerbot. Usa o nível da arma, material e espessura no ângulo do tiro; até duas paredes.",70)
    note(wall,"Estimativa conservadora de dano bruto por projétil, antes da armadura. Paredes em blocos são medidas com precisão; formas complexas ficam bloqueadas.",70)
    note(wall,"Com Autowall ligado, paredes elegíveis também passam pelo filtro Exigir alvo visível do Rage. O servidor confirma o dano real.",60)
end
local recoilCard=card(ragePage,2,"No recoil","Kick da câmera")
toggle(recoilCard,"Ativar no recoil",S.rage,"noRecoil",function(value) S.setRageOption("noRecoil",value) end)
note(recoilCard,"Este controle isolado bloqueia novos kicks da câmera. Para corrigir também a subida das balas, use No Spread + No Recoil.",52)
note(recoilCard,"As três funções começam desligadas. Defina teclas ao lado dos interruptores; elas entram nas configs.",52)
local spreadCard=card(ragePage,1,"No Spread","Dispersão ao mover e pular")
toggle(spreadCard,"No Spread + No Recoil",S.rage,"noSpread",function(value) S.setRageOption("noSpread",value) end)
note(spreadCard,"Compensa dispersão e recoil do primeiro projétil para manter o spray na direção da mira. Considera movimento, salto, ADS e bloom; também bloqueia novos kicks da câmera.",84)
note(spreadCard,"Em escopetas, os demais pellets mantêm a separação nativa. A confirmação de acerto depende da simulação do servidor.",60)

local fireCard=card(ragePage,3,"Auto Fire","Gatilho nativo da arma")
toggle(fireCard,"Ativar Auto Fire",S.rage,"autoFire",function(value) S.setRageOption("autoFire",value) end)
slider(fireCard,"Atraso inicial (ms)",S.rage,"fireDelay",0,500,10)
slider(fireCard,"Intervalo mínimo (ms)",S.rage,"fireInterval",50,1000,10)
note(fireCard,"Com silent aim, usa o alvo selecionado. Sem ele, exige impacto sob a mira. Aguarda munição, recarga e prontidão da arma.",64)
S.menu.rageStatus=statusPanel(fireCard,"Rage desligado")

local localFov=card(espPage,1,"FOV da mira","Elementos locais")
toggle(localFov,"Exibir círculo FOV",S.aim,"showFov")
colorControl(localFov,"Cor do círculo",S.aim,"color")
note(localFov,"Usa o FOV da assistência de mira. O círculo aparece com o Aimbot ativo e o menu fechado.",48)
local localRageFov=card(espPage,2,"FOV Rage","Elementos locais")
toggle(localRageFov,"Exibir FOV Rage",S.rage,"showFov")
note(localRageFov,"Usa o FOV do Silent aim e a cor do menu. O círculo aparece com Silent aim ativo e o menu fechado.",52)
local nightCard=card(espPage,1,"Nightmode","Iluminação local")
toggle(nightCard,"Nightmode",S.world,"nightMode",function(value) S.setWorldOption("nightMode",value) end)
slider(nightCard,"Intensidade",S.world,"nightStrength",0,1,.05)
slider(nightCard,"Horário",S.world,"nightHour",0,24,.25)
colorControl(nightCard,"Cor da noite",S.world,"nightColor")
note(nightCard,"Modifica a iluminação local. Desligar restaura os valores anteriores e remove somente o efeito criado pelo menu.",22)

local tracersCard=card(espPage,2,"Bullet tracers","Apresentação dos tiros")
toggle(tracersCard,"Bullet tracers",S.world,"tracers",function(value) S.setWorldOption("tracers",value) end)
toggle(tracersCard,"Meus tiros",S.world,"ownShots")
toggle(tracersCard,"Tiros de outros jogadores",S.world,"otherShots")
toggle(tracersCard,"Ignorar mesma equipe",S.world,"tracerTeamCheck")
slider(tracersCard,"Espessura (studs)",S.world,"tracerWidth",.01,.2,.005)
slider(tracersCard,"Duração (segundos)",S.world,"tracerDuration",.1,3,.05)
slider(tracersCard,"Comprimento máximo",S.world,"tracerRange",100,3000,50)
note(tracersCard,"Adiciona linhas aos pontos reais apresentados pelo jogo, com fade. Preserva os efeitos nativos das skins.",22)

local tracerColors=card(espPage,2,"Cores dos tracers","Cores por origem")
colorControl(tracerColors,"Meus tiros",S.world,"ownColor")
colorControl(tracerColors,"Outros jogadores",S.world,"otherColor")

local worldTools=card(espPage,1,"World","Estado e restauração")
S.menu.worldStatus=statusPanel(worldTools,"Nightmode e tracers desligados")
action(worldTools,"Limpar tracers",function() S.clearWorldTracers() end)
action(worldTools,"Restaurar World",function() S.resetWorld() end)

local espGeneral = card(espPage, 1, "Jogadores", "Elementos na tela")
toggle(espGeneral, "Ativar ESP", S.esp, "enabled")
toggle(espGeneral, "Ignorar mesma equipe", S.esp, "teamCheck")
toggle(espGeneral, "Mostrar só visíveis", S.esp, "visibleOnly")
toggle(espGeneral, "Box", S.esp, "box")
toggle(espGeneral, "Nome", S.esp, "name")
toggle(espGeneral, "Vida e distância", S.esp, "details")
slider(espGeneral, "Distância (studs)", S.esp, "distance", 50, 5000, 10)
local espColors = card(espPage, 1, "Cores", "Box e identificação")
colorControl(espColors, "Cor da box", S.esp, "boxColor")
colorControl(espColors, "Cor do nome", S.esp, "nameColor")

local espChams = card(espPage, 2, "Chams", "Visible / occluded")
toggle(espChams, "Ativar chams", S.esp, "chams")
toggle(espChams, "Visible", S.esp, "visible")
toggle(espChams, "Occluded", S.esp, "occluded")
slider(espChams, "Opacidade", S.esp, "opacity", 0, 1, 0.01)
local espMaterials = card(espPage, 2, "Materiais", "Aparência dos chams")
choice(espMaterials, "Textura visible", S.esp, "visibleMaterial", S.materials, function(value) return S.chamsLabel(value) end)
colorControl(espMaterials, "Cor visible", S.esp, "visibleColor")
choice(espMaterials, "Textura occluded", S.esp, "occludedMaterial", S.materials, function(value) return S.chamsLabel(value) end)
colorControl(espMaterials, "Cor occluded", S.esp, "occludedColor")
note(espMaterials, "Três texturas nativas: Liso, Placas metálicas e Granito. Muda só a superfície das cópias; cores e opacidade continuam independentes.", 60)

local espBox = card(espPage, 1, "Box", "Forma e acabamento")
choice(espBox, "Estilo", S.esp, "boxStyle", {"Full","Corner"}, function(value) return value == "Corner" and "Cantos" or "Completa" end)
slider(espBox, "Espessura (px)", S.esp, "thickness", 1, 4, 0.5)
toggle(espBox, "Contorno escuro", S.esp, "outline")
toggle(espBox, "Preencher box", S.esp, "filled")
slider(espBox, "Opacidade do preenchimento", S.esp, "fillOpacity", 0, 0.5, 0.01)
toggle(espBox, "Cor por visibilidade", S.esp, "visibilityColors")
colorControl(espBox, "Cor atrás de paredes", S.esp, "hiddenBoxColor")
toggle(espBox, "Sombra do texto", S.esp, "textShadow")
local espHealth = card(espPage, 2, "Vida", "Barra e leitura de HP")
toggle(espHealth, "Barra de vida", S.esp, "healthBar")
toggle(espHealth, "Valor ao lado da barra", S.esp, "healthNumbers")
toggle(espHealth, "Cor conforme o HP", S.esp, "healthGradient")
colorControl(espHealth, "Cor com vida cheia", S.esp, "healthColor")
local espGuides = card(espPage, 2, "Indicadores", "Linhas e fora da tela")
toggle(espGuides, "Linhas até o jogador", S.esp, "snaplines")
choice(espGuides, "Origem da linha", S.esp, "lineOrigin", {"Bottom","Center","Top"}, function(value)
    return value == "Top" and "Topo" or value == "Center" and "Centro" or "Base"
end)
toggle(espGuides, "Indicadores fora da tela", S.esp, "offscreen")
colorControl(espGuides, "Cor das linhas e setas", S.esp, "lineColor")
note(espGuides, "Aplicam os mesmos filtros de equipe, distância e visibilidade dos jogadores na tela.", 35)

do
    local movement=card(miscPage,1,"Bunnyhop","Salto e direção")
    toggle(movement,"Bunnyhop ligado",S.bhop,"enabled",function(value) S.setBhopEnabled(value) end)
    choice(movement,"Direção",S.bhop,"mode",{"WASD","Viewangles","Ambos"},function(value) return value end)
    note(movement,"Ligue e segure a tecla de salto configurada no jogo. Pausa ao abrir menus, digitar ou perder o foco.",52)
    S.menu.bhopStatus=statusPanel(movement,"Bunnyhop desligado")
    action(movement,"Restaurar movimento",function()
        S.setBhopEnabled(false); S.bhop.mode=S.defaults.bhop.mode; S.refreshControls()
    end)
    local direction=card(miscPage,2,"Direção e passiva","Como controlar")
    note(direction,"WASD: usa as direções configuradas no jogo, relativas à câmera. Sem direção, conserva o embalo no ar.",60)
    note(direction,"Viewangles: segue a direção horizontal da visão, mesmo sem WASD. Olhar para cima ou baixo não muda a altura do salto.",65)
    note(direction,"Ambos: WASD define a direção relativa à câmera; sem teclas direcionais, segue a visão. Teclas opostas se anulam.",65)
    note(direction,"Conserva o embalo nas curvas e na janela de 150 ms após pousar. Colisões, lentidão e comandos de andar/agachar continuam sendo respeitados.",65)
    note(direction,"A passiva de planar de Vane fica suspensa durante o bunnyhop acionado. Soltar o salto ou desligar restaura o comportamento nativo.",65)
end

local cosmetics = card(miscPage, 1, "Coleção", "Skins e cosméticos")
local unlock = action(cosmetics, "Unlock All")
unlock.BackgroundColor3 = Color3.fromRGB(58, 42, 47)
unlock.TextColor3 = T.roseLight
themed(unlock, "TextColor3", true)
local restoreButton = action(cosmetics, "Restaurar cosméticos")
note(cosmetics, "Unlock All sorteia skins não padrão para as armas que possuem opções. Clique novamente para sortear.", 55)
local cosmeticInfo = card(miscPage, 1, "Aplicação", "Seleção no jogo")
note(cosmeticInfo, "Use a coleção normal do jogo para escolher manualmente. Reequipe a arma para aplicar o modelo.", 48)
note(cosmeticInfo, "Chaveiros mantêm a escala nativa. Usa um socket da arma quando disponível; sem socket, conserva o encaixe nativo.", 48)
note(cosmeticInfo,"Reaplicação automática ao mudar skin, variante ou encaixe e quando o vínculo é perdido. Sem recriar um chaveiro válido a cada quadro.",65)

local diagnostics = card(miscPage, 2, "Diagnóstico", "Estado da sessão")
local reportButton = action(diagnostics, "Copiar diagnóstico")
note(diagnostics,"Inclui estado dos recursos, erros locais e tempos de execução por rotina.",37)
action(diagnostics,"Copiar erros e desempenho",function() S.copyRuntimeReport() end)
action(diagnostics,"Limpar histórico de erros",function() table.clear(S.runtime.events); S.log("Histórico local limpo.") end)
local menuInfo = card(miscPage, 2, "Menu", "Atalhos e navegação")
note(menuInfo, "Insert abre / fecha e libera o cursor. Arraste o cabeçalho para mover. A escala acompanha a janela.", 48)
note(menuInfo,"As subabas da faixa superior mostram categorias separadas. A busca abre a aba e a categoria da opção.",44)

S.configUi={names={},selected=nil,buttons={}}
local profiles=card(configPage,1,"Configs locais","Perfis neste dispositivo")
local listFrame=make("ScrollingFrame",profiles,{Name="ConfigList",Size=UDim2.new(1,0,0,235),BackgroundColor3=T.field,
    BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=T.rose,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
round(listFrame,4); outline(listFrame); themed(listFrame,"ScrollBarImageColor3")
make("UIPadding",listFrame,{PaddingTop=UDim.new(0,5),PaddingBottom=UDim.new(0,5),PaddingLeft=UDim.new(0,5),PaddingRight=UDim.new(0,5)})
make("UIListLayout",listFrame,{Padding=UDim.new(0,3),SortOrder=Enum.SortOrder.LayoutOrder})
S.configUi.list=listFrame
local profileRow=make("Frame",profiles,{Size=UDim2.new(1,0,0,29),BackgroundColor3=T.field,BorderSizePixel=0})
round(profileRow,4); local nameBorder=outline(profileRow)
S.configUi.name=make("TextBox",profileRow,{Position=UDim2.fromOffset(9,0),Size=UDim2.new(1,-18,1,0),
    BackgroundTransparency=1,Text="principal",PlaceholderText="Nome da config",TextColor3=T.text,
    TextXAlignment=Enum.TextXAlignment.Left,TextSize=11,Font=Enum.Font.Gotham,ClearTextOnFocus=false})
S.configUi.name.Focused:Connect(function() nameBorder.Color=T.rose end)
S.configUi.name.FocusLost:Connect(function() nameBorder.Color=T.border end)
local grid=make("Frame",profiles,{Size=UDim2.new(1,0,0,64),BackgroundTransparency=1})
S.menu.cardTargets[grid]=S.menu.cardTargets[profiles]

function S.refreshConfigButtons()
    local ui=S.configUi
    if not ui or not ui.buttons.load then return end
    local name=ui.name.Text:match("^%s*(.-)%s*$") or ""
    local selected=ui.selected==name and table.find(ui.names,name)~=nil
    if ui.pendingDelete and (ui.pendingDelete~=name or os.clock()>(ui.deleteUntil or 0)) then ui.pendingDelete=nil end
    local can={load=#name>0,save=#name>0,refresh=true,delete=selected}
    for key,button in pairs(ui.buttons) do
        local enabled=can[key] and not S.configBusy
        button.Active=enabled
        button.TextColor3=enabled and (key=="delete" and Color3.fromRGB(218,133,143) or key=="save" and T.roseLight or T.text) or T.muted
    end
    ui.buttons.delete.Text=ui.pendingDelete==name and "Confirmar exclusão" or "Excluir"
    if ui.active then ui.active.Text="Perfil ativo: "..(S.currentConfigName or "nenhum") end
end

function S.selectConfig(name)
    S.configUi.selected=name
    S.configUi.pendingDelete=nil
    S.configUi.name.Text=name
    S.renderConfigList(S.configUi.names)
end

function S.renderConfigList(names)
    local ui=S.configUi
    ui.names=names
    if not table.find(names,ui.selected or "") then
        local typed=ui.name.Text:match("^%s*(.-)%s*$") or ""
        ui.selected=table.find(names,typed) and typed or nil
    end
    for _,child in ipairs(ui.list:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
    if #names==0 then
        local empty=text(ui.list,"Nenhuma config salva",UDim2.new(),UDim2.new(1,0,0,36),11)
        empty.TextColor3=T.muted; empty.TextXAlignment=Enum.TextXAlignment.Center
    end
    for _,name in ipairs(names) do
        local selected=ui.selected==name
        local button=make("TextButton",ui.list,{Size=UDim2.new(1,0,0,31),BackgroundColor3=selected and T.card or T.field,
            BackgroundTransparency=0,Text="",BorderSizePixel=0,AutoButtonColor=false})
        round(button,3)
        if selected then bar(button,UDim2.fromOffset(0,8),UDim2.fromOffset(2,15)) end
        local label=text(button,name,UDim2.fromOffset(12,0),UDim2.new(1,-70,1,0),11)
        label.TextColor3=selected and T.roseLight or T.text
        label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd
        if S.currentConfigName==name then
            local badge=text(button,"ativo",UDim2.new(1,-50,0,0),UDim2.fromOffset(40,31),9)
            badge.TextColor3=T.muted; badge.TextXAlignment=Enum.TextXAlignment.Right
        end
        button.Activated:Connect(function() S.selectConfig(name) end)
        button.MouseEnter:Connect(function() S.animateUI(button,{BackgroundColor3=T.hover},.12) end)
        button.MouseLeave:Connect(function() S.animateUI(button,{BackgroundColor3=selected and T.card or T.field},.16) end)
    end
    S.refreshConfigButtons()
end

for index,spec in ipairs({{"load","Carregar"},{"save","Salvar"},{"refresh","Atualizar"},{"delete","Excluir"}}) do
    local key=spec[1]
    local button=action(grid,spec[2],function()
        if S.configBusy or not S.configUi.buttons[key].Active then return end
        if key=="refresh" then S.configUi.pendingDelete=nil; S.updateConfigSummary(); return end
        if key=="delete" then
            local name=S.configUi.name.Text:match("^%s*(.-)%s*$") or ""
            if S.configUi.pendingDelete~=name or os.clock()>(S.configUi.deleteUntil or 0) then
                S.configUi.pendingDelete=name; S.configUi.deleteUntil=os.clock()+4
                S.refreshConfigButtons(); return
            end
        end
        S.configUi.pendingDelete=nil
        S.configAction(key)
    end)
    button.Position=UDim2.new((index-1)%2*.5,(index-1)%2==0 and 0 or 3,0,index<=2 and 0 or 35)
    button.Size=UDim2.new(.5,-3,0,29)
    S.configUi.buttons[key]=button
end
S.configUi.name:GetPropertyChangedSignal("Text"):Connect(function()
    if S.configUi.selected~=S.configUi.name.Text then S.configUi.selected=nil end
    S.configUi.pendingDelete=nil
    S.refreshConfigButtons()
end)
S.configUi.active=note(profiles,"Perfil ativo: nenhum",22)
S.configUi.count=note(profiles,"Consultando configs...",22)
S.configUi.storage=note(profiles,"Verificando armazenamento...",22)
S.configUi.status=note(profiles,"Selecione uma config ou digite um nome para salvar.",22)
S.menu.refresh[#S.menu.refresh+1]=S.refreshConfigButtons
S.renderConfigList({})

local overlayCard=card(configPage,2,"Overlay","Elementos locais")
toggle(overlayCard,"Exibir keylist",S.appearance,"keylist")
toggle(overlayCard,"Mostrar keylist vazia",S.appearance,"keylistEmpty")

local includes=card(configPage,2,"Conteúdo do perfil","O que guardar")
note(includes,"Mira, Rage, ESP e World são salvos em todos os perfis.",22)
toggle(includes,"Incluir cosméticos",S.configOptions,"cosmetics")
toggle(includes,"Incluir posição do menu",S.configOptions,"menu")
action(includes,"Restaurar mira, Rage e visuais",function() S.resetSettings(); S.log("Ajustes restaurados ao padrão.") end)

local bindsCard=card(configPage,2,"Keybinds","Atalhos principais")
note(bindsCard,"Toggle alterna; Hold funciona ao segurar; Always fica ligado sem tecla.",22)
action(bindsCard,"Limpar todas as keybinds",function() S.applyKeybinds({}); S.refreshControls(); S.log("Keybinds removidas.") end)

-- Header settings sheet, following the reference's separate gear panel.
do
    local sheet=make("CanvasGroup",panel,{Name="MenuSettings",Position=UDim2.fromOffset(548,62),Size=UDim2.fromOffset(396,466),
        BackgroundColor3=T.card,BorderSizePixel=0,ZIndex=360,Visible=false,Active=true})
    round(sheet,6); outline(sheet)
    text(sheet,"Preferências",UDim2.fromOffset(15,7),UDim2.fromOffset(320,27),13).Font=Enum.Font.GothamBold
    local close=make("TextButton",sheet,{Position=UDim2.new(1,-33,0,9),Size=UDim2.fromOffset(22,22),Text="",BackgroundTransparency=1})
    vectorIcon(close,"close",UDim2.fromOffset(4,4),14,T.muted)
    close.Activated:Connect(S.hidePopups)
    bar(sheet,UDim2.fromOffset(14,39),UDim2.new(1,-28,0,1)).BackgroundTransparency=.7
    local body=make("ScrollingFrame",sheet,{Position=UDim2.fromOffset(15,51),Size=UDim2.new(1,-30,1,-66),BackgroundTransparency=1,
        BorderSizePixel=0,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=2,ScrollBarImageColor3=T.rose})
    make("UIListLayout",body,{Padding=UDim.new(0,8),SortOrder=Enum.SortOrder.LayoutOrder})
    S.menu.cardTargets[body]={page="Configs",title="Preferências",section="profiles",sectionLabel="Menu",card=sheet,openSettings=true}
    colorControl(body,"Cor de destaque",S.appearance,"accent")
    toggle(body,"Reduzir animações",S.appearance,"reducedMotion")
    local keyRow=row(body,"Tecla do menu",27)
    local label=text(keyRow,"INSERT",UDim2.new(1,-72,0,0),UDim2.fromOffset(72,27),10)
    label.TextXAlignment=Enum.TextXAlignment.Center; label.TextColor3=T.muted
    action(body,"Restaurar cor do menu",function() S.applyAccent(S.defaults.appearance.accent) end)
    action(body,"Centralizar menu",function() S.menu.moved=false; S.menu.viewport=nil; S.fitMenu() end)
    action(body,"Restaurar posição da keylist",function() S.appearance.keylistX,S.appearance.keylistY=18,170; if S.keylistUi then S.keylistUi.nextAt=0 end end)
    note(body,"Arraste o cabeçalho do painel ou da keylist com o menu aberto.",22)
    S.menu.settingsSheet=sheet
    function S.openMenuSettings()
        S.hidePopups(); shade.Visible=true
        S.revealMenuPopup(sheet)
    end
    S.menu.settingsButton.Activated:Connect(function()
        if sheet.Visible then S.hidePopups() else S.openMenuSettings() end
    end)
end

local keylistCard=card(miscPage,2,"Keylist","Funções ligadas e atalhos")
toggle(keylistCard,"Exibir keylist",S.appearance,"keylist")
toggle(keylistCard,"Mostrar lista vazia",S.appearance,"keylistEmpty")
note(keylistCard,"Exibe apenas funções principais ligadas. Arraste o cabeçalho com o menu aberto.",22)
action(keylistCard,"Restaurar posição da lista",function() S.appearance.keylistX,S.appearance.keylistY=18,170; S.keylistUi.nextAt=0 end)


-- A local illustration of the existing ESP settings, independent of live players.
do
    local espWindow = make("Frame", panel, {Name = "ESPPreview", Position = UDim2.fromOffset(492, 108),
        Size = UDim2.fromOffset(334, 380), BackgroundColor3 = T.card, BorderSizePixel = 0,
        ZIndex = 180, Visible = false, Active = true})
    round(espWindow, 7)
    outline(espWindow, Color3.fromRGB(8, 8, 8))
    S.menu.espPreview = espWindow
    local top = make("Frame", espWindow, {Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.header, BorderSizePixel = 0})
    round(top, 6)
    local caption = text(top, "Prévia · Inimigo", UDim2.fromOffset(12, 0), UDim2.new(1, -45, 1, 0), 12)
    caption.Font = Enum.Font.GothamBold
    bar(espWindow, UDim2.fromOffset(0, 30), UDim2.new(1, 0, 0, 1)).BackgroundTransparency = 0.25
    local close = make("TextButton", top, {Position = UDim2.new(1, -30, 0, 4), Size = UDim2.fromOffset(23, 22),
        BackgroundTransparency = 1, Text = ""})
    vectorIcon(close, "close", UDim2.fromOffset(4, 3), 15, T.muted)
    local mode, modeButtons = "visible", {}
    for index, entry in ipairs({{"visible", "Visible"}, {"occluded", "Occluded"}}) do
        local button = make("TextButton", espWindow, {Position = UDim2.fromOffset(12 + (index - 1) * 157, 42),
            Size = UDim2.fromOffset(153, 24), BackgroundColor3 = T.field, BorderSizePixel = 0,
            Text = entry[2], TextSize = 11, Font = Enum.Font.GothamBold, TextColor3 = T.muted})
        round(button, 3)
        outline(button)
        modeButtons[entry[1]] = button
        button.Activated:Connect(function() mode = entry[1]; S.refreshESPPreview() end)
    end
    local canvas = make("Frame", espWindow, {Position = UDim2.fromOffset(12, 78), Size = UDim2.fromOffset(310, 234),
        BackgroundColor3 = Color3.fromRGB(22, 22, 22), BorderSizePixel = 0})
    round(canvas, 5)
    outline(canvas, Color3.fromRGB(42, 42, 42))
    local sample = make("ViewportFrame", canvas, {Size=UDim2.fromScale(1,1), BackgroundTransparency=1,
        Ambient=Color3.fromRGB(105,105,105),LightColor=Color3.fromRGB(190,190,190),LightDirection=Vector3.new(-1,-1,-1)})
    local sampleWorld = Instance.new("WorldModel")
    sampleWorld.Parent=sample
    local sampleCamera = Instance.new("Camera")
    sampleCamera.FieldOfView=35
    sampleCamera.CFrame=CFrame.lookAt(Vector3.new(0,3.15,13.25),Vector3.new(0,3.15,0))
    sampleCamera.Parent=sample
    sample.CurrentCamera=sampleCamera
    local body={}
    for index, shape in ipairs({{0,5.6,1.1,1.1,0.9},{0,3.75,1.6,2.4,0.8},
        {-1.1,3.7,0.5,2.35,0.6},{1.1,3.7,0.5,2.35,0.6},{-0.4,1.45,0.65,2.1,0.7},{0.4,1.45,0.65,2.1,0.7}}) do
        local part=Instance.new("Part")
        part.Name="Preview"..index
        part.Anchored,part.CanCollide,part.CanTouch,part.CanQuery=true,false,false,false
        part.Size,part.CFrame=Vector3.new(shape[3],shape[4],shape[5]),CFrame.new(shape[1],shape[2],0)
        if index==1 then part.Shape=Enum.PartType.Ball end
        part.Parent=sampleWorld
        body[#body+1]={copy=part,meshes={}}
    end
    local previewStyle = {box = {}, boxShadow = {}}
    previewStyle.fill = make("Frame",canvas,{BackgroundTransparency=1,BorderSizePixel=0,Visible=false})
    for index=1,8 do
        previewStyle.boxShadow[index]=make("Frame",canvas,{AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Visible=false})
    end
    for index=1,8 do
        previewStyle.box[index]=make("Frame",canvas,{AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=S.esp.boxColor,BorderSizePixel=0,Visible=false})
    end
    previewStyle.snapShadow=make("Frame",canvas,{AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=Color3.new(0,0,0),BorderSizePixel=0,Visible=false})
    previewStyle.snap=make("Frame",canvas,{AnchorPoint=Vector2.new(0.5,0.5),BackgroundColor3=S.esp.lineColor,BorderSizePixel=0,Visible=false})
    previewStyle.healthTrack=make("Frame",canvas,{BackgroundColor3=Color3.fromRGB(18,18,18),BorderSizePixel=0,Visible=false})
    outline(previewStyle.healthTrack,Color3.new(0,0,0))
    previewStyle.healthFill=make("Frame",previewStyle.healthTrack,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),
        Size=UDim2.fromScale(1,0.75),BackgroundColor3=S.esp.healthColor,BorderSizePixel=0})
    previewStyle.healthText=text(canvas,"75",UDim2.new(),UDim2.fromOffset(40,13),10)
    previewStyle.healthText.AnchorPoint=Vector2.new(1,0)
    previewStyle.healthText.TextXAlignment=Enum.TextXAlignment.Right
    local name = text(canvas, "Jogador", UDim2.fromOffset(60,5), UDim2.fromOffset(190,17), 11)
    name.TextXAlignment = Enum.TextXAlignment.Center
    local details = text(canvas, "75 HP · 24 studs", UDim2.fromOffset(60,211), UDim2.fromOffset(190,16), 10)
    details.TextXAlignment = Enum.TextXAlignment.Center
    local swatchButtons = {}
    for index, entry in ipairs({{"boxColor", "Box"}, {"nameColor", "Nome"}, {"chams", "Chams"}}) do
        local key = entry[1]
        local button = make("TextButton", espWindow, {Position = UDim2.fromOffset(12 + (index - 1) * 105,324),
            Size = UDim2.fromOffset(100,22), BackgroundColor3 = T.field, BorderSizePixel = 0,
            Text = "", AutoButtonColor = true})
        round(button, 3)
        outline(button)
        text(button, entry[2], UDim2.fromOffset(7,0), UDim2.fromOffset(65,22), 10).TextColor3 = T.muted
        local swatch = bar(button, UDim2.fromOffset(76,6), UDim2.fromOffset(17,10), T.muted)
        round(swatch, 2)
        swatchButtons[key] = swatch
        button.Activated:Connect(function()
            local field = key == "chams" and (mode == "visible" and "visibleColor" or "occludedColor")
                or key == "boxColor" and mode == "occluded" and S.esp.visibilityColors and "hiddenBoxColor" or key
            S.openColorPicker(entry[2], S.esp[field], function(color) S.esp[field] = color; S.refreshControls() end)
        end)
    end
    local material = text(espWindow, "Prévia de cores e elementos", UDim2.fromOffset(12,351), UDim2.fromOffset(310,18), 9)
    material.TextColor3 = T.muted
    function S.refreshESPPreview()
        if not espWindow.Visible then return end
        local color = mode == "visible" and S.esp.visibleColor or S.esp.occludedColor
        local pass = mode == "visible" and S.esp.visible or mode == "occluded" and S.esp.occluded
        local filtered = S.esp.visibleOnly and mode == "occluded"
        local selectedMaterial = mode == "visible" and S.esp.visibleMaterial or S.esp.occludedMaterial
        for _, record in ipairs(body) do
            S.applyChamsAppearance(record,selectedMaterial,color,S.esp.opacity,S.esp.chams and pass and not filtered)
        end
        local boxColor = S.esp.visibilityColors and mode == "occluded" and S.esp.hiddenBoxColor or S.esp.boxColor
        local a,b = Vector2.new(105,26),Vector2.new(205,207)
        if S.paintBox then
            S.paintBox(previewStyle,a,b,boxColor)
            S.drawHealth(previewStyle,a,b,75,100)
            S.drawSnapline(previewStyle,Vector2.new(310,234),a,b,S.esp.lineColor)
        end
        if filtered then
            for _, key in ipairs({"box","boxShadow"}) do for _, part in ipairs(previewStyle[key]) do part.Visible=false end end
            for _, key in ipairs({"fill","healthTrack","healthText","snap","snapShadow"}) do previewStyle[key].Visible=false end

        end
        name.Visible, name.TextColor3 = S.esp.name and not filtered, S.esp.nameColor
        details.Visible, details.TextColor3 = S.esp.details and not filtered, S.esp.nameColor
        for _, label in ipairs({name,details,previewStyle.healthText}) do
            label.TextStrokeTransparency=S.esp.textShadow and 0.15 or 1
            label.TextStrokeColor3=Color3.new(0,0,0)
        end
        for key, button in pairs(modeButtons) do
            button.TextColor3 = key == mode and T.roseLight or T.muted
            button.BackgroundColor3 = key == mode and T.header or T.field
        end
        swatchButtons.boxColor.BackgroundColor3 = boxColor
        swatchButtons.nameColor.BackgroundColor3 = S.esp.nameColor
        swatchButtons.chams.BackgroundColor3 = color
        material.Text = filtered and "Filtro apenas visíveis: este alvo está oculto" or "Textura 3D · " .. S.chamsLabel(selectedMaterial)
    end
    function S.toggleESPPreview()
        S.hidePopups()
        espWindow.Visible = not espWindow.Visible
        S.refreshESPPreview()
    end
    close.Activated:Connect(function() espWindow.Visible = false end)
end

local picker=make("CanvasGroup",panel,{Name="HitboxPicker",Position=UDim2.fromOffset(214,105),Size=UDim2.fromOffset(532,440),
    BackgroundColor3=T.card,BorderSizePixel=0,ZIndex=240,Visible=false,Active=true})
round(picker,7); outline(picker)
S.menu.bonePicker=picker
local pickerTitle=text(picker,"Hitboxes",UDim2.fromOffset(15,9),UDim2.new(1,-64,0,26),13)
pickerTitle.Font=Enum.Font.GothamBold
local closePicker=make("TextButton",picker,{Position=UDim2.new(1,-39,0,11),Size=UDim2.fromOffset(24,24),Text="",BackgroundTransparency=1})
vectorIcon(closePicker,"close",UDim2.fromOffset(4,4),16,T.muted)
closePicker.Activated:Connect(S.hidePopups)
local search=make("TextBox",picker,{Position=UDim2.fromOffset(14,46),Size=UDim2.new(1,-28,0,30),BackgroundColor3=T.field,
    BorderSizePixel=0,TextColor3=T.text,PlaceholderColor3=T.muted,PlaceholderText="Pesquisar hitboxes ou ossos...",Text="",ClearTextOnFocus=false,
    Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left})
round(search,4); outline(search)
make("UIPadding",search,{PaddingLeft=UDim.new(0,9),PaddingRight=UDim.new(0,9)})
local tabs=make("Frame",picker,{Position=UDim2.fromOffset(14,85),Size=UDim2.new(1,-28,0,27),BackgroundTransparency=1})
local filterButtons={}
S.menu.hitboxFilters={aim="native",rage="native"}
local boneList=make("ScrollingFrame",picker,{Position=UDim2.fromOffset(14,121),Size=UDim2.new(1,-28,1,-177),BackgroundTransparency=1,
    BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=T.rose,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y})
themed(boneList,"ScrollBarImageColor3")
make("UIListLayout",boneList,{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder})
local hitboxFooter=text(picker,"",UDim2.new(0,14,1,-46),UDim2.new(1,-108,0,35),10)
hitboxFooter.TextColor3=T.muted; hitboxFooter.TextYAlignment=Enum.TextYAlignment.Center
local clear=make("TextButton",picker,{Position=UDim2.new(1,-86,1,-42),Size=UDim2.fromOffset(72,29),BackgroundColor3=T.field,
    BorderSizePixel=0,Text="Limpar",TextColor3=T.muted,TextSize=10,Font=Enum.Font.Gotham})
round(clear,4); outline(clear); S.bindMenuHover(clear)

function S.refreshBoneList()
    local group=S.menu.boneGroup or "aim"
    local category=S.menu.hitboxFilters[group] or "native"
    local previous=boneList.CanvasPosition
    for _,child in ipairs(boneList:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
    local query=S.menuSearchFold(search.Text)
    local count=0
    for _,entry in ipairs(S.getHitboxEntries()) do
        local key=entry.key
        local match=key=="Todos" or (category=="all" or category==entry.category) and S.menuSearchFold(entry.label.." "..key):find(query,1,true)~=nil
        if match then
            count+=1
            local selected=key=="Todos" and table.find(S[group].hitboxes,"Todos")~=nil or key~="Todos" and S.isHitboxSelected(key,group)
            local button=make("TextButton",boneList,{Size=UDim2.new(1,-3,0,33),BackgroundColor3=selected and T.header or T.field,Text="",BorderSizePixel=0,AutoButtonColor=false})
            round(button,4)
            local box=make("Frame",button,{Position=UDim2.fromOffset(10,10),Size=UDim2.fromOffset(13,13),BackgroundColor3=selected and T.rose or T.field,BorderSizePixel=0})
            round(box,3); outline(box)
            if selected then vectorIcon(box,"check",UDim2.new(),13,Color3.fromRGB(28,26,27)) end
            local label=text(button,entry.label,UDim2.fromOffset(34,0),UDim2.new(1,-154,1,0),11)
            label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd; label.TextColor3=selected and T.roseLight or T.text
            local source=text(button,entry.source,UDim2.new(1,-111,0,0),UDim2.fromOffset(98,33),9)
            source.TextColor3=T.muted; source.TextXAlignment=Enum.TextXAlignment.Right
            S.bindMenuHelp(button,function() return key.." · "..entry.source end)
            button.Activated:Connect(function() S.toggleHitbox(key,group); S.refreshControls(); S.refreshBoneList() end)
        end
    end
    if count<=1 and category~="native" then
        local empty=text(boneList,"O catálogo será preenchido pelos rigs e modelos carregados. Cabeça, Tronco e Pernas já ficam disponíveis em Nativas.",UDim2.new(),UDim2.new(1,-6,0,66),11)
        empty.TextColor3=T.muted
    end
    for id,button in pairs(filterButtons) do
        button.BackgroundColor3=id==category and T.header or T.field
        button.TextColor3=id==category and T.roseLight or T.muted
    end
    boneList.CanvasPosition=previous
    pickerTitle.Text="Hitboxes · "..(group=="rage" and "Rage" or "Aimbot")
    hitboxFooter.Text=S.hitboxSummary(group).." · "..count.." opções\nSeleção múltipla · catálogo "..(S.stats.hitboxStore or "da sessão")
    S.menu.hitboxShownVersion=S.hitboxCatalogVersion
end
for index,spec in ipairs({{"native","Nativas"},{"bones","Ossos"},{"parts","Partes"},{"joints","Juntas"},{"all","Tudo"}}) do
    local id=spec[1]
    local button=make("TextButton",tabs,{Position=UDim2.new((index-1)/5,index==1 and 0 or 2,0,0),Size=UDim2.new(.2,-4,1,0),
        BackgroundColor3=T.field,BorderSizePixel=0,Text=spec[2],TextColor3=T.muted,TextSize=10,Font=Enum.Font.Gotham,AutoButtonColor=false})
    round(button,4); filterButtons[id]=button
    button.Activated:Connect(function() S.menu.hitboxFilters[S.menu.boneGroup or "aim"]=id; boneList.CanvasPosition=Vector2.zero; S.refreshBoneList() end)
end
clear.Activated:Connect(function()
    local settings=S[S.menu.boneGroup or "aim"]
    settings.hitboxes={}; settings.bone="Multiplas"
    if S.stopAim then S.stopAim() end
    S.refreshControls(); S.refreshBoneList()
end)
function S.openBonePicker(group)
    S.menu.boneGroup=group=="rage" and "rage" or "aim"
    S.hidePopups(); search.Text=""
    S.collectHitboxCatalog(true)
    S.refreshBoneList()
    shade.Visible=true; S.revealMenuPopup(picker)
end
search:GetPropertyChangedSignal("Text"):Connect(S.refreshBoneList)


function S.cancelMenuDrag()
    S.menu.drag = nil
end
S.connections[#S.connections + 1] = header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and panel.Visible then
        S.hidePopups()
        -- Use the same mouse coordinate source at press and movement. Keep
        -- Position in its original space; AbsolutePosition includes GUI offsets.
        S.menu.drag = {pointer = UIS:GetMouseLocation(), position = panel.Position}
    end
end)
S.connections[#S.connections + 1] = UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then S.cancelMenuDrag() end
end)
S.connections[#S.connections + 1] = UIS.InputChanged:Connect(function(input)
    local drag = S.menu.drag
    if drag and input.UserInputType == Enum.UserInputType.MouseMovement then
        if not panel.Visible or not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
            S.cancelMenuDrag()
            return
        end
        local delta = UIS:GetMouseLocation() - drag.pointer
        if delta.Magnitude < 0.5 then return end
        local size = S.menu.viewport or Vector2.new(1280, 720)
        local bounds = panel.AbsoluteSize
        S.menu.moved = true
        panel.Position = UDim2.fromOffset(
            math.clamp(drag.position.X.Offset + delta.X, 0, math.max(0, size.X - bounds.X)),
            math.clamp(drag.position.Y.Offset + delta.Y, 0, math.max(0, size.Y - bounds.Y)))
    end
end)
S.connections[#S.connections + 1] = UIS.WindowFocusReleased:Connect(S.cancelMenuDrag)
do
    local field=make("Frame",footer,{Position=UDim2.new(1,-244,0,17),Size=UDim2.fromOffset(230,30),BackgroundColor3=T.field,BorderSizePixel=0})
    round(field,3); outline(field)
    local icon=make("Frame",field,{Position=UDim2.fromOffset(10,8),Size=UDim2.fromOffset(10,10),BackgroundTransparency=1})
    round(icon,6); outline(icon,T.muted)
    local handle=bar(field,UDim2.fromOffset(20,18),UDim2.fromOffset(6,1),T.muted); handle.Rotation=45
    local menuQuery=make("TextBox",field,{Position=UDim2.fromOffset(31,0),Size=UDim2.new(1,-40,1,0),BackgroundTransparency=1,
        Text="",PlaceholderText="Buscar opções...",PlaceholderColor3=T.muted,TextColor3=T.text,Font=Enum.Font.Gotham,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,ClearTextOnFocus=false})
    local popup=make("Frame",panel,{Position=UDim2.fromOffset(566,300),Size=UDim2.fromOffset(380,240),BackgroundColor3=T.card,BorderSizePixel=0,ZIndex=340,Visible=false})
    round(popup,3); outline(popup)
    local results=make("Frame",popup,{Position=UDim2.fromOffset(5,5),Size=UDim2.new(1,-10,1,-10),BackgroundTransparency=1})
    make("UIListLayout",results,{Padding=UDim.new(0,2),SortOrder=Enum.SortOrder.LayoutOrder})
    S.menu.searchPopup,S.menu.searchField=popup,field
    local current,resultsButtons={},{}
    local selection=1
    local function paintSearchSelection()
        for index,button in ipairs(resultsButtons) do button.BackgroundColor3=index==selection and T.header or T.field end
    end
    local function go(entry)
        menuQuery:ReleaseFocus()
        S.showTab(entry.page)
        if entry.openSettings then S.openMenuSettings() else S.focusCard(S.menu.records[entry.page],entry.card) end
        menuQuery.Text=""
        popup.Visible=false
    end
    local function refresh()
        for _,child in ipairs(results:GetChildren()) do if child:IsA("GuiObject") then child:Destroy() end end
        current=S.findMenuEntries(menuQuery.Text)
        resultsButtons={}; selection=1
        local height=math.max(1,#current)*38+10
        popup.Size,popup.Position=UDim2.fromOffset(380,height),UDim2.fromOffset(566,596-height-8)
        if #current==0 then
            local label=text(results,"Nenhuma opção encontrada",UDim2.new(),UDim2.new(1,0,0,36),11); label.TextColor3=T.muted
        end
        for _,entry in ipairs(current) do
            local result=make("TextButton",results,{Size=UDim2.new(1,0,0,36),BackgroundColor3=T.field,BorderSizePixel=0,Text=""})
            text(result,entry.label,UDim2.fromOffset(8,2),UDim2.new(1,-16,0,17),11)
            text(result,entry.page.." / "..(entry.sectionLabel or "").." / "..entry.title,UDim2.fromOffset(8,19),UDim2.new(1,-16,0,14),9).TextColor3=T.muted
            resultsButtons[#resultsButtons+1]=result
            result.Activated:Connect(function() go(entry) end)
        end
        paintSearchSelection()
        popup.Visible=menuQuery.Text:match("%S")~=nil and panel.Visible
    end
    menuQuery:GetPropertyChangedSignal("Text"):Connect(refresh)
    menuQuery.Focused:Connect(refresh)
    menuQuery.FocusLost:Connect(function(enterPressed) if enterPressed and current[selection] then go(current[selection]) end end)
    menuQuery.InputBegan:Connect(function(input)
        if input.KeyCode==Enum.KeyCode.Down and #current>0 then selection=selection%#current+1; paintSearchSelection()
        elseif input.KeyCode==Enum.KeyCode.Up and #current>0 then selection=(selection-2)%#current+1; paintSearchSelection()
        elseif input.KeyCode==Enum.KeyCode.Escape then menuQuery.Text=""; menuQuery:ReleaseFocus(); popup.Visible=false end
    end)
    local function inside(object,position)
        local a,b=object.AbsolutePosition,object.AbsoluteSize
        return position.X>=a.X and position.X<=a.X+b.X and position.Y>=a.Y and position.Y<=a.Y+b.Y
    end
    S.connections[#S.connections+1]=UIS.InputBegan:Connect(function(input)
        if popup.Visible and input.UserInputType==Enum.UserInputType.MouseButton1 then
            local position=UIS:GetMouseLocation()
            if not inside(field,position) and not inside(popup,position) then popup.Visible=false end
        end
    end)
end


S.showTab("Aimbot")


function S.log(message)
    message = tostring(message)
    S.logs[#S.logs + 1] = message
    if #S.logs > 80 then table.remove(S.logs, 1) end
    if status.Parent then status.Text = message end
    print("[Collection Visual] " .. message)
end

-- Local fault isolation and bounded diagnostics. Does not change feature activation.
S.runtime={started=os.clock(),steps={},events={},limit=120}

function S.runtimeTrace(value)
    local message=tostring(value)
    if type(debug)=="table" and type(debug.traceback)=="function" then
        local ok,trace=pcall(debug.traceback,message,2)
        if ok and type(trace)=="string" then message=trace end
    end
    return message:sub(1,2000)
end

function S.recordRuntime(section,kind,message)
    local events=S.runtime.events
    events[#events+1]={at=math.max(0,os.clock()-S.runtime.started),section=section,kind=kind,message=tostring(message):sub(1,2000)}
    while #events>S.runtime.limit do table.remove(events,1) end
end

function S.runLocalStep(section,callback,cleanup,...)
    local runtime=S.runtime
    local state=runtime.steps[section]
    if not state then
        state={calls=0,errors=0,streak=0,totalTime=0,maxTime=0,retryAt=0}
        runtime.steps[section]=state
    end
    local now=os.clock()
    if now<state.retryAt then return false,"backoff" end
    local ok,result=xpcall(callback,S.runtimeTrace,...)
    local elapsed=math.max(0,os.clock()-now)
    state.calls+=1; state.totalTime+=elapsed; state.maxTime=math.max(state.maxTime,elapsed)
    if ok then
        if state.lastError then S.recordRuntime(section,"retomado","Execução retomada após falha local") end
        state.lastError=nil; state.streak=0; state.retryAt=0
        return true,result
    end
    state.errors+=1; state.streak+=1
    local message=tostring(result)
    local changed=state.lastError~=message
    state.lastError=message
    state.retryAt=now+math.min(8,.5*2^math.min(state.streak-1,4))
    S.stats.runtimeError=section..": "..message
    if changed or now>=(state.lastLogAt or -math.huge)+10 then
        state.lastLogAt=now
        S.recordRuntime(section,"erro",message)
        pcall(S.log,"Falha local em "..section.."; nova tentativa em "..string.format("%.1f",state.retryAt-now).." s. Veja o diagnóstico.")
    end
    if cleanup then
        local cleaned,cleanupError=xpcall(cleanup,S.runtimeTrace,message)
        if not cleaned then S.recordRuntime(section,"limpeza",cleanupError) end
    end
    return false,message
end

function S.runtimeLines()
    local lines={"EXECUÇÃO LOCAL · "..tostring(S.build),"Tempo da sessão (s): "..string.format("%.1f",math.max(0,os.clock()-S.runtime.started)),
        "Tempos abaixo medem somente cada rotina deste script; não medem FPS do jogo."}
    local names={}; for name in pairs(S.runtime.steps) do names[#names+1]=name end; table.sort(names)
    for _,name in ipairs(names) do
        local state=S.runtime.steps[name]
        lines[#lines+1]=string.format("%s | chamadas=%d erros=%d média=%.3f ms pico=%.3f ms estado=%s",name,state.calls,state.errors,
            state.calls>0 and state.totalTime/state.calls*1000 or 0,state.maxTime*1000,state.lastError and "aguardando nova tentativa" or "normal")
        if state.lastError then lines[#lines+1]="Erro atual: "..state.lastError end
    end
    lines[#lines+1]="Histórico local (até "..S.runtime.limit.." entradas):"
    for _,event in ipairs(S.runtime.events) do
        lines[#lines+1]=string.format("[+%.2fs] %s / %s: %s",event.at,event.section,event.kind,event.message)
    end
    return lines
end

function S.copyRuntimeReport()
    local report=table.concat(S.runtimeLines(),"\n")
    local copy=setclipboard or toclipboard
    if type(copy)=="function" then
        local ok,err=pcall(copy,report)
        S.log(ok and "Log local copiado." or "Erro ao copiar log: "..tostring(err))
    else print(report); S.log("Log local impresso no console.") end
end

local function clone(value)
    return type(value) == "table" and table.clone(value) or {}
end

local function moduleAt(root, names)
    local object = root
    for _, name in ipairs(names) do
        object = object:WaitForChild(name, 5)
        assert(object, "Componente ausente: " .. table.concat(names, "."))
    end
    return object
end

function S.load()
    if S.loaded then return end
    local ps = player:WaitForChild("PlayerScripts")
    local controllers = moduleAt(ps, {"Client", "Controllers"})
    S.controllers = controllers
    local config = moduleAt(RS, {"Shared", "Config"})
    local ui = moduleAt(ps, {"TacticalUI"})
    S.ui = ui
    local bridgeModule = moduleAt(ui, {"bridge"})
    S.api.bridge = require(bridgeModule)
    S.api.skinState = require(moduleAt(controllers, {"SkinState"}))
    S.api.buddy = require(moduleAt(controllers, {"BuddyView"}))
    S.api.catalog = require(moduleAt(config, {"SkinCatalog"}))
    S.api.models = require(moduleAt(config, {"SkinModels"}))
    S.api.rules = require(moduleAt(RS, {"Shared", "Logic", "SkinRules"}))
    S.api.weapons = require(moduleAt(config, {"WeaponConfig"}))
    S.api.cards = require(moduleAt(config, {"PlayerCards"}))
    S.api.sprays = require(moduleAt(config, {"Sprays"}))
    S.api.buddyData = require(moduleAt(config, {"GunBuddies"}))
    S.api.shop = S.api.bridge.ShopCatalog
    S.api.spectate = controllers:FindFirstChild("Spectate")
    if S.api.spectate then S.api.spectate = require(S.api.spectate) end
    local renderer = controllers:FindFirstChild("WeaponViewmodel")
    if renderer then
        S.api.renderer = require(renderer)
        S.api.vane = require(moduleAt(controllers, {"VaneViewmodel"}))
        S.api.audio = require(moduleAt(controllers, {"Audio"}))
        S.api.meleeVfx = require(moduleAt(controllers, {"SkinMeleeVfx"}))
    end

    local runtime = require(moduleAt(RS, {"rbxts_include", "RuntimeLib"}))
    S.api.react = runtime.import(bridgeModule, RS,
        "rbxts_include", "node_modules", "@rbxts", "react")
    S.components = {}
    S.wrappers = {}
    for _, name in ipairs({"Collection", "SkinInventory", "CardInventory", "SprayInventory", "SprayWheel"}) do
        local object = ui:FindFirstChild(name)
        if object and object:IsA("ModuleScript") then
            local exports = require(object)
            if type(exports[name]) == "function" then
                local component = exports[name]
                S.components[component] = name
                S.wrappers[component] = function(props)
                    local _, redraw = S.api.react.useState(0)
                    S.api.react.useEffect(function()
                        local connection = S.localChanged.Event:Connect(function()
                            redraw(function(value) return value + 1 end)
                        end)
                        return function() connection:Disconnect() end
                    end, {})
                    return component(S.decorate(component, props))
                end
            end
        end
    end

    S.skinIds, S.cardIds, S.bundleIds = {}, {}, {}
    S.skinSet, S.cardSet, S.spraySet, S.buddySet = {}, {}, {}, {}
    local bundles = {}
    for _, item in ipairs(S.api.catalog.all) do
        S.skinIds[#S.skinIds + 1] = item.id
        S.skinSet[item.id] = item
        local bundle = S.api.shop.bundleForSkin(item.id)
        if bundle then bundles[bundle.id] = true end
    end
    for _, item in ipairs(S.api.cards) do
        S.cardIds[#S.cardIds + 1] = item.id
        S.cardSet[item.id] = item
        local bundle = S.api.shop.bundleForCard(item.id)
        if bundle then bundles[bundle.id] = true end
    end
    for id in pairs(bundles) do S.bundleIds[#S.bundleIds + 1] = id end
    for _, item in ipairs(S.api.sprays.LIST) do S.spraySet[item.id] = item end
    for _, item in ipairs(S.api.buddyData.LIST) do S.buddySet[item.id] = item end
    S.loaded = true
end

function S.spectating()
    return S.api.spectate and S.api.spectate.target() ~= nil
end

function S.realSkin()
    local getter = S.original.skinGet or S.api.skinState.get
    return getter() or {equipped = {}, chromas = {}, loaded = false}
end

function S.realBuddy()
    local getter = S.original.buddyGet or S.api.buddy.get
    return getter() or {equipped = {}, owned = {}, loaded = false}
end

function S.isDefaultSkin(skin)
    local line = tostring(skin.skinline or ""):lower()
    if skin.isDefault == true or line == "standard" or line == "default" then return true end
    -- Some weapons use a custom skin as standardByWeapon's fallback ID.
    -- Their explicit skinline still identifies them as custom cosmetics.
    if line ~= "" then return false end
    local name = tostring(skin.displayName or ""):lower()
    if name:match("^standard[%s_]") or name:match("^default[%s_]") then return true end
    return skin.id == S.api.catalog.standardByWeapon[skin.weaponId]
end

function S.randomizeSkins()
    local groups, seen = {}, {}
    for _, skin in ipairs(S.api.catalog.all) do
        if type(skin.weaponId) == "string" and type(skin.id) == "string"
            and not seen[skin.id] and not S.isDefaultSkin(skin) then
            seen[skin.id] = true
            groups[skin.weaponId] = groups[skin.weaponId] or {}
            table.insert(groups[skin.weaponId], skin.id)
        end
    end
    S.random = S.random or Random.new()
    local count, picks = 0, {}
    for weapon, ids in pairs(groups) do
        local id = ids[S.random:NextInteger(1, #ids)]
        S.selections[weapon] = id
        picks[weapon] = id
        count = count + 1
    end
    S.stats.randomizedWeapons, S.stats.randomPicks = count, picks
    S.stats.selections = S.stats.selections + count
    S.revision = S.revision + 1
    return count
end

function S.skinSnapshot()
    local result = clone(S.realSkin())
    result.equipped = clone(result.equipped)
    result.chromas = clone(result.chromas)
    for weapon, id in pairs(S.selections) do result.equipped[weapon] = id end
    for id, chroma in pairs(S.chromas) do result.chromas[id] = chroma end
    result.loaded, result.saving, result.error = true, false, nil
    return result
end

function S.buddySnapshot(payload)
    local result = clone(payload or S.realBuddy())
    result.equipped, result.owned = clone(S.buddies), {}
    for id in pairs(S.buddySet) do result.owned[id] = true end
    result.loaded, result.saving, result.error = true, false, nil
    return result
end

function S.spraySnapshot(payload)
    local result = clone(payload)
    result.wheel, result.owned = clone(S.wheel), {}
    for id in pairs(S.spraySet) do result.owned[id] = true end
    result.loaded, result.saving, result.error = true, false, nil
    return result
end

function S.emit()
    if S.loaded then
        S.previewSkin = S.active and S.skinSnapshot() or S.realSkin()
    end
    S.localChanged:Fire()
    task.defer(function()
        if not S.loaded or S.disposed then return end
        local skin = S.active and S.skinSnapshot() or S.realSkin()
        local buddy = S.active and S.buddySnapshot() or S.realBuddy()
        S.api.skinState.changed:Fire(skin)
        S.api.buddy.Changed:Fire(buddy)
    end)
end

function S.decorate(component, props)
    if not S.active or type(props) ~= "table" then return props end
    local kind = S.components[component]
    if not kind then return props end
    local originalSpray = kind == "Collection" and props.sprayState
        or ((kind == "SprayInventory" or kind == "SprayWheel") and props.state)
    if not S.wheelCaptured and type(originalSpray) == "table"
        and type(originalSpray.wheel) == "table" then
        S.wheel = clone(originalSpray.wheel)
        S.wheelCaptured = true
    end
    local originalCard = kind == "Collection" and props.cardState
        or (kind == "CardInventory" and props.state)
    if not S.card and type(originalCard) == "table" then
        S.card = originalCard.equippedId
    end
    local result = clone(props)
    if kind == "SkinInventory" then
        result.state = S.previewSkin or S.skinSnapshot()
        result.ownedSkins, result.ownedBundles = S.skinIds, S.bundleIds
    elseif kind == "Collection" then
        result.state = S.previewSkin or S.skinSnapshot()
        result.sprayState = S.spraySnapshot(props.sprayState)
        if S.card then
            result.cardState = clone(props.cardState)
            result.cardState.equippedId = S.card
        end
    elseif kind == "CardInventory" then
        result.state = clone(props.state)
        if S.card then result.state.equippedId = S.card end
        result.state.loaded, result.state.saving, result.state.error = true, false, nil
        result.ownedBundles = S.bundleIds
        result.shopState = clone(props.shopState)
        result.shopState.ownedCards = S.cardIds
        result.shopState.ownedBundles = S.bundleIds
        result.shopState.loaded, result.shopState.busy = true, false
        result.masteryState = clone(props.masteryState)
        result.masteryState.agents = clone(result.masteryState.agents)
        for _, card in ipairs(S.api.cards) do
            if card.masteryAgent then
                local agent = clone(result.masteryState.agents[card.masteryAgent])
                agent.unlockedCards = clone(agent.unlockedCards)
                agent.unlockedCards[card.id] = true
                result.masteryState.agents[card.masteryAgent] = agent
            end
        end
    elseif kind == "SprayInventory" then
        result.state = S.spraySnapshot(props.state)
        result.onEquip = function(slot, id)
            if type(slot) == "number" and slot % 1 == 0 and slot >= 1 and slot <= 4 and S.spraySet[id] then
                S.wheel[slot] = id
                S.log("Spray selecionado no menu: " .. S.spraySet[id].name)
                S.emit()
            end
        end
    elseif kind == "SprayWheel" then
        result.state = clone(props.state)
        result.state.wheel = clone(S.wheel)
    end
    return result
end

function S.handleAction(name, operation, a, b, c)
    if name == "SkinAction" then
        if operation == "Equip" then
            local skin = S.skinSet[b]
            if skin and skin.weaponId == a then
                S.selections[a] = b
                S.revision = S.revision + 1
                S.stats.selections = S.stats.selections + 1
                S.log("Selecionada: " .. skin.displayName .. ". Reequipe a arma para aplicar.")
            else
                S.log("Par arma/skin invalido.")
            end
        elseif operation == "SelectChroma" then
            local skin = S.skinSet[b]
            if skin and skin.weaponId == a and type(c) == "string" then
                S.chromas[b] = c
                S.revision = S.revision + 1
            end
        end
    elseif name == "PlayerCardAction" and operation == "Equip" and S.cardSet[a] then
        S.card = a
        S.log("Card selecionado no menu: " .. S.cardSet[a].name)
    end
    S.emit()
end

function S.proxy(name)
    if not S.proxies[name] then
        S.proxies[name] = {
            FireServer = function(_, operation, ...)
                -- Local simulation only: this does not call a RemoteEvent.
                if S.active then S.handleAction(name, operation, ...) end
            end,
        }
    end
    return S.proxies[name]
end

function S.hook(target, callback, name)
    assert(type(target) == "function", "Funcao ausente: " .. name)
    local replacement = function(...) return callback(...) end
    if type(newcclosure) == "function" then replacement = newcclosure(replacement) end
    local original = hookfunction(target, replacement)
    assert(type(original) == "function", "Hook sem retorno original: " .. name)
    S.hooks[#S.hooks + 1] = {target = target, name = name}
    return original
end

function S.patchSignal(signal, transform)
    assert(type(signal) == "table", "Signal local inesperado.")
    local previous = rawget(signal, "Fire")
    local inherited = signal.Fire
    local replacement = function(self, payload, ...)
        if S.active then payload = transform(payload) end
        return inherited(self, payload, ...)
    end
    signal.Fire = replacement
    S.patches[#S.patches + 1] = {object = signal, key = "Fire", previous = previous, assigned = replacement}
end

function S.viewKey(skin, chroma, buddy)
    return tostring(skin) .. "|" .. tostring(chroma) .. "|" .. tostring(buddy)
end

function S.weaponOf(vm)
    if vm.imported and vm.imported.id then return vm.imported.id end
    return vm.model and vm.model.Name:match("^(.-)Viewmodel$")
end

function S.stopTransient(vm)
    local imported = vm and vm.imported
    if not imported then return end
    -- Invalidate the token checked by the game's delayed inspect-music callback.
    imported.mode = "Idle"
    imported.inspectStart = -math.huge
    imported.inspectPass, imported.inspectBar = 0, 0
    imported.actionStart, imported.actionKind = nil, nil
    imported.busyUntil = 0
    for _, field in ipairs({"inspectSound", "inspectMusic", "actionSound"}) do
        local cue = imported[field]
        imported[field] = nil
        if cue and S.api.audio and type(S.api.audio.stopCue) == "function" then
            pcall(S.api.audio.stopCue, cue)
        end
    end
    for _, field in ipairs({"playing", "armTracks", "partnerTracks", "offhandTracks"}) do
        for _, track in pairs(imported[field] or {}) do
            pcall(function() track:Stop(0) end)
        end
    end
    if type(imported.playing) == "table" then table.clear(imported.playing) end
    if imported.meleeVfx and S.api.meleeVfx then
        pcall(S.api.meleeVfx.stop, imported.meleeVfx)
    end
    if imported.motionTrail then
        for _, ribbon in ipairs(imported.motionTrail.ribbons or {}) do
            if ribbon.history then table.clear(ribbon.history) end
            for _, strip in ipairs(ribbon.strips or {}) do
                for _, field in ipairs({"body", "core", "dark"}) do
                    if strip[field] then strip[field].Enabled = false end
                end
            end
        end
    end
    if imported.tacticalLaser then
        imported.tacticalLaser.beam.Enabled = false
        imported.tacticalLaser.dot.Transparency = 1
    end
    if vm.model then
        for _, object in ipairs(vm.model:GetDescendants()) do
            if object:IsA("Sound") then
                pcall(function() object:Stop() end)
            elseif object:IsA("ParticleEmitter") or object:IsA("Trail") then
                pcall(function() object:Clear() end)
            end
        end
    end
    S.stats.cleanups = S.stats.cleanups + 1
end

function S.trackModel(vm, meta)
    local observed = vm.model
    meta.model, meta.destroyed = observed, false
    local imported = vm.imported
    local fallback
    if not imported then
        fallback = {}
        S.fallbackBuddies[vm] = fallback
    end
    if observed then
        observed.Destroying:Once(function()
            meta.destroyed = true
            if fallback and fallback.buddy then S.disposeBuddy(fallback.buddy); fallback.buddy = nil end
            -- A lightweight holder avoids retaining the outer cached viewmodel table.
            pcall(S.stopTransient, {imported = imported})
        end)
    end
end

function S.validateModel(weapon, skinId, chroma)
    local skin = S.skinSet[skinId]
    if not skin or skin.weaponId ~= weapon then return false, "Skin fora do catalogo da arma." end
    if skin.skinline == "Standard" then return true end
    local team = player.Team and player.Team.Name or nil
    local definition = S.api.models.forWeapon(weapon, skinId, team, chroma)
    local presentation = RS:FindFirstChild("VanePresentation")
    local templates = presentation and presentation:FindFirstChild("Weapons")
    if not definition or not templates or not templates:FindFirstChild(definition.template) then
        return false, "Modelo da skin ainda nao disponivel no cliente: " .. skin.displayName
    end
    if definition.offhand and not templates:FindFirstChild(definition.offhand.template) then
        return false, "Modelo secundario ainda nao disponivel: " .. skin.displayName
    end
    return true
end

function S.desired(weapon)
    local base = S.realSkin()
    local skin = S.selections[weapon] or base.equipped[weapon]
        or S.api.catalog.standardByWeapon[weapon]
    local chroma = S.chromas[skin] or (base.chromas and base.chromas[skin])
    return skin, chroma, S.buddies[weapon]
end

function S.cacheMatches(vm)
    local meta = S.metadata[vm]
    if not meta or meta.destroyed then return false end
    local skin, chroma, buddy = S.desired(meta.weapon)
    return meta.skin == skin and meta.chroma == chroma and meta.buddy == buddy
end

function S.create(weapon, count, requestedSkin, requestedChroma)
    local skin, chroma = requestedSkin, requestedChroma
    local localPreview = S.active and not S.spectating() and S.api.catalog.byWeapon[weapon] ~= nil
    if localPreview then
        local wanted, wantedChroma = S.desired(weapon)
        local valid, message = S.validateModel(weapon, wanted, wantedChroma)
        if valid then
            skin, chroma = wanted, wantedChroma
        else
            S.log(message)
            localPreview = false
        end
    end
    -- The game receives the real factory result and owns its model for its entire lifetime.
    local vm = S.original.create(weapon, count, skin, chroma)
    if vm and vm.model then
        local buddy = S.selectedBuddy(weapon)
        local meta = {
            weapon = weapon, skin = skin, chroma = chroma, buddy = buddy,
            previewCreated = localPreview, parked = false, quiet = false, resetBuddyClock = true,
        }
        S.metadata[vm] = meta
        S.trackModel(vm, meta)
        if localPreview then
            S.stats.swaps = S.stats.swaps + 1
            if vm.imported and vm.imported.buddy then
                S.stats.buddyApplications = S.stats.buddyApplications + 1
            end
            local item = S.skinSet[skin]
            S.log("Modelo criado pelo jogo: " .. (item and item.displayName or weapon))
        end
    end
    return vm
end

function S.disposeCached(vm)
    if not vm then return end
    pcall(S.stopTransient, vm)
    if vm.model then vm.model:Destroy() end
end

function S.take(key)
    if S.active and not S.spectating() then
        local cached = S.cacheKeys[key]
        if cached then
            local vm = S.original.take(cached)
            if vm and S.cacheMatches(vm) then
                S.metadata[vm].parked = false
                S.metadata[vm].resetBuddyClock = true
                S.metadata[vm].quiet = false
                return vm
            end
            S.disposeCached(vm)
        end
        -- Remove an obsolete native cache entry rather than altering its model in-place.
        S.disposeCached(S.original.take(key))
        return nil
    end
    local vm = S.original.take(key)
    if vm and S.metadata[vm] then S.metadata[vm].parked = false; S.metadata[vm].resetBuddyClock = true end
    return vm
end

function S.park(key, vm)
    local meta = S.metadata[vm]
    local buddy = S.currentBuddy(vm)
    if buddy then pcall(S.buddyVisibility, buddy, true) end
    pcall(S.stopTransient, vm)
    if meta then
        meta.parked, meta.quiet, meta.resetBuddyClock = true, true, true
        if meta.previewCreated then
            local localKey = key .. "|CollectionVisualV2|"
                .. S.viewKey(meta.skin, meta.chroma, meta.buddy)
            S.cacheKeys[key] = localKey
            S.allCacheKeys[localKey] = true
            S.cacheSignatures[localKey] = S.revision
            key = localKey
        end
    end
    return S.original.park(key, vm)
end

function S.isParked(key)
    if S.active and not S.spectating() then
        local localKey = S.cacheKeys[key]
        return localKey ~= nil and S.original.isParked(localKey)
            and S.cacheSignatures[localKey] == S.revision
    end
    return S.original.isParked(key)
end

function S.selectedBuddy(weapon)
    if S.active and not S.spectating() then return S.buddies[weapon] end
    local actual = S.realBuddy()
    return actual.equipped and actual.equipped[weapon] or nil
end

function S.buddyContext(vm)
    if vm.imported then return vm.imported, vm.imported.gun, true end
    if not S.fallbackBuddies[vm] then S.fallbackBuddies[vm] = {} end
    return S.fallbackBuddies[vm], vm.model, false
end

function S.currentBuddy(vm)
    local owner = S.buddyContext(vm)
    return owner and owner.buddy or nil
end

function S.releaseBuddyVisibility(handle)
    local record = S.buddyHandles[handle]
    if not record then return end
    for part, state in pairs(record.parts) do
        if part.Parent and state.assigned ~= nil and part.LocalTransparencyModifier == state.assigned then
            part.LocalTransparencyModifier = state.localAlpha
        end
        state.assigned = nil
    end
    record.hidden = false
end

function S.disposeBuddy(handle)
    if not handle then return end
    pcall(S.releaseBuddyVisibility, handle)
    pcall(handle.destroy)
    if handle.model and handle.model.Parent then pcall(function() handle.model:Destroy() end) end
    S.buddyHandles[handle] = nil
end

function S.buddyGeometry(gun, charm)
    local parts, socket, rank = {}, nil, 0
    local names = {buddyattachment=4, charmattachment=4, gunbuddyattachment=4,
        buddysocket=3, charmsocket=3, gunbuddy=2, buddy=1, charm=1}
    for _, object in ipairs(gun:GetDescendants()) do
        local ancestor, excluded = object, false
        while ancestor and ancestor ~= gun do
            if ancestor == charm or ancestor:GetAttribute("CollectionVisualBuddy") == true then excluded = true; break end
            ancestor = ancestor.Parent
        end
        if not excluded then
            if object:IsA("BasePart") then parts[#parts + 1] = object
            elseif object:IsA("Attachment") or object:IsA("Bone") then
                local score = names[object.Name:lower():gsub("[^%w]", "")] or 0
                if score > rank then socket, rank = object, score end
            end
        end
    end
    return parts, socket
end

function S.buddyOffset(weapon)
    local definition = S.api.weapons.get(weapon)
    local offsets = S.api.buddyData.CATEGORY_OFFSETS
    local category = definition and definition.category or "Rifle"
    local offset = (offsets[category] or offsets.Rifle).offset
    local kind = typeof(offset)
    if kind == "Vector3" then return offset end
    return Vector3.new(offset[1] or -0.19, offset[2] or -0.02, offset[3] or 0.18)
end

function S.buddyVisibility(handle, hidden)
    local record = S.buddyHandles[handle]
    if not record or not handle.model or not handle.model.Parent then return end
    if not S.active or S.spectating() then S.releaseBuddyVisibility(handle); return end
    hidden = hidden or not record.ready
    for _, part in ipairs(handle.model:GetDescendants()) do
        if part:IsA("BasePart") then
            local state = record.parts[part]
            if not state then state = {localAlpha = part.LocalTransparencyModifier}; record.parts[part] = state end
            local alpha = hidden and 1 or 0
            part.LocalTransparencyModifier, state.assigned = alpha, alpha
        end
    end
    record.hidden = hidden
end

function S.makeBuddy(gun, weapon, id, firstPerson)
    if S.active and firstPerson == true and not S.spectating() then id = S.buddies[weapon] end
    local handle = S.original.buddyAttach(gun, weapon, id, firstPerson)
    if not handle or not handle.model or firstPerson ~= true then return handle end
    handle.model:SetAttribute("CollectionVisualBuddy", true)
    local parts, socket = S.buddyGeometry(gun, handle.model)
    local record = {gun = gun, weapon = weapon, id = id, hidden = false, parts = {}, gunParts = parts,
        socket = socket, ready = false, stepCount = 0, nativeScale = handle.model:GetScale(),
        nativeStep = handle.step, nativeDestroy = handle.destroy,
        method = socket and ("socket " .. socket.Name .. "; escala nativa") or "pivot e offset nativos; escala nativa"}
    S.buddyHandles[handle] = record
    local offset = socket and S.buddyOffset(weapon)
    record.stepWrapper = function(dt, frame, velocity)
        if not handle.model.Parent or not gun.Parent then return end
        local anchor = frame
        if S.active and not S.spectating() and socket and socket.Parent and socket:IsDescendantOf(gun) then
            local worldFrame = socket:IsA("Bone") and socket.TransformedWorldCFrame or socket.WorldCFrame
            -- BuddyView.step adds the category offset. Cancel it once for an explicit socket.
            anchor = worldFrame * CFrame.new(offset):Inverse()
        end
        record.nativeStep(math.clamp(tonumber(dt) or 1/60, 1/240, 0.05), anchor, velocity)
        record.stepCount, record.ready = record.stepCount + 1, true
    end
    record.destroyWrapper = function()
        S.releaseBuddyVisibility(handle)
        local ok, err = pcall(record.nativeDestroy)
        S.buddyHandles[handle] = nil
        if not ok then error(err) end
    end
    handle.step, handle.destroy = record.stepWrapper, record.destroyWrapper
    S.buddyVisibility(handle, true)
    return handle
end

function S.observeBuddySelection(record, meta)
    record.observed = true
    record.skin, record.chroma = meta.skin, meta.chroma
    record.selectedSkin = S.selections[meta.weapon]
    record.selectedChroma = record.selectedSkin and S.chromas[record.selectedSkin] or nil
end

function S.buddyRefreshReason(meta, gun, handle, record)
    if not S.active then return nil end
    local selectedSkin = S.selections[meta.weapon]
    local selectedChroma = selectedSkin and S.chromas[selectedSkin] or nil
    if not record.observed then S.observeBuddySelection(record, meta)
    elseif record.skin ~= meta.skin or record.chroma ~= meta.chroma
        or record.selectedSkin ~= selectedSkin or record.selectedChroma ~= selectedChroma then
        return "seleção de skin/variante alterada"
    end
    if handle.step ~= record.stepWrapper or handle.destroy ~= record.destroyWrapper then
        return "vínculo de animação alterado"
    end
    local now = os.clock()
    local socketLost = record.socket and (not record.socket.Parent or not record.socket:IsDescendantOf(gun))
    if not socketLost and now < (meta.nextBuddyCheck or 0) then return nil end
    meta.nextBuddyCheck = now + 0.5
    local parts, socket = S.buddyGeometry(gun, handle.model)
    record.gunParts = parts
    if socket ~= record.socket then return "socket da arma atualizado" end
    for part in pairs(record.parts) do
        if not part.Parent or not part:IsDescendantOf(handle.model) then return "geometria do chaveiro removida" end
    end
    return nil
end


function S.applyBuddy(vm, meta, wanted, renderTime)
    local owner, gun, imported = S.buddyContext(vm)
    if meta.buddyOwner and meta.buddyOwner ~= owner then
        local previous = meta.buddyOwner.buddy
        if previous and S.buddyHandles[previous] then S.disposeBuddy(previous); meta.buddyOwner.buddy = nil end
    end
    meta.buddyOwner = owner
    if not owner then return end
    if not gun or not gun.Parent then
        if owner.buddy and S.buddyHandles[owner.buddy] then S.disposeBuddy(owner.buddy); owner.buddy = nil end
        return
    end
    if S.api.buddyData.EXCLUDED_WEAPONS[meta.weapon] then wanted = nil end
    local current = owner.buddy
    local record = current and S.buddyHandles[current]
    local valid = current and current.model and current.model.Parent and current.model:IsDescendantOf(gun)
        and record and record.gun == gun and record.id == wanted
    if valid then
        local reason=S.buddyRefreshReason(meta,gun,current,record)
        if reason then valid=false; meta.buddyReapplyReason=reason end
    end
    if wanted == nil and current == nil or wanted ~= nil and valid then
        meta.buddy = wanted
        if meta.resetBuddyClock and type(renderTime) == "number" then
            owner.buddyLastAt = renderTime - 1/60
            meta.resetBuddyClock = false
        end
        return
    end
    -- A missing replacement must never leave the old charm visible on the wrong gun.
    if current then S.disposeBuddy(current); owner.buddy = nil end
    meta.buddy = nil
    local now = os.clock()
    if wanted and meta.buddyAttempt == wanted and meta.buddyAttemptGun == gun
        and now < (meta.nextBuddyAttempt or 0) then return end
    local fresh
    if wanted then
        meta.buddyAttempt, meta.buddyAttemptGun, meta.nextBuddyAttempt = wanted, gun, now + 0.25
        fresh = S.makeBuddy(gun, meta.weapon, wanted, true)
        if not fresh then
            S.stats.buddyFailure = "BuddyView.attach sem modelo: " .. tostring(wanted)
            if meta.buddyError ~= wanted then meta.buddyError = wanted; S.log(S.stats.buddyFailure) end
            return
        end
    end
    owner.buddy = fresh
    meta.buddy, meta.buddyError, meta.nextBuddyAttempt = wanted, nil, nil
    meta.resetBuddyClock = true
    if type(renderTime) == "number" then owner.buddyLastAt = renderTime - 1/60; meta.resetBuddyClock = false end
    if fresh then
        S.observeBuddySelection(S.buddyHandles[fresh],meta)
        meta.nextBuddyCheck=os.clock()+0.5
        S.stats.buddyReapplyReason=meta.buddyReapplyReason or "vínculo criado ou recuperado"
        meta.buddyReapplyReason=nil
        S.stats.buddyApplications += 1
        S.stats.buddyFailure = nil
        S.stats.buddyPath = imported and "VaneViewmodel nativo" or "WeaponViewmodel alternativo"
    end
end


function S.render(vm, ...)
    local args = table.pack(...)
    local renderTime = tonumber(args[3])
    S.stats.renderCalls = S.stats.renderCalls + 1
    local weapon = S.weaponOf(vm)
    local meta = S.metadata[vm]
    if weapon and not meta then
        local base = S.realSkin()
        local skin = base.equipped[weapon] or S.api.catalog.standardByWeapon[weapon]
        meta = {weapon = weapon, skin = skin, chroma = base.chromas and base.chromas[skin],
            buddy = nil, previewCreated = false, parked = false, resetBuddyClock = true}
        S.metadata[vm] = meta
        S.trackModel(vm, meta)
    end
    if meta then
        if meta.parked or not meta.lastRender or os.clock()-meta.lastRender>0.25 then meta.nextBuddyCheck=nil end
        meta.lastRender, meta.parked = os.clock(), false
        if not S.spectating() and vm.model and vm.model:IsDescendantOf(workspace) then
            S.applied[weapon] = {skin = meta.skin, chroma = meta.chroma}
        end
        if meta.quiet and vm.imported and S.api.vane then S.api.vane.unpark(vm.imported); meta.quiet = false end
        if not S.spectating() then
            local wanted = S.selectedBuddy(weapon)
            local ok, err = pcall(S.applyBuddy, vm, meta, wanted, renderTime)
            if not ok then
                S.stats.buddyFailure = tostring(err)
                if meta.buddyError ~= tostring(err) then meta.buddyError = tostring(err); S.log("Chaveiro: " .. tostring(err)) end
            end
        end
        S.stats.lastWeapon, S.stats.lastSkin, S.stats.lastBuddy = weapon, meta.skin, meta.buddy
    end
    -- Keep the game's native viewmodel and let its renderer own imported-buddy stepping.
    local beforeBuddy = S.currentBuddy(vm)
    local beforeRecord = beforeBuddy and S.buddyHandles[beforeBuddy]
    local beforeSteps = beforeRecord and beforeRecord.stepCount or 0
    local results = table.pack(S.original.render(vm, ...))
    local owner, gun, imported = S.buddyContext(vm)
    local handle = owner and owner.buddy
    if handle and gun and not S.spectating() then
        S.stats.buddyPath = imported and "VaneViewmodel nativo" or "WeaponViewmodel alternativo"
        local stepped = S.buddyHandles[handle]
        if not imported or handle ~= beforeBuddy or not stepped or stepped.stepCount == beforeSteps then
            local now = renderTime or os.clock()
            local dt = math.clamp(now - (owner.buddyLastAt or now - 1 / 60), 1 / 240, 0.05)
            owner.buddyLastAt = now
            local character = player.Character
            local root = character and character:FindFirstChild("HumanoidRootPart")
            local ok, err = pcall(handle.step, dt, gun:GetPivot(), root and root.AssemblyLinearVelocity or Vector3.zero)
            if not ok then S.stats.buddyFailure = tostring(err) end
        end
        local hidden = args[4] == true or (tonumber(args[5]) or 0) >= (imported and 0.4 or 0.85)
        local record, weaponVisible = S.buddyHandles[handle], false
        if record and gun:IsDescendantOf(workspace) then
            for _, part in ipairs(record.gunParts) do
                if part.Parent and part.Transparency < 0.99 and part.LocalTransparencyModifier < 0.99 then
                    weaponVisible = true
                    break
                end
            end
        end
        hidden = hidden or not weaponVisible
        pcall(S.buddyVisibility, handle, hidden)
        if meta and (not meta.nextBuddyProbe or os.clock() >= meta.nextBuddyProbe) then
            meta.nextBuddyProbe = os.clock() + 0.5
            local ok, description = pcall(S.describeBuddy, handle)
            S.stats.buddyGeometry = ok and description or tostring(description)
        end
    end
    return table.unpack(results, 1, results.n)
end

function S.describeBuddy(handle)
    if not handle or not handle.model then return "Sem modelo de chaveiro." end
    local camera = workspace.CurrentCamera
    local frame, size = handle.model:GetBoundingBox()
    local screen, onScreen
    if camera then screen, onScreen = camera:WorldToViewportPoint(frame.Position) end
    local record = S.buddyHandles[handle]
    local visible = 0
    for _, object in ipairs(handle.model:GetDescendants()) do
        if object:IsA("BasePart") and object.Transparency < 0.99 and object.LocalTransparencyModifier < 0.99 then
            visible = visible + 1
        end
    end
    return ("id=%s | emWorkspace=%s | naTela=%s | profundidade=%s | tamanho=%s | partesVisiveis=%d | encaixe=%s | escala=%s | ajuste=%s")
        :format(record and record.id or "nativo", tostring(handle.model:IsDescendantOf(workspace)),
            tostring(onScreen), screen and string.format("%.3f", screen.Z) or "?", tostring(size),
            visible, record and record.method or "nativo", tostring(record and record.nativeScale), "padrao do jogo")
end

function S.killPayload(payload, owner)
    if not S.active or S.spectating() or owner ~= player.UserId or type(payload) ~= "table"
        or type(payload.weaponId) ~= "string" or type(payload.killCount) ~= "number" then
        return payload
    end
    if S.killEdits[payload] then return S.killEdits[payload] end
    local applied = S.applied[payload.weaponId]
    if not applied or not S.skinSet[applied.skin] then return payload end
    local result = clone(payload)
    local cosmetic = S.api.rules.celebration(payload.weaponId, applied.skin, payload.killCount,
        {type(payload.soundAssetId) == "string" and payload.soundAssetId or ""}, payload.headshot, applied.chroma)
    for _, field in ipairs({"skinId", "skinChroma", "soundAssetId", "bannerAssetId"}) do
        result[field] = cosmetic[field]
    end
    S.killEdits[payload] = result
    S.stats.killEvents = (S.stats.killEvents or 0) + 1
    S.log("Banner/som de eliminacao: " .. S.skinSet[applied.skin].displayName)
    return result
end

function S.installKillPresentation()
    S.stats.killCallbacks = 0
    if type(getconnections) ~= "function" then
        S.log("Banner/som: getconnections ausente; restante do modo local continua.")
        return
    end
    local remotes = RS:FindFirstChild("Remotes")
    local event = remotes and remotes:FindFirstChild("KillCelebration")
    if not event or not event:IsA("RemoteEvent") then
        S.log("Evento local KillCelebration ausente.")
        return
    end
    local count = 0
    local seen = {}
    local info: any = debug.info
    for _, connection in ipairs(getconnections(event.OnClientEvent)) do
        local ok, callback = pcall(function() return connection.Function end)
        if ok and type(callback) == "function" and not seen[callback] then
            seen[callback] = true
            local readable, source = pcall(info, callback, "s")
            S.killCallbackSources[#S.killCallbackSources + 1] = readable and tostring(source) or "fonte inacessivel"
            if readable and type(source) == "string" and source:find("KillCelebration", 1, true) then
                local dispatch = {}
                dispatch.original = S.hook(callback, function(payload, owner, ...)
                    return dispatch.original(S.killPayload(payload, owner), owner, ...)
                end, "KillCelebration.callback")
                count = count + 1
            end
        end
    end
    S.stats.killCallbacks = count
    S.log("Handlers locais de banner/som encontrados: " .. count)
end

function S.installOwnAudio()
    local executorDebug: any = debug
    local info: any = debug.info
    if type(executorDebug.getupvalue) ~= "function" then
        S.log("Audio local: debug.getupvalue ausente.")
        return
    end
    -- In the supplied Audio.shot source the first upvalue is the private skinModel resolver.
    local ok, first, second = pcall(executorDebug.getupvalue, S.api.audio.shot, 1)
    local resolver = type(first) == "function" and first or second
    if not ok or type(resolver) ~= "function" then
        S.log("Audio local: resolver skinModel nao encontrado.")
        return
    end
    local readable, parameters = pcall(info, resolver, "a")
    if not readable or parameters ~= 2 then
        S.log("Audio local: assinatura do resolver mudou; hook ignorado.")
        return
    end
    S.original.audioSkin = S.hook(resolver, function(weapon, character)
        if S.active and not S.spectating() and (character == nil or character == player.Character) then
            local applied = S.applied[weapon]
            if applied then
                local team = player.Team and player.Team.Name or player:GetAttribute("Side")
                return S.api.models.forWeapon(weapon, applied.skin, team, applied.chroma)
            end
        end
        return S.original.audioSkin(weapon, character)
    end, "Audio.skinModel")
    S.stats.audioResolver = true
    S.log("Sons locais de tiro/recarga ligados a skin renderizada.")
end


function S.install()
    assert(type(hookfunction) == "function", "hookfunction ausente no executor.")
    assert(type(restorefunction) == "function", "restorefunction ausente no executor.")
    S.original.skinGet = S.hook(S.api.skinState.get, function(...)
        if S.active then return S.skinSnapshot() end
        return S.original.skinGet(...)
    end, "SkinState.get")
    S.original.buddyGet = S.hook(S.api.buddy.get, function(...)
        if S.active then return S.buddySnapshot() end
        return S.original.buddyGet(...)
    end, "BuddyView.get")
    S.original.buddyEquip = S.hook(S.api.buddy.equip, function(weapon, id)
        if not S.active then return S.original.buddyEquip(weapon, id) end
        if not S.buddySet[id] or S.api.buddyData.EXCLUDED_WEAPONS[weapon] then return nil end
        local count = 0
        for other, equipped in pairs(S.buddies) do
            if other ~= weapon and equipped == id then count = count + 1 end
        end
        if count >= S.api.buddyData.MAX_EQUIPS_PER_BUDDY then
            S.log("Remova esse chaveiro de outra arma primeiro.")
            return nil
        end
        S.buddies[weapon] = id
        S.revision = S.revision + 1
        S.emit()
        return nil
    end, "BuddyView.equip")
    S.original.buddyUnequip = S.hook(S.api.buddy.unequip, function(weapon)
        if not S.active then return S.original.buddyUnequip(weapon) end
        S.buddies[weapon] = nil
        S.revision = S.revision + 1
        S.emit()
        return nil
    end, "BuddyView.unequip")
    S.original.buddyAttach = S.hook(S.api.buddy.attach, function(model, weapon, id, firstPerson)
        return S.makeBuddy(model, weapon, id, firstPerson)
    end, "BuddyView.attach")
    S.patchSignal(S.api.buddy.Changed, S.buddySnapshot)
    S.original.remote = S.hook(S.api.bridge.remote, function(name)
        if S.active and (name == "SkinAction" or name == "PlayerCardAction") then
            return S.proxy(name)
        end
        return S.original.remote(name)
    end, "bridge.remote")
    S.original.exclusive = S.hook(S.api.shop.isExclusiveSkin, function(id, ...)
        if S.active and S.skinSet[id] then return false end
        return S.original.exclusive(id, ...)
    end, "ShopCatalog.isExclusiveSkin")
    S.original.element = S.hook(S.api.react.createElement, function(component, props, ...)
        return S.original.element(S.wrappers[component] or component, props, ...)
    end, "React.createElement")
    if S.api.renderer then
        S.original.create = S.hook(S.api.renderer.create, S.create, "WeaponViewmodel.create")
        S.original.take = S.hook(S.api.renderer.take, S.take, "WeaponViewmodel.take")
        S.original.park = S.hook(S.api.renderer.park, S.park, "WeaponViewmodel.park")
        S.original.isParked = S.hook(S.api.renderer.isParked, S.isParked, "WeaponViewmodel.isParked")
        S.original.render = S.hook(S.api.renderer.render, S.render, "WeaponViewmodel.render")
        local audioOk, audioError = pcall(S.installOwnAudio)
        if not audioOk then S.log("Audio local: " .. tostring(audioError)) end
        local killOk, killError = pcall(S.installKillPresentation)
        if not killOk then S.log("Banner/som local: " .. tostring(killError)) end
    end
    S.installed = true
end

function S.restore()
    S.active = false
    S.revision = S.revision + 1
    if S.loaded then
        local buddies = S.realBuddy()
        for vm, meta in pairs(S.metadata) do
            if vm.model and not meta.destroyed then
                pcall(S.stopTransient, vm)
                meta.quiet = true
                pcall(S.applyBuddy, vm, meta, buddies.equipped[meta.weapon])
                local handle = S.currentBuddy(vm)
                if handle then pcall(S.releaseBuddyVisibility, handle) end
            end
        end
    end
    if S.loaded then S.emit() end
    unlock.Text = "Unlock All"
    S.log("Modo local desativado. Reequipe a arma e reabra a colecao.")
end

function S.uninstall()
    -- Do not remove lifecycle hooks while a preview-created model is still held.
    for _, meta in pairs(S.metadata) do
        if meta.previewCreated and not meta.destroyed and not meta.parked then
            S.log("Clique em Restaurar e troque de arma antes de recarregar o script.")
            return false
        end
    end
    for _, owner in pairs(S.fallbackBuddies) do
        if owner.buddy then S.disposeBuddy(owner.buddy); owner.buddy = nil end
    end
    for key in pairs(S.allCacheKeys) do
        if S.original.take then S.disposeCached(S.original.take(key)) end
    end
    S.allCacheKeys, S.cacheKeys, S.cacheSignatures = {}, {}, {}
    for handle, record in pairs(S.buddyHandles) do
        pcall(S.releaseBuddyVisibility, handle)
        if handle.step == record.stepWrapper then handle.step = record.nativeStep end
        if handle.destroy == record.destroyWrapper then handle.destroy = record.nativeDestroy end
    end
    for i = #S.patches, 1, -1 do
        local patch = S.patches[i]
        if patch.object[patch.key] == patch.assigned then
            patch.object[patch.key] = patch.previous
        end
    end
    S.patches = {}
    local failed = {}
    for i = #S.hooks, 1, -1 do
        local hook = S.hooks[i]
        local ok, err = pcall(restorefunction, hook.target)
        if not ok then
            failed[#failed + 1] = hook
            S.log("Restauracao de " .. hook.name .. ": " .. tostring(err))
        end
    end
    S.hooks = failed
    S.installed = false
    return #failed == 0
end

-- Local camera planning and replicated-character overlays. Cosmetics remain independent.
local overlay = Instance.new("Frame")
overlay.Name = "CharacterOverlay"
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundTransparency = 1
overlay.ZIndex = 2
overlay.Parent = gui
local viewport = Instance.new("ViewportFrame")
viewport.Name = "MaterialChams"
viewport.Size = UDim2.fromScale(1, 1)
viewport.BackgroundTransparency = 1
viewport.BorderSizePixel = 0
viewport.Ambient = Color3.fromRGB(105, 105, 105)
viewport.LightColor = Color3.fromRGB(190, 190, 190)
viewport.LightDirection = Vector3.new(-1, -1, -1)
viewport.ZIndex = 1
viewport.Visible = false
viewport.Parent = gui
local world = Instance.new("WorldModel")
world.Parent = viewport
local overlayCamera = Instance.new("Camera")
overlayCamera.Parent = viewport
viewport.CurrentCamera = overlayCamera
local circle = Instance.new("Frame")
circle.Name = "AimFov"
circle.AnchorPoint = Vector2.new(0.5, 0.5)
circle.BackgroundTransparency = 1
circle.ZIndex = 3
circle.Visible = false
circle.Parent = gui
round(circle, 9999)
local circleStroke = Instance.new("UIStroke")
circleStroke.Color = Color3.fromRGB(117, 224, 201)
circleStroke.Transparency = 0.25
circleStroke.Thickness = 1
circleStroke.Parent = circle

S.rigs = {}
S.aimHeld = false
S.windowFocused = true
S.rigRefresh = 0
S.renderBinding = "CollectionVisualCameraV3"

function S.setAimState(message)
    S.stats.aimState = message
    local label = S.menu.aimStatus
    if label then
        local value = message .. "\nForça " .. tostring(S.aim.strength) .. "% · Smooth " .. tostring(S.aim.smooth)
        if label.Text ~= value then label.Text = value end
    end
end

local function bodyObject(object, character)
    local current = object
    while current and current ~= character do
        if current:IsA("Accessory") or current:IsA("Tool") then return false end
        local name = current.Name:lower()
        if name:find("weapon", 1, true) or name:find("viewmodel", 1, true)
            or name:find("buddy", 1, true) or name == "gun" or name == "knife" then return false end
        current = current.Parent
    end
    return current == character
end

local function pointPosition(point)
    local object = point.object
    if not object.Parent then return nil end
    if point.kind=="hitbox" then
        local boxes=S.nativeHitboxBoxes(point.character,object)
        local box=boxes[point.index]
        return box and box.cframe.Position or nil
    end
    if point.kind == "bone" then return object.TransformedWorldCFrame.Position end
    if point.kind == "joint" then
        return object.Part1 and (object.Part1.CFrame * object.C1).Position or nil
    end
    return object.Position
end

function S.clearRigVisuals(rig)
    if rig.folder then rig.folder:Destroy() end
    if rig.canvas then rig.canvas:Destroy() end
    rig.folder, rig.canvas, rig.clones, rig.visuals = nil, nil, nil, nil
    rig.clonesReady = false
end

function S.removeRig(who)
    local rig = S.rigs[who]
    if not rig then return end
    S.clearRigVisuals(rig)
    for _, connection in ipairs(rig.connections) do connection:Disconnect() end
    S.rigs[who] = nil
end

function S.scanRig(rig)
    S.clearRigVisuals(rig)
    rig.parts, rig.points = {}, {}
    for _, object in ipairs(rig.character:GetDescendants()) do
        if bodyObject(object, rig.character) then
            if object:IsA("BasePart") and object.Name ~= "HumanoidRootPart" then
                rig.parts[#rig.parts + 1] = object
                rig.points[#rig.points + 1] = {kind = "part", key = "Part/" .. object.Name, object = object}
            elseif object:IsA("Bone") then
                rig.points[#rig.points + 1] = {kind = "bone", key = "Bone/" .. object.Name, object = object}
            elseif object:IsA("Motor6D") and object.Part0 and object.Part1
                and bodyObject(object.Part0, rig.character) and bodyObject(object.Part1, rig.character) then
                rig.points[#rig.points + 1] = {kind = "joint", key = "Joint/" .. object.Name, object = object}
            end
        end
    end
    rig.humanoid = rig.character:FindFirstChildOfClass("Humanoid")
    rig.root = rig.character:FindFirstChild("HumanoidRootPart") or rig.character.PrimaryPart or rig.parts[1]
    for _,point in ipairs(rig.points) do S.rememberHitboxKey(point.key) end
    if rig.root then
        for index,box in ipairs(S.nativeHitboxBoxes(rig.character,rig.root)) do
            rig.points[#rig.points+1]={kind="hitbox",key="Hitbox/"..box.zone,object=rig.root,character=rig.character,index=index}
        end
    end
    rig.hitboxVersion=S.nativeHitboxVersion or 0
    rig.dirty = false
end

function S.refreshRigs()
    for who, rig in pairs(S.rigs) do
        if who.Parent ~= Players or who.Character ~= rig.character then S.removeRig(who) end
    end
    for _, who in ipairs(Players:GetPlayers()) do
        if who ~= player and who.Character then
            local rig = S.rigs[who]
            if not rig then
                rig = {who = who, character = who.Character, connections = {}, dirty = true}
                S.rigs[who] = rig
                rig.connections[1] = rig.character.DescendantAdded:Connect(function() rig.dirty = true end)
                rig.connections[2] = rig.character.DescendantRemoving:Connect(function() rig.dirty = true end)
            end
            if rig.dirty or rig.hitboxVersion~=(S.nativeHitboxVersion or 0) then S.scanRig(rig) end
        end
    end
end

local function isEnemy(who, teamCheck)
    if not teamCheck then return true end
    if player.Team and who.Team then return player.Team ~= who.Team end
    local function side(value)
        if value == nil then return nil end
        local result = (tostring(value):match("^%s*(.-)%s*$") or ""):lower()
        return result ~= "" and result or nil
    end
    local ownSide = side(player:GetAttribute("Side")) or side(player.Team and player.Team.Name)
    local otherSide = side(who:GetAttribute("Side")) or side(who.Team and who.Team.Name)
    return ownSide == nil or otherSide == nil or ownSide ~= otherSide
end

local function aliveRig(rig)
    return rig.character.Parent and rig.root and rig.root.Parent
        and rig.humanoid and rig.humanoid.Health > 0
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
local function clearRay(camera, position, character)
    local delta = position - camera.CFrame.Position
    if delta.Magnitude < 0.001 then return true end
    local hit = workspace:Raycast(camera.CFrame.Position, delta, rayParams)
    return not hit or hit.Instance:IsDescendantOf(character)
end

local function line(parent, color, width)
    local item = Instance.new("Frame")
    item.AnchorPoint = Vector2.new(0.5, 0.5)
    item.BackgroundColor3 = color
    item.BorderSizePixel = 0
    item.Size = UDim2.fromOffset(1, width or 1)
    item.Visible = false
    item.Parent = parent
    return item
end

local function setLine(item, a, b, width)
    local delta = b - a
    item.Position = UDim2.fromOffset((a.X + b.X) * 0.5, (a.Y + b.Y) * 0.5)
    item.Size = UDim2.fromOffset(delta.Magnitude, width or 1)
    item.Rotation = math.deg(math.atan2(delta.Y, delta.X))
    item.Visible = delta.Magnitude > 0.1
end

-- Geometry follows bloodsense/esp_geometry.hpp and esp_style.hpp, in Roblox GUI pixels.
function S.boxSegments(a, b, corners)
    if not corners then return {{a, Vector2.new(b.X,a.Y)}, {Vector2.new(b.X,a.Y),b},
        {b,Vector2.new(a.X,b.Y)}, {Vector2.new(a.X,b.Y),a}} end
    local reach = math.max(2, math.min(b.X-a.X,b.Y-a.Y) * 0.25)
    return {{a,a+Vector2.new(reach,0)}, {a,a+Vector2.new(0,reach)},
        {Vector2.new(b.X,a.Y),Vector2.new(b.X-reach,a.Y)}, {Vector2.new(b.X,a.Y),Vector2.new(b.X,a.Y+reach)},
        {Vector2.new(a.X,b.Y),Vector2.new(a.X+reach,b.Y)}, {Vector2.new(a.X,b.Y),Vector2.new(a.X,b.Y-reach)},
        {b,b-Vector2.new(reach,0)}, {b,b-Vector2.new(0,reach)}}
end
function S.arrowLayout(width, height, dx, dy)
    local length = math.sqrt(dx*dx+dy*dy)
    if width <= 64 or height <= 64 or length < 0.001 or length ~= length or length == math.huge then return nil end
    local ux, uy = dx/length, dy/length
    local scale = math.min((width*0.5-28)/math.max(math.abs(ux),0.0001), (height*0.5-28)/math.max(math.abs(uy),0.0001))
    return Vector2.new(width*0.5+ux*scale,height*0.5+uy*scale), Vector2.new(ux,uy)
end
function S.healthRatio(value, maximum)
    if type(value) ~= "number" or type(maximum) ~= "number" or value ~= value or maximum ~= maximum
        or math.abs(value) == math.huge or math.abs(maximum) == math.huge or maximum <= 0 then return 0 end
    return math.clamp(value/maximum,0,1)
end
function S.healthTint(ratio)
    if not S.esp.healthGradient then return S.esp.healthColor end
    local low, mid = Color3.fromRGB(235,55,65), Color3.fromRGB(235,185,70)
    return ratio < 0.5 and low:Lerp(mid,ratio*2) or mid:Lerp(S.esp.healthColor,(ratio-0.5)*2)
end
function S.paintBox(style, a, b, color)
    for _, item in ipairs(style.box) do item.Visible = false end
    for _, item in ipairs(style.boxShadow) do item.Visible = false end
    if not S.esp.box then style.fill.Visible = false; return end
    for index, pair in ipairs(S.boxSegments(a,b,S.esp.boxStyle == "Corner")) do
        local item, shadow = style.box[index], style.boxShadow[index]
        item.BackgroundColor3 = color
        if S.esp.outline then setLine(shadow,pair[1],pair[2],S.esp.thickness+2) end
        setLine(item,pair[1],pair[2],S.esp.thickness)
    end
    style.fill.Visible = S.esp.filled
    style.fill.Position, style.fill.Size = UDim2.fromOffset(a.X,a.Y), UDim2.fromOffset(b.X-a.X,b.Y-a.Y)
    style.fill.BackgroundColor3, style.fill.BackgroundTransparency = color, 1-S.esp.fillOpacity
end
function S.drawHealth(style, a, b, value, maximum)
    style.healthTrack.Visible = S.esp.healthBar and maximum > 0
    style.healthText.Visible = S.esp.healthBar and S.esp.healthNumbers and maximum > 0
    local ratio = S.healthRatio(value,maximum)
    style.healthTrack.Position = UDim2.fromOffset(a.X-8,a.Y)
    style.healthTrack.Size = UDim2.fromOffset(3,math.max(1,b.Y-a.Y))
    style.healthFill.Size = UDim2.fromScale(1,ratio)
    style.healthFill.BackgroundColor3 = S.healthTint(ratio)
    style.healthText.Text = tostring(math.ceil(math.clamp(value,0,math.max(0,maximum))))
    style.healthText.Position = UDim2.fromOffset(a.X-12,math.clamp(b.Y-(b.Y-a.Y)*ratio,a.Y,b.Y-12))
    style.healthText.TextColor3 = S.healthTint(ratio)
end


local function pruneClone(source, copy, bones, meshes)
    local children = copy:GetChildren()
    for _, child in ipairs(children) do
        local original = source:FindFirstChild(child.Name)
        if original and (child:IsA("Bone") or child:IsA("Attachment")) then
            if child:IsA("Bone") then bones[#bones + 1] = {source = original, copy = child} end
            pruneClone(original, child, bones, meshes)
        elseif child:IsA("SpecialMesh") then
            meshes[#meshes + 1] = {copy = child, texture = child.TextureId}
            child.TextureId = ""
        else
            child:Destroy()
        end
    end
end

function S.ensureRigVisuals(rig)
    if rig.canvas then return end
    rig.canvas = make("Frame", overlay, {Name = tostring(rig.who.UserId), Size = UDim2.fromScale(1,1), BackgroundTransparency = 1})
    rig.folder = Instance.new("Folder")
    rig.folder.Parent = world
    rig.clones = {}
    local style = {box = {}, boxShadow = {}, arrow = {}, arrowShadow = {}}
    rig.visuals = style
    style.fill = make("Frame", rig.canvas, {BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false})
    for index = 1, 8 do style.boxShadow[index] = line(rig.canvas,Color3.new(0,0,0),3) end
    for index = 1, 8 do style.box[index] = line(rig.canvas,S.esp.boxColor,1) end
    style.snapShadow, style.snap = line(rig.canvas,Color3.new(0,0,0),3), line(rig.canvas,S.esp.lineColor,1)
    for index = 1, 3 do style.arrowShadow[index] = line(rig.canvas,Color3.new(0,0,0),3) end
    for index = 1, 3 do style.arrow[index] = line(rig.canvas,S.esp.lineColor,1) end
    style.label = text(rig.canvas,"",UDim2.new(),UDim2.fromOffset(280,18),12)
    style.label.AnchorPoint, style.label.TextXAlignment = Vector2.new(0.5,1), Enum.TextXAlignment.Center
    style.label.TextWrapped, style.label.TextTruncate = false, Enum.TextTruncate.AtEnd
    style.details = text(rig.canvas,"",UDim2.new(),UDim2.fromOffset(280,16),11)
    style.details.AnchorPoint, style.details.TextXAlignment = Vector2.new(0.5,0), Enum.TextXAlignment.Center
    style.arrowLabel = text(rig.canvas,"",UDim2.new(),UDim2.fromOffset(110,15),10)
    style.arrowLabel.AnchorPoint, style.arrowLabel.TextXAlignment = Vector2.new(0.5,0.5), Enum.TextXAlignment.Center
    style.healthTrack = make("Frame",rig.canvas,{BackgroundColor3=Color3.fromRGB(18,18,18),BorderSizePixel=0,Visible=false})
    outline(style.healthTrack,Color3.new(0,0,0))
    style.healthFill = make("Frame",style.healthTrack,{AnchorPoint=Vector2.new(0,1),Position=UDim2.fromScale(0,1),
        Size=UDim2.fromScale(1,1),BackgroundColor3=S.esp.healthColor,BorderSizePixel=0})
    style.healthText = text(rig.canvas,"",UDim2.new(),UDim2.fromOffset(45,13),10)
    style.healthText.AnchorPoint, style.healthText.TextXAlignment = Vector2.new(1,0), Enum.TextXAlignment.Right
end


function S.ensureChams(rig)
    if rig.clonesReady then return end
    rig.clonesReady = true
    for _, source in ipairs(rig.parts) do
        if source.Parent then
            local copy = S.cloneChamPart(source)
            if copy then
                local bones, meshes = {}, {}
                pruneClone(source, copy, bones, meshes)
                copy.Anchored, copy.CanCollide, copy.CanTouch, copy.CanQuery = true, false, false, false
                copy.CastShadow = false
                copy.LocalTransparencyModifier = 0
                copy.Transparency = 1
                local texture = copy:IsA("MeshPart") and copy.TextureID or nil
                if texture then copy.TextureID = "" end
                copy.Parent = rig.folder
                rig.clones[#rig.clones + 1] = {source = source, copy = copy, bones = bones,
                    meshes = meshes, texture = texture}
            end
        end
    end
end

local cornerSigns = {
    Vector3.new(-1, -1, -1), Vector3.new(-1, -1, 1), Vector3.new(-1, 1, -1), Vector3.new(-1, 1, 1),
    Vector3.new(1, -1, -1), Vector3.new(1, -1, 1), Vector3.new(1, 1, -1), Vector3.new(1, 1, 1),
}
local function screenBounds(rig, camera)
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    local found = false
    for _, part in ipairs(rig.parts) do
        if part.Parent and part.Transparency < 1 then
            for _, sign in ipairs(cornerSigns) do
                local point = camera:WorldToViewportPoint(part.CFrame:PointToWorldSpace(part.Size * sign * 0.5))
                if point.Z > 0.05 then
                    minX, minY = math.min(minX, point.X), math.min(minY, point.Y)
                    maxX, maxY = math.max(maxX, point.X), math.max(maxY, point.Y)
                    found = true
                end
            end
        end
    end
    local size = camera.ViewportSize
    if not found or maxX < 0 or maxY < 0 or minX > size.X or minY > size.Y then return nil end
    return Vector2.new(math.clamp(minX, -size.X, size.X * 2), math.clamp(minY, -size.Y, size.Y * 2)),
        Vector2.new(math.clamp(maxX, -size.X, size.X * 2), math.clamp(maxY, -size.Y, size.Y * 2))
end

function S.rigVisible(rig,camera,now)
    if not rig.visibleAt or now-rig.visibleAt > 0.08 then
        rig.visibleAt = now
        local head = rig.character:FindFirstChild("Head",true)
        rig.isVisible = clearRay(camera,rig.root.Position,rig.character)
            or head and head:IsA("BasePart") and clearRay(camera,head.Position,rig.character) or false
    end
    return rig.isVisible
end

function S.hideEspStyle(style)
    for _, key in ipairs({"box","boxShadow","arrow","arrowShadow"}) do
        for _, item in ipairs(style[key]) do item.Visible = false end
    end
    for _, key in ipairs({"fill","snap","snapShadow","label","details","arrowLabel","healthTrack","healthText"}) do
        style[key].Visible = false
    end
end
function S.drawSnapline(style, size, a, b, color)
    style.snap.Visible, style.snapShadow.Visible = false,false
    if not S.esp.snaplines then return end
    local mode = S.esp.lineOrigin
    local y = mode == "Top" and 0 or mode == "Center" and size.Y*0.5 or size.Y
    local origin = Vector2.new(size.X*0.5,y)
    local target = Vector2.new((a.X+b.X)*0.5,mode == "Bottom" and b.Y or a.Y)
    style.snap.BackgroundColor3 = color
    if S.esp.outline then setLine(style.snapShadow,origin,target,3) end
    setLine(style.snap,origin,target,1)
end
function S.drawOffscreen(style, camera, position, distance, color)
    local screen, onScreen = camera:WorldToViewportPoint(position)
    if onScreen and screen.Z > 0 then return end
    local size = camera.ViewportSize
    local dx,dy
    if screen.Z > 0.01 then dx,dy = screen.X-size.X*0.5,screen.Y-size.Y*0.5
    else
        local relative = camera.CFrame:PointToObjectSpace(position)
        dx,dy = relative.X,math.max(0.001,math.abs(relative.Z))
    end
    local tip,direction = S.arrowLayout(size.X,size.Y,dx,dy)
    if not tip then return end
    local perpendicular = Vector2.new(-direction.Y,direction.X)
    local base = tip-direction*14
    local a,b = base+perpendicular*6,base-perpendicular*6
    for index,pair in ipairs({{tip,a},{a,b},{b,tip}}) do
        style.arrow[index].BackgroundColor3 = color
        if S.esp.outline then setLine(style.arrowShadow[index],pair[1],pair[2],3) end
        setLine(style.arrow[index],pair[1],pair[2],1.5)
    end
    style.arrowLabel.Visible = S.esp.details
    style.arrowLabel.Position = UDim2.fromOffset((tip-direction*30).X,(tip-direction*30).Y)
    style.arrowLabel.Text,style.arrowLabel.TextColor3 = string.format("%d studs",math.floor(distance)),color
end

function S.renderEsp(camera,now)
    viewport.Visible,overlay.Visible = S.esp.enabled and S.esp.chams,S.esp.enabled
    if not S.esp.enabled then return end
    overlayCamera.CFrame,overlayCamera.FieldOfViewMode,overlayCamera.FieldOfView = camera.CFrame,camera.FieldOfViewMode,camera.FieldOfView
    local count,arrows = 0,0
    for _, rig in pairs(S.rigs) do
        S.ensureRigVisuals(rig)
        local style = rig.visuals
        S.hideEspStyle(style)
        local valid = aliveRig(rig) and isEnemy(rig.who,S.esp.teamCheck)
        local distance = valid and (rig.root.Position-camera.CFrame.Position).Magnitude or math.huge
        local visible = valid and S.rigVisible(rig,camera,now) or false
        valid = valid and distance <= S.esp.distance and (not S.esp.visibleOnly or visible)
        local a,b
        if valid then a,b = screenBounds(rig,camera) end
        rig.canvas.Visible = valid and (a ~= nil or S.esp.offscreen)
        local color = S.esp.visibilityColors and not visible and S.esp.hiddenBoxColor or S.esp.boxColor
        local lineColor = S.esp.visibilityColors and not visible and S.esp.hiddenBoxColor or S.esp.lineColor
        if a then
            count = count+1
            style.label.Text = rig.who.DisplayName == rig.who.Name and rig.who.Name or rig.who.DisplayName .. " (@" .. rig.who.Name .. ")"
            style.label.Visible,style.label.TextColor3 = S.esp.name,S.esp.nameColor
            style.label.Position = UDim2.fromOffset((a.X+b.X)*0.5,a.Y-4)
            style.details.Visible,style.details.TextColor3 = S.esp.details,S.esp.nameColor
            style.details.Text = string.format("%d HP · %d studs",math.ceil(rig.humanoid.Health),math.floor(distance))
            style.details.Position = UDim2.fromOffset((a.X+b.X)*0.5,b.Y+4)
            S.paintBox(style,a,b,color)
            S.drawHealth(style,a,b,rig.humanoid.Health,rig.humanoid.MaxHealth)
            S.drawSnapline(style,camera.ViewportSize,a,b,lineColor)
        elseif valid and S.esp.offscreen then
            S.drawOffscreen(style,camera,rig.root.Position,distance,lineColor)
            if style.arrow[1].Visible then arrows = arrows+1 end
        end
        for _, label in ipairs({style.label,style.details,style.healthText,style.arrowLabel}) do
            label.TextStrokeTransparency = S.esp.textShadow and 0.15 or 1
            label.TextStrokeColor3 = Color3.new(0,0,0)
        end
        if S.esp.chams and a then S.ensureChams(rig) end
        for _, record in ipairs(rig.clones) do
            local source,copy = record.source,record.copy
            if S.esp.chams and a and source.Parent and source.Transparency < 1 then
                if not record.rayAt or now-record.rayAt >= 0.09 then
                    record.visible,record.rayAt = clearRay(camera,source.Position,rig.character),now
                end
                local pass = record.visible
                local enabled = pass and S.esp.visible or not pass and S.esp.occluded
                copy.CFrame,copy.Size = source.CFrame,source.Size
                local material = pass and S.esp.visibleMaterial or S.esp.occludedMaterial
                S.applyChamsAppearance(record,material,pass and S.esp.visibleColor or S.esp.occludedColor,S.esp.opacity,enabled)
                for _, bone in ipairs(record.bones) do if bone.source.Parent then bone.copy.Transform = bone.source.Transform end end
            else copy.Transparency = 1 end
        end
    end
    S.stats.espTargets,S.stats.espArrows = count,arrows
end

-- Adapted from bloodsense's shared selection: one eligibility path for new/current targets.
function S.targetScore(mode, fovRatio, distanceRatio, healthRatio)
    if mode == "Distance" then return distanceRatio end
    if mode == "Health" then return healthRatio end
    if mode == "Balanced" then return 0.85 * fovRatio + 0.15 * distanceRatio end
    return fovRatio
end

function S.chooseAimPoint(camera)
    local center, now = camera.ViewportSize * 0.5, os.clock()
    S.sightEpoch = (S.sightEpoch or 0) + 1
    S.aimSight = S.aimSight or setmetatable({}, {__mode = "k"})
    local best, current, count = nil, nil, 0
    for _, rig in pairs(S.rigs) do
        if aliveRig(rig) and isEnemy(rig.who, S.aim.teamCheck) then
            local range = (rig.root.Position - camera.CFrame.Position).Magnitude
            if range <= S.aim.distance then
                local candidate, nearest = nil, S.aim.fov + 0.00001
                for _, point in ipairs(rig.points) do
                    if S.isHitboxSelected(point.key) then
                        local position = pointPosition(point)
                        if position then
                            local screen, onScreen = camera:WorldToViewportPoint(position)
                            local pixels = (Vector2.new(screen.X, screen.Y) - center).Magnitude
                            if onScreen and screen.Z > 0 and pixels <= S.aim.fov and pixels < nearest then
                                local eligible = true
                                if S.aim.visibleCheck or S.aim.minVisible > 0 then
                                    local sight = S.aimSight[point.object]
                                    if clearRay(camera, position, rig.character) then
                                        if not sight or sight.epoch ~= S.sightEpoch - 1 or now - sight.last > 0.3 then
                                            sight = {since = now}
                                            S.aimSight[point.object] = sight
                                        end
                                        sight.epoch, sight.last = S.sightEpoch, now
                                        eligible = (now - sight.since) * 1000 >= S.aim.minVisible
                                    else S.aimSight[point.object] = nil; eligible = false end
                                end
                                if eligible then
                                    nearest = pixels
                                    candidate = {rig = rig, point = point, position = position, range = range,
                                        pixels = pixels, id = rig.who.UserId}
                                end
                            end
                        end
                    end
                end
                if candidate then
                    count = count + 1
                    local health = S.healthRatio(rig.humanoid.Health,rig.humanoid.MaxHealth)
                    candidate.score = S.targetScore(S.aim.priority, candidate.pixels / S.aim.fov, range / S.aim.distance, health)
                    if S.aimTarget and S.aimTarget.rig == rig then
                        current = candidate
                        if S.aim.sticky then candidate.score = candidate.score - 0.06 end
                    end
                    if not best or candidate.score < best.score - 0.000001
                        or math.abs(candidate.score - best.score) <= 0.000001 and
                            (range < best.range or range == best.range and candidate.id < best.id) then best = candidate end
                end
            end
        end
    end
    S.stats.aimCandidates = count
    if S.aim.sticky and best and current and best.rig ~= current.rig then
        if not S.pendingTarget or S.pendingTarget.id ~= best.id then S.pendingTarget = {id = best.id, since = now} end
        if (now - S.pendingTarget.since) * 1000 < S.aim.switchDelay then best = current end
    else S.pendingTarget = nil end
    S.stats.predictionMs = 0
    if best and S.aim.prediction then
        local velocity = best.rig.root.AssemblyLinearVelocity
        -- Real replicated velocity only: no guessed bullet speed, gravity or ping.
        if velocity.Magnitude == velocity.Magnitude and velocity.Magnitude <= 120 then
            local lead = best.position + velocity * (S.aim.leadMs / 1000)
            local screen, onScreen = camera:WorldToViewportPoint(lead)
            if onScreen and screen.Z > 0 and (Vector2.new(screen.X, screen.Y) - center).Magnitude <= S.aim.fov
                and (not (S.aim.visibleCheck or S.aim.minVisible > 0) or clearRay(camera, lead, best.rig.character)) then
                best.position = lead
                S.stats.predictionMs = S.aim.leadMs
            end
        end
    end
    if best then S.stats.aimRange, S.stats.aimScore = best.range, best.score end
    return best
end


local function angles(direction)
    return math.atan2(direction.X, -direction.Z), math.asin(math.clamp(direction.Y, -1, 1))
end
local function wrapAngle(value)
    return (value + math.pi) % (2 * math.pi) - math.pi
end

function S.stopAim(preserveSight)
    S.aimMotion, S.aimTarget, S.pendingTarget = nil, nil, nil
    if S.aimSight and not preserveSight then table.clear(S.aimSight) end
end

-- Move along a straight line in yaw/pitch space at a constant angular speed.
-- No learned trajectory, easing function, HTTP request, or delayed sample queue.
function S.linearStep(yaw, pitch, targetYaw, targetPitch, smooth, deltaTime, strength, deadAngle)
    local dy, dp = wrapAngle(targetYaw - yaw), targetPitch - pitch
    local distance = math.sqrt(dy * dy + dp * dp)
    local remaining = math.max(0, distance - deadAngle)
    if strength <= 0 or remaining <= 0.00000001 then return yaw, pitch end
    local dt = math.clamp(tonumber(deltaTime) or 1 / 60, 0, 0.1)
    local step = smooth <= 0 and remaining or math.rad(1800 / math.max(1, smooth)) * dt * strength / 100
    local fraction = math.min(remaining, step) / distance
    return yaw + dy * fraction, pitch + dp * fraction
end

-- Native crosshair trigger: the same hitbox geometry and weapon controller as firing.
function S.setTriggerState(message,code)
    S.stats.triggerState,S.stats.triggerCode=message,code or "waiting"
    if S.menu.triggerStatus and S.menu.triggerStatus.Text~=message then S.menu.triggerStatus.Text=message end
end

function S.releaseTriggerPulse()
    local owned=S.triggerHolding==true
    S.triggerHolding=false
    if owned and S.rageOriginal and S.rageOriginal.setAutoTrigger then
        pcall(S.rageOriginal.setAutoTrigger,S.rageNativeHolding==true or S.rageHolding==true)
    end
end

function S.stopTrigger()
    S.releaseTriggerPulse()
    S.triggerTarget,S.triggerSince,S.triggerPulseSeq,S.triggerPulseAt=nil,nil,nil,nil
end

function S.prepareTrigger()
    if S.rageReady then return true end
    local now=os.clock()
    if now<(S.triggerRetryAt or 0) then return false end
    S.triggerRetryAt=now+1
    local ok,err=pcall(S.installRage)
    if not ok then S.stats.triggerError=tostring(err); S.setTriggerState("Aguardando componentes da arma · entre na partida","components"); return false end
    S.stats.triggerError=nil
    return true
end

function S.triggerTargetUnderCrosshair(frame)
    local api=S.rageApi
    local profile=workspace:GetAttribute("HitboxRig")=="Vane" and api.hitboxConfig or api.hitboxConfig.Slim
    local nearest,target=math.min(S.trigger.distance,1000),nil
    local candidates,blocked=0,0
    for _,rig in pairs(S.rigs) do
        if aliveRig(rig) and rig.who~=player and isEnemy(rig.who,S.trigger.teamCheck) then
            candidates+=1
            local boxes=api.hitbox.boxes(rig.root.CFrame,rig.character:GetAttribute("Crouching")==true,profile)
            local zone,distance=api.hitbox.raycast(frame.Position,frame.LookVector,nearest,boxes)
            if zone and distance and distance>=0 and distance<nearest then
                local position=frame.Position+frame.LookVector*distance
                if S.rageShotPath(frame.Position,position,rig.character,zone) then
                    nearest=distance; target={who=rig.who,rig=rig,zone=zone,position=position}
                else blocked+=1 end
            end
        end
    end
    S.stats.triggerCandidates,S.stats.triggerBlocked=candidates,blocked
    return target
end

function S.renderTrigger(camera)
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local pause
    if not S.trigger.enabled then pause="Triggerbot desligado"
    elseif S.rage.autoFire then pause="Pausado · Auto Fire da aba Rage"
    elseif not S.windowFocused then pause="Pausado · jogo fora de foco"
    elseif panel.Visible then pause="Pausado · menu aberto"
    elseif UIS:GetFocusedTextBox() then pause="Pausado · digitando"
    elseif not humanoid or humanoid.Health<=0 then pause="Aguardando personagem vivo"
    elseif S.trigger.activation=="Hold" and not S.activationPressed("trigger") then pause="Aguardando botão direito"
    elseif UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then pause="Prioridade · disparo manual" end
    if pause then S.stopTrigger(); S.setTriggerState(pause,"paused"); return end
    if not S.prepareTrigger() then S.stopTrigger(); return end
    local api=S.rageApi
    if not S.rageCanOperate() then S.stopTrigger(); S.setTriggerState("Pausado · compra, espectador ou menu do jogo","paused"); return end
    if api.virtualInput and api.virtualInput.isDown(Enum.UserInputType.MouseButton1) then
        S.stopTrigger(); S.setTriggerState("Prioridade · disparo manual virtual","paused"); return
    end
    if api.nativeAutoFire and api.nativeAutoFire.active() then
        S.stopTrigger(); S.setTriggerState("Pausado · Auto Fire nativo ativo","paused"); return
    end
    local now=os.clock()
    if now>=(S.rigRefresh or 0) then S.refreshRigs(); S.rigRefresh=now+.5 end
    local frame=S.rageOriginal.aimFrame()
    local target=S.triggerTargetUnderCrosshair(frame)
    if not target then
        S.stopTrigger()
        local message=(S.stats.triggerCandidates or 0)==0 and "Aguardando jogadores e hitboxes" or (S.stats.triggerBlocked or 0)>0 and "Alvo bloqueado por obstáculo" or "Aguardando hitbox sob a mira"
        S.setTriggerState(message,"target"); return
    end
    if S.triggerTarget~=target.who then S.stopTrigger(); S.triggerTarget,S.triggerSince=target.who,now end
    local state,weapon=api.weapon.state(),api.weapon.wielded()
    if not weapon or weapon.category=="Ultimate" then S.stopTrigger(); S.setTriggerState("Equipe uma arma de fogo compatível","weapon"); return end
    if S.triggerPulseSeq~=nil then
        local changed=(state.localSeq or 0)>S.triggerPulseSeq
        if changed or now-(S.triggerPulseAt or now)>.3 then
            S.releaseTriggerPulse()
            S.triggerPulseSeq,S.triggerPulseAt=nil,nil
            S.triggerNextAt=now+S.trigger.interval/1000
            if changed then
                S.stats.triggerPredictions=(S.stats.triggerPredictions or 0)+1
                S.setTriggerState("Tiro previsto · "..target.who.Name.." / "..target.zone,"fired")
            else S.setTriggerState("Arma não confirmou o acionamento · verifique bloqueios","blocked") end
        else S.setTriggerState("Acionando · "..target.who.Name.." / "..target.zone,"request") end
        return
    end
    if (now-(S.triggerSince or now))*1000<S.trigger.delay then S.setTriggerState("Aguardando atraso inicial","delay"); return end
    if now<(S.triggerNextAt or 0) then S.setTriggerState("Aguardando intervalo de disparo","interval"); return end
    local match=api.match.get()
    if not api.state.canFire(state,workspace:GetServerTimeNow(),match and match.phase) then
        local equipped=type(api.state.equipped)=="function" and api.state.equipped(state) or nil
        local reason=equipped and equipped.magazine<=0 and "Sem munição · recarregue" or workspace:GetServerTimeNow()<(state.reloadingUntil or 0) and "Recarregando" or "Aguardando prontidão da arma"
        S.setTriggerState(reason,"weapon"); return
    end
    local ok,err=pcall(function()
        if weapon.fireMode=="Auto" then
            S.triggerHolding=true
            S.rageOriginal.setAutoTrigger(true)
        else api.weapon.autoTap() end
    end)
    if not ok then
        S.stopTrigger(); S.stats.triggerError=tostring(err); S.triggerNextAt=now+.5
        S.setTriggerState("Falha no acionamento nativo · veja o diagnóstico","error"); return
    end
    S.triggerPulseSeq,S.triggerPulseAt=state.localSeq or 0,now
    S.stats.triggerRequests=(S.stats.triggerRequests or 0)+1
    S.setTriggerState("Disparo solicitado · "..target.who.Name.." / "..target.zone,"request")
end


S.rageRing=make("Frame",gui,{Name="RageFov",AnchorPoint=Vector2.new(.5,.5),BackgroundTransparency=1,Visible=false,ZIndex=3})
round(S.rageRing,9999)
S.rageRingStroke=make("UIStroke",S.rageRing,{Color=T.rose,Thickness=1,Transparency=.25})
S.rageRay=RaycastParams.new()
S.rageRay.FilterType=Enum.RaycastFilterType.Exclude
S.rageRay.IgnoreWater,S.rageRay.RespectCanCollide=true,true

function S.setRageState(message)
    S.stats.rageState=message
    if S.menu.rageStatus then S.menu.rageStatus.Text=message end
end

function S.rageCanOperate()
    if S.disposed or panel.Visible or not S.windowFocused or UIS:GetFocusedTextBox() then return false end
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health<=0 or player:GetAttribute("TacticalMenuOpen")==true
        or player:GetAttribute("GamepadMenuOpen")==true then return false end
    local api=S.rageApi
    if api and api.spectate.target() then return false end
    local pg=player:FindFirstChild("PlayerGui")
    local buy=pg and pg:FindFirstChild("BuyMenu")
    return not (buy and buy.Enabled)
end

-- Client prediction using the supplied native Penetration and Damage APIs.
function S.setAutowallState(message)
    S.stats.autowallState=message
    if S.menu.autowallStatus then S.menu.autowallStatus.Text=message end
end

function S.autowallApi()
    if S.awApi then return S.awApi end
    if os.clock()<(S.awRetryAt or 0) then return nil,S.stats.autowallError end
    S.awRetryAt=os.clock()+1
    local ok,api=pcall(function()
        local shared=assert(RS:FindFirstChild("Shared"),"Shared ausente")
        local logic=assert(shared:FindFirstChild("Logic"),"Logic ausente")
        local config=assert(shared:FindFirstChild("Config"),"Config ausente")
        local result={penetration=require(assert(logic:FindFirstChild("Penetration"),"Penetration ausente")),
            damage=require(assert(logic:FindFirstChild("Damage"),"Damage ausente")),
            weapons=require(assert(config:FindFirstChild("WeaponConfig"),"WeaponConfig ausente"))}
        assert(type(result.penetration.canPass)=="function" and type(result.penetration.maxThickness)=="function"
            and type(result.damage.compute)=="function" and type(result.weapons.get)=="function","APIs de penetração incompatíveis")
        assert(type(result.penetration.MAX_WALLS)=="number" and result.penetration.MAX_WALLS>=1,"Limite de paredes ausente")
        return result
    end)
    if not ok then S.stats.autowallError=tostring(api); return nil,tostring(api) end
    S.awApi=api; S.stats.autowallError=nil
    return api
end

function S.autowallZone(point)
    local key=type(point)=="table" and (point.key or point.zone or "") or tostring(point or "Body")
    key=key:lower()
    if key:find("head",1,true) then return "Head" end
    if key:find("leg",1,true) or key:find("foot",1,true) then return "Legs" end
    return "Body"
end

function S.autowallBlockInterval(part,origin,direction)
    if not part:IsA("Part") or part.Shape~=Enum.PartType.Block then return nil,nil,"Geometria sem espessura confirmada" end
    local start=part.CFrame:PointToObjectSpace(origin)
    local ray=part.CFrame:VectorToObjectSpace(direction)
    local half=part.Size*.5
    local near,far=-math.huge,math.huge
    for _,axis in ipairs({"X","Y","Z"}) do
        local p,d,h=start[axis],ray[axis],half[axis]
        if math.abs(d)<1e-9 then
            if p < -h or p > h then return nil,nil,"Trajeto fora do sólido" end
        else
            local a,b=(-h-p)/d,(h-p)/d
            if a>b then a,b=b,a end
            near,far=math.max(near,a),math.min(far,b)
            if far<near then return nil,nil,"Trajeto fora do sólido" end
        end
    end
    if near<-.001 or far<=near or far==math.huge then return nil,nil,"Origem ou espessura inválida" end
    return math.max(0,near),far
end

function S.traceAutowall(origin,position,character,zone,definition,budget)
    local function blocked(reason,walls) return {ok=false,reason=reason,walls=walls or 0,zone=zone} end
    local delta=position-origin
    local range=delta.Magnitude
    if range~=range or range<.001 or range>1000 then return blocked("Distância inválida") end
    local direction=delta/range
    local ignored={}
    if workspace.CurrentCamera then ignored[#ignored+1]=workspace.CurrentCamera end
    if character then ignored[#ignored+1]=character end
    if player.Character then ignored[#ignored+1]=player.Character end
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.RespectCanCollide=true
    params.IgnoreWater=false
    local api,weapon,tier,capacity
    local walls,multiplier,spent=0,1,0
    local surfaces={}
    local resistance={Glass=.2,Fabric=1/3,Wood=1/3,WoodPlanks=1/3,Concrete=1,Brick=1}
    local maxWalls=2
    for _=1,3 do
        if budget then
            if budget.rays<=0 then return blocked("Limite de análise deste quadro",walls) end
            budget.rays-=1
        end
        params.FilterDescendantsInstances=ignored
        local hit=workspace:Raycast(origin,delta,params)
        if not hit or hit.Distance>=range-.001 then
            if walls==0 then return {ok=true,walls=0,zone=zone,multiplier=1,reason="Visão direta"} end
            local damage=api.damage.compute(weapon,zone,range,multiplier)
            if type(damage)~="number" or damage~=damage or damage<=0 or damage==math.huge then return blocked("Dano estimado inválido",walls) end
            local minimum=S.rage.awMinDamage or 15
            return {ok=damage>=minimum,walls=walls,zone=zone,damage=damage,multiplier=multiplier,surfaces=surfaces,
                reason=damage>=minimum and "Penetração estimada" or "Dano abaixo do mínimo"}
        end
        if walls>=maxWalls then return blocked("Limite de paredes atingido",walls) end
        if not api then
            local reason
            api,reason=S.autowallApi()
            if not api then return blocked("Componentes: "..tostring(reason)) end
            weapon=definition
            if not weapon and S.rageApi then weapon=S.rageApi.weapon.wielded() end
            local id=type(weapon)=="table" and weapon.id or type(weapon)=="string" and weapon or nil
            if not id and player.Character then id=player.Character:GetAttribute("EquippedWeaponId") end
            if type(weapon)~="table" or not weapon.penetration or not weapon.damage then weapon=id and api.weapons.get(id) end
            if type(weapon)~="table" then return blocked("Equipe uma arma compatível") end
            tier=weapon.penetration
            capacity=api.penetration.maxThickness(tier)/3
            if capacity<=0 or weapon.category=="Ultimate" then return blocked("Arma sem penetração") end
            maxWalls=math.min(2,math.floor(api.penetration.MAX_WALLS))
        end
        if walls>=maxWalls then return blocked("Limite de paredes atingido",walls) end
        local part=hit.Instance
        local enter,exit,reason=S.autowallBlockInterval(part,origin,direction)
        if not enter then return blocked(reason,walls) end
        if math.abs(enter-hit.Distance)>.08 or exit>=range-.001 then return blocked("Saída da parede não confirmada",walls) end
        local thickness=exit-enter
        local material=hit.Material.Name
        local passes,factor=api.penetration.canPass(material,thickness,tier)
        if not passes or type(factor)~="number" or factor~=factor or factor<=0 or not resistance[material] then return blocked("Material ou espessura bloqueia o tiro",walls) end
        -- Conservative cumulative budget; the server traversal implementation is not supplied.
        spent+=thickness*resistance[material]
        if spent>capacity+1e-6 then return blocked("Orçamento de penetração esgotado",walls) end
        multiplier*=math.min(1,factor)
        walls+=1
        surfaces[#surfaces+1]={material=material,thickness=thickness,factor=math.min(1,factor)}
        ignored[#ignored+1]=part
    end
    return blocked("Limite de análise",walls)
end

function S.autowallTarget(origin,position,character,zone)
    local api=S.rageApi
    if not api or not api.hitbox or not character then return position,zone end
    local root=character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
    if not root then return nil,"Personagem sem hitbox confirmada" end
    local delta=position-origin
    if delta.Magnitude<.001 then return nil,"Trajeto curto demais" end
    local profile=workspace:GetAttribute("HitboxRig")=="Vane" and api.hitboxConfig or api.hitboxConfig.Slim
    local boxes=api.hitbox.boxes(root.CFrame,character:GetAttribute("Crouching")==true,profile)
    local actual,distance=api.hitbox.raycast(origin,delta.Unit,delta.Magnitude+.05,boxes)
    if not actual or not distance or distance<=0 or distance>delta.Magnitude+.05 then return nil,"Trajeto sem hitbox confirmada" end
    return origin+delta.Unit*distance,actual
end

function S.rageShotPath(origin,position,character,zone,definition,budget)
    if not S.rage.autowall then return S.rageLineClear(origin,position,character) end
    zone=S.autowallZone(zone)
    local ok,result=pcall(function()
        local target,actual=S.autowallTarget(origin,position,character,zone)
        if not target then return {ok=false,walls=0,reason=actual} end
        return S.traceAutowall(origin,target,character,actual,definition,budget)
    end)
    if not ok then
        S.stats.autowallError=tostring(result)
        S.setAutowallState("Falha na análise · veja o diagnóstico")
        return false
    end
    S.stats.autowallChecks=(S.stats.autowallChecks or 0)+1
    S.stats.autowallWalls,S.stats.autowallDamage,S.stats.autowallReason=result.walls,result.damage,result.reason
    local message=result.ok and (result.walls>0 and string.format("%d parede(s) · %.1f de dano bruto estimado",result.walls,result.damage) or "Visão direta")
        or "Bloqueado · "..tostring(result.reason)
    S.setAutowallState(message)
    return result.ok,result
end

function S.chooseAutowallPoint(camera)
    local center=camera.ViewportSize*.5
    local candidates={}
    for _,rig in pairs(S.rigs) do
        if aliveRig(rig) and isEnemy(rig.who,S.rage.teamCheck)
            and (rig.root.Position-camera.CFrame.Position).Magnitude<=S.rage.distance then
            for _,point in ipairs(rig.points) do
                if S.isHitboxSelected(point.key,"rage") then
                    local position=pointPosition(point)
                    if position and (position-camera.CFrame.Position).Magnitude<=S.rage.distance then
                        local screen,onScreen=camera:WorldToViewportPoint(position)
                        local pixels=(Vector2.new(screen.X,screen.Y)-center).Magnitude
                        if onScreen and screen.Z>0 and pixels<=S.rage.fov then
                            candidates[#candidates+1]={rig=rig,point=point,position=position,pixels=pixels}
                        end
                    end
                end
            end
        end
    end
    table.sort(candidates,function(a,b) return a.pixels<b.pixels end)
    local budget={rays=64}
    for index=1,math.min(48,#candidates) do
        local target=candidates[index]
        local ready,path=S.rageShotPath(camera.CFrame.Position,target.position,target.rig.character,target.point,nil,budget)
        if ready then target.path=path; target.zone=path.zone; return target end
        if budget.rays<=0 then break end
    end
    return nil
end


function S.rageLineClear(origin,position,character)
    local camera=workspace.CurrentCamera
    local ignored={camera,character}
    if player.Character then ignored[#ignored+1]=player.Character end
    S.rageRay.FilterDescendantsInstances=ignored
    local delta=position-origin
    local hit=workspace:Raycast(origin,delta,S.rageRay)
    return not hit or hit.Distance>=delta.Magnitude-.05
end

function S.chooseRagePoint(camera)
    if S.rage.autowall then return S.chooseAutowallPoint(camera) end
    local center=camera.ViewportSize*.5
    local best,nearest=nil,S.rage.fov+.00001
    for _,rig in pairs(S.rigs) do
        if aliveRig(rig) and isEnemy(rig.who,S.rage.teamCheck)
            and (rig.root.Position-camera.CFrame.Position).Magnitude<=S.rage.distance then
            for _,point in ipairs(rig.points) do
                if S.isHitboxSelected(point.key,"rage") then
                    local position=pointPosition(point)
                    if position then
                        local screen,onScreen=camera:WorldToViewportPoint(position)
                        local pixels=(Vector2.new(screen.X,screen.Y)-center).Magnitude
                        if onScreen and screen.Z>0 and pixels<nearest and (position-camera.CFrame.Position).Magnitude<=S.rage.distance
                            and (not S.rage.visibleCheck or S.rageLineClear(camera.CFrame.Position,position,rig.character)) then
                            nearest=pixels
                            best={rig=rig,point=point,position=position}
                        end
                    end
                end
            end
        end
    end
    return best
end

function S.rageCrosshairTarget(frame)
    local api=S.rageApi
    local profile=workspace:GetAttribute("HitboxRig")=="Vane" and api.hitboxConfig or api.hitboxConfig.Slim
    local best,distance=nil,S.rage.distance
    for _,rig in pairs(S.rigs) do
        if aliveRig(rig) and isEnemy(rig.who,S.rage.teamCheck) then
            local boxes=api.hitbox.boxes(rig.root.CFrame,rig.character:GetAttribute("Crouching")==true,profile)
            local zone,range=api.hitbox.raycast(frame.Position,frame.LookVector,S.rage.distance,boxes)
            if zone and range and range<distance then
                local position=frame.Position+frame.LookVector*range
                if S.rageShotPath(frame.Position,position,rig.character,zone) then best={rig=rig,position=position,zone=zone}; distance=range end
            end
        end
    end
    return best
end

function S.releaseRageTrigger()
    local owned=S.rageHolding==true or S.ragePulseSeq~=nil
    S.rageHolding=false
    S.ragePulseSeq,S.ragePulseAt,S.rageFireTarget,S.rageFireSince=nil,nil,nil,nil
    if owned and S.rageOriginal and S.rageOriginal.setAutoTrigger then
        pcall(S.rageOriginal.setAutoTrigger,S.rageNativeHolding==true or S.triggerHolding==true)
    end
end

function S.clearRageContexts()
    if S.rageContexts then table.clear(S.rageContexts) end
end

-- Invert native spread and recoil together for the first projectile; preserve shot state.
function S.inverseSpreadAim(aim,desired,pitch,yaw,horizontal,vertical,seed,index)
    local api=S.rageApi
    local sample=api.shotDirection.compute(aim,pitch,yaw,horizontal,vertical,1,seed,index)[1]
    if not sample or sample.Magnitude<.001 then return nil,"amostra inválida" end
    local localRay=api.env.lookAt(Vector3.zero,aim):VectorToObjectSpace(sample.Unit)
    local radius=math.sqrt(localRay.Y*localRay.Y+localRay.Z*localRay.Z)
    if radius<.000001 or math.abs(desired.Y)>radius+.00000001 then return nil,"limite vertical da trajetória" end
    local angle=math.asin(math.clamp(desired.Y/radius,-1,1))
    local phase=math.atan2(localRay.Y,-localRay.Z)
    local best,bestScore=nil,-math.huge
    for _,rawPitch in ipairs({angle-phase,math.pi-angle-phase}) do
        local candidatePitch=(rawPitch+math.pi)%(2*math.pi)-math.pi
        if math.abs(candidatePitch)<math.pi/2-.00001 then
            local q=math.sin(candidatePitch)*localRay.Y+math.cos(candidatePitch)*localRay.Z
            local candidateYaw=math.atan2(desired.X,desired.Z)-math.atan2(localRay.X,q)
            local cosine=math.cos(candidatePitch)
            local candidate=Vector3.new(-math.sin(candidateYaw)*cosine,math.sin(candidatePitch),-math.cos(candidateYaw)*cosine)
            local actual=api.shotDirection.compute(candidate,pitch,yaw,horizontal,vertical,1,seed,index)[1]
            local score=aim:Dot(candidate)
            if actual and actual:Dot(desired)>1-.00000001 and score>bestScore then best,bestScore=candidate,score end
        end
    end
    return best,if best then nil else "verificação da trajetória falhou"
end

function S.compensateShotSpread(frame,context)
    local api,shot,definition=S.rageApi,context.shot,context.definition
    assert(type(shot)=="table" and type(definition)=="table","dados do tiro ausentes")
    local alt=context.alt and definition.altFire or nil
    local band=alt and "Still" or api.weapon.motionBand()
    local crouching=player.Character and player.Character:GetAttribute("Crouching")==true or false
    local stats=api.spread.statsFor(definition,alt,context.aiming)
    local horizontal,vertical=api.spread.totalError(stats,band,crouching,shot.bloom)
    local pitch,yaw=api.recoil.offset(definition.recoil,shot.stability,context.seed,shot.burstStart)
    for _,value in ipairs({horizontal,vertical,pitch,yaw,context.seed,shot.shotIndex}) do
        assert(type(value)=="number" and value==value and math.abs(value)<math.huge,"parâmetros do tiro inválidos")
    end
    if horizontal==0 and vertical==0 and pitch==0 and yaw==0 then return frame end
    -- Aim for the original sight ray, cancelling the cone and rising spray together.
    local desired=frame.LookVector
    assert(desired and desired.Magnitude>.001,"direção do tiro ausente")
    local direction,reason=S.inverseSpreadAim(frame.LookVector,desired.Unit,pitch,yaw,horizontal,vertical,context.seed,shot.shotIndex)
    assert(direction,reason)
    S.stats.noSpreadShots=(S.stats.noSpreadShots or 0)+1
    S.stats.noSpreadBand=band
    return CFrame.lookAt(frame.Position,frame.Position+direction)
end

function S.rageShotContext(state,shot,alt,definition,aiming)
    if not (S.rage.silent or S.rage.noSpread) or not S.rageCanOperate() or state~=S.rageApi.weapon.state() then return nil end
    local camera=workspace.CurrentCamera
    if not camera then return nil end
    local target
    if S.rage.silent then
        if os.clock()>=(S.rigRefresh or 0) then S.refreshRigs(); S.rigRefresh=os.clock()+.5 end
        target=S.chooseRagePoint(camera)
    end
    if not target and not S.rage.noSpread then return nil end
    return {position=target and target.position,targetCharacter=target and target.rig.character,zone=target and (target.zone or S.autowallZone(target.point)),at=os.clock(),shot=shot,alt=alt==true,
        definition=definition,aiming=aiming==true,seed=state.seed or 0}
end

function S.redirectShotFrame(frame,context)
    local kind=typeof(frame)
    if not context or os.clock()-context.at>.05 or not S.rageCanOperate() or kind~="CFrame" then return frame end
    local base=frame
    if S.rage.silent and context.position and (not S.rage.autowall or S.rageShotPath(frame.Position,context.position,context.targetCharacter,context.zone,context.definition)) then
        local delta=context.position-frame.Position
        if delta.Magnitude>=.001 and delta.Magnitude<math.huge then
            base=CFrame.lookAt(frame.Position,context.position)
            S.stats.silentShots=(S.stats.silentShots or 0)+1
        end
    end
    if S.rage.noSpread then
        local ok,corrected=pcall(S.compensateShotSpread,base,context)
        if ok then S.stats.noSpreadError=nil; return corrected end
        S.stats.noSpreadError=tostring(corrected)
        S.stats.noSpreadFallbacks=(S.stats.noSpreadFallbacks or 0)+1
    end
    return base
end


function S.uninstallRage()
    if S.stopTrigger then S.stopTrigger() end
    S.releaseRageTrigger()
    S.clearRageContexts()
    S.rage.silent,S.rage.noRecoil,S.rage.noSpread,S.rage.autoFire=false,false,false,false
    S.rage.autowall=false; S.awApi=nil; S.setAutowallState("Autowall desligado")
    local failed={}
    for index=#S.rageHooks,1,-1 do
        local record=S.rageHooks[index]
        local ok=pcall(restorefunction,record.target)
        if not ok then failed[#failed+1]=record end
    end
    S.rageHooks=failed
    S.rageReady=false
    if #failed==0 then S.rageApi,S.rageOriginal=nil,nil; return true end
    return false
end

function S.installRage()
    if S.rageReady then return end
    assert(#S.rageHooks==0,"Restauração dos componentes Rage ainda pendente.")
    assert(type(hookfunction)=="function" and type(restorefunction)=="function","APIs de hook/restauração ausentes.")
    local ps=player:FindFirstChild("PlayerScripts")
    local client=ps and ps:FindFirstChild("Client")
    local controllers=client and client:FindFirstChild("Controllers")
    local shared=RS:FindFirstChild("Shared")
    local logic=shared and shared:FindFirstChild("Logic")
    assert(controllers and logic,"Entre na partida para carregar os componentes de arma.")
    local function get(root,name)
        local module=root:FindFirstChild(name)
        assert(module,"Componente ausente: "..name)
        return require(module)
    end
    local api={weapon=get(controllers,"Weapon"),camera=get(controllers,"Camera"),spectate=get(controllers,"Spectate"),
        state=get(logic,"ClientWeaponState"),hitbox=get(logic,"Hitbox"),hitboxConfig=get(logic,"HitboxConfig"),
        match=get(controllers,"MatchStateClient"),spread=get(logic,"Spread"),recoil=get(logic,"Recoil"),
        shotDirection=get(logic,"ShotDirection"),env=get(logic,"Env")}
    for _,pair in ipairs({{api.weapon,"state"},{api.weapon,"wielded"},{api.weapon,"setAutoTrigger"},{api.weapon,"autoTap"},{api.weapon,"motionBand"},
        {api.camera,"aimCFrame"},{api.camera,"addRecoil"},{api.state,"predictShot"},{api.state,"canFire"},
        {api.spectate,"target"},{api.match,"get"},{api.hitbox,"boxes"},{api.hitbox,"raycast"},{api.spread,"statsFor"},{api.spread,"totalError"},{api.recoil,"offset"},
        {api.shotDirection,"compute"},{api.env,"lookAt"}}) do
        assert(type(pair[1][pair[2]])=="function","API de arma incompatível: "..pair[2])
    end
    local virtualModule=controllers:FindFirstChild("VirtualInput")
    local autoModule=controllers:FindFirstChild("AutoFire")
    if virtualModule then local ok,value=pcall(require,virtualModule); if ok and type(value)=="table" and type(value.isDown)=="function" then api.virtualInput=value end end
    if autoModule then local ok,value=pcall(require,autoModule); if ok and type(value)=="table" and type(value.active)=="function" then api.nativeAutoFire=value end end
    local originals={}
    S.rageApi,S.rageOriginal=api,originals
    local function hook(target,replacement)
        local original=hookfunction(target,replacement)
        S.rageHooks[#S.rageHooks+1]={target=target}
        assert(type(original)=="function","O executor não retornou a função original do hook.")
        return original
    end
    local ok,err=pcall(function()
        originals.predict=hook(api.state.predictShot,function(state,...)
            local args=table.pack(...)
            local result=table.pack(originals.predict(state,...))
            local key=coroutine.running() or S.rageMainThread
            local contextOk,context=pcall(S.rageShotContext,state,result[1],args[2],args[3],args[4])
            S.rageContexts[key]=contextOk and context or nil
            if not contextOk then S.setRageState("Seleção Rage: "..tostring(context)) end
            return table.unpack(result,1,result.n)
        end)
        originals.aimFrame=hook(api.camera.aimCFrame,function(...)
            local frame=originals.aimFrame(...)
            local key=coroutine.running() or S.rageMainThread
            local context=S.rageContexts[key]
            S.rageContexts[key]=nil
            local redirectOk,redirected=pcall(S.redirectShotFrame,frame,context)
            return redirectOk and redirected or frame
        end)
        originals.recoil=hook(api.camera.addRecoil,function(...)
            if (S.rage.noRecoil or S.rage.noSpread) and S.rageCanOperate() then S.stats.recoilSuppressed=(S.stats.recoilSuppressed or 0)+1; return end
            return originals.recoil(...)
        end)
        originals.setAutoTrigger=hook(api.weapon.setAutoTrigger,function(holding)
            S.rageNativeHolding=holding==true
            return originals.setAutoTrigger(S.rageNativeHolding or S.rageHolding==true or S.triggerHolding==true)
        end)
    end)
    if not ok then
        local wanted={silent=S.rage.silent,noRecoil=S.rage.noRecoil,noSpread=S.rage.noSpread,autoFire=S.rage.autoFire,autowall=S.rage.autowall}
        S.uninstallRage()
        for key,value in pairs(wanted) do S.rage[key]=value end
        error(err)
    end
    S.rageReady=true
    S.stats.rageLoadError=nil
end

function S.setRageOption(key,value)
    if key=="autowall" then
        S.rage[key]=value==true; S.awRetryAt=0
        S.releaseRageTrigger(); S.stopTrigger(); S.clearRageContexts()
        S.setAutowallState(value and "Pronto · ative Silent aim, Auto Fire ou Triggerbot" or "Autowall desligado")
        if not value then S.awApi=nil; S.stats.autowallError=nil end
        return
    end
    if key=="noSpread" then S.stats.noSpreadError=nil end
    S.rage[key]=value
    if value then
        local ok,err=pcall(S.installRage)
        if not ok then S.stats.rageLoadError=tostring(err); S.setRageState("Rage: "..tostring(err)); S.log(S.stats.rageState); return end
    end
    S.rage[key]=value
    if key=="autoFire" and value and S.stopTrigger then S.stopTrigger() end
    if not value then S.clearRageContexts(); if key=="autoFire" then S.releaseRageTrigger() end end
end

function S.renderRage(camera)
    S.rageRing.Size=UDim2.fromOffset(S.rage.fov*2,S.rage.fov*2)
    S.rageRing.Position=UDim2.fromOffset(camera.ViewportSize.X*.5,camera.ViewportSize.Y*.5)
    S.rageRing.Visible=S.rage.silent and S.rage.showFov and not panel.Visible
    S.rageRingStroke.Color=T.rose
    if not (S.rage.silent or S.rage.noRecoil or S.rage.noSpread or S.rage.autoFire) then S.releaseRageTrigger(); return end
    if not S.rageReady then
        if os.clock()<(S.rageRetryAt or 0) then return end
        S.rageRetryAt=os.clock()+1
        local ok,err=pcall(S.installRage)
        if not ok then S.stats.rageLoadError=tostring(err); S.setRageState(tostring(err)); return end
    end
    if not S.rageCanOperate() then S.releaseRageTrigger(); S.clearRageContexts(); S.setRageState("Rage pausado: menu, foco ou personagem"); return end
    if not S.rage.autoFire then S.releaseRageTrigger(); S.setRageState("Componentes Rage prontos"); return end
    if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then S.releaseRageTrigger(); S.setRageState("Auto Fire pausado: disparo manual"); return end
    local api=S.rageApi
    local frame=S.rageOriginal.aimFrame()
    local target
    if S.rage.silent then target=S.chooseRagePoint(camera) else target=S.rageCrosshairTarget(frame) end
    if target and not S.rageShotPath(frame.Position,target.position,target.rig.character,target.zone or target.point) then target=nil end
    if not target then S.releaseRageTrigger(); S.setRageState("Auto Fire: aguardando alvo"); return end
    local now=os.clock()
    local who=target.rig.who
    if S.rageFireTarget~=who then S.releaseRageTrigger(); S.rageFireTarget,S.rageFireSince=who,now end
    if (now-S.rageFireSince)*1000<S.rage.fireDelay then S.setRageState("Auto Fire: atraso inicial"); return end
    local state,weapon=api.weapon.state(),api.weapon.wielded()
    if not weapon or weapon.category=="Ultimate" then S.releaseRageTrigger(); S.setRageState("Auto Fire: equipe uma arma compatível"); return end
    if S.rageHolding then
        if state.localSeq>(S.ragePulseSeq or state.localSeq) or now-(S.ragePulseAt or now)>.25 then
            S.rageHolding=false
            S.rageOriginal.setAutoTrigger(S.rageNativeHolding==true or S.triggerHolding==true)
            S.rageNextFireAt=now+S.rage.fireInterval/1000
        end
        return
    end
    if now<(S.rageNextFireAt or 0) then return end
    local match=api.match.get()
    if not api.state.canFire(state,workspace:GetServerTimeNow(),match and match.phase) then S.setRageState("Auto Fire: arma aguardando prontidão"); return end
    if weapon.fireMode=="Auto" then
        S.rageHolding,S.ragePulseSeq,S.ragePulseAt=true,state.localSeq,now
        S.rageOriginal.setAutoTrigger(true)
    else
        api.weapon.autoTap()
        S.rageNextFireAt=now+S.rage.fireInterval/1000
    end
    S.stats.autoFireRequests=(S.stats.autoFireRequests or 0)+1
    S.setRageState("Auto Fire solicitado: "..who.Name)
end


function S.renderAim(camera, deltaTime)
    circle.Size = UDim2.fromOffset(S.aim.fov * 2, S.aim.fov * 2)
    circle.Position = UDim2.fromOffset(camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5)
    circleStroke.Color = S.aim.color
    circle.Visible = S.aim.enabled and S.aim.showFov and not panel.Visible
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    S.aimHeld = S.activationPressed("aim")
    local pause
    if not S.aim.enabled then pause = "Mira desligada"
    elseif not S.windowFocused then pause = "Pausada: jogo fora de foco"
    elseif panel.Visible then pause = "Pausada: menu aberto"
    elseif UIS:GetFocusedTextBox() then pause = "Pausada: digitando"
    elseif not humanoid or humanoid.Health <= 0 then pause = "Aguardando personagem vivo"
    elseif S.aim.strength <= 0 then pause = "Assistência sem força"
    elseif S.aim.activation == "Hold" and not S.aimHeld then pause = "Aguardando botão direito" end
    if not pause and S.aim.manualPriority then
        local dt = math.max(tonumber(deltaTime) or 1 / 60, 0.001)
        if UIS:GetMouseDelta().Magnitude / dt > 90 then S.manualUntil = os.clock() + 0.14 end
        if os.clock() < (S.manualUntil or 0) then pause = "Prioridade: movimento manual" end
    end
    if pause then S.stopAim(); S.setAimState(pause); return end
    S.aimTarget = S.chooseAimPoint(camera)
    if not S.aimTarget then S.stopAim(true); S.setAimState("Sem alvo elegível: verifique FOV e tempo visível"); return end
    local delta = S.aimTarget.position - camera.CFrame.Position
    if delta.Magnitude < 0.001 then S.setAimState("Alvo próximo demais da câmera"); return end
    local targetYaw, targetPitch = angles(delta.Unit)
    targetPitch = math.clamp(targetPitch, -math.pi * 0.499, math.pi * 0.499)
    if not S.aimMotion then
        local yaw, pitch = angles(camera.CFrame.LookVector)
        S.aimMotion = {yaw = yaw, pitch = pitch}
    end
    local motion = S.aimMotion
    -- The free zone shrinks with tiny FOV settings; FOV=1 remains usable.
    local freePixels = math.min(S.aim.deadzone, S.aim.fov * 0.25)
    local deadAngle = math.atan(2 * freePixels * math.tan(math.rad(camera.FieldOfView) * 0.5)
        / math.max(1, camera.ViewportSize.Y))
    motion.yaw, motion.pitch = S.linearStep(motion.yaw, motion.pitch, targetYaw, targetPitch,
        S.aim.smooth, deltaTime, S.aim.strength, deadAngle)
    camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.Angles(0, -motion.yaw, 0)
        * CFrame.Angles(motion.pitch, 0, 0)
    S.stats.aimFrames = (S.stats.aimFrames or 0) + 1
    S.stats.aimPoint = S.aimTarget.point.key
    S.setAimState("Assistência: " .. S.aimTarget.rig.who.Name)
end


S.connections[#S.connections + 1] = UIS.WindowFocusReleased:Connect(function()
    S.windowFocused = false
    S.releaseRageTrigger(); S.clearRageContexts()
    S.releaseKeybindHolds()
    S.capturingBind=nil
    S.aimHeld = false
    S.stopAim()
    S.stopTrigger()
end)
S.connections[#S.connections + 1] = UIS.WindowFocused:Connect(function() S.windowFocused = true end)

function S.keylistStatus(group,key)
    local step=S.runtime and S.runtime.steps[group]
    if step and step.lastError then return "Falha" end
    if group=="esp" then return "Ativo" end
    if group=="cosmetics" then return "Local" end
    if panel.Visible or not S.windowFocused or UIS:GetFocusedTextBox() then return "Pausado" end
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health<=0 then return "Sem vida" end
    if group=="bhop" then
        if S.stats.bhopError then return "Falha" end
        local context=S.bhopGuard(S.bhopContext)
        return context and "Ativo" or "Aguardando"
    end
    if group=="rage" then
        if not S.rageReady then return S.stats.rageLoadError and "Falha" or "Carregando" end
        if not S.rageCanOperate() then return "Pausado" end
        if key=="noSpread" and S.stats.noSpreadError then return "Falha" end
        if key=="autoFire" then return S.rageHolding and "Acionando" or "Aguardando" end
        return "Pronto"
    end
    if group=="aim" then
        if S.aim.strength<=0 then return "Sem força" end
        if S.aim.activation=="Hold" and not S.activationPressed("aim") then return "Aguardando" end
        if os.clock()<(S.manualUntil or 0) then return "Pausado" end
        return S.aimTarget and "Com alvo" or "Sem alvo"
    end
    if group=="trigger" then
        if S.rage.autoFire then return "Pausado" end
        if not S.rageReady then return "Preparando" end
        if S.stats.triggerCode=="error" or S.stats.triggerCode=="blocked" then return "Falha" end
        if S.stats.triggerCode=="request" then return "Acionando" end
        if S.trigger.activation=="Hold" and not S.activationPressed("trigger") then return "Aguardando" end
        return S.triggerTarget and "Com alvo" or "Sem alvo"
    end
    return "Ativo"
end

function S.collectKeylist()
    local rows,seen={},{}
    local names={MouseButton1="M1",MouseButton2="M2",MouseButton3="M3",LeftControl="LCtrl",RightControl="RCtrl",LeftShift="LShift",RightShift="RShift",LeftAlt="LAlt",RightAlt="RAlt"}
    local function add(id,caption,group,key)
        local settings=S[group]
        if not settings or settings[key]~=true or seen[id] then return end
        local bind=S.keybinds[id]
        local valid=bind and S.validBindKey(bind.key)
        local always=bind and bind.mode=="Always"
        local mode=always and "Always" or valid and bind.mode or "Manual"
        rows[#rows+1]={id=id,label=caption,key=not always and valid and (names[bind.key] or bind.key) or "—",mode=mode,status=S.keylistStatus(group,key)}
        seen[id]=true
    end
    for _,item in ipairs({{"aim","enabled","Aim Assist"},{"trigger","enabled","Triggerbot"},{"esp","enabled","ESP"},
        {"rage","silent","Silent aim"},{"rage","noRecoil","No Recoil"},{"rage","noSpread","No Spread + Recoil"},{"rage","autoFire","Auto Fire"},{"rage","autowall","Autowall"},{"bhop","enabled","Bunnyhop"}}) do
        add(item[1].."."..item[2],item[3],item[1],item[2])
    end
    if S.active then rows[#rows+1]={id="cosmetics",label="Skins locais",key="—",mode="Manual",status="Local"} end
    return rows
end

-- Compact floating list: one name and one key/mode badge per row.
S.keylistUi={rows={}}
do
    local ui=S.keylistUi
    ui.failureColor=Color3.fromRGB(235,91,102)
    ui.frame=make("Frame",gui,{Name="ActiveKeylist",Position=UDim2.fromOffset(18,170),Size=UDim2.fromOffset(260,50),
        BackgroundColor3=T.bg,BorderSizePixel=0,ZIndex=15,Visible=false})
    round(ui.frame,5); outline(ui.frame)
    ui.header=make("TextButton",ui.frame,{Size=UDim2.new(1,0,0,24),BackgroundColor3=T.header,Text="",BorderSizePixel=0,ZIndex=16,AutoButtonColor=false})
    round(ui.header,5)
    local icon=vectorIcon(ui.header,"key",UDim2.fromOffset(9,6),12,T.rose)
    ui.icon=icon
    icon.root.ZIndex=17
    for _,item in ipairs(icon.root:GetDescendants()) do if item:IsA("GuiObject") then item.ZIndex=17 end end
    ui.title=text(ui.header,"KEYBINDS",UDim2.fromOffset(28,0),UDim2.new(1,-66,1,0),10)
    ui.title.Font=Enum.Font.GothamMedium; ui.title.ZIndex=17
    ui.count=text(ui.header,"0",UDim2.new(1,-30,0,4),UDim2.fromOffset(22,16),9)
    ui.count.BackgroundColor3=T.field; ui.count.BackgroundTransparency=0; round(ui.count,3)
    ui.count.TextXAlignment=Enum.TextXAlignment.Center; ui.count.TextColor3=T.muted; ui.count.ZIndex=17
    local accent=bar(ui.frame,UDim2.fromOffset(8,23),UDim2.new(1,-16,0,1)); accent.ZIndex=17
    accent.BackgroundTransparency=.35
    ui.body=make("ScrollingFrame",ui.frame,{Position=UDim2.fromOffset(8,27),Size=UDim2.new(1,-16,1,-29),BackgroundTransparency=1,
        BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=2,ScrollBarImageColor3=T.rose,ScrollingDirection=Enum.ScrollingDirection.Y,ZIndex=16})
    themed(ui.body,"ScrollBarImageColor3")
    ui.empty=text(ui.body,"Nenhuma função ligada",UDim2.new(),UDim2.new(1,0,0,21),10)
    ui.empty.TextColor3=T.muted; ui.empty.ZIndex=17
    ui.header.InputBegan:Connect(function(input)
        if panel.Visible and input.UserInputType==Enum.UserInputType.MouseButton1 then
            ui.drag={mouse=UIS:GetMouseLocation(),x=ui.frame.Position.X.Offset,y=ui.frame.Position.Y.Offset}
        end
    end)
end

function S.positionKeylist(viewport,height)
    local ui=S.keylistUi
    local width=math.min(260,math.max(160,viewport.X-16))
    local x=math.clamp(S.appearance.keylistX,0,math.max(0,viewport.X-width))
    local y=math.clamp(S.appearance.keylistY,0,math.max(0,viewport.Y-height))
    ui.frame.Position,ui.frame.Size=UDim2.fromOffset(x,y),UDim2.fromOffset(width,height)
end

function S.updateKeylist(camera)
    local ui=S.keylistUi
    if not S.appearance.keylist then ui.frame.Visible=false; ui.drag=nil; return end
    if ui.drag then
        if not panel.Visible or not S.windowFocused or not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then ui.drag=nil
        else
            local delta=UIS:GetMouseLocation()-ui.drag.mouse
            S.appearance.keylistX,S.appearance.keylistY=math.max(0,ui.drag.x+delta.X),math.max(0,ui.drag.y+delta.Y)
        end
    end
    if os.clock()<(ui.nextAt or 0) then return end
    ui.nextAt=os.clock()+.1
    ui.icon.setColor(T.rose)
    local rows=S.collectKeylist()
    ui.frame.Visible=#rows>0 or S.appearance.keylistEmpty or panel.Visible
    local height=math.min(29+math.max(1,math.min(#rows,10))*21,math.max(50,camera.ViewportSize.Y-16))
    S.positionKeylist(camera.ViewportSize,height)
    if ui.count then ui.count.Text=tostring(#rows) end
    ui.body.CanvasSize=UDim2.fromOffset(0,math.max(1,#rows)*21)
    ui.empty.Visible=#rows==0
    for index,data in ipairs(rows) do
        local rowUi=ui.rows[index]
        if not rowUi then
            local frame=make("Frame",ui.body,{Size=UDim2.new(1,-3,0,21),BackgroundTransparency=1,ZIndex=17,Active=true})
            rowUi={frame=frame}
            rowUi.status=make("Frame",frame,{Position=UDim2.fromOffset(2,9),Size=UDim2.fromOffset(4,4),BorderSizePixel=0,ZIndex=18})
            round(rowUi.status,2)
            rowUi.name=text(frame,"",UDim2.fromOffset(15,0),UDim2.new(1,-122,1,0),10)
            rowUi.key=text(frame,"",UDim2.new(1,-102,0,3),UDim2.fromOffset(100,15),9)
            rowUi.key.BackgroundColor3=T.field; rowUi.key.BackgroundTransparency=0; round(rowUi.key,3)
            rowUi.key.TextXAlignment=Enum.TextXAlignment.Center
            for _,label in ipairs({rowUi.name,rowUi.key}) do label.ZIndex=18; label.TextWrapped=false; label.TextTruncate=Enum.TextTruncate.AtEnd end
            S.bindMenuHelp(frame,function() return rowUi.help end)
            ui.rows[index]=rowUi
        end
        local active=data.status=="Pronto" or data.status=="Ativo" or data.status=="Com alvo" or data.status=="Acionando" or data.status=="Local"
        rowUi.frame.Visible=true; rowUi.frame.Position=UDim2.fromOffset(0,(index-1)*21)
        rowUi.name.Text=data.label
        rowUi.key.Text=data.key=="—" and data.mode or "["..data.key.."] · "..data.mode
        rowUi.key.TextColor3=active and T.roseLight or T.muted
        rowUi.status.BackgroundColor3=data.status=="Falha" and (ui.failureColor or T.rose) or active and T.roseLight or T.muted
        rowUi.help=data.label.." · "..rowUi.key.Text.." · "..data.status
    end
    for index=#rows+1,#ui.rows do ui.rows[index].frame.Visible=false end
end



function S.renderLocalFrame(deltaTime)
    if S.disposed then return end
    S.runLocalStep("bhop",S.stepBhop,function(message)
        S.uninstallBhop(); S.stats.bhopError=message
        S.setBhopState("Falha local no movimento · nova tentativa automática")
    end)
    local camera=workspace.CurrentCamera
    S.runLocalStep("menu",function()
        S.tickMenuMotion(deltaTime)
        if S.menu.open then UIS.MouseBehavior=Enum.MouseBehavior.Default; UIS.MouseIconEnabled=true end
        if camera then S.fitMenu(camera.ViewportSize) end
    end)
    if not camera then
        pcall(S.stopAim); pcall(S.stopTrigger); pcall(S.releaseRageTrigger)
        viewport.Visible,overlay.Visible,circle.Visible,S.rageRing.Visible=false,false,false,false
        return
    end
    S.runLocalStep("keylist",S.updateKeylist,nil,camera)
    S.runLocalStep("preview",function()
        if panel.Visible and S.menu.espPreview and S.menu.espPreview.Visible and os.clock()>=(S.menu.previewNextAt or 0) then
            S.menu.previewNextAt=os.clock()+.05
            S.refreshESPPreview()
        end
    end)
    if not S.aim.enabled and not S.esp.enabled and not S.trigger.enabled and not (S.rage.silent or S.rage.noRecoil or S.rage.noSpread or S.rage.autoFire) then
        S.runLocalStep("idle",function()
            S.stopAim(); S.setAimState("Mira desligada")
            S.stopTrigger(); S.setTriggerState("Triggerbot desligado")
            S.releaseRageTrigger(); S.rageRing.Visible=false; S.setRageState("Rage desligado")
            viewport.Visible,overlay.Visible,circle.Visible=false,false,false
        end)
        return
    end
    local now=os.clock()
    S.runLocalStep("rigs",function()
        if now>=(S.rigRefresh or 0) then S.refreshRigs(); S.rigRefresh=now+.5 end
    end)
    S.runLocalStep("ray",function()
        local ignored={camera}
        if player.Character then ignored[#ignored+1]=player.Character end
        rayParams.FilterDescendantsInstances=ignored
    end)
    S.runLocalStep("aim",S.renderAim,function(message)
        S.stopAim(); circle.Visible=false
        S.stats.overlayError=message
        S.setAimState("Falha local na mira · nova tentativa automática")
    end,camera,deltaTime)
    S.runLocalStep("rage",S.renderRage,function(message)
        S.releaseRageTrigger(); S.clearRageContexts(); S.rageRing.Visible=false
        S.setRageState("Falha local · nova tentativa automática: "..message:sub(1,120))
    end,camera)
    S.runLocalStep("trigger",S.renderTrigger,function(message)
        S.stopTrigger(); S.stats.triggerError=message
        S.setTriggerState("Falha local · nova tentativa automática","error")
    end,camera)
    S.runLocalStep("esp",S.renderEsp,function(message)
        viewport.Visible,overlay.Visible=false,false
        S.stats.overlayError=message
    end,camera,now)
end

RunService:BindToRenderStep(S.renderBinding,Enum.RenderPriority.Last.Value,S.renderLocalFrame)



function S.destroyExtras()
    if S.restoreWorldLighting then S.restoreWorldLighting() end
    if S.clearWorldTracers then S.clearWorldTracers() end
    S.releaseKeybindHolds()
    S.capturingBind=nil
    S.menu.help=nil
    table.clear(S.menu.motion)
    S.stopAim()
    S.stopTrigger()
    RunService:UnbindFromRenderStep(S.renderBinding)
    local remove = {}
    for who in pairs(S.rigs) do remove[#remove + 1] = who end
    for _, who in ipairs(remove) do S.removeRig(who) end
end


-- Native movement integration, based on the supplied Movement controller.
S.bhopPatches={}

function S.setBhopState(message)
    S.stats.bhopState=message
    if S.menu.bhopStatus then S.menu.bhopStatus.Text=message end
end

function S.bhopContext()
    if S.disposed or not S.bhop.enabled or S.bhopFault then return nil,"Bunnyhop desligado" end
    if not S.windowFocused or panel.Visible or UIS:GetFocusedTextBox() or S.capturingBind then return nil,"Pausado · menu, foco ou digitação" end
    if player:GetAttribute("TacticalMenuOpen")==true or player:GetAttribute("GamepadMenuOpen")==true then return nil,"Pausado · menu do jogo" end
    local api=S.bhopApi
    if not api then return nil,"Aguardando componentes de movimento" end
    if api.spectate and api.spectate.target() then return nil,"Pausado · espectador" end
    local character=player.Character
    local humanoid=character and character:FindFirstChildOfClass("Humanoid")
    local root=character and character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not root or humanoid.Health<=0 then return nil,"Aguardando personagem vivo" end
    if root.Anchored or humanoid.Sit or humanoid.PlatformStand then return nil,"Pausado · personagem imobilizado" end
    local state=humanoid:GetState().Name
    if state~="Running" and state~="RunningNoPhysics" and state~="Landed" and state~="Jumping" and state~="Freefall" then return nil,"Pausado · "..state end
    if workspace:GetServerTimeNow()<(character:GetAttribute("LevitatedUntil") or 0) then return nil,"Pausado · levitação" end
    local held=api.keybinds.down("Jump") or api.virtual.isDown(Enum.KeyCode.Space)
    if not held then return nil,"Segure a tecla de salto do jogo" end
    local camera=workspace.CurrentCamera
    if not camera then return nil,"Aguardando câmera" end
    return {humanoid=humanoid,root=root,camera=camera,state=state,character=character}
end

function S.bhopDirection(context)
    local look=context.camera.CFrame.LookVector
    local forward=Vector3.new(look.X,0,look.Z)
    if forward.Magnitude<.001 then
        local right=context.camera.CFrame.RightVector
        forward=Vector3.new(right.Z,0,-right.X)
    end
    if forward.Magnitude<.001 then return Vector3.zero end
    forward=forward.Unit
    if S.bhop.mode=="Viewangles" then return forward end
    local keys=S.bhopApi.keybinds
    local w,a,s,d=keys.down("Forward"),keys.down("Left"),keys.down("Back"),keys.down("Right")
    if not (w or a or s or d) and S.bhop.mode=="Ambos" then return forward end
    local x=(d and 1 or 0)-(a and 1 or 0)
    local z=(w and 1 or 0)-(s and 1 or 0)
    local direction=forward*z+Vector3.new(-forward.Z,0,forward.X)*x
    return direction.Magnitude>.001 and direction.Unit or Vector3.zero
end

function S.bhopAirInput(velocity,direction,cap,dt,scale,stance,nativeAcceleration)
    local flat=Vector3.new(velocity.X,0,velocity.Z)
    local speed=flat.Magnitude
    if speed<=1.0714285714285714 or direction.Magnitude<.001 or dt<=0 then return direction,dt end
    local forward=flat/speed
    local dot=math.clamp(forward:Dot(direction),-1,1)
    local cross=forward.X*direction.Z-forward.Z*direction.X
    local angle=math.acos(dot)
    if angle<1e-5 then return Vector3.zero,dt end
    local sign=math.abs(cross)>1e-8 and (cross>0 and 1 or -1) or (S.bhopTurnSign or 1)
    S.bhopTurnSign=sign
    local stanceScale=stance=="crouch" and .35 or stance=="walk" and .6 or 1
    local acceleration=nativeAcceleration or 131.25*(math.max(0,cap)/(24.11*stanceScale))*(scale or 1)
    if acceleration<=0 then return direction,dt end
    local tangent=Vector3.new(-forward.Z,0,forward.X)*sign
    -- Use the native turning arc, shortening its time step to avoid overshooting the view.
    return tangent,math.min(dt,angle*speed/acceleration)
end

function S.bhopMomentumRestricted(context)
    local character=context.character
    if character:GetAttribute("Crouching")==true or character:GetAttribute("Walking")==true then return true end
    local override=character:GetAttribute("SpeedOverride")
    if type(override)=="number" and override>0 then return true end
    for _,key in ipairs({"SlowScale","ConcussScale","VineScale","SpeedScale"}) do
        local value=character:GetAttribute(key)
        if type(value)=="number" and value>0 and value<.999 then return true end
    end
    local tagged=character:GetAttribute("TaggedAt")
    if type(tagged)=="number" then
        local elapsed=workspace:GetServerTimeNow()-tagged
        if elapsed>=0 and elapsed<.75 then return true end
    end
    return false
end

function S.bhopObserveAir(context,velocity)
    if not S.bhopFlight or S.bhopFlight.root~=context.root then S.bhopTurnSign=nil end
    S.bhopFlight={root=context.root,at=os.clock(),speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude,
        restricted=S.bhopMomentumRestricted(context),weapon=context.character:GetAttribute("EquippedWeaponId"),zoom=player:GetAttribute("ZoomHeld")}
end

function S.bhopCarryLanding(context,velocity,result)
    local flight=S.bhopFlight
    if not flight or flight.root~=context.root or os.clock()-flight.at>.15 or flight.restricted
        or not context.humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping)
        or S.bhopMomentumRestricted(context) or flight.weapon~=context.character:GetAttribute("EquippedWeaponId")
        or flight.zoom~=player:GetAttribute("ZoomHeld") then return result end
    local flat=Vector3.new(velocity.X,0,velocity.Z)
    local actual=context.root.AssemblyLinearVelocity
    local speed=math.min(flight.speed,flat.Magnitude,Vector3.new(actual.X,0,actual.Z).Magnitude)
    if speed<=1.0714285714285714 or result.Magnitude>=speed then return result end
    local direction=result.Magnitude>1e-6 and result.Unit or flat.Unit
    S.stats.bhopCarryFrames=(S.stats.bhopCarryFrames or 0)+1
    return direction*speed
end

function S.bhopGuard(callback,...)
    if S.disposed or not S.bhop.enabled or S.bhopFault then return nil end
    local ok,a,b=pcall(callback,...)
    if ok then return a,b end
    S.bhopFault=tostring(a)
    S.stats.bhopError=S.bhopFault
    return nil
end

function S.releaseBhopJump()
    local humanoid=S.bhopJumpOwner
    S.bhopJumpOwner=nil
    if humanoid and humanoid.Parent then
        local held=UIS:IsKeyDown(Enum.KeyCode.Space)
        if S.bhopApi then
            local ok,value=pcall(function() return S.bhopApi.keybinds.down("Jump") or S.bhopApi.virtual.isDown(Enum.KeyCode.Space) end)
            if ok then held=value end
        end
        if not held then humanoid.Jump=false end
    end
end

function S.uninstallBhop()
    S.releaseBhopJump()
    S.bhopFlight,S.bhopTurnSign=nil,nil
    local failed={}
    for index=#S.bhopPatches,1,-1 do
        local record=S.bhopPatches[index]
        if record.owner[record.key]==record.wrapper then
            local ok=pcall(function() record.owner[record.key]=record.original end)
            if not ok then failed[#failed+1]=record end
        end
    end
    S.bhopPatches=failed
    S.bhopReady=false
    if #failed==0 then S.bhopApi=nil; S.bhopFault=nil; return true end
    return false
end

function S.installBhop()
    if S.bhopReady then return end
    assert(#S.bhopPatches==0,"Restauração do bunnyhop ainda pendente.")
    local ps=player:FindFirstChild("PlayerScripts")
    local client=ps and ps:FindFirstChild("Client")
    local controllers=client and client:FindFirstChild("Controllers")
    local shared=RS:FindFirstChild("Shared")
    local logic=shared and shared:FindFirstChild("Logic")
    local agents=logic and logic:FindFirstChild("Agents")
    assert(controllers and logic and agents,"Entre na partida para carregar o movimento.")
    local function get(parent,name)
        return require(assert(parent:FindFirstChild(name),"Componente de movimento ausente: "..name))
    end
    local api={rules=get(logic,"MovementRules"),vane=get(agents,"VaneRules"),keybinds=get(controllers,"Keybinds"),virtual=get(controllers,"VirtualInput"),spectate=get(controllers,"Spectate")}
    for _,pair in ipairs({{api.rules,"rejumpReady"},{api.rules,"grounded"},{api.rules,"airIntegrate"},{api.rules,"integrate"},{api.vane,"drifting"},{api.keybinds,"down"},{api.virtual,"isDown"},{api.spectate,"target"}}) do
        assert(type(pair[1][pair[2]])=="function","API de movimento incompatível: "..pair[2])
    end
    S.bhopApi=api
    local function patch(owner,key,build)
        local original=owner[key]
        local wrapper=build(original)
        owner[key]=wrapper
        S.bhopPatches[#S.bhopPatches+1]={owner=owner,key=key,original=original,wrapper=wrapper}
    end
    local ok,err=pcall(function()
        patch(api.rules,"rejumpReady",function(original)
            return function(landed,released,grounded)
                local context=S.bhopGuard(S.bhopContext)
                return original(landed,context and true or released,grounded)
            end
        end)
        patch(api.vane,"drifting",function(original)
            return function(...)
                if S.bhopGuard(S.bhopContext) then return false end
                return original(...)
            end
        end)
        patch(api.rules,"airIntegrate",function(original)
            return function(velocity,wish,cap,dt,scale,stance,diagonal)
                local context=S.bhopGuard(S.bhopContext)
                if context then
                    local direction,step=S.bhopGuard(function()
                        S.bhopObserveAir(context,velocity)
                        return S.bhopAirInput(velocity,S.bhopDirection(context),cap,dt,scale,stance)
                    end)
                    if direction then return original(velocity,direction,cap,step,scale,stance,false) end
                end
                return original(velocity,wish,cap,dt,scale,stance,diagonal)
            end
        end)
        patch(api.rules,"integrate",function(original)
            return function(velocity,wish,cap,dt,grounded,scale,stance,crouch)
                local context=S.bhopGuard(S.bhopContext)
                local direction=context and S.bhopGuard(S.bhopDirection,context)
                if not direction then return original(velocity,wish,cap,dt,grounded,scale,stance,crouch) end
                if not grounded then
                    local input,step=S.bhopGuard(function()
                        S.bhopObserveAir(context,velocity)
                        return S.bhopAirInput(velocity,direction,cap,dt,scale,stance,20.09*(scale or 1))
                    end)
                    if input then
                        local result=original(velocity,input,cap,step,false,scale,stance,crouch)
                        local speed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
                        if speed>1.0714285714285714 and result.Magnitude>1e-6 then return result.Unit*speed end
                        return result
                    end
                    return original(velocity,wish,cap,dt,false,scale,stance,crouch)
                end
                local result=original(velocity,direction,cap,dt,true,scale,stance,crouch)
                return S.bhopGuard(S.bhopCarryLanding,context,velocity,result) or result
            end
        end)
    end)
    if not ok then S.uninstallBhop(); error(err,0) end
    S.bhopReady=true
    S.stats.bhopError=nil
end

function S.setBhopEnabled(value)
    S.bhop.enabled=value==true
    if not S.bhop.enabled then S.uninstallBhop(); S.setBhopState("Bunnyhop desligado") end
    if S.runtime.steps.bhop then S.runtime.steps.bhop.retryAt=0 end
end

function S.stepBhop()
    if not S.bhop.enabled then
        if S.bhopReady or #S.bhopPatches>0 then assert(S.uninstallBhop(),"Restauração do movimento pendente.") end
        S.setBhopState("Bunnyhop desligado")
        return
    end
    if S.bhopFault then error(S.bhopFault,0) end
    S.installBhop()
    local context,reason=S.bhopContext()
    if not context then S.releaseBhopJump(); S.bhopFlight,S.bhopTurnSign=nil,nil; S.setBhopState(reason); return end
    local humanoid=context.humanoid
    local grounded=S.bhopApi.rules.grounded(context.state,humanoid.FloorMaterial==Enum.Material.Air)
    if grounded and humanoid:GetStateEnabled(Enum.HumanoidStateType.Jumping) then
        humanoid.Jump=true
        S.bhopJumpOwner=humanoid
    end
    local velocity=context.root.AssemblyLinearVelocity
    S.stats.bhopSpeed=Vector3.new(velocity.X,0,velocity.Z).Magnitude
    S.setBhopState(S.bhop.mode.." · "..string.format("%.1f studs/s",S.stats.bhopSpeed).."\n"..(grounded and "No chão · salto solicitado" or "No ar · direção ativa").." · planar suspenso durante o acionamento")
end


-- Local environment and shot presentation; independent of aim/cosmetic hooks.
S.worldHooks,S.worldTracers={},{}
local lighting=game:GetService("Lighting")

function S.setWorldState(message)
    if S.stats.worldState==message then return end
    S.stats.worldState=message
    if S.menu.worldStatus then S.menu.worldStatus.Text=message end
end

function S.restoreWorldLighting()
    if not S.nightOriginal and not S.nightEffect then return true end
    local pending={}
    for property,record in pairs(S.nightOriginal or {}) do
        local ok=pcall(function()
            if lighting[property]==record.last then lighting[property]=record.base end
        end)
        if not ok then pending[property]=record end
    end
    S.nightOriginal=next(pending) and pending or nil
    if S.nightEffect then S.nightEffect:Destroy(); S.nightEffect=nil end
    return S.nightOriginal==nil
end

function S.applyWorldNight()
    local strength=math.clamp(S.world.nightStrength,0,1)
    if not S.world.nightMode or strength<=0 then S.restoreWorldLighting(); return end
    S.nightOriginal=S.nightOriginal or {}
    for _,property in ipairs({"Brightness","Ambient","OutdoorAmbient","ExposureCompensation","ClockTime"}) do
        local current=lighting[property]
        local record=S.nightOriginal[property]
        if not record then record={base=current}; S.nightOriginal[property]=record
        elseif current~=record.last then record.base=current end
    end
    local target={
        Brightness=math.max(0,S.nightOriginal.Brightness.base*(1-.75*strength)),
        Ambient=S.nightOriginal.Ambient.base:Lerp(Color3.new(0,0,0),strength*.8),
        OutdoorAmbient=S.nightOriginal.OutdoorAmbient.base:Lerp(Color3.new(0,0,0),strength*.8),
        ExposureCompensation=math.clamp(S.nightOriginal.ExposureCompensation.base-1.2*strength,-5,5),
        ClockTime=S.world.nightHour%24}
    for property,value in pairs(target) do lighting[property]=value; S.nightOriginal[property].last=lighting[property] end
    if not S.nightEffect or S.nightEffect.Parent~=lighting then
        if S.nightEffect then S.nightEffect:Destroy() end
        S.nightEffect=Instance.new("ColorCorrectionEffect")
        S.nightEffect.Name="CollectionNightColor"
        S.nightEffect.Parent=lighting
    end
    local effect=S.nightEffect
    effect.Enabled=true
    effect.TintColor=Color3.new(1,1,1):Lerp(S.world.nightColor,strength)
    effect.Brightness=-.03*strength; effect.Contrast=.06*strength; effect.Saturation=-.18*strength
end

function S.clearWorldTracers()
    for _,record in ipairs(S.worldTracers) do record.root:Destroy() end
    table.clear(S.worldTracers)
    if S.worldFxFolder then S.worldFxFolder:Destroy(); S.worldFxFolder=nil end
end

function S.worldVector(value)
    local kind=typeof(value)
    if kind~="Vector3" then return false end
    for _,number in ipairs({value.X,value.Y,value.Z}) do
        if number~=number or math.abs(number)>=math.huge then return false end
    end
    return true
end

function S.spawnWorldTracer(origin,endpoint,own)
    if S.disposed or not S.world.tracers or own and not S.world.ownShots or not own and not S.world.otherShots then return false end
    if not S.worldVector(origin) or not S.worldVector(endpoint) then return false end
    local delta=endpoint-origin
    local distance=delta.Magnitude
    if distance<.05 or distance~=distance or distance>=math.huge then return false end
    if distance>S.world.tracerRange then endpoint=origin+delta.Unit*S.world.tracerRange end
    if not S.worldFxFolder or not S.worldFxFolder.Parent then
        S.worldFxFolder=Instance.new("Folder")
        S.worldFxFolder.Name="CollectionWorldFX"
        S.worldFxFolder.Parent=workspace
    end
    while #S.worldTracers>=96 do local oldest=table.remove(S.worldTracers,1); if oldest then oldest.root:Destroy() end end
    local root=Instance.new("Part")
    root.Name="LocalShotTracer"; root.Size=Vector3.new(.02,.02,.02); root.CFrame=CFrame.new(origin)
    root.Anchored,root.CanCollide,root.CanTouch,root.CanQuery,root.CastShadow=true,false,false,false,false
    root.Transparency=1
    local start=Instance.new("Attachment"); start.Name="Start"; start.Parent=root
    local finish=Instance.new("Attachment"); finish.Name="End"; finish.Position=endpoint-origin; finish.Parent=root
    local beam=Instance.new("Beam")
    beam.Attachment0,beam.Attachment1=start,finish
    beam.FaceCamera=true; beam.LightEmission=1; beam.LightInfluence=0; beam.Segments=1
    beam.Width0,beam.Width1=S.world.tracerWidth,S.world.tracerWidth
    beam.Color=ColorSequence.new(own and S.world.ownColor or S.world.otherColor)
    beam.Transparency=NumberSequence.new(.08); beam.Parent=root; root.Parent=S.worldFxFolder
    S.worldTracers[#S.worldTracers+1]={root=root,beam=beam,at=os.clock(),duration=S.world.tracerDuration,fade=0}
    S.stats.worldTracerShots=(S.stats.worldTracerShots or 0)+1
    return true
end

function S.onWorldShot(payload)
    if not S.world.tracers or not S.world.otherShots or type(payload)~="table" then return end
    local shooter=payload.shooter
    if shooter==player then return end
    local kind=typeof(shooter)
    if kind~="Instance" or not shooter:IsA("Player") then return end
    if S.world.tracerTeamCheck and player.Team~=nil and shooter.Team==player.Team then return end
    if not S.worldVector(payload.origin) or type(payload.endPoints)~="table" then return end
    for index,endpoint in ipairs(payload.endPoints) do
        if index>32 then break end
        S.spawnWorldTracer(payload.origin,endpoint,false)
    end
end

function S.uninstallWorldTracers()
    if S.worldShotConnection then S.worldShotConnection:Disconnect(); S.worldShotConnection=nil end
    local failed={}
    for index=#S.worldHooks,1,-1 do
        local record=S.worldHooks[index]
        if not pcall(restorefunction,record.target) then failed[#failed+1]=record end
    end
    S.worldHooks=failed
    S.worldTracerReady=false
    S.clearWorldTracers()
    return #failed==0
end

function S.installWorldTracers()
    if S.worldTracerReady then return end
    assert(#S.worldHooks==0,"Restauração do tracer anterior ainda pendente.")
    local scripts=player:FindFirstChild("PlayerScripts")
    local client=scripts and scripts:FindFirstChild("Client")
    local controllers=client and client:FindFirstChild("Controllers")
    local shared=RS:FindFirstChild("Shared")
    assert(controllers and shared,"Entre na partida para carregar os efeitos de tiro.")
    local tracerModule=controllers:FindFirstChild("TracerFx")
    local spectateModule=controllers:FindFirstChild("Spectate")
    local netModule=shared:FindFirstChild("Net")
    assert(tracerModule and spectateModule and netModule,"Componentes de apresentação de tiros ausentes.")
    assert(type(hookfunction)=="function" and type(restorefunction)=="function","APIs de hook/restauração ausentes.")
    local tracer,spectate,net=require(tracerModule),require(spectateModule),require(netModule)
    assert(type(tracer.firstPerson)=="function" and type(spectate.target)=="function" and type(net.event)=="function","APIs de tracer incompatíveis.")
    local original
    local ok,err=pcall(function()
        original=hookfunction(tracer.firstPerson,function(origin,endpoint,...)
            local result=table.pack(original(origin,endpoint,...))
            if S.world.tracers and S.world.ownShots and not S.disposed then
                local drawOk,drawErr=pcall(function()
                    if not spectate.target() then S.spawnWorldTracer(origin,endpoint,true) end
                end)
                if not drawOk then S.stats.worldTracerError=tostring(drawErr) end
            end
            return table.unpack(result,1,result.n)
        end)
        S.worldHooks[#S.worldHooks+1]={target=tracer.firstPerson}
        assert(type(original)=="function","O executor não retornou a função original do tracer.")
        S.worldShotConnection=net.event("ShotFx").OnClientEvent:Connect(function(payload)
            local shotOk,shotError=pcall(S.onWorldShot,payload)
            if not shotOk then S.stats.worldTracerError=tostring(shotError) end
        end)
    end)
    if not ok then S.uninstallWorldTracers(); error(err) end
    S.worldTracerReady=true; S.stats.worldTracerError=nil
end

function S.setWorldOption(key,value)
    S.world[key]=value
    S.worldLightAt=0; S.worldRetryAt=0
    if key=="nightMode" and not value then S.restoreWorldLighting() end
    if key=="tracers" and not value then S.uninstallWorldTracers() end
end

function S.resetWorld()
    for key,value in pairs(S.defaults.world) do S.world[key]=value end
    S.restoreWorldLighting(); S.uninstallWorldTracers()
    S.worldLightAt=0; S.worldRetryAt=0
    if S.refreshControls then S.refreshControls() end
end

function S.updateWorld()
    if S.disposed then return end
    local now=os.clock()
    if not S.world.nightMode then S.restoreWorldLighting()
    elseif now>=(S.worldLightAt or 0) then
        S.worldLightAt=now+.1
        local ok,err=pcall(S.applyWorldNight)
        S.stats.worldNightError=not ok and tostring(err) or nil
    end
    if S.world.tracers then
        if not S.worldTracerReady and now>=(S.worldRetryAt or 0) then
            S.worldRetryAt=now+1
            local ok,err=pcall(S.installWorldTracers)
            if not ok then S.stats.worldTracerError=tostring(err) end
        end
    elseif S.worldTracerReady or #S.worldHooks>0 or S.worldShotConnection then S.uninstallWorldTracers() end
    for index=#S.worldTracers,1,-1 do
        local record=S.worldTracers[index]
        local elapsed=(now-record.at)/math.max(.05,record.duration)
        if elapsed>=1 or not record.root.Parent then record.root:Destroy(); table.remove(S.worldTracers,index)
        else
            local fade=math.floor(math.clamp((elapsed-.35)/.65,0,1)*30)/30
            if fade~=record.fade then record.beam.Transparency=NumberSequence.new(.08+.92*fade); record.fade=fade end
        end
    end
    local night=S.world.nightMode and (S.stats.worldNightError and "Nightmode: erro" or S.world.nightStrength<=0 and "Nightmode: intensidade zero" or "Nightmode ativo") or "Nightmode desligado"
    local traces=not S.world.tracers and "Tracers desligados" or S.worldTracerReady and ("Tracers: "..#S.worldTracers) or "Tracers: aguardando componentes"
    S.setWorldState(night.." · "..traces)
end


-- Plain JSON profiles; no executable configuration files.
do
    local codec = game:GetService("HttpService")
    local folder = "CollectionVisual/Configs"
    local fs = {read = env.readfile or readfile, write = env.writefile or writefile,
        list = env.listfiles or listfiles, delete = env.delfile or delfile,
        isfile = env.isfile or isfile, isfolder = env.isfolder or isfolder,
        mkdir = env.makefolder or makefolder}
    local persistent = type(fs.read) == "function" and type(fs.write) == "function"
    env.__CollectionVisualProfiles = env.__CollectionVisualProfiles or {}
    local memory = env.__CollectionVisualProfiles
    local limits = {aim = {fov = {1,600}, smooth = {0,100}, strength = {0,100}, deadzone = {0,20},
        distance = {50,5000}, minVisible = {0,1000}, switchDelay = {0,500}, leadMs = {0,150}},
        esp = {distance = {50,5000}, opacity = {0,1}, thickness = {1,4}, fillOpacity = {0,0.5}},
        trigger = {delay = {0,500}, interval = {50,1000}, distance = {50,1000}},
        rage={fov={1,600},distance={50,1000},fireDelay={0,500},fireInterval={50,1000},awMinDamage={1,150}},
        appearance={keylistX={0,16384},keylistY={0,16384}},
        world={nightStrength={0,1},nightHour={0,24},tracerWidth={.01,.2},tracerDuration={.1,3},tracerRange={100,3000}}}
    local options = {aim = {activation = {"Always","Hold"}, priority = {"FOV","Distance","Balanced","Health"}},
        esp = {boxStyle = {"Full","Corner"}, lineOrigin = {"Bottom","Center","Top"}},
        trigger = {activation = {"Always","Hold"}},bhop={mode={"WASD","Viewangles","Ambos"}}}
    local function finite(value) return type(value) == "number" and value == value and math.abs(value) < math.huge end
    local function profileName(value)
        assert(type(value) == "string", "Informe um nome para o perfil.")
        local name = value:match("^%s*(.-)%s*$")
        assert(#name > 0 and #name <= 64, "Use um nome com 1 a 64 caracteres.")
        assert(not name:find('[\\/:*?"<>|%c]') and name ~= "." and name ~= ".."
            and name:sub(-1) ~= ".", "O nome contém caracteres inválidos.")
        local base = (name:match("^[^.]+") or name):upper()
        assert(base ~= "CON" and base ~= "PRN" and base ~= "AUX" and base ~= "NUL"
            and not base:match("^COM[1-9]$") and not base:match("^LPT[1-9]$"), "Escolha outro nome para o perfil.")
        return name
    end
    local function prepareFolder()
        if persistent and type(fs.mkdir) == "function" then
            for _, path in ipairs({"CollectionVisual", folder}) do
                if type(fs.isfolder) ~= "function" or not fs.isfolder(path) then pcall(fs.mkdir, path) end
            end
        end
    end
    local function encodeSettings(group)
        local result = {}
        for key, default in pairs(S.defaults[group]) do
            local value, kind = S[group][key], typeof(default)
            if kind == "Color3" then result[key] = colorHex(value)
            elseif kind == "EnumItem" then result[key] = value.Name
            else result[key] = value end
        end
        return result
    end
    local function applySettings(group, values)
        if type(values) ~= "table" then return end
        for key, default in pairs(S.defaults[group]) do
            local value, kind = values[key], typeof(default)
            if kind == "Color3" and type(value) == "string" and value:match("^#%x%x%x%x%x%x$") then
                S[group][key] = Color3.fromRGB(tonumber(value:sub(2,3),16), tonumber(value:sub(4,5),16), tonumber(value:sub(6,7),16))
            elseif kind == "EnumItem" and type(value) == "string" then
                S[group][key] = S.chamsMaterial(value)
            elseif (group == "aim" or group == "rage") and key == "hitboxes" and type(value) == "table" then
                S[group].hitboxes = S.normalizeHitboxes(value)
            elseif type(default) == "boolean" and type(value) == "boolean" then S[group][key] = value
            elseif type(default) == "number" and finite(value) then
                local range = limits[group][key]
                S[group][key] = range and math.clamp(value, range[1], range[2]) or value
            elseif type(default) == "string" and type(value) == "string" and #value <= 160 then
                local allowed = options[group] and options[group][key]
                if not allowed or table.find(allowed,value) then S[group][key] = value end
            end
        end
    end
    function S.initConfigStorage()
        local ok = pcall(prepareFolder)
        if not ok then persistent = false end
        S.configStorage = persistent and (folder .. "/ (arquivos do executor)") or "Memória desta sessão (API de arquivos ausente)"
        if S.configUi.storage then S.configUi.storage.Text = S.configStorage end
        S.updateConfigSummary()
    end
    function S.listConfigs()
        prepareFolder()
        local result, seen = {}, {}
        local function add(name)
            local ok, valid = pcall(profileName, name)
            if ok and not seen[valid:lower()] then seen[valid:lower()] = true; result[#result + 1] = valid end
        end
        for name in pairs(memory) do add(name) end
        if persistent and type(fs.list) == "function" then
            local ok, files = pcall(fs.list, folder)
            if ok and type(files) == "table" then
                for _, path in ipairs(files) do
                    local name = type(path) == "string" and path:gsub("\\", "/"):match("([^/]+)%.json$")
                    if name then add(name) end
                end
            end
        end
        table.sort(result, function(a,b) return a:lower() < b:lower() end)
        return result
    end
    function S.captureConfig(includeAll)
        local result = {schema = 1, build = S.build, savedAt = os.time(), placeId = game.PlaceId,
            aim = encodeSettings("aim"), esp = encodeSettings("esp"), trigger = encodeSettings("trigger"),rage=encodeSettings("rage"),world=encodeSettings("world"),bhop=encodeSettings("bhop"), appearance = encodeSettings("appearance"), options = table.clone(S.configOptions)}
        if includeAll or S.configOptions.cosmetics then
            result.cosmetics = {active = S.active, skins = clone(S.selections), chromas = clone(S.chromas),
                buddies = clone(S.buddies), wheel = S.wheelCaptured and clone(S.wheel) or nil, card = S.card}
        end
        if includeAll or S.configOptions.menu then
            result.menu = {x = panel.Position.X.Offset, y = panel.Position.Y.Offset, tab = S.menu.activeTab,subtabs=S.captureMenuSubtabs()}
        end
        result.keybinds=S.encodeKeybinds(result)
        return result
    end
    function S.saveConfig(name)
        name = profileName(name)
        local encoded = codec:JSONEncode(S.captureConfig())
        if persistent then
            prepareFolder()
            local path = folder .. "/" .. name .. ".json"
            fs.write(path, encoded)
            assert(fs.read(path) == encoded, "A verificação do arquivo salvo falhou.")
        end
        memory[name] = encoded
        S.currentConfigName = name
        return "Perfil '" .. name .. "' salvo" .. (persistent and " em arquivo." or " nesta sessão.")
    end
    function S.applyConfig(profile, skipCosmetics)
        S.releaseRageTrigger(); S.clearRageContexts()
        S.releaseKeybindHolds()
        assert(type(profile) == "table" and profile.schema == 1, "Formato de perfil incompatível.")
        if not skipCosmetics and type(profile.cosmetics) == "table" then
            if profile.cosmetics.active == true then S.activateCollection(profile.cosmetics)
            elseif S.active then S.restore() end
        end
        S.stopAim()
        S.stopTrigger()
        applySettings("aim", profile.aim)
        if type(profile.aim) == "table" and profile.aim.hitboxes == nil and type(profile.aim.bone) == "string" then
            S.aim.hitboxes = S.normalizeHitboxes({profile.aim.bone})
        end
        applySettings("esp", profile.esp)
        applySettings("trigger", profile.trigger)
        if type(profile.rage)~="table" then for key,value in pairs(S.defaults.rage) do S.rage[key]=value end
        else S.rage.noSpread=false; S.rage.autowall=false; S.rage.awMinDamage=S.defaults.rage.awMinDamage; applySettings("rage",profile.rage) end
        S.awRetryAt=0; S.awApi=nil; S.setAutowallState(S.rage.autowall and "Autowall pronto" or "Autowall desligado")
        S.stats.noSpreadError=nil
        if S.restoreWorldLighting then S.restoreWorldLighting() end
        if S.clearWorldTracers then S.clearWorldTracers() end
        for key,value in pairs(S.defaults.world) do S.world[key]=value end
        applySettings("world",profile.world)
        S.worldLightAt,S.worldRetryAt=0,0
        assert(S.uninstallBhop(),"Restauração do movimento pendente ao carregar perfil.")
        for key,value in pairs(S.defaults.bhop) do S.bhop[key]=value end
        applySettings("bhop",profile.bhop)
        applySettings("appearance", profile.appearance)
        S.applyAccent(S.appearance.accent)
        if type(profile.options) == "table" then
            for key in pairs(S.configOptions) do if type(profile.options[key]) == "boolean" then S.configOptions[key] = profile.options[key] end end
        end
        if type(profile.menu) == "table" then
            S.restoreMenuSubtabs(profile.menu.subtabs)
            if finite(profile.menu.x) and finite(profile.menu.y) then
                panel.Position = UDim2.fromOffset(profile.menu.x, profile.menu.y)
                S.menu.moved, S.menu.viewport = true, nil
                S.fitMenu()
            end
            if S.menu.pages[profile.menu.tab] then S.showTab(profile.menu.tab) end
        end
        for _,group in ipairs({"aim","rage"}) do for _,key in ipairs(S[group].hitboxes or {}) do S.rememberHitboxKey(key) end end
        S.applyKeybinds(profile.keybinds)
        S.refreshControls()
    end
    function S.loadConfig(name)
        name = profileName(name)
        local encoded = persistent and fs.read(folder .. "/" .. name .. ".json") or memory[name]
        assert(type(encoded) == "string" and #encoded <= 131072, "Perfil ausente ou arquivo muito grande.")
        local profile = codec:JSONDecode(encoded)
        S.applyConfig(profile)
        S.currentConfigName = name
        return "Perfil '" .. name .. "' carregado. Reequipe a arma se mudou os cosméticos."
    end
    function S.deleteConfig(name)
        name = profileName(name)
        if persistent then
            assert(type(fs.delete) == "function", "A API de excluir arquivos está ausente.")
            local path = folder .. "/" .. name .. ".json"
            fs.delete(path)
            if type(fs.isfile) == "function" then assert(not fs.isfile(path), "O arquivo continua presente.") end
        else assert(memory[name], "Perfil não encontrado.") end
        memory[name] = nil
        if S.currentConfigName==name then S.currentConfigName=nil end
        return "Perfil '" .. name .. "' excluído."
    end
    function S.resetSettings()
        if S.resetWorld then S.resetWorld() end
        S.stopAim()
        S.stopTrigger()
        S.releaseKeybindHolds()
        S.releaseRageTrigger(); S.clearRageContexts()
        for _, group in ipairs({"aim", "esp", "trigger","rage"}) do for key, value in pairs(S.defaults[group]) do S[group][key] = value end end
        S.awApi=nil; S.awRetryAt=0; S.setAutowallState("Autowall desligado")
        for id,bind in pairs(S.keybinds) do
            local target=S.bindTargets[id]
            if bind.mode=="Always" and target and (target.group=="aim" or target.group=="esp" or target.group=="trigger" or target.group=="rage") then
                bind.mode="Toggle"
            end
        end
        S.applyKeybinds(S.keybinds)
        S.refreshControls()
    end
    function S.updateConfigSummary()
        local ok, names = pcall(S.listConfigs)
        if S.configUi.count then S.configUi.count.Text = ok and (#names .. " configs disponíveis") or "Lista indisponível" end
        if ok and S.renderConfigList then S.renderConfigList(names) end
    end
    function S.configAction(actionName)
        if S.configBusy or S.collectionBusy then S.log("Aguarde a operação atual terminar."); return end
        S.configBusy = true
        local fn = actionName == "save" and S.saveConfig or actionName == "load" and S.loadConfig or S.deleteConfig
        local ok, message = pcall(fn, S.configUi.name.Text)
        S.configBusy = false
        if ok then S.updateConfigSummary() end
        if S.configUi.status then S.configUi.status.Text=ok and message or tostring(message) end
        S.log(ok and message or ("Configuração: " .. tostring(message)))
        return ok,message
    end
end

function S.activateCollection(saved)
    assert(not S.collectionBusy, "Aguarde a ativação atual terminar.")
    S.collectionBusy = true
    local operationOk, operationError = pcall(function()
    assert(not S.disposed, "Esta instância do menu já foi encerrada.")
    assert(S.installed or #S.hooks == 0, "Restaure os hooks pendentes antes de reativar.")
    S.load()
    assert(not S.disposed, "Esta instância do menu já foi encerrada.")
    local skin, buddy = S.realSkin(), S.realBuddy()
    assert(skin.loaded == true, "Aguarde o perfil de skins carregar e tente novamente.")
    if not S.active or saved then
        S.selections, S.chromas = clone(skin.equipped), clone(skin.chromas)
        S.buddies, S.wheel = clone(buddy.equipped), clone(S.api.sprays.DEFAULT_WHEEL)
        S.wheelCaptured, S.card = false, nil
    end
    if saved then
        S.stats.randomPicks, S.stats.randomizedWeapons = {}, 0
        for weapon, id in pairs(type(saved.skins) == "table" and saved.skins or {}) do
            if S.skinSet[id] and S.skinSet[id].weaponId == weapon then S.selections[weapon] = id end
        end
        for id, chroma in pairs(type(saved.chromas) == "table" and saved.chromas or {}) do
            if S.skinSet[id] and type(chroma) == "string" and #chroma <= 128 then S.chromas[id] = chroma end
        end
        S.buddies = {}
        local counts = {}
        for weapon, id in pairs(type(saved.buddies) == "table" and saved.buddies or {}) do
            if S.api.catalog.byWeapon[weapon] and S.buddySet[id] and not S.api.buddyData.EXCLUDED_WEAPONS[weapon]
                and (counts[id] or 0) < S.api.buddyData.MAX_EQUIPS_PER_BUDDY then
                S.buddies[weapon], counts[id] = id, (counts[id] or 0) + 1
            end
        end
        for slot = 1, 4 do
            local id = type(saved.wheel) == "table" and saved.wheel[slot]
            if S.spraySet[id] then S.wheel[slot] = id end
        end
        if S.cardSet[saved.card] then S.card = saved.card end
        S.wheelCaptured = type(saved.wheel) == "table"
    else S.randomizeSkins() end
    if not S.installed then
        local ok, err = pcall(S.install)
        if not ok then S.restore(); S.uninstall(); error(err) end
    end
    S.active = true
    S.revision = S.revision + 1
    S.emit()
    unlock.Text = "Unlock All · Sortear novamente"
    end)
    S.collectionBusy = false
    if not operationOk then error(operationError) end
end

unlock.Activated:Connect(function()
    if S.collectionBusy or S.configBusy then S.log("Aguarde a operação atual terminar."); return end
    unlock.Text = "Preparando..."
    local ok, err = pcall(S.activateCollection)
    if not ok then
        S.restore()
        if not S.active then S.uninstall() end
        S.log("Falha na ativação: " .. tostring(err))
        return
    end
    S.log("Skins não padrão sorteadas para " .. tostring(S.stats.randomizedWeapons or 0) .. " armas. Reequipe a arma.")
end)

restoreButton.Activated:Connect(function()
    if S.collectionBusy or S.configBusy then S.log("Aguarde a operação atual terminar."); return end
    S.restore()
    if not S.installed and #S.hooks > 0 then S.uninstall() end
end)
reportButton.Activated:Connect(function()
    local pointNames = S.getBoneNames()
    local lines = {
        "COLLECTION VISUAL V"..S.build.." - DIAGNOSTICO",
        "PlaceId: " .. tostring(game.PlaceId),
        "Motor da mira: Linear local",
        "Configs: " .. tostring(S.configStorage),
        "Silent aim: "..tostring(S.rage.silent).." | No recoil camera: "..tostring(S.rage.noRecoil).." | No Spread: "..tostring(S.rage.noSpread).." | Auto Fire: "..tostring(S.rage.autoFire),
        "Rage: "..tostring(S.stats.rageState),
        "Triggerbot nativo: "..tostring(S.stats.triggerState).." | erro: "..tostring(S.stats.triggerError),
        "Triggerbot candidatos: "..tostring(S.stats.triggerCandidates or 0).." | obstáculos: "..tostring(S.stats.triggerBlocked or 0),
        "Catálogo hitboxes: "..tostring(S.stats.bodyPointNames or 0).." | armazenamento: "..tostring(S.stats.hitboxStore),
        "World: "..tostring(S.stats.worldState).." | Nightmode: "..tostring(S.world.nightMode).." | Tracers: "..tostring(S.world.tracers),
        "Tracers criados: "..tostring(S.stats.worldTracerShots or 0).." | erro: "..tostring(S.stats.worldTracerError),
        "Nightmode erro: "..tostring(S.stats.worldNightError),
        "Bunnyhop: "..tostring(S.bhop.enabled).." | Direção: "..tostring(S.bhop.mode).." | "..tostring(S.stats.bhopState),
        "Bunnyhop erro: "..tostring(S.stats.bhopError),
        "Autowall: "..tostring(S.rage.autowall).." | Mínimo bruto: "..tostring(S.rage.awMinDamage).." | "..tostring(S.stats.autowallState),
        "Autowall análises: "..tostring(S.stats.autowallChecks or 0).." | erro: "..tostring(S.stats.autowallError),
        "Bunnyhop: quadros com embalo preservado no pouso: "..tostring(S.stats.bhopCarryFrames or 0),
        "Disparos redirecionados: "..tostring(S.stats.silentShots or 0),
        "Auto Fire solicitado: "..tostring(S.stats.autoFireRequests or 0),
        "No Spread - compensações: "..tostring(S.stats.noSpreadShots or 0).." | banda: "..tostring(S.stats.noSpreadBand),
        "No Spread - fallback: "..tostring(S.stats.noSpreadFallbacks or 0).." | último erro: "..tostring(S.stats.noSpreadError),
        "Keybinds: " .. tostring((function() local n=0; for _ in pairs(S.keybinds) do n+=1 end; return n end)()),
        "Triggerbot ativo: " .. tostring(S.trigger.enabled),
        "Triggerbot: " .. tostring(S.stats.triggerState),
        "Triggerbot pedidos: "..tostring(S.stats.triggerRequests or 0).." | previsões: "..tostring(S.stats.triggerPredictions or 0),
        "Mira ativa: " .. tostring(S.aim.enabled),
        "Modo da mira: " .. tostring(S.aim.activation),
        "Menu aberto: " .. tostring(panel.Visible),
        "Mouse: " .. tostring(UIS.MouseBehavior),
        "Smooth: " .. tostring(S.aim.smooth),
        "Forca: " .. tostring(S.aim.strength),
        "FOV em pixels: " .. tostring(S.aim.fov),
        "Prioridade de alvo: " .. tostring(S.aim.priority),
        "Candidatos elegiveis: " .. tostring(S.stats.aimCandidates or 0),
        "Distancia do alvo: " .. tostring(S.stats.aimRange),
        "Antecipacao aplicada (ms): " .. tostring(S.stats.predictionMs or 0),
        "Zona livre: " .. tostring(S.aim.deadzone),
        "Prioridade manual: " .. tostring(S.aim.manualPriority),
        "Fixar alvo: " .. tostring(S.aim.sticky),
        "Estado da mira: " .. tostring(S.stats.aimState),
        "Hitboxes: " .. table.concat(S.aim.hitboxes or {S.aim.bone}, ", "),
        "Ultimo ponto alvo: " .. tostring(S.stats.aimPoint),
        "Atualizacoes de mira: " .. tostring(S.stats.aimFrames or 0),
        "Pontos distintos do corpo: " .. tostring(S.stats.bodyPointNames or 0),
        "Nomes dos pontos: " .. table.concat(pointNames, ", "),
        "ESP ativo: " .. tostring(S.esp.enabled),
        "Alvos ESP na tela: " .. tostring(S.stats.espTargets or 0),
        "Indicadores fora da tela: " .. tostring(S.stats.espArrows or 0),
        "Erro de mira/ESP: " .. tostring(S.stats.overlayError),
        "Chams: Liso / DiamondPlate / Granite em ViewportFrame; oclusao por parte.",
        "Ativo: " .. tostring(S.active),
        "Renderizacoes observadas: " .. S.stats.renderCalls,
        "Modelos criados no ciclo normal: " .. S.stats.swaps,
        "Selecoes de skins: " .. S.stats.selections,
        "Chaveiros aplicados: " .. S.stats.buddyApplications,
        "Armas com skin sorteada: " .. tostring(S.stats.randomizedWeapons or 0),
        "Limpezas de sons/efeitos: " .. S.stats.cleanups,
        "Ultima arma renderizada: " .. tostring(S.stats.lastWeapon),
        "Ultima skin renderizada: " .. tostring(S.stats.lastSkin),
        "Ultimo chaveiro renderizado: " .. tostring(S.stats.lastBuddy),
        "Geometria do chaveiro: " .. tostring(S.stats.buddyGeometry),
        "Textura visible: " .. S.chamsLabel(S.esp.visibleMaterial),
        "Textura occluded: " .. S.chamsLabel(S.esp.occludedMaterial),
        "Aplicacao do chaveiro: " .. tostring(S.stats.buddyPath),
        "Erro do chaveiro: " .. tostring(S.stats.buddyFailure),
        "Reaplicacao automatica: " .. tostring(S.stats.buddyReapplyReason),
        "Handlers de kill: " .. tostring(S.stats.killCallbacks),
        "Resolver de audio local: " .. tostring(S.stats.audioResolver == true),
        "Eliminacoes com apresentacao local: " .. tostring(S.stats.killEvents or 0),
        "Escopo: armas/chaveiros, banner/som locais; cards/sprays no menu. Finisher 3D pendente.",
    }
    local randomWeapons = {}
    for weapon in pairs(S.stats.randomPicks or {}) do randomWeapons[#randomWeapons + 1] = weapon end
    table.sort(randomWeapons)
    for _, weapon in ipairs(randomWeapons) do
        local id = S.stats.randomPicks[weapon]
        local skin = S.skinSet[id]
        lines[#lines + 1] = "Sorteio " .. weapon .. ": " .. (skin and skin.displayName or id)
    end
    for _,line in ipairs(S.runtimeLines()) do lines[#lines+1]=line end
    for _, line in ipairs(S.logs) do lines[#lines + 1] = line end
    for _, source in ipairs(S.killCallbackSources) do lines[#lines + 1] = "Callback de kill: " .. source end
    -- Already collected: KillCelebration, Audio, KillBanner. Only the world-finisher dispatcher is missing.
    if S.loaded and type(decompile) == "function" then
        local targets = {
            {"Client.Controllers.FinisherFx", S.controllers:FindFirstChild("FinisherFx")},
        }
        for _, target in ipairs(targets) do
            lines[#lines + 1] = "\n===== " .. target[1] .. " ====="
            if target[2] then
                local ok, source = pcall(decompile, target[2])
                if ok and type(source) == "string" then
                    if #source <= 150000 then
                        lines[#lines + 1] = source
                    else
                        lines[#lines + 1] = source:sub(1, 80000)
                            .. "\n[PARTE CENTRAL OMITIDA]\n" .. source:sub(-70000)
                    end
                else
                    lines[#lines + 1] = "Erro ao ler: " .. tostring(source)
                end
            else
                lines[#lines + 1] = "Componente ausente."
            end
        end
    end
    local report = table.concat(lines, "\n")
    local copy = setclipboard or toclipboard
    if type(copy) == "function" then
        local ok, err = pcall(copy, report)
        S.log(ok and "Diagnostico copiado." or "Erro ao copiar: " .. tostring(err))
    else
        print(report)
        S.log("Diagnostico impresso no console.")
    end
end)

S.connections[#S.connections + 1] = UIS.InputBegan:Connect(function(input, processed)
    if S.capturingBind then S.handleBindBegan(input,processed); return end
    if input.KeyCode == Enum.KeyCode.Insert then S.setMenuVisible(not S.menu.open)
    else S.handleBindBegan(input,processed) end
end)
S.connections[#S.connections+1]=UIS.InputEnded:Connect(S.handleBindEnded)

function S.localHeartbeat()
    if S.disposed then return end
    S.runLocalStep("catalog",S.flushHitboxCatalog,nil,false)
    S.runLocalStep("world",S.updateWorld,function(message)
        S.stats.worldError=message
        S.setWorldState("Falha local · nova tentativa automática")
    end)
    S.runLocalStep("cosmetic-cleanup",function()
        if not S.loaded or not S.installed then return end
        local now=os.clock()
        for vm,meta in pairs(S.metadata) do
            if not meta.destroyed and meta.lastRender and now-meta.lastRender>.25 then
                local handle=S.currentBuddy(vm)
                if handle then pcall(S.buddyVisibility,handle,true) end
                meta.resetBuddyClock=true
            end
            if meta.previewCreated and not meta.destroyed and not meta.quiet and meta.lastRender and now-meta.lastRender>.25 then
                pcall(S.stopTransient,vm)
                meta.quiet=true
            end
        end
    end)
end

S.connections[#S.connections+1]=RunService.Heartbeat:Connect(S.localHeartbeat)



function S.destroy()
    S.bhop.enabled=false
    if not S.uninstallBhop() then return false end
    S.restore()
    if not S.uninstall() then return false end
    if not S.uninstallRage() then return false end
    if not S.uninstallWorldTracers() then return false end
    S.flushHitboxCatalog(true)
    S.disposed = true
    S.releaseMouse()
    S.destroyExtras()
    for _, connection in ipairs(S.connections) do connection:Disconnect() end
    S.localChanged:Destroy()
    gui:Destroy()
    if env.__CollectionVisual == S then env.__CollectionVisual = nil end
    return true
end

S.initConfigStorage()
S.loadHitboxCatalog()
S.setMenuVisible(true)
S.log("V4.7.0 pronta. Rage > General: Autowall com materiais, espessura e dano bruto mínimo estimado. Bunnyhop 4.6.1 preservado.")


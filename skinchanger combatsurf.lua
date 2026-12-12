-- Prévia local: AWP DragonPrince e Butterfly Rainbow.
-- Execute novamente para reinstalar. O inventário e os itens originais são preservados.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local viewmodels = require(ReplicatedStorage:WaitForChild("Viewmodels"))
local catalog = require(ReplicatedStorage:WaitForChild("BaseItems"))
local cache = require(ReplicatedStorage:WaitForChild("SkinCache"))
local inventory = require(ReplicatedStorage:WaitForChild("ClientInventory"))

assert(not table.isfrozen(viewmodels), "A tabela de viewmodels está congelada.")
assert(catalog.SubItem.AWP_DragonPrince, "AWP_DragonPrince ausente.")
assert(catalog.SubItem.Butterfly_Rainbow, "Butterfly_Rainbow ausente.")
assert(catalog.BaseItems.Butterfly_Knife, "Rig Butterfly_Knife ausente.")

local previous = viewmodels.__CodexCosmeticPreview
local savedSelections, savedStickers = {}, {}
local savedUIState
if previous and previous.GUI and previous.GUI.Root and previous.GUI.Root.Parent then
    local ok, state = pcall(previous.GUI.GetStats)
    if ok then savedUIState = state end
end
if previous and previous.Selections then
    for key, value in pairs(previous.Selections) do savedSelections[key] = table.clone(value) end
    for key, value in pairs(previous.StickerSelections or {}) do savedStickers[key] = table.clone(value) end
else
    savedSelections.AWP = { Base = "AWP", SubType = "AWP_DragonPrince", Pattern = 0, Float = 0 }
    savedSelections.Knife = { Base = "Butterfly_Knife", SubType = "Butterfly_Rainbow", Pattern = 0, Float = 0 }
end
if previous and type(previous.Stop) == "function" then
    previous.Stop()
end

local originalBuild = viewmodels.build
local active = true
local controller = {
    Active = true,
    Builds = 0,
    Selections = savedSelections,
    StickerSelections = savedStickers,
    Errors = {},
    Targets = { AWP = "AWP_DragonPrince", Knife = "Butterfly_Rainbow" },
}
local replacementBuild

local function selectionKey(base)
    local data = catalog.BaseItems[base]
    return data and data.Slot == "Knife" and "Knife" or base
end

local function targetFor(item)
    if type(item) ~= "table" then return nil end
    local selected = controller.Selections[selectionKey(item.Base)]
    if selected then return selected.Base, selected.SubType, selected end
    return nil
end

local function visualCopy(item)
    local base, skin, selection = targetFor(item)
    local stickers = controller.StickerSelections[base or item.Base]
    if not selection and not stickers then return nil end
    local copy = table.clone(item)
    copy.Base = base or item.Base
    if selection then
        copy.SubType = skin
        copy.Name = skin or copy.Base
        local definition = skin and catalog.SubItem[skin] or catalog.BaseItems[copy.Base]
        copy.Rarity = definition.Rarity
        copy.Pattern = definition.HasPatterns == false and 0 or (selection.Pattern or item.Pattern or 0)
        local cap = definition.FloatCap or {0, 1}
        copy.Float = math.clamp(selection.Float or item.Float or cap[1], cap[1], cap[2])
    end
    local positions = {}
    for _, entry in ipairs(item.Stickers or {}) do positions[entry[2]] = entry[1] end
    for position, id in pairs(stickers or {}) do positions[position] = id end
    copy.Stickers = {}
    for position, id in pairs(positions) do table.insert(copy.Stickers, {id, position}) end
    table.sort(copy.Stickers, function(a,b) return a[2] < b[2] end)
    if catalog.BaseItems[copy.Base].Slot == "Knife" then
        copy.StatTrak = false
        copy.Stickers = {}
    end
    return copy
end

local retiredModels = {}
local function cleanRetiredModels()
    for model in pairs(retiredModels) do
        local referenced = false
        for _, entry in pairs(cache.vms) do if entry.Model == model then referenced = true; break end end
        if not model.Parent then
            retiredModels[model] = nil
        elseif not referenced and model.Parent ~= workspace.CurrentCamera then
            model:Destroy()
            retiredModels[model] = nil
        end
    end
end

local function invalidateAffected()
    local count = 0
    for serial, entry in pairs(cache.vms) do
        local item = inventory.Inventory and inventory.Inventory[serial]
        local marked = entry.Model
            and entry.Model:GetAttribute("CodexVisualPreview") == true
        if marked then retiredModels[entry.Model] = true end
        if marked or (item and (targetFor(item) or controller.StickerSelections[item.Base])) then
            entry.toBeReset = true
            count += 1
        end
    end
    task.delay(1, cleanRetiredModels)
    return count
end

replacementBuild = function(item, options)
    options = options or {}
    local ownedView = player.Character and options.character == player.Character
        and (options.parent == nil or options.parent == workspace.CurrentCamera)
    local copy = active and ownedView and visualCopy(item)
    if not copy then return originalBuild(item, options) end
    local ok, result = pcall(originalBuild, copy, options)
    if not ok or not result or not result.Model then
        controller.Errors[#controller.Errors + 1] = tostring(result or "Modelo ausente")
        if #controller.Errors > 8 then table.remove(controller.Errors, 1) end
        return originalBuild(item, options)
    end
    result.Model:SetAttribute("CodexVisualPreview", true)
    result.Model:SetAttribute("CodexVisualSkin", copy.SubType or ("base:" .. copy.Base))
    result.Model:SetAttribute("CodexVisualBase", copy.Base)
    result.Model:SetAttribute("CodexVisualOriginalBase", item.Base)
    local stickerIds = {}
    for _, sticker in ipairs(copy.Stickers or {}) do stickerIds[#stickerIds + 1] = sticker[1] end
    result.Model:SetAttribute("CodexVisualStickerIds", table.concat(stickerIds, "|"))
    controller.Builds += 1
    task.delay(.5, cleanRetiredModels)
    return result
end

local function equippedSlot()
    for _, slot in ipairs({"Primary", "Secondary", "Knife"}) do
        local entry = cache.vms[player:GetAttribute(slot)]
        if entry and entry.isLoaded then return slot end
    end
    return "Primary"
end

local function slotFor(key)
    if key == "Knife" then return "Knife" end
    for _, slot in ipairs({"Primary", "Secondary"}) do
        local item = inventory.Inventory and inventory.Inventory[player:GetAttribute(slot)]
        if item and item.Base == key then return slot end
    end
    return nil
end

local function switchTo(slot)
    local keys = {Primary=Enum.KeyCode.One, Secondary=Enum.KeyCode.Two, Knife=Enum.KeyCode.Three}
    local vim = game:GetService("VirtualInputManager")
    local function key(code)
        vim:SendKeyEvent(true, code, false, game)
        vim:SendKeyEvent(false, code, false, game)
    end
    local focus = game:GetService("UserInputService"):GetFocusedTextBox()
    if focus then focus:ReleaseFocus() end
    key(slot == "Secondary" and keys.Primary or keys.Secondary)
    task.wait(0.18)
    key(keys[slot] or keys.Primary)
end

function controller.RefreshVisuals(slot)
    if not active then return false end
    local char = player.Character
    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end
    task.spawn(function()
        if active then
            local ok, err = pcall(switchTo, slot or equippedSlot())
            if not ok then controller.Errors[#controller.Errors+1] = tostring(err) end
        end
    end)
    return true
end

function controller.ApplySkin(id, options)
    local definition = catalog.SubItem[id]
    assert(definition and definition.Base ~= "Sticker", "Skin de arma inválida")
    local base = definition.Base
    local key = selectionKey(base)
    options = options or {}
    local cap = definition.FloatCap or {0,1}
    controller.Selections[key] = {Base=base, SubType=id,
        Pattern=math.floor(tonumber(options.Pattern) or 0),
        Float=math.clamp(tonumber(options.Float) or cap[1], cap[1], cap[2])}
    controller.Targets[key] = id
    invalidateAffected()
    local slot = slotFor(key)
    if slot then controller.RefreshVisuals(slot) end
    return slot ~= nil
end

function controller.ApplyBase(base)
    local definition = catalog.BaseItems[base]
    assert(definition and (definition.Slot=="Primary" or definition.Slot=="Secondary" or definition.Slot=="Knife"), "Arma inválida")
    local key = selectionKey(base)
    controller.Selections[key] = {Base=base}
    controller.Targets[key] = "base:" .. base
    invalidateAffected()
    local slot = slotFor(key)
    if slot then controller.RefreshVisuals(slot) end
    return slot ~= nil
end

function controller.ApplySticker(id, base, position)
    assert(catalog.SubItem[id] and catalog.SubItem[id].Base == "Sticker", "Adesivo inválido")
    local positions = catalog.skinPositions[base]
    assert(positions and positions[position], "Posição de adesivo inválida")
    controller.StickerSelections[base] = controller.StickerSelections[base] or {}
    controller.StickerSelections[base][position] = id
    invalidateAffected()
    local slot = slotFor(base)
    if slot then controller.RefreshVisuals(slot) end
    return slot ~= nil
end

function controller.ClearStickers(base)
    controller.StickerSelections[base] = nil
    invalidateAffected()
    local slot = slotFor(base)
    if slot then controller.RefreshVisuals(slot) end
end

function controller.Clear(base)
    local key = selectionKey(base)
    controller.Selections[key] = nil
    controller.Targets[key] = nil
    controller.StickerSelections[base] = nil
    invalidateAffected()
    local slot = slotFor(key)
    if slot then controller.RefreshVisuals(slot) end
end

function controller.GetEquippedSlot() return equippedSlot() end

function controller.RestoreAll()
    local slot = equippedSlot()
    controller.Stop()
    task.spawn(function() pcall(switchTo, slot) end)
end

function controller.Stop()
    if not active then
        return
    end
    active = false
    if controller.DestroyGUI then controller.DestroyGUI() end
    if controller.RestoreEffects then
        controller.RestoreEffects()
    end
    controller.Active = false
    if viewmodels.build == replacementBuild then
        viewmodels.build = originalBuild
    end
    if viewmodels.__CodexCosmeticPreview == controller then
        viewmodels.__CodexCosmeticPreview = nil
    end
    invalidateAffected()
    -- A próxima troca de arma recompõe o viewmodel original.
end


-- A apresentação das eliminações usa os eventos nativos recebidos pelo cliente.
local events = ReplicatedStorage:WaitForChild("Client-Events")
local killFX = require(ReplicatedStorage:WaitForChild("KillFX"))
local controls = require(player.PlayerScripts:WaitForChild("Controls"))
local gui = player.PlayerGui:WaitForChild("GameGui")
local crosshair = gui:WaitForChild("CrossHair")
local crosshairFX = require(crosshair:WaitForChild("CrossHairEffects"))
local guiScript = crosshair:WaitForChild("LocalScript")
local worldScript = player.PlayerScripts:WaitForChild("KillEffect")
assert(type(killFX.Dragon) == "function", "Efeito Dragon ausente.")
assert(type(crosshairFX.DragonHead) == "function", "Marcador DragonHead ausente.")

local function nativeConnection(signal, wantedScript)
    local found
    for _, connection in ipairs(getconnections(signal)) do
        local fn = connection.Function
        if type(fn) == "function" then
            local ok, env = pcall(getfenv, fn)
            if ok and env.script == wantedScript then
                assert(not found, "Mais de um callback nativo para " .. wantedScript.Name)
                found = connection
            end
        end
    end
    assert(found and type(found.Function) == "function", "Callback nativo ausente: " .. wantedScript.Name)
    return found
end

local nativeGUI = nativeConnection(events.GetKill.OnClientEvent, guiScript)
local nativeWorld = nativeConnection(events.KillEffect.OnClientEvent, worldScript)
local guiWasEnabled, worldWasEnabled = nativeGUI.Enabled, nativeWorld.Enabled
local originalGUI, originalWorld = nativeGUI.Function, nativeWorld.Function
assert(guiWasEnabled and worldWasEnabled, "Um callback visual nativo já está desativado.")

local contexts = {}
local guiAdapterConnection, worldAdapterConnection
controller.Effects = { Active = false, KillGUI = 0, KillWorld = 0, Previews = 0, SkippedWorld = 0 }

local function positionOf(subject)
    if typeof(subject) ~= "Instance" then
        return nil
    end
    if subject:IsA("Player") then
        subject = subject.Character
    end
    if not subject then
        return nil
    end
    if subject:IsA("Model") then
        local torso = subject:FindFirstChild("Torso")
            or subject:FindFirstChild("UpperTorso")
            or subject:FindFirstChild("HumanoidRootPart")
        return torso and torso.Position
    end
    return subject:IsA("BasePart") and subject.Position or nil
end

local function remember(context, subject)
    if typeof(subject) == "Instance" then
        contexts[subject] = context
        contexts[subject.Name] = context
        if subject:IsA("Player") and subject.Character then
            contexts[subject.Character] = context
            contexts[subject.Character.Name] = context
        end
    end
    task.delay(3, function()
        for key, value in pairs(contexts) do
            if value == context then
                contexts[key] = nil
            end
        end
    end)
end

local function findContext(body)
    local context = contexts[body]
    if not context and typeof(body) == "Instance" then
        context = contexts[body.Name]
    end
    if context and os.clock() - context.Time < 3 then
        return context
    end
    return nil
end

local function effectSubject(subject, position)
    if typeof(subject) == "Instance" and subject:IsA("Player") then subject = subject.Character end
    local copy
    if typeof(subject) == "Instance" and subject:IsA("Model") then
        local old = subject.Archivable
        subject.Archivable = true
        local ok, value = pcall(subject.Clone, subject)
        subject.Archivable = old
        if ok then copy = value end
    end
    copy = copy or Instance.new("Model")
    for _, node in ipairs(copy:GetDescendants()) do
        if node:IsA("LuaSourceContainer") then node:Destroy()
        elseif node:IsA("BasePart") then
            node.Anchored=true; node.CanCollide=false; node.CanTouch=false; node.CanQuery=false
        end
    end
    for _, name in ipairs({"Torso","HumanoidRootPart","Head"}) do
        if not copy:FindFirstChild(name) then
            local part=Instance.new("Part"); part.Name=name; part.Size=Vector3.one
            part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.CanQuery=false
            part.Transparency=1; part.Position=position; part.Parent=copy
        end
    end
    copy.Name="VisualEffectBody"
    copy.Parent=workspace:FindFirstChild("Effects") or workspace
    game:GetService("Debris"):AddItem(copy,20)
    return copy
end

local function showEffect(context, position, preview, body)
    if not active or context.WorldPlayed then return false end
    if controls.kill_Effects ~= "All" and controls.kill_Effects ~= "Me" then return false end
    local name=context.DesiredEffect
    if not name or type(killFX[name])~="function" then return false end
    position=position or context.Position
    if typeof(position)~="Vector3" then return false end
    context.WorldPlayed=true
    local argument
    if name=="Dragon" then argument={Torso={Position=position}}
    else argument=effectSubject(body or context.Subject,position) end
    task.spawn(function()
        local ok,err=pcall(killFX[name],argument)
        if not ok then controller.Errors[#controller.Errors+1]=tostring(err) end
    end)
    if not preview then controller.Effects.KillWorld+=1 end
    return true
end

local function routeKill(victim, other, xp, wings, item, darkWings)
    if not active then return originalGUI(victim,other,xp,wings,item,darkWings) end
    local base,skin,selection=targetFor(item)
    local visualItem=item
    local definition=skin and catalog.SubItem[skin]
    if selection then
        visualItem=table.clone(item); visualItem.Base=base; visualItem.SubType=skin
        visualItem.Name=skin or base
    end
    local subject=victim
    if typeof(victim)=="Instance" and victim:IsA("Player") then subject=victim.Character end
    local context={Time=os.clock(),Override=selection~=nil,
        DesiredEffect=definition and definition.KillEffect,
        Position=positionOf(victim),Subject=subject,WorldPlayed=false}
    remember(context,victim)
    controller.LastKill={OriginalBase=item and item.Base,OriginalSkin=item and item.SubType,
        VisualSkin=skin,Marker=definition and definition.KillGUI,World=context.DesiredEffect,
        PositionAvailable=context.Position~=nil}
    local result=originalGUI(victim,other,xp,wings,visualItem,darkWings)
    if definition and definition.KillGUI then controller.Effects.KillGUI+=1 end
    if context.DesiredEffect then
        task.delay(0.05,function()
            if not showEffect(context) and active and not context.WorldPlayed then
                controller.Effects.SkippedWorld+=1
            end
        end)
    end
    return result
end

local function routeWorld(body, effectName, attacker)
    if not active or attacker ~= player then
        return originalWorld(body, effectName, attacker)
    end
    local function resolve()
        local context = findContext(body)
        if active and context and context.Override then
            if context.DesiredEffect then
                showEffect(context, positionOf(body), false, body)
            end
            -- A skin visual substitui o efeito original somente nesta eliminação.
            return
        end
        return originalWorld(body, effectName, attacker)
    end
    if findContext(body) then
        return resolve()
    end
    -- Os dois eventos podem chegar em ordens diferentes.
    task.delay(0.25, resolve)
end

function controller.RestoreEffects()
    if guiAdapterConnection then
        guiAdapterConnection:Disconnect()
        guiAdapterConnection = nil
    end
    if worldAdapterConnection then
        worldAdapterConnection:Disconnect()
        worldAdapterConnection = nil
    end
    pcall(setconnectionenabled, nativeGUI, guiWasEnabled)
    pcall(setconnectionenabled, nativeWorld, worldWasEnabled)
    table.clear(contexts)
    controller.Effects.Active = false
end

function controller.PreviewEffects(position)
    assert(active, "A prévia está desativada.")
    position = position or workspace.CurrentCamera.CFrame:PointToWorldSpace(Vector3.new(0, 0, -14))
    assert(typeof(position) == "Vector3", "Informe uma posição Vector3.")
    crosshairFX.DragonHead({ Name = "Prévia visual" }, 0)
    showEffect({ Position = position, WorldPlayed = false, DesiredEffect = "Dragon" }, position, true)
    controller.Effects.Previews += 1
    return { Marker = "DragonHead", Effect = "Dragon", Position = tostring(position) }
end

local installed, installError = pcall(function()
    setconnectionenabled(nativeGUI, false)
    setconnectionenabled(nativeWorld, false)
    guiAdapterConnection = events.GetKill.OnClientEvent:Connect(routeKill)
    worldAdapterConnection = events.KillEffect.OnClientEvent:Connect(routeWorld)
end)
if not installed then
    controller.RestoreEffects()
    error(installError)
end
controller.Effects.Active = true

viewmodels.build = replacementBuild
viewmodels.__CodexCosmeticPreview = controller
controller.Invalidated = invalidateAffected()

print("Catálogo visual por arma instalado.")

-- Design refinement adapted from unslop by Damir Sokolovsky (@heydamir), CC BY 4.0.
-- https://heydamir.design/unslop
do
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local originalMouseBehavior,originalMouseIcon=UIS.MouseBehavior,UIS.MouseIconEnabled
local C={bg=Color3.fromRGB(24,24,25),deep=Color3.fromRGB(19,19,20),raised=Color3.fromRGB(33,33,35),
    hover=Color3.fromRGB(41,41,43),selected=Color3.fromRGB(47,46,43),line=Color3.fromRGB(53,53,55),
    text=Color3.fromRGB(237,237,237),secondary=Color3.fromRGB(176,176,181),muted=Color3.fromRGB(145,145,151),
    accent=Color3.fromRGB(204,174,111),red=Color3.fromRGB(231,156,151)}
local F={body=Enum.Font.BuilderSans,medium=Enum.Font.BuilderSansMedium,mono=Enum.Font.Code}
local connections={}
local function track(c) connections[#connections+1]=c;return c end
local function make(class,props,parent)
    local node=Instance.new(class)
    for k,v in pairs(props or {}) do node[k]=v end
    node.Parent=parent
    return node
end
local function round(node,r) make("UICorner",{CornerRadius=UDim.new(0,r or 8)},node) end
local function border(node,color)
    return make("UIStroke",{Color=color or C.line,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},node)
end
local function text(parent,value,x,y,w,h,size,color,font)
    return make("TextLabel",{BackgroundTransparency=1,Text=value,Position=UDim2.fromOffset(x,y),
        Size=UDim2.fromOffset(w,h),Font=font or F.body,TextSize=size or 15,TextColor3=color or C.text,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,
        TextTruncate=Enum.TextTruncate.AtEnd},parent)
end
local function line(parent,x,y,w,h,color)
    return make("Frame",{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=color or C.line,BorderSizePixel=0},parent)
end
local function tint(node,props)
    TweenService:Create(node,TweenInfo.new(.14,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props):Play()
end
local function button(parent,value,x,y,w,h,kind)
    local primary=kind=="primary"
    local quiet=kind=="quiet"
    local fill=primary and C.accent or C.raised
    local b=make("TextButton",{Text=value,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=fill,BackgroundTransparency=quiet and 1 or 0,TextColor3=primary and C.deep or C.text,
        Font=F.medium,TextSize=15,BorderSizePixel=0,AutoButtonColor=false},parent)
    round(b,8);b:SetAttribute("RestFill",fill);b:SetAttribute("RestTransparency",quiet and 1 or 0)
    local focus=border(b,C.accent);focus.Enabled=false
    b.MouseEnter:Connect(function()
        if not b.Active then return end
        if primary then tint(b,{BackgroundColor3=C.accent:Lerp(C.text,.08)})
        elseif quiet then tint(b,{TextColor3=C.text,BackgroundTransparency=0,BackgroundColor3=C.hover})
        else tint(b,{BackgroundColor3=C.hover,BackgroundTransparency=0}) end
    end)
    b.MouseLeave:Connect(function()
        if primary then tint(b,{BackgroundColor3=C.accent})
        elseif quiet then tint(b,{TextColor3=C.secondary,BackgroundTransparency=1})
        else tint(b,{BackgroundColor3=b:GetAttribute("RestFill") or fill,
            BackgroundTransparency=b:GetAttribute("RestTransparency") or 0}) end
    end)
    b.SelectionGained:Connect(function()focus.Enabled=true end)
    b.SelectionLost:Connect(function()focus.Enabled=false end)
    return b
end
local function input(parent,hint,x,y,w,h)
    local b=make("TextBox",{Text="",PlaceholderText=hint,ClearTextOnFocus=false,
        Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=C.raised,
        TextColor3=C.text,PlaceholderColor3=C.muted,Font=F.body,TextSize=15,
        TextXAlignment=Enum.TextXAlignment.Left,BorderSizePixel=0},parent)
    round(b,8);local s=border(b)
    make("UIPadding",{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)},b)
    b.Focused:Connect(function()s.Color=C.accent end)
    b.FocusLost:Connect(function()s.Color=C.line end)
    return b
end
local function chevron(parent)
    local a=line(parent,0,0,7,2,C.muted);a.AnchorPoint=Vector2.new(.5,.5);a.Position=UDim2.new(1,-20,.5,0);a.Rotation=45
    local b=line(parent,0,0,7,2,C.muted);b.AnchorPoint=Vector2.new(.5,.5);b.Position=UDim2.new(1,-15,.5,0);b.Rotation=-45
end
local function filterButton(parent,value,x,y,w)
    local b=button(parent,"",x,y,w,36)
    local label=text(b,value,12,0,w-42,36,14,C.secondary)
    chevron(b);b.ZIndex=8
    return b,label
end
local function friendly(base)
    local aliases={Butterfly_Knife="Butterfly",Classic_Knife="Classic",Combat_Knife="Combat Knife",
        Skeleton_Knife="Skeleton",Claw_Knife="Claw",BLADE_UNKOWN="Blade Unknown",
        Double_Barrel_Shotgun="Double Barrel",M9_Bayonet="M9 Bayonet"}
    return aliases[base] or base:gsub("_"," ")
end
local function rarityName(r)
    local ok,v=pcall(catalog.getRarityName,r or 0)
    return ok and type(v)=="string" and v or "Especial"
end
local function luminance(c)
    local function f(v)return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
    return .2126*f(c.R)+.7152*f(c.G)+.0722*f(c.B)
end
local function rarityInk(r)
    local ok,v=pcall(catalog.getRarityColor,r or 0)
    if not ok or typeof(v)~="Color3" then return C.secondary end
    local bg=luminance(C.bg)
    for step=0,10 do
        local value=v:Lerp(C.text,step/10)
        if (luminance(value)+.05)/(bg+.05)>=4.5 then return value end
    end
    return C.text
end
local function titleFor(id,base,kind)
    if kind=="base" then return friendly(base).." original" end
    local aliases={Butterfly_Knife="Butterfly",Classic_Knife="Classic",Combat_Knife="Combat_Knife",
        Claw_Knife="Claw_Knife",Skeleton_Knife="Skeleton_Knife"}
    local prefix=(aliases[base] or base).."_"
    local name=id:sub(1,#prefix)==prefix and id:sub(#prefix+1) or id
    name=name:gsub("_"," "):gsub("(%l)(%u)","%1 %2")
    return name
end
local all,byId,familyCounts={}, {}, {}
local skinCount,weaponCount,stickerCount,baseCount=0,0,0,0
local function sectionFor(base)
    if base=="Sticker" then return "Adesivos" end
    local b=catalog.BaseItems[base]
    return b and b.Slot=="Knife" and "Facas" or "Armas"
end
for id,d in pairs(catalog.SubItem) do
    local kind=d.Base=="Sticker" and "sticker" or "skin"
    local r={id=id,base=d.Base,kind=kind,definition=d,rarity=d.Rarity or 0,
        name=titleFor(id,d.Base,kind),section=sectionFor(d.Base)}
    all[#all+1]=r;byId[id]=r;skinCount+=1
    familyCounts[d.Base]=(familyCounts[d.Base] or 0)+1
    if kind=="sticker" then stickerCount+=1 else weaponCount+=1 end
end
for base,d in pairs(catalog.BaseItems) do
    if d.Slot=="Primary" or d.Slot=="Secondary" or d.Slot=="Knife" then
        local r={id="base:"..base,base=base,kind="base",definition=d,rarity=d.Rarity or 0,
            name=titleFor(base,base,"base"),section=sectionFor(base)}
        all[#all+1]=r;byId[r.id]=r;baseCount+=1
    end
end

local old=player.PlayerGui:FindFirstChild("LocalSkinsCatalog")
if old then old:Destroy() end
local root=make("ScreenGui",{Name="LocalSkinsCatalog",ResetOnSpawn=false,IgnoreGuiInset=true,
    DisplayOrder=90,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},player.PlayerGui)
root:SetAttribute("DesignVersion","Workbench")
local main=make("Frame",{Name="Main",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
    Size=UDim2.fromOffset(1248,824),BackgroundColor3=C.bg,BorderSizePixel=0,Visible=true},root)
round(main,14);border(main)
local scale=make("UIScale",{},main)
local function resize()
    local vp=workspace.CurrentCamera.ViewportSize
    scale.Scale=math.min(1,(vp.X-32)/1248,(vp.Y-32)/824)
end
resize();track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize))
track(root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
text(main,"Skins",24,12,160,40,24,C.text,F.medium)
local breadcrumb=text(main,"Coleção de armas",248,12,760,40,14,C.secondary)
local keycap=text(main,"F6",1092,18,36,28,13,C.secondary,F.mono)
keycap.TextXAlignment=Enum.TextXAlignment.Center;keycap.BackgroundTransparency=0;keycap.BackgroundColor3=C.raised;round(keycap,5)
local hide=button(main,"",1152,16,32,32,"quiet");hide.Name="Hide"
line(hide,10,16,12,2,C.secondary)
local close=button(main,"",1192,16,32,32,"quiet");close.Name="Close";close.Modal=true
local ca=line(close,10,15,13,2,C.secondary);ca.Rotation=45
local cb=line(close,10,15,13,2,C.secondary);cb.Rotation=-45
line(main,24,64,1200,1)
line(main,232,128,1,648)
line(main,720,128,1,648)
line(main,24,784,1200,1)
local footer=text(main,"Alterações locais · inventário preservado",24,788,760,24,13,C.muted)
local total=text(main,weaponCount.." skins de armas · "..stickerCount.." adesivos",864,788,360,24,13,C.muted,F.mono)
total.TextXAlignment=Enum.TextXAlignment.Right

local side=make("Frame",{Name="Families",Position=UDim2.fromOffset(24,128),Size=UDim2.fromOffset(208,648),
    BackgroundTransparency=1},main)
local sideTitle=text(side,"Famílias",0,0,184,24,14,C.secondary,F.medium)
local familyList=make("ScrollingFrame",{Name="FamilyList",Position=UDim2.fromOffset(0,36),Size=UDim2.fromOffset(200,552),
    BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=C.line,
    CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},side)
make("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},familyList)
make("UIPadding",{PaddingRight=UDim.new(0,8),PaddingBottom=UDim.new(0,8)},familyList)
local restore=button(side,"Restaurar tudo",0,604,184,36,"quiet");restore.Name="RestoreAll";restore.TextColor3=C.secondary

local browser=make("Frame",{Name="Browser",Position=UDim2.fromOffset(248,128),Size=UDim2.fromOffset(456,648),
    BackgroundTransparency=1},main)
local pageTitle=text(browser,"AWP",0,0,456,32,26,C.text,F.medium)
local resultLabel=text(browser,"",0,36,456,20,14,C.secondary)
local search=input(browser,"Buscar skins",0,68,456,40);search.Name="Search"
local rarityButton,rarityLabel=filterButton(browser,"Todas as raridades",0,120,220);rarityButton.Name="RarityFilter"
local collectionButton,collectionLabel=filterButton(browser,"Todas as coleções",232,120,224);collectionButton.Name="CollectionFilter"
local list=make("ScrollingFrame",{Name="SkinList",Position=UDim2.fromOffset(0,168),Size=UDim2.fromOffset(456,480),
    BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=C.line,
    CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},browser)
make("UIListLayout",{Padding=UDim.new(0,4),SortOrder=Enum.SortOrder.LayoutOrder},list)
make("UIPadding",{PaddingRight=UDim.new(0,8),PaddingBottom=UDim.new(0,8)},list)

local detail=make("Frame",{Name="Detail",Position=UDim2.fromOffset(736,128),Size=UDim2.fromOffset(488,648),
    BackgroundTransparency=1},main)
local detailFamily=text(detail,"AWP",0,0,488,20,14,C.secondary)
local title=text(detail,"Selecione uma skin",0,24,488,48,26,C.text,F.medium);title.Name="SkinTitle"
title.TextWrapped=true;title.TextTruncate=Enum.TextTruncate.AtEnd
local viewport=make("ViewportFrame",{Name="Preview",Position=UDim2.fromOffset(0,84),Size=UDim2.fromOffset(488,224),
    BackgroundColor3=C.deep,BorderSizePixel=0,Active=true,Ambient=Color3.fromRGB(171,171,171),
    LightColor=Color3.fromRGB(255,248,232),LightDirection=Vector3.new(-.5,-1,-.7)},detail)
round(viewport,8)
local camera=make("Camera",{FieldOfView=38},viewport);viewport.CurrentCamera=camera
local previewCaption=text(detail,"Arraste para girar · role para aproximar",12,280,464,20,13,C.muted)
previewCaption.ZIndex=3
local descriptionBox=make("ScrollingFrame",{Name="Description",Position=UDim2.fromOffset(0,320),Size=UDim2.fromOffset(488,36),
    BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y},detail)
local description=text(descriptionBox,"",0,0,480,20,14,C.secondary)
description.Size=UDim2.new(1,-8,0,0);description.AutomaticSize=Enum.AutomaticSize.Y;description.TextWrapped=true;description.TextTruncate=Enum.TextTruncate.None
local patternLabel=text(detail,"Padrão",0,368,228,20,14,C.secondary)
local floatLabel=text(detail,"Desgaste",244,368,244,20,14,C.secondary)
local patternBox=input(detail,"0",0,396,228,36);patternBox.Name="Pattern"
local floatBox=input(detail,"0",244,396,244,36);floatBox.Name="Wear"
local rangeLabel=text(detail,"",332,368,156,20,13,C.muted,F.mono);rangeLabel.TextXAlignment=Enum.TextXAlignment.Right
local stickerTarget,stickerTargetLabel=filterButton(detail,"AWP",0,396,228);stickerTarget.Name="StickerTarget"
local stickerPosition,stickerPositionLabel=filterButton(detail,"Posição 1",244,396,244);stickerPosition.Name="StickerPosition"
stickerTarget.Visible=false;stickerPosition.Visible=false
local featureValues={}
for i,name in ipairs({"Estado","Cores","Ao eliminar","Marcador"}) do
    text(detail,name,0,448+(i-1)*24,128,24,14,C.secondary)
    featureValues[i]=text(detail,"",144,448+(i-1)*24,344,24,14,C.text)
    featureValues[i].Name="Feature_"..i
    line(detail,0,471+(i-1)*24,488,1,Color3.fromRGB(40,40,42))
end
local support=text(detail,"",0,552,488,20,13,C.muted);support.Name="Support"
local message=text(detail,"",0,576,488,20,14,C.secondary);message.Name="StatusMessage"
local applyButton=button(detail,"Aplicar skin",0,604,292,44,"primary");applyButton.Name="Apply"
local originalButton=button(detail,"Restaurar original",304,604,184,44,"quiet");originalButton.Name="Original";originalButton.TextColor3=C.secondary

local section,family="Armas","AWP"
local collectionFilter,rarityFilter=nil,nil
local selected,filtered,rowRefs=nil,{},{}
local groupCount=0
local stickerBase,stickerSlot="AWP",1
local popup,previewWorld,previewCenter,previewDistance
local yaw,pitch,zoom=.72,.16,1
local previewGeneration=0
local orbiting,lastOrbit=false,nil
local setSection,renderList,renderFamilies,selectRecord,updateStatus,drawPreview
local function setVisible(value)
    main.Visible=value
    if not value then UIS.MouseBehavior=originalMouseBehavior;UIS.MouseIconEnabled=originalMouseIcon end
end
local function closePopup() if popup then popup:Destroy();popup=nil end end
hide.Activated:Connect(function()closePopup();setVisible(false)end)
close.Activated:Connect(function()closePopup();setVisible(false)end)
restore.Activated:Connect(function()controller.RestoreAll()end)
local function messageSet(value,err)
    message.Text=value;message.TextColor3=err and C.red or C.secondary
end
local function dropdown(anchor,entries,onSelect)
    closePopup()
    popup=make("ScrollingFrame",{Name="Options",Position=UDim2.new(0,0,1,8),
        Size=UDim2.new(1,0,0,math.min(296,#entries*36+16)),BackgroundColor3=C.raised,BorderSizePixel=0,
        ScrollBarThickness=3,ScrollBarImageColor3=C.muted,CanvasSize=UDim2.new(),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ZIndex=60},anchor)
    round(popup,8);border(popup)
    make("UIListLayout",{Padding=UDim.new(0,2)},popup)
    make("UIPadding",{PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,4),PaddingRight=UDim.new(0,4)},popup)
    for _,entry in ipairs(entries) do
        local b=make("TextButton",{Text="  "..entry.label,Size=UDim2.new(1,-4,0,34),BackgroundTransparency=1,
            TextColor3=C.text,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,
            Font=F.body,TextSize=14,ZIndex=61},popup)
        b.Activated:Connect(function()closePopup();onSelect(entry.value)end)
    end
end
local function configured(r)
    if r.kind=="sticker" then
        for _,positions in pairs(controller.StickerSelections) do for _,id in pairs(positions) do if id==r.id then return true end end end
        return false
    end
    local s=controller.Selections[selectionKey(r.base)]
    return s and (s.SubType or ("base:"..s.Base))==r.id
end
local function inCache(r)
    local cached
    for _,entry in pairs(cache.vms) do
        local m=entry.Model
        if m then
            local match=m:GetAttribute("CodexVisualSkin")==r.id
            if r.kind=="sticker" then
                local ids="|"..(m:GetAttribute("CodexVisualStickerIds") or "").."|"
                match=ids:find("|"..r.id.."|",1,true)~=nil
            end
            if match then if entry.isLoaded then return true,true,entry end;cached=cached or entry end
        end
    end
    return cached~=nil,false,cached
end
local function appliedRecords()
    local rows={}
    for _,s in pairs(controller.Selections) do
        local r=byId[s.SubType or ("base:"..s.Base)]
        if r then rows[#rows+1]=r end
    end
    for base,positions in pairs(controller.StickerSelections) do
        for position,id in pairs(positions) do
            if byId[id] then
                local r=table.clone(byId[id]);r.targetBase=base;r.targetPosition=position
                r.rowId=id.."@"..base..":"..position;rows[#rows+1]=r
            end
        end
    end
    return rows
end
local function sourceRecords()
    local rows={}
    local source=section=="Em uso" and appliedRecords() or all
    for _,r in ipairs(source) do
        local match=section=="Em uso" or r.section==section
        if family and section~="Adesivos" then
            if section=="Em uso" then
                match=match and (family=="__skins" and r.kind~="sticker" or family=="__stickers" and r.kind=="sticker")
            else match=match and r.base==family end
        end
        if match then rows[#rows+1]=r end
    end
    return rows
end
local function moveCamera()
    if not previewCenter or not previewDistance then return end
    local d=previewDistance*zoom
    local vector=Vector3.new(math.sin(yaw)*math.cos(pitch),math.sin(pitch),math.cos(yaw)*math.cos(pitch))
    camera.CFrame=CFrame.lookAt(previewCenter+vector*d,previewCenter)
end
local function bounds(world)
    local lo,hi
    for _,part in ipairs(world:GetDescendants()) do
        if part:IsA("BasePart") and part.Transparency<.98 then
            local half=part.Size*.5
            for _,x in ipairs({-1,1}) do for _,y in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
                local p=part.CFrame:PointToWorldSpace(Vector3.new(half.X*x,half.Y*y,half.Z*z))
                lo=lo and Vector3.new(math.min(lo.X,p.X),math.min(lo.Y,p.Y),math.min(lo.Z,p.Z)) or p
                hi=hi and Vector3.new(math.max(hi.X,p.X),math.max(hi.Y,p.Y),math.max(hi.Z,p.Z)) or p
            end end end
        end
    end
    return lo and (lo+hi)*.5 or Vector3.zero,lo and (hi-lo) or Vector3.new(4,4,4)
end
drawPreview=function()
    previewGeneration+=1
    local generation=previewGeneration
    if previewWorld then previewWorld:Destroy();previewWorld=nil end
    previewCenter=nil
    local r=selected;if not r then return end
    local item={Base=r.base,SubType=r.kind~="base" and r.id or nil,Pattern=tonumber(patternBox.Text) or 0,
        Float=tonumber((floatBox.Text:gsub(",","."))) or 0,Stickers={},StatTrak=false}
    task.defer(function()
        local ok,model,second=pcall(catalog.getModel,item,true,false,false,true)
        if not active or generation~=previewGeneration or not root.Parent then
            if ok and typeof(model)=="Instance" then model:Destroy()end
            if ok and typeof(second)=="Instance" then second:Destroy()end
            return
        end
        local fallback=false
        if not ok or typeof(model)~="Instance" then
            local success,value=pcall(function()return r.definition.Model:Clone()end)
            model=success and value or nil;second=nil;fallback=true
        end
        if not model then previewCaption.Text="Modelo sem prévia disponível";return end
        local world=make("WorldModel",{Name="SelectedSkin"},viewport);model.Parent=world
        if typeof(second)=="Instance" then second.Parent=world end
        for _,v in ipairs(world:GetDescendants()) do
            if v:IsA("BasePart")then v.Anchored=true;v.CanCollide=false;v.CanTouch=false end
            if v:IsA("LuaSourceContainer")then v:Destroy()end
        end
        previewWorld=world
        local center,size=bounds(world)
        previewCenter=center;previewDistance=math.max(2,size.Magnitude*.5/math.tan(math.rad(19))*.9)
        yaw=.72;pitch=.16;zoom=1;moveCamera()
        previewCaption.Text=fallback and "Modelo base · personalização ao aplicar" or "Arraste para girar · role para aproximar"
    end)
end
viewport.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 then orbiting=true;lastOrbit=input.Position end
end)
viewport.InputChanged:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseWheel then zoom=math.clamp(zoom*math.exp(-input.Position.Z*.12),.55,2.4);moveCamera()end
end)

local function groupFor(r)
    local prefix=not family and (section=="Armas" or section=="Facas" or section=="Em uso") and (friendly(r.base).." / ") or ""
    return prefix..(r.kind=="base" and "Modelo base" or rarityName(r.rarity))
end
renderList=function()
    filtered={};rowRefs={};groupCount=0
    for _,v in ipairs(list:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end
    local term=search.Text:lower()
    for _,r in ipairs(sourceRecords())do
        local corpus=(r.id.." "..r.name.." "..r.base.." "..tostring(r.definition.Collection or "")):lower()
        local col=r.definition.Collection or "Sem coleção"
        if (term=="" or corpus:find(term,1,true)) and (not rarityFilter or rarityName(r.rarity)==rarityFilter)
            and (not collectionFilter or col==collectionFilter)then filtered[#filtered+1]=r end
    end
    table.sort(filtered,function(a,b)
        local fa=not family and friendly(a.base) or ""
        local fb=not family and friendly(b.base) or ""
        if fa~=fb then return fa<fb end
        local ga,gb=groupFor(a),groupFor(b)
        if ga~=gb then
            if a.kind=="base" then return b.kind~="base" end
            if b.kind=="base" then return false end
            local ra=a.rarity>12 and a.rarity~=100 and 99 or a.rarity
            local rb=b.rarity>12 and b.rarity~=100 and 99 or b.rarity
            if ra~=rb then return ra>rb end
            return ga<gb
        end
        return (a.rowId or a.id)<(b.rowId or b.id)
    end)
    local group,order=nil,0
    for _,r in ipairs(filtered)do
        local name=groupFor(r)
        if name~=group then
            group=name;groupCount+=1;order+=1
            local header=make("TextLabel",{Name="GroupHeader",Text=name,Size=UDim2.new(1,0,0,32),
                BackgroundTransparency=1,TextColor3=C.secondary,Font=F.medium,TextSize=13,
                TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=order},list)
        end
        order+=1
        local row=button(list,"",0,0,448,52)
        row.Name="SkinRow";row.Size=UDim2.new(1,0,0,52);row.LayoutOrder=order
        row:SetAttribute("SkinId",r.id)
        row.BackgroundTransparency=1;row:SetAttribute("RestTransparency",1)
        local nameText=text(row,r.name,12,4,292,24,16,C.text,F.medium)
        local sub=text(row,rarityName(r.rarity),12,28,292,18,13,rarityInk(r.rarity))
        if r.kind=="base"then sub.Text="Modelo base";sub.TextColor3=C.muted end
        if r.targetBase then sub.Text=friendly(r.targetBase).." · posição "..r.targetPosition;sub.TextColor3=C.secondary end
        local found,loaded=inCache(r)
        local state=found and loaded and "Em uso" or (configured(r) and "Preparada" or "")
        local status=text(row,state,312,15,124,22,13,loaded and C.accent or C.muted)
        status.TextXAlignment=Enum.TextXAlignment.Right
        local selectedNow=selected and (selected.rowId or selected.id)==(r.rowId or r.id)
        if selectedNow then row.BackgroundTransparency=0;row.BackgroundColor3=C.selected;row:SetAttribute("RestFill",C.selected);row:SetAttribute("RestTransparency",0)end
        row.Activated:Connect(function()selectRecord(r)end)
        rowRefs[r.rowId or r.id]={node=row,record=r,status=status}
    end
    list.CanvasPosition=Vector2.zero
    local bases,variants=0,0
    for _,r in ipairs(filtered)do if r.kind=="base"then bases+=1 else variants+=1 end end
    if search.Text~="" or rarityFilter or collectionFilter then
        resultLabel.Text=#filtered.." resultados · "..groupCount.." grupos"
    elseif section=="Em uso"then resultLabel.Text=#filtered.." seleções nesta sessão"
    elseif section=="Adesivos"then resultLabel.Text=variants.." adesivos"
    else resultLabel.Text=variants.." skins · "..bases..(bases==1 and " modelo base" or " modelos base")end
    if #filtered==0 then
        selected=nil
        title.Text="Nenhum item selecionado";description.Text="";support.Text="";messageSet("Ajuste os filtros ou escolha uma família")
        for _,v in ipairs(featureValues)do v.Text=""end
        if previewWorld then previewWorld:Destroy();previewWorld=nil end
        previewCenter=nil;previewCaption.Text="Escolha uma skin para ver o modelo"
        applyButton.Active=false;applyButton.TextTransparency=.5;originalButton.Active=false;originalButton.TextTransparency=.5
        local empty=make("TextLabel",{Text=section=="Em uso" and "Nenhuma aparência configurada" or "Nenhum resultado com estes filtros",
            Size=UDim2.new(1,0,0,96),BackgroundTransparency=1,Font=F.body,TextSize=15,TextColor3=C.secondary},list)
    else
        local valid=false
        for _,r in ipairs(filtered)do if selected and (selected.rowId or selected.id)==(r.rowId or r.id)then valid=true;break end end
        if not valid then
            local nextRecord=filtered[1]
            for _,r in ipairs(filtered)do if configured(r)then nextRecord=r;break end end
            selectRecord(nextRecord)
        end
    end
end

local function setRowFill(row,on)
    row.BackgroundTransparency=on and 0 or 1
    row:SetAttribute("RestTransparency",row.BackgroundTransparency)
    row.BackgroundColor3=on and C.selected or C.raised
    row:SetAttribute("RestFill",on and C.selected or C.raised)
end
selectRecord=function(r)
    closePopup();selected=r
    if not r then return end
    applyButton.Active=true;applyButton.TextTransparency=0;originalButton.Active=true;originalButton.TextTransparency=0
    title.Text=r.name
    detailFamily.Text=friendly(r.base).." / "..(r.kind=="base" and "Modelo base" or rarityName(r.rarity))
    description.Text=tostring(r.definition.Description or "")
    local s=controller.Selections[selectionKey(r.base)]
    local cap=r.definition.FloatCap or {0,1}
    local exact=s and (s.SubType or ("base:"..s.Base))==r.id
    patternBox.Text=r.definition.HasPatterns==true and tostring(exact and s.Pattern or 0) or "Fixo"
    patternBox.TextEditable=r.definition.HasPatterns==true
    floatBox.Text=string.format("%.3f",exact and s.Float or cap[1])
    floatBox.TextEditable=cap[1]~=cap[2]
    patternBox.TextColor3=patternBox.TextEditable and C.text or C.muted
    floatBox.TextColor3=floatBox.TextEditable and C.text or C.muted
    rangeLabel.Text=string.format("%.2f–%.2f",cap[1],cap[2])
    local sticker=r.kind=="sticker"
    patternBox.Visible=not sticker;floatBox.Visible=not sticker;rangeLabel.Visible=not sticker
    stickerTarget.Visible=sticker;stickerPosition.Visible=sticker
    patternLabel.Text=sticker and "Arma" or "Padrão"
    floatLabel.Text=sticker and "Posição" or "Desgaste"
    if r.targetBase then stickerBase=r.targetBase;stickerSlot=r.targetPosition end
    stickerTargetLabel.Text=friendly(stickerBase);stickerPositionLabel.Text="Posição "..stickerSlot
    applyButton.Text=sticker and "Aplicar adesivo" or (r.kind=="base" and "Usar modelo" or "Aplicar skin")
    originalButton.Text=sticker and "Limpar adesivos" or "Restaurar original"
    for _,row in pairs(rowRefs)do setRowFill(row.node,(row.record.rowId or row.record.id)==(r.rowId or r.id))end
    drawPreview();updateStatus()
end
updateStatus=function()
    if not root.Parent then return end
    local effects=controller.Effects
    footer.Text=section=="Em uso" and ("Efeitos acionados: "..effects.KillWorld.." · marcadores: "..effects.KillGUI.." · inventário preservado")
        or "Alterações locais · inventário preservado"
    if not selected then return end
    local r=selected;local md=r.definition
    local found,loaded,entry=inCache(r)
    featureValues[1].Text=found and (loaded and "Em uso" or "Montada") or (configured(r) and "Preparada" or "Prévia")
    featureValues[1].TextColor3=loaded and C.accent or C.text
    local rgb=type(md.RainbowParts)=="table" and #md.RainbowParts or 0
    featureValues[2].Text=md.FullRainbow and "RGB no modelo inteiro" or (rgb>0 and ("RGB em "..rgb.." peças") or "Materiais da skin")
    featureValues[3].Text=md.KillEffect or "Padrão da arma"
    featureValues[4].Text=md.KillGUI or "Padrão da arma"
    local anims,sounds=0,0
    if entry then
        for _,v in pairs(entry)do if typeof(v)=="Instance" and v:IsA("AnimationTrack")then anims+=1 end end
        local gun=entry.Model:FindFirstChild("Gun")
        local folder=gun and gun:FindFirstChild("Sounds")
        if folder then for _,v in ipairs(folder:GetDescendants())do if v:IsA("Sound")then sounds+=1 end end end
    end
    support.Text=entry and (anims.." animações · "..sounds.." sons · contador original") or "Animações e sons da família da arma"
    if loaded then messageSet(r.kind=="sticker" and "Adesivo confirmado na arma ativa" or "Aparência confirmada na arma ativa")
    elseif found then messageSet("Modelo montado; será exibido ao equipar")
    elseif configured(r) then messageSet("Preparada para "..friendly(r.targetBase or r.base))
    else messageSet("Selecione Aplicar para usar esta aparência")end
    local liveIds={}
    for _,entry in pairs(cache.vms)do
        if entry.Model and entry.isLoaded then
            local id=entry.Model:GetAttribute("CodexVisualSkin")
            if id then liveIds[id]=true end
            for sticker in (entry.Model:GetAttribute("CodexVisualStickerIds")or""):gmatch("[^|]+")do liveIds[sticker]=true end
        end
    end
    for _,row in pairs(rowRefs)do
        local live=liveIds[row.record.id]
        row.status.Text=live and "Em uso" or (configured(row.record) and "Preparada" or "")
        row.status.TextColor3=live and C.accent or C.muted
    end
end

local function navHeader(value,order)
    local h=make("TextLabel",{Name="FamilyGroup",Text=value,Size=UDim2.new(1,0,0,28),
        BackgroundTransparency=1,Font=F.medium,TextSize=13,TextColor3=C.muted,
        TextXAlignment=Enum.TextXAlignment.Left,LayoutOrder=order},familyList)
end
local function navRow(labelValue,value,count,order)
    local b=button(familyList,"",0,0,192,36)
    b.Name=value and ("Family_"..value) or "Family_All"
    b.Size=UDim2.new(1,0,0,36);b.LayoutOrder=order;b.BackgroundTransparency=family==value and 0 or 1;b:SetAttribute("RestTransparency",b.BackgroundTransparency)
    b.BackgroundColor3=family==value and C.selected or C.raised;b:SetAttribute("RestFill",b.BackgroundColor3)
    text(b,labelValue,12,0,132,36,14,family==value and C.text or C.secondary)
    if count then
        local n=text(b,tostring(count),144,0,36,36,13,C.muted,F.mono);n.TextXAlignment=Enum.TextXAlignment.Right
    end
    if family==value then line(b,0,8,2,20,C.accent)end
    b.Activated:Connect(function()
        closePopup();family=value;collectionFilter=nil;rarityFilter=nil;search.Text=""
        rarityLabel.Text="Todas as raridades";collectionLabel.Text="Todas as coleções"
        pageTitle.Text=value and value~="__skins" and value~="__stickers" and friendly(value) or section
        breadcrumb.Text=section.." / "..(value=="__skins" and "Aparências" or value=="__stickers" and "Adesivos" or value and friendly(value) or "Tudo")
        renderFamilies();renderList()
    end)
end
renderFamilies=function()
    for _,v in ipairs(familyList:GetChildren())do if v:IsA("GuiObject")then v:Destroy()end end
    local order=1
    sideTitle.Text=section=="Adesivos" and "Coleções" or (section=="Em uso" and "Aplicação" or "Famílias")
    if section=="Adesivos"then
        navRow("Todos os adesivos",nil,stickerCount,order)
        local counts={}
        for _,r in ipairs(all)do if r.section=="Adesivos"then local col=r.definition.Collection or "Sem coleção";counts[col]=(counts[col] or 0)+1 end end
        local keys={}for key in pairs(counts)do keys[#keys+1]=key end table.sort(keys)
        for _,key in ipairs(keys)do
            order+=1
            local b=button(familyList,"",0,0,192,36);b.Size=UDim2.new(1,0,0,36);b.LayoutOrder=order
            b.BackgroundTransparency=collectionFilter==key and 0 or 1;b:SetAttribute("RestTransparency",b.BackgroundTransparency)
            text(b,key,12,0,132,36,14,C.secondary)
            local count=text(b,tostring(counts[key]),144,0,36,36,13,C.muted,F.mono);count.TextXAlignment=Enum.TextXAlignment.Right
            b.Activated:Connect(function()collectionFilter=key;collectionLabel.Text=key;renderFamilies();renderList()end)
        end
        return
    end
    if section=="Em uso"then
        navRow("Tudo",nil,#appliedRecords(),order)
        order+=1;navRow("Aparências","__skins",nil,order)
        order+=1;navRow("Adesivos","__stickers",nil,order)
        return
    end
    navRow(section=="Facas" and "Todas as facas" or "Todas as armas",nil,nil,order)
    local slots=section=="Facas" and {"Knife"} or {"Primary","Secondary"}
    for _,slot in ipairs(slots)do
        order+=1;navHeader(slot=="Primary" and "Principais" or slot=="Secondary" and "Secundárias" or "Modelos de faca",order)
        local bases={}
        for base,d in pairs(catalog.BaseItems)do if d.Slot==slot then bases[#bases+1]=base end end
        local priority={AWP=1,["AK-47"]=2,Shotgun=3,Glock=1,Deagle=2,Butterfly_Knife=1,Karambit=2,M9_Bayonet=3}
        table.sort(bases,function(a,b)local pa,pb=priority[a]or 99,priority[b]or 99 if pa~=pb then return pa<pb end return friendly(a)<friendly(b)end)
        for _,base in ipairs(bases)do order+=1;navRow(friendly(base),base,familyCounts[base] or 0,order)end
    end
end
local sectionButtons={}
setSection=function(value,base)
    closePopup();section=value;family=base;rarityFilter=nil;collectionFilter=nil;search.Text=""
    rarityLabel.Text="Todas as raridades";collectionLabel.Text="Todas as coleções"
    pageTitle.Text=base and friendly(base) or section
    breadcrumb.Text=section.." / "..(base and friendly(base) or "Tudo")
    for name,item in pairs(sectionButtons)do
        item.label.TextColor3=name==value and C.text or C.secondary
        item.bar.Visible=name==value
    end
    renderFamilies();renderList()
end
for i,value in ipairs({"Armas","Facas","Adesivos","Em uso"})do
    local b=button(main,"",248+(i-1)*120,80,108,32,"quiet");b.Name="Tab_"..value
    local t=text(b,value,0,0,108,32,16,C.secondary,F.medium)
    local mark=line(b,0,38,108,2,C.accent);mark.Visible=value=="Armas"
    sectionButtons[value]={button=b,label=t,bar=mark}
    b.Activated:Connect(function()setSection(value,nil)end)
end
rarityButton.Activated:Connect(function()
    local entries={{label="Todas as raridades",value=false}};local seen={}
    for _,r in ipairs(sourceRecords())do local name=rarityName(r.rarity)if not seen[name]then seen[name]=true;entries[#entries+1]={label=name,value=name}end end
    table.sort(entries,function(a,b)if a.value==false then return b.value~=false elseif b.value==false then return false end return a.label<b.label end)
    dropdown(rarityButton,entries,function(value)rarityFilter=value or nil;rarityLabel.Text=value or "Todas as raridades";renderList()end)
end)
collectionButton.Activated:Connect(function()
    local entries={{label="Todas as coleções",value=false}};local seen={}
    for _,r in ipairs(sourceRecords())do local name=r.definition.Collection or "Sem coleção"if not seen[name]then seen[name]=true;entries[#entries+1]={label=name,value=name}end end
    table.sort(entries,function(a,b)if a.value==false then return b.value~=false elseif b.value==false then return false end return a.label<b.label end)
    dropdown(collectionButton,entries,function(value)collectionFilter=value or nil;collectionLabel.Text=value or "Todas as coleções";renderFamilies();renderList()end)
end)
stickerTarget.Activated:Connect(function()
    local entries={}
    for base in pairs(catalog.skinPositions)do if catalog.BaseItems[base]then entries[#entries+1]={label=friendly(base),value=base}end end
    table.sort(entries,function(a,b)return a.label<b.label end)
    dropdown(stickerTarget,entries,function(value)stickerBase=value;stickerSlot=1;stickerTargetLabel.Text=friendly(value);stickerPositionLabel.Text="Posição 1"end)
end)
stickerPosition.Activated:Connect(function()
    local entries={}for i=1,#(catalog.skinPositions[stickerBase]or{})do entries[#entries+1]={label="Posição "..i,value=i}end
    dropdown(stickerPosition,entries,function(value)stickerSlot=value;stickerPositionLabel.Text="Posição "..value end)
end)
local searchGeneration=0
search:GetPropertyChangedSignal("Text"):Connect(function()
    searchGeneration+=1;local n=searchGeneration
    task.delay(.12,function()if active and n==searchGeneration and root.Parent then renderList()end end)
end)
patternBox.FocusLost:Connect(drawPreview);floatBox.FocusLost:Connect(drawPreview)
local function applySelected()
    if not selected then return end
    closePopup();local r=selected
    local ok,matched=pcall(function()
        if r.kind=="sticker"then return controller.ApplySticker(r.id,stickerBase,stickerSlot)end
        if r.kind=="base"then return controller.ApplyBase(r.base)end
        return controller.ApplySkin(r.id,{Pattern=tonumber(patternBox.Text)or 0,Float=tonumber((floatBox.Text:gsub(",",".")))})
    end)
    if not ok then messageSet("Falha ao aplicar esta aparência",true);return end
    messageSet(matched and "Atualizando a arma" or "Preparada para quando a arma for equipada")
    renderList()
    task.delay(.65,function()if active and root.Parent then updateStatus()end end)
end
applyButton.Activated:Connect(applySelected)
originalButton.Activated:Connect(function()
    if not selected then return end
    if selected.kind=="sticker"then controller.ClearStickers(stickerBase)else controller.Clear(selected.base)end
    messageSet("Restaurando a aparência original");renderFamilies();renderList()
end)
local dragging,startMouse,startPos=false,nil,nil
local drag=make("Frame",{Name="DragHandle",Position=UDim2.fromOffset(0,0),Size=UDim2.fromOffset(1072,64),BackgroundTransparency=1,Active=true},main)
drag.InputBegan:Connect(function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true;startMouse=input.Position;startPos=main.Position end end)
track(UIS.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false;orbiting=false end
end))
track(UIS.InputChanged:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseMovement then
        if dragging then local d=input.Position-startMouse;main.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+d.X,startPos.Y.Scale,startPos.Y.Offset+d.Y)
        elseif orbiting and lastOrbit then
            local d=input.Position-lastOrbit;lastOrbit=input.Position
            yaw-=d.X*.009;pitch=math.clamp(pitch+d.Y*.006,-.6,.7);moveCamera()
        end
    end
end))
track(UIS.InputBegan:Connect(function(input,processed)
    if input.KeyCode==Enum.KeyCode.F6 then closePopup();setVisible(not main.Visible)
    elseif input.KeyCode==Enum.KeyCode.Escape and not processed and main.Visible then if popup then closePopup()else setVisible(false)end end
end))
RunService:BindToRenderStep("LocalSkinsCatalogCursor",Enum.RenderPriority.Last.Value+10,function()
    if active and main.Visible then UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true end
end)

controller.GUI={Root=root}
function controller.GUI.SelectSection(value)
    assert(value=="Armas"or value=="Facas"or value=="Adesivos"or value=="Em uso","Seção inválida");setSection(value,nil)
end
function controller.GUI.SelectCategory(value)
    if value=="Aplicado"then setSection("Em uso",nil)
    elseif value=="Mais armas"then setSection("Armas",nil)
    elseif value=="Armas"or value=="Facas"or value=="Adesivos"or value=="Em uso"then setSection(value,nil)
    elseif catalog.BaseItems[value]then setSection(sectionFor(value),value)
    else error("Categoria inválida")end
end
function controller.GUI.SelectFamily(value)setSection(sectionFor(value),value)end
function controller.GUI.SelectSkin(id)
    local r=byId[id];assert(r,"Skin ausente")
    setSection(r.section,r.section~="Adesivos"and r.base or nil);selectRecord(r)
end
function controller.GUI.Search(value)search.Text=value end
function controller.GUI.ApplySelected()applySelected()end
function controller.GUI.SetFilters(rarity,collection)
    rarityFilter=rarity;collectionFilter=collection
    rarityLabel.Text=rarity or "Todas as raridades";collectionLabel.Text=collection or "Todas as coleções";renderList()
end
function controller.GUI.GetStats()
    return{TotalSkins=skinCount,WeaponSkins=weaponCount,Stickers=stickerCount,BaseWeapons=baseCount,TotalEntries=#all,
        Category=section,Family=family,Shown=#filtered,Groups=groupCount,Selected=selected and selected.id,
        Visible=main.Visible,Message=message.Text,Design="Workbench",PreviewAutoRotate=false}
end
function controller.DestroyGUI()
    RunService:UnbindFromRenderStep("LocalSkinsCatalogCursor")
    UIS.MouseBehavior=originalMouseBehavior;UIS.MouseIconEnabled=originalMouseIcon
    previewGeneration+=1;for _,c in ipairs(connections)do c:Disconnect()end
    closePopup();if previewWorld then previewWorld:Destroy();previewWorld=nil end;root:Destroy()
end
local initial=savedUIState and byId[savedUIState.Selected]
if not initial then
    local s=controller.Selections.AWP
    initial=byId[s and(s.SubType or("base:"..s.Base))or"AWP_DragonPrince"]
end
initial=initial or byId["base:AWP"]
setSection(initial.section,initial.section~="Adesivos"and initial.base or nil);selectRecord(initial)
controller.RefreshVisuals(controller.GetEquippedSlot())
task.spawn(function()
    while active and root.Parent do if main.Visible then updateStatus()end task.wait(.8)end
end)
end

return controller

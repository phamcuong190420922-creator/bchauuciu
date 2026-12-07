getgenv().config = {}
(function()
local env = getgenv()
local config = env.Config
assert(type(config) == "table", "Config must be a table")
if config.Mode == nil then config.Mode = "Skill" end
assert(config.Mode == "Skill" or config.Mode == "FruitInstantKill", "Mode must be Skill or FruitInstantKill")
if config.Region == nil then config.Region = "Singapore" end
if config.TweenSpeed == nil then config.TweenSpeed = 220 end
if config.LowHp == nil then config.LowHp = 4000 end
if config.InstallTpGravity == nil then config.InstallTpGravity = true end
assert(type(config.Region) == "string", "Region must be a string")
assert(type(config.TweenSpeed) == "number" and config.TweenSpeed > 0 and config.TweenSpeed < math.huge, "TweenSpeed must be positive and finite")
assert(type(config.LowHp) == "number" and config.LowHp >= 0 and config.LowHp < math.huge, "LowHp must be nonnegative and finite")
assert(type(config.Skills) == "table", "Skills must be a table")
for _,name in ipairs({"UseM1","UseM1Gun","InstallTpGravity"}) do assert(config[name] == nil or type(config[name]) == "boolean",name.." must be a boolean") end
if config.SkipRace ~= nil then
    assert(type(config.SkipRace) == "table", "SkipRace must be a list of race names")
    for _,race in ipairs(config.SkipRace) do assert(type(race) == "string" and race:match("%S"), "SkipRace must contain nonempty race names") end
end

local function buildPriority(skills)
    local list = {}
    local keys = {"Z","X","C","V","F"}
    for weapon, wData in pairs(skills) do
        if type(wData) == "table" and wData.Enable ~= false then
            for _, key in ipairs(keys) do
                local sk = wData[key]
                if type(sk) == "table" and sk.Enable ~= false then
                    table.insert(list, {
                        Weapon   = weapon,
                        Key      = key,
                        Tool     = type(wData.Tool) == "string" and wData.Tool or nil,
                        HoldTime = sk.HoldTime,
                        Priority = sk.Priority or 99,
                        Order    = #list + 1,
                        Exclusive = sk.Exclusive == true,
                    })
                end
            end
        end
    end
    table.sort(list, function(a,b) return (a.Priority or 99) < (b.Priority or 99) end)
    return list
end
if not config.Combo then config.Combo = {} end
config.Combo.Priority = buildPriority(config.Skills)
-- ═══════════════════════════════════════════════════════════════════
local team = config.SelectTeam
if team == nil then team = "Pirates" end
assert(team == "Pirates" or team == "Marines", "Team must be Pirates or Marines")
repeat task.wait() until game:IsLoaded() and game:GetService("Players").LocalPlayer and game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
local createCombo = (function()
local createNativeGun=(function()
local createAim=(function()
return function(provider,allowed)
local ENV = type(getgenv) == "function" and getgenv() or _G
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "M1GunAim: run on the local client")
local function getShootModule(waitTimeout, shootType)
    local modFolder = ReplicatedStorage:FindFirstChild("Modules")
    if not modFolder and waitTimeout and waitTimeout > 0 then
        modFolder = ReplicatedStorage:WaitForChild("Modules", waitTimeout)
    end
    if not modFolder then return nil end
    local cu = modFolder:FindFirstChild("CombatUtil")
    if not cu and waitTimeout and waitTimeout > 0 then
        cu = modFolder:WaitForChild("CombatUtil", waitTimeout)
    end
    if not cu then return nil end
    local st = cu:FindFirstChild("ShootTypes")
    if not st and waitTimeout and waitTimeout > 0 then
        st = cu:WaitForChild("ShootTypes", waitTimeout)
    end
    if not st then return nil end
    local sm = st:FindFirstChild(shootType or "HitscanSingleShot")
    if not sm and waitTimeout and waitTimeout > 0 then
        sm = st:WaitForChild(shootType or "HitscanSingleShot", waitTimeout)
    end
    return sm
end
local HOOK_KEY = "_StandaloneM1GunAimHook_v2"
local HOOK_TAG = "M1GunAim/hitscan/dodge-v4"
local state = ENV[HOOK_KEY]
local customState = ENV._StandaloneM1GunCustomAimHook_v1
local hook = ENV.hookfunction or hookfunction or ENV.replaceclosure or replaceclosure
local Aim = {
    Version = "1.0",
    Config = {
        Enabled = false,
        AimPart = "Shared",
        Offset = Vector3.zero,
        CheckLineOfSight = true,
        TryVisibleParts = true,
        CheckProtection = true,
        IsAllowedTarget = nil,
        AllowedWeapons = nil,
    },
    _destroyed = false,
    _target = nil,
    _provider = nil,
    _lastReason = "ready",
    _lastError = nil,
    _lastTarget = nil,
    _lastWeapon = nil,
    _stats = { Intercepted = 0, Redirected = 0, Bypassed = 0, Errors = 0 },
}
local function finite(number)
    return type(number) == "number" and number == number
        and number > -math.huge and number < math.huge
end
local function finiteVector(value)
    return typeof(value) == "Vector3" and finite(value.X)
        and finite(value.Y) and finite(value.Z)
end
local function alive(character)
    if not character or not character.Parent then return false end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") ~= nil
end
local function protected(character)
    if not character then return false end
    if character:FindFirstChildOfClass("ForceField") then
        return true
    end
    local player = Players:GetPlayerFromCharacter(character)
    if player then
        if player:GetAttribute("PvpDisabled") == true or character:GetAttribute("PvpDisabled") == true then
            return true
        end
    end
    return false
end
local function characterOf(part)
    local ancestor = part.Parent
    while ancestor and ancestor ~= Workspace do
        if ancestor:IsA("Model") and (ancestor:FindFirstChildOfClass("Humanoid")
            or ancestor:FindFirstChild("Humanoid")) then
            return ancestor
        end
        ancestor = ancestor.Parent
    end
    return nil
end
local function validPart(part, character)
    return typeof(part) == "Instance" and part:IsA("BasePart")
        and part.Parent ~= nil and part:IsDescendantOf(character)
end
function Aim:_Target(payload, weaponData)
    local target, preferred
    if self._provider then
        target, preferred = self._provider(payload, weaponData)
    elseif self._target then
        target = self._target

    end
    if typeof(target) ~= "Instance" or target.Parent == nil then
        return nil, nil, nil, "no-target"
    end
    local character, player
    if target:IsA("Player") then
        if target == LocalPlayer then return nil, nil, nil, "self-target" end
        player, character = target, target.Character
    elseif target:IsA("Model") then
        character = target
    elseif target:IsA("BasePart") then
        character, preferred = characterOf(target), target
    else
        return nil, nil, nil, "invalid-target-type"
    end
    if not character or character == LocalPlayer.Character then
        return nil, nil, nil, "self-or-missing-character"
    end
    player = player or Players:GetPlayerFromCharacter(character)
    if player and player.Character ~= character then
        return nil, nil, nil, "stale-character"
    end
    if not alive(character) then return nil, nil, nil, "dead-target" end
    if self.Config.CheckProtection and protected(character) then
        return nil, nil, nil, "protected-target"
    end
    local part
    if self.Config.AimPart ~= "Shared" then
        part = character:FindFirstChild(self.Config.AimPart)
    end
    if not validPart(part, character) then
        part = validPart(preferred, character) and preferred
            or character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
            or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
            or character:FindFirstChild("Head")
    end
    if not validPart(part, character) then return nil, nil, nil, "missing-target-part" end
    return character, part, player, nil
end
function Aim:_Resolve(payload, weaponData)
    if type(payload) ~= "table" or type(weaponData) ~= "table" then
        return nil, "invalid-shot"
    end
    if payload.AttackerIsMob then return nil, "mob-shot" end
    local character = LocalPlayer.Character
    if not alive(character) then return nil, "local-character-unavailable" end
    if payload.AttackerCharacter and payload.AttackerCharacter ~= character then
        return nil, "other-attacker"
    end
    if payload.HRP and (typeof(payload.HRP) ~= "Instance"
        or not payload.HRP:IsDescendantOf(character)) then
        return nil, "other-attacker"
    end
    if weaponData.WeaponType ~= "Gun" or (weaponData.ShootType ~= "HitscanSingleShot" and weaponData.ShootType ~= "Custom") then
        return nil, "unsupported-weapon"
    end
    self._lastWeapon = weaponData.Name
    local allowedWeapons = self.Config.AllowedWeapons
    if allowedWeapons and allowedWeapons[weaponData.Name] ~= true then
        return nil, "weapon-not-allowed"
    end
    local origin, range = payload.origin, weaponData.Range
    if weaponData.ShootType == "Custom" and not finiteVector(origin) and payload.HRP then
        origin = payload.HRP.Position
    end
    if not finiteVector(origin) or not finite(range) or range <= 0 then
        return nil, "invalid-origin-or-range"
    end
    if not finiteVector(self.Config.Offset) then return nil, "invalid-offset" end
    local target, part, player, reason = self:_Target(payload, weaponData)
    if not target then return nil, reason end
    local candidates, included = { part }, { [part] = true }
    if self.Config.TryVisibleParts and self.Config.CheckLineOfSight then
        for _, name in ipairs({ "UpperTorso", "Torso", "Head", "HumanoidRootPart" }) do
            local alternate = target:FindFirstChild(name)
            if validPart(alternate, target) and not included[alternate] then
                included[alternate] = true
                table.insert(candidates, alternate)
            end
        end
    end
    local params
    if self.Config.CheckLineOfSight then
        params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local excluded = { character }
        for _, name in ipairs({ "Boats", "_WorldOrigin" }) do
            local folder = Workspace:FindFirstChild(name)
            if folder then table.insert(excluded, folder) end
        end
        params.FilterDescendantsInstances = excluded
    end
    local lastReason = "no-visible-part"
    for _, candidate in ipairs(candidates) do
        local point = candidate.Position + self.Config.Offset
        local delta = point - origin
        if not finiteVector(point) or not finite(delta.Magnitude) then
            lastReason = "invalid-target-position"
        elseif delta.Magnitude < 0.0001 then
            lastReason = "zero-direction"
        elseif delta.Magnitude > range then
            lastReason = "out-of-range"
        elseif self.Config.IsAllowedTarget
            and self.Config.IsAllowedTarget(target, player, candidate, weaponData) ~= true then
            lastReason = "target-not-allowed"
        elseif not params then
            return point, "redirected", target
        else
            local hit = Workspace:Raycast(origin, delta, params)
            if not hit or (hit.Instance and hit.Instance:IsDescendantOf(target)) then
                return point, "redirected", target
            end
            lastReason = hit and "occluded" or "no-target-ray-hit"
        end
    end
    return nil, lastReason
end
function Aim:SetEnabled(enabled)
    assert(not self._destroyed, "M1GunAim: module was destroyed; execute the file again")
    assert(type(enabled) == "boolean", "M1GunAim: SetEnabled expects a boolean")
    self.Config.Enabled = enabled
    self._lastReason = enabled and "ready" or "disabled"
    return self
end
function Aim:SetTarget(target)
    assert(not self._destroyed, "M1GunAim: module was destroyed")
    assert(target == nil or (typeof(target) == "Instance"
        and (target:IsA("Player") or target:IsA("Model") or target:IsA("BasePart"))),
        "M1GunAim: target must be a Player, character Model, BasePart, or nil")
    self._target, self._provider = target, nil
    return self
end
function Aim:SetTargetProvider(provider)
    assert(not self._destroyed, "M1GunAim: module was destroyed")
    assert(provider == nil or type(provider) == "function",
        "M1GunAim: provider must be a function or nil")
    self._provider, self._target = provider, nil
    return self
end
function Aim:GetStatus()
    local stats = {}
    for key, value in pairs(self._stats) do stats[key] = value end
    return {
        Version = self.Version,
        Enabled = self.Config.Enabled and not self._destroyed,
        Active = not self._destroyed and ((state ~= nil and state.Active == self)
            or (customState ~= nil and customState.Active == self)),
        HookInstalled = state ~= nil and state.Active == self and type(state.Original) == "function",
        CustomHookInstalled = customState ~= nil and customState.Active == self and type(customState.Original) == "function",
        Destroyed = self._destroyed,
        AimBotPresent = type(ENV._StandaloneAimBot) == "table",
        LastReason = self._lastReason,
        LastError = self._lastError,
        LastTarget = self._lastTarget,
        LastWeapon = self._lastWeapon,
        Stats = stats,
    }
end
function Aim:Destroy()
    if self._destroyed then return end
    self._destroyed, self.Config.Enabled = true, false
    self._target, self._provider, self._nativeShot = nil, nil, nil
    self._lastReason, self._lastTarget = "destroyed", nil
    if state and state.Active == self then state.Active = nil end
    if customState and customState.Active == self then customState.Active = nil end
    if ENV._StandaloneM1GunAim == self then ENV._StandaloneM1GunAim = nil end
end
local function installHook(targetHandler, custom)
    if not targetHandler or type(targetHandler) ~= "function" then return false end
    local key = custom and "_StandaloneM1GunCustomAimHook_v1" or HOOK_KEY
    local tag = custom and "M1GunAim/custom/dodge-v3" or HOOK_TAG
    local handlerState = ENV[key]
    if not (handlerState and handlerState.Tag == tag and handlerState.Source == targetHandler
        and type(handlerState.Original) == "function") then
        if type(hook) ~= "function" then return false end
        handlerState = {Tag = tag, Source = targetHandler, Original = nil, Active = nil}
        local function dispatcher(payload, weaponData, ...)
            local active = handlerState.Active
            local pending = active and active._nativeShot
            local owned = pending and pending.Thread == coroutine.running()
                and type(weaponData) == "table" and (pending.Data == weaponData
                or (pending.Data.Name == weaponData.Name and pending.Data.ShootType == weaponData.ShootType))
            if owned and (active._destroyed or not active.Config.Enabled or not pending.Valid()) then
                pending.Reason = "aim-cancelled"; return nil
            end
            if not owned then return handlerState.Original(payload,weaponData,...) end
            if active and not active._destroyed and active.Config.Enabled then
                active._stats.Intercepted = active._stats.Intercepted + 1
                active._lastTarget = nil
                local ok, point, reason, target = pcall(active._Resolve, active, payload, weaponData)
                if active._destroyed or handlerState.Active ~= active or not active.Config.Enabled then
                    active._stats.Bypassed = active._stats.Bypassed + 1
                    if owned then pending.Reason = "aim-cancelled"; return nil end
                elseif ok then
                    active._lastReason, active._lastError = reason, nil
                    if point then
                        payload.TargetPosition, payload.Angles = point, nil
                        active._lastTarget = target and target:GetFullName() or nil
                        active._stats.Redirected = active._stats.Redirected + 1
                        if owned then pending.Dispatched = true end
                    else
                        active._stats.Bypassed = active._stats.Bypassed + 1
                        if owned then pending.Reason = reason or "aim-rejected"; return nil end
                    end
                else
                    active._lastReason, active._lastError = "resolve-error", tostring(point)
                    active._stats.Errors = active._stats.Errors + 1
                    active._stats.Bypassed = active._stats.Bypassed + 1
                    if owned then pending.Reason = "aim-resolve-error"; return nil end
                end
            end
            return handlerState.Original(payload, weaponData, ...)
        end
        local okHook, original = pcall(hook, targetHandler, dispatcher)
        if not (okHook and type(original) == "function") then return false end
        handlerState.Original = original
        ENV[key] = handlerState
    end
    handlerState.Active = Aim
    if custom then customState = handlerState else state = handlerState end
    return true
end
local function bindShootType(custom)
    local name = custom and "Custom" or "HitscanSingleShot"
    local function bind(waitTimeout)
        if Aim._destroyed then return end
        local shootModule = getShootModule(waitTimeout, name)
        if shootModule then
            local okReq, handler = pcall(require, shootModule)
            if okReq and type(handler) == "function" and not Aim._destroyed then
                return installHook(handler, custom)
            end
        end
    end
    if not bind(0) then task.defer(function() bind(1.5) end) end
end
bindShootType(false)
bindShootType(true)
local previous = ENV._StandaloneM1GunAim
if type(previous) == "table" and type(previous.Destroy) == "function" then
    pcall(previous.Destroy, previous)
end
if state then state.Active = Aim end
ENV._StandaloneM1GunAim = Aim
Aim:SetTargetProvider(provider)
Aim.Config.IsAllowedTarget = allowed
return Aim
end
end)()
return function(player,state)
    local storage=game:GetService("ReplicatedStorage")
    local api,util,controller,aim={NextAttempt=0},nil,nil,nil
    local function live()
        local c=api.Context
        return not api.Destroyed and c and c.Valid() and state.Target == c.Target
            and c.Target.Character == c.Character and player.Character == c.Own
    end
    local function load(folder,name)
        local parent=storage:FindFirstChild(folder)
        local ok,value=pcall(require,parent and parent:FindFirstChild(name))
        if ok and type(value) == "table" then return value end
    end
    local function attack(tool)
        local getIdentity=getthreadidentity or getidentity
        local setIdentity=setthreadidentity or setidentity
        local previous,changed
        if type(getIdentity) == "function" and type(setIdentity) == "function" then
            local ok,value=pcall(getIdentity)
            if ok and type(value) == "number" and value ~= 2 then previous=value;setIdentity(2);changed=true end
        end
        local result=table.pack(pcall(controller.Attack,controller,tool,{UserInputType=Enum.UserInputType.MouseButton1}))
        if changed then
            local ok,err=pcall(setIdentity,previous)
            if not ok then error("native-identity-restore-failed: "..tostring(err),0) end
        end
        if not result[1] then error(result[2],0) end
        return table.unpack(result,2,result.n)
    end
    function api:Pause()
        self.Context=nil
        if aim and not aim._destroyed then aim:SetEnabled(false) end
    end
    function api:GetData(tool)
        util=util or load("Modules","CombatUtil")
        local data=util and util:GetWeaponData(util:GetWeaponName(tool))
        if type(data) ~= "table" or data.WeaponType ~= "Gun" or data.ShootStyle == "Gatling"
            or (data.ShootType ~= "Custom" and data.ShootType ~= "HitscanSingleShot")
            or type(data.Range) ~= "number" or data.Range ~= data.Range or data.Range <= 0 or data.Range >= math.huge then return end
        return data
    end
    function api:TryFire(tool,context)
        if self.Destroyed or self.Busy or os.clock() < self.NextAttempt then return false,"GUN BACKOFF" end
        self.Busy,self.Context=true,context
        local pending
        local ok,accepted,reason=pcall(function()
            if not live() or tool.Parent ~= context.Own or not context.Ready() then return false,"GUN CONTEXT CHANGED" end
            if tool:GetAttribute("IsReloading_Client") == true or tool.Enabled == false then return false,"GUN RELOADING" end
            local left,before=tonumber(tool:GetAttribute("LocalShotsLeft")),tonumber(tool:GetAttribute("LocalTotalShots"))
            if not left or left ~= left or left < 1 or left >= math.huge then return false,"GUN EMPTY/NOT READY" end
            if not before or before ~= before or before >= math.huge then return false,"GUN COUNTER UNKNOWN" end
            local pointer=tool:FindFirstChild("LocalEquippedWeaponPointer")
            if not pointer or not pointer:IsA("ObjectValue") or not pointer.Value or not pointer.Value.Parent then return false,"GUN MODEL NOT READY" end
            local data=self:GetData(tool)
            if not data then return false,"GUN UNSUPPORTED/DATA UNKNOWN" end
            controller=controller or load("Controllers","CombatController")
            if not controller or type(controller.Attack) ~= "function" then return false,"GUN CONTROLLER UNKNOWN" end
            if not aim then
                aim=createAim(function() if live() then return api.Context.Target,api.Context.Part end end,
                    function(character,target) return live() and target == api.Context.Target and character == api.Context.Character end)
            end
            if not live() then return false,"GUN CONTEXT CHANGED" end
            aim:SetEnabled(true)
            local status=aim:GetStatus()
            if not status.Active or not (data.ShootType == "Custom" and status.CustomHookInstalled
                or data.ShootType == "HitscanSingleShot" and status.HookInstalled) then return false,"GUN AIM UNAVAILABLE" end
            local point,why=aim:_Resolve({HRP=context.Root,origin=context.Root.Position},data)
            if not point then return false,why end
            if not live() or tool.Parent ~= context.Own or not context.Ready() then return false,"GUN CONTEXT CHANGED" end
            pending={Thread=coroutine.running(),Data=data,Valid=live}
            aim._nativeShot=pending
            self.NextAttempt=os.clock()+0.15
            local fired=attack(tool)
            local after=tonumber(tool:GetAttribute("LocalTotalShots"))
            if not live() then return false,"GUN CONTEXT CHANGED" end
            if fired == false or not after or after ~= after or after >= math.huge or after <= before then return false,"GUN NOT STARTED" end
            if not pending.Dispatched then return false,pending.Reason or "GUN AIM NOT DISPATCHED" end
            state.DodgeGunShots=(state.DodgeGunShots or 0)+(after-before)
            return true,"GUN SHOT ACCEPTED"
        end)
        if aim and aim._nativeShot == pending then aim._nativeShot=nil end
        self.Busy=false;self:Pause()
        if self.Destroyed and aim then aim:Destroy() end
        if not ok then self.NextAttempt=os.clock()+0.5;return false,"GUN ERROR: "..tostring(accepted):sub(-90) end
        return accepted,reason
    end
    function api:Destroy()
        if self.Destroyed then return end
        self.Destroyed=true;self:Pause()
        if aim and not self.Busy then aim:Destroy() end
    end
    return api
end
end)()
local createDodgeGun=(function()
return function(player,state,config,movement,getTool,blocked,createNative)
    local api,native,cycle,target,shots,stopped,nextCheck={},nil,nil,nil,0,false,0
    state.DodgeGunStatus=config.UseM1Gun == true and "WAIT DODGE" or "OFF"
    local function status(reason) state.DodgeGunStatus=reason;return false end
    function api:TryFire()
        local own,selected=player.Character,state.Target
        local part=movement:GetAim()
        local enemy=selected and selected.Character
        local root=own and own:FindFirstChild("HumanoidRootPart")
        local hum=own and own:FindFirstChildOfClass("Humanoid")
        local other=enemy and enemy:FindFirstChildOfClass("Humanoid")
        local phase=state.DodgeCycle
        local function valid()
            local guns=config.Skills and config.Skills.Gun
            local lock=own and blocked(own)
            return not stopped and config.UseM1Gun == true and (not guns or guns.Enable ~= false)
                and state.Ready and (state.AttackMode or "Skill") == "Skill" and state.Dodge and state.Dodge:CanShoot()
                and not state.Casting and not state.NativeSkillMotion and not state.V4Busy and not state.PvpEnabling
                and not state.HopBusy and not state.HopEscape and not state.HealthRetreat and not state.TravelBusy
                and not state.PortalHold and not state.TargetInPortalX and player:GetAttribute("PvpDisabled") ~= true
                and player.Character == own and state.Target == selected and selected and selected.Parent
                and selected.Character == enemy and state.DodgeCycle == phase
                and root and hum and hum.Health > 0 and hum.Health >= (config.LowHp or 0) and other and other.Health > 0
                and part and part.Parent == enemy and movement:GetAim() == part
                and (not lock or lock == "Busy" or lock == "HOLDING")
        end
        if not valid() then if native then native:Pause() end;return status("GUN WAIT GATE") end
        if cycle ~= phase or target ~= enemy then cycle,target,shots=phase,enemy,0 end
        state.DodgeGunCount=shots
        if shots >= 3 then return status("GUN LIMIT 3/3") end
        local tool=getTool("Gun")
        if not tool then return status("GUN MISSING") end
        if os.clock() < nextCheck then return status("GUN BACKOFF") end
        nextCheck=os.clock()+0.15
        native=native or createNative(player,state)
        if os.clock() < native.NextAttempt then return status("GUN BACKOFF") end
        local data=native:GetData(tool)
        if not data then nextCheck=os.clock()+0.5;return status("GUN UNSUPPORTED/DATA UNKNOWN") end
        local limit=math.max(45,data.Range-50)
        local function ready()
            if not valid() or blocked(own) then return false end
            local distance=(part.Position-root.Position).Magnitude
            return distance == distance and distance > 20 and distance < limit and distance <= data.Range
        end
        if not ready() then return status("GUN OUT OF RANGE/GATE") end
        if tool.Parent ~= own then hum:EquipTool(tool);task.wait(0.10) end
        if not ready() or tool.Parent ~= own then return status("GUN EQUIP/TARGET CHANGED") end
        local before=state.DodgeGunShots or 0
        local fired,reason=native:TryFire(tool,{Target=selected,Character=enemy,Own=own,Root=root,Part=part,Valid=valid,Ready=ready})
        if fired then shots+=math.max(1,(state.DodgeGunShots or 0)-before);state.DodgeGunCount=shots end
        state.DodgeGunStatus=reason
        return fired
    end
    function api:Stop()
        stopped=true
        if native then native:Destroy() end
        state.DodgeGunStatus="STOPPED"
    end
    return api
end
end)()
return function(players, storage, state, movement, config, makeSkillState)
    local player = players.LocalPlayer
    local options = type(config) == "table" and type(config.Combo) == "table" and config.Combo or {}
    local inputOk, input = pcall(game.GetService, game, "VirtualInputManager")
    local api, stopped, worker, heldKey, animationConnection = {}, false, nil, nil, nil
    local skillState, activationSerial, activationKey, activationTool, activationCharacter = nil, 0, nil, nil, nil
    local retryAt, cursor, sequenceTarget, sequenceCharacter, sequenceOwn = {}, 1, nil, nil, nil
    local handoff
    local combatController,nextM1=nil,0
    local debug = {Checks = {}, History = {}, Inputs = 0, Accepted = 0, Missed = 0}
    state.ComboDebug = debug
    local function status(value)
        state.ComboStatus = value
        if state.Trace then state.Trace("Combo",value) end
        if debug.Phase == value then return end
        debug.Phase, debug.Since = value, os.clock()
        if not value:match("^HANDOFF:") then
            table.insert(debug.History, {At = debug.Since, Text = value})
            if #debug.History > 20 then table.remove(debug.History, 1) end
        end
        if value:match("^ERROR:") then debug.Error = value end
    end
    local function checkDebug(tool, key, value, result)
        local id = tool.Name .. " " .. key
        local row = debug.Checks[id] or {}
        row.At, row.Tool, row.Key, row.Allowed, row.Result = os.clock(), tool.Name, key, value, result
        debug.Checks[id] = row
        return row
    end
    local defaults = {"Fruit.Z", {Weapon = "Sword", Tool = "Buddy Sword", Key = "Z"}, "Fruit.X", "Melee.Z", "Melee.C", "Gun.X", "Gun.Z", "Melee.X", "Sword.X"}
    local validWeapons = {Fruit = true, Melee = true, Sword = true, Gun = true}
    local validKeys = {Z = true, X = true, C = true, V = true, F = true}
    local function finite(value, fallback, low, high)
        value = tonumber(value)
        if not value or value ~= value or math.abs(value) == math.huge then value = fallback end
        return math.clamp(value, low, high)
    end
    local function candidates()
        local result = {}
        for order, item in ipairs(type(options.Priority) == "table" and options.Priority or defaults) do
            local weapon, key, hold, priority, toolName
            if type(item) == "string" then
                weapon, key = item:match("^(%w+)%.([%a]+)$")
            elseif type(item) == "table" and item.Enabled ~= false then
                weapon, key = item.Weapon, item.Key
                hold, priority = item.HoldTime, item.Priority
                toolName = item.Tool
            end
            key = type(key) == "string" and key:upper() or nil
            if validWeapons[weapon] and validKeys[key] then
                table.insert(result, {Weapon = weapon, Key = key, Tool = type(toolName) == "string" and toolName or nil,
                    Hold = finite(hold or options.HoldTime, 0.06, 0.04, 0.6),
                    Priority = finite(priority, order, 1, 999), Order = order,
                    Exclusive = type(item) == "table" and item.Exclusive == true})
            end
        end
        table.sort(result, function(a, b)
            if a.Priority ~= b.Priority then return a.Priority < b.Priority end
            return a.Order < b.Order
        end)
        return result
    end
    local function getTool(weapon, exactName)
        local character = player and player.Character
        local backpack = player and player:FindFirstChildOfClass("Backpack")
        local function find(container)
            for _, tool in ipairs(container and container:GetChildren() or {}) do
                if tool:IsA("Tool") then
                    local tip, kind = tostring(tool.ToolTip or ""), tostring(tool:GetAttribute("WeaponType") or "")
                    if (not exactName or tool.Name == exactName) and ((weapon == "Fruit" and (tip == "Blox Fruit" or kind == "Demon Fruit" or kind == "Blox Fruit"))
                        or tip == weapon or kind == weapon or (weapon == "Melee" and tip == "Combat")) then return tool end
                end
            end
        end
        return find(character) or find(backpack)
    end
    local function blocked(character)
        local root=character:FindFirstChild("HumanoidRootPart")
        if root and root.Anchored or character:FindFirstChild("SHV2CGrabbed") or character:FindFirstChild("MagnetLanding")
            or (tonumber(character:GetAttribute("DisableMovementServer")) or 0) > 0 then return "STUN LOCK" end
        local tool = character:FindFirstChildOfClass("Tool")
        local holding = tool and tool:FindFirstChild("Holding")
        if holding and holding:IsA("BoolValue") and holding.Value then return "HOLDING" end
        local busy
        for _, name in ipairs({"Stun", "Busy"}) do
            local value = character:GetAttribute(name)
            if value == true or (type(value) == "number" and value > 0) then
                if name == "Stun" then return name end
                busy=name
            end
        end
        for _, object in ipairs(character:GetDescendants()) do
            if object.Name == "Stun" or object.Name == "Busy" then
                if object:IsA("BoolValue") and object.Value or (object:IsA("NumberValue") or object:IsA("IntValue")) and object.Value > 0 then
                    if object.Name == "Stun" then return object.Name end
                    busy=object.Name
                end
            end
        end
        return busy or false
    end
    -- Use a verified idle caster or fresh accepted handoff; preserve Stun and Holding.
    local function advanceBusy(character, target)
        local ctx=handoff
        local current=character:FindFirstChildOfClass("Tool")
        local busy
        if current and type(skillState.CastBusy) == "function" then
            local ok,value=pcall(skillState.CastBusy,current)
            if ok and type(value) == "boolean" then busy=value end
        end
        local valid=ctx and ctx.Character == character and ctx.Target == target and target.Character == ctx.TargetCharacter
            and ctx.Tool.Parent == character and ctx.Serial == activationSerial and os.clock() <= ctx.Until
        local portal=valid and ctx.Tool.Name == "Portal-Portal" and ctx.Key == "Z"
        if busy == true and not portal then return "NATIVE CAST" end
        if busy ~= false and not valid then handoff=nil; return end
        local reason=blocked(character)
        if reason == "HOLDING" then return end
        if reason and reason ~= "Busy" then handoff=nil; return end
        handoff=portal and ctx or nil
        local value=character:GetAttribute("Busy")
        if value == true then character:SetAttribute("Busy",false)
        elseif type(value) == "number" and value > 0 then character:SetAttribute("Busy",0) end
        for _, object in ipairs(character:GetDescendants()) do
            if object.Name == "Busy" then
                if object:IsA("BoolValue") then object.Value=false
                elseif object:IsA("NumberValue") or object:IsA("IntValue") then object.Value=0 end
            end
        end
        if type(skillState.ReleaseBusy) == "function" then pcall(skillState.ReleaseBusy) end
    end
    local function exclusive(tool, candidate)
        local name = tool.Name:lower()
        return candidate.Exclusive or (candidate.Weapon == "Melee" and candidate.Key == "Z" and name == "godhuman")
            or (candidate.Weapon == "Fruit" and candidate.Key == "C" and (name:find("dough", 1, true) or name:find("mochi", 1, true)))
    end
    local function ready(tool, key, candidate)
        local ok, value, result = pcall(skillState.IsReady, tool, key, true)
        local observed = result
        if not ok then observed = {Status = "CHECK ERROR", Reason = tostring(value)} end
        candidate.DebugCheck = checkDebug(tool, key, ok and value, observed)
        if not ok then return false, {Status = "CHECK ERROR", Reason = tostring(value)} end
        if value ~= nil then return value == true, result end
        return result and result.Status == "UNKNOWN" and result.Unlocked ~= false
            and result.CooldownReady ~= false and result.EstimatedCooldownReady ~= false, result
    end
    local function acknowledged(tool, key, before)
        local function accepted(source)
            debug.AckAt, debug.AckSource, debug.AckSkill = os.clock(), source, tool.Name .. " " .. key
            return true
        end
        if activationSerial > before.serial and activationKey == key and activationTool == tool
            and activationCharacter == player.Character then return accepted("ActivatedSkill") end
        local character = player.Character
        local attribute = key .. tostring(tool.ToolTip or ""):gsub(" ", "") .. "CooldownClient"
        local stamp = character and character:GetAttribute(attribute)
        if stamp ~= nil and stamp ~= before.stamp then return accepted("CooldownClient changed") end
        local ok, result = pcall(skillState.Check, tool, key)
        if ok then checkDebug(tool, key, nil, result) end
        if ok and result and (result.CooldownReady == false or result.EstimatedCooldownReady == false) then
            return accepted(result.CooldownReady == false and "Cooldown" or "Estimated cooldown")
        end
        return ok and result and (result.CooldownReady == false or result.EstimatedCooldownReady == false)
    end
    local function waitAnimations(tracks, started, tool, character)
        local fallback = finite(options.ExclusiveFallback, 2.2, 0.5, 4)
        local deadline = started + finite(options.ExclusiveMaxWait, 4, fallback, 8)
        local seen, quietAt = false, nil
        while not stopped and os.clock() < deadline do
            if player.Character ~= character or tool.Parent ~= character then return false end
            if type(skillState.CastBusy) == "function" then
                local ok,busy=pcall(skillState.CastBusy,tool)
                if ok and busy == false then return true end
                if ok and busy == true then task.wait(0.02); continue end
            end
            local active, now = false, os.clock()
            if next(tracks) then seen = true end
            for track in pairs(tracks) do
                if track.IsPlaying then
                    active, seen = true, true
                end
            end
            if seen and not active then
                quietAt = quietAt or os.clock()
                if os.clock() - quietAt >= 0.12 then return true end
            else
                quietAt = nil
            end
            if not seen and now - started >= fallback then return false end
            task.wait(0.02)
        end
        return false
    end
    local function tryCast(candidate)
        debug.Skill, debug.Tool, debug.Attempt = candidate.Weapon .. "." .. candidate.Key, candidate.Tool or candidate.Weapon, 0
        if state.HopEscape or state.HopBusy then return false,"WAIT HOP" end
        if state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then return false,"WAIT ENABLE PVP" end
        if state.UpdateV4 and state:UpdateV4() or state.V4Busy then return false, "WAIT V4: "..(state.V4Status or "TRANSFORM") end
        if state.Dodge and state.Dodge:IsBusy() then return false, "WAIT DODGE" end
        if state.TravelBusy then return false, "WAIT TRAVEL" end
        if state.TargetInPortalX then return false,"WAIT PORTAL X" end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local ownRoot = character and character:FindFirstChild("HumanoidRootPart")
        local target = state.Target
        local part = movement:GetAim()
        if not state.Ready then return false, "WAIT READY" end
        if not target or not part then return false, "WAIT TARGET" end
        if not humanoid or humanoid.Health <= 0 or not ownRoot then return false, "WAIT CHARACTER" end
        local reason = advanceBusy(character,target) or blocked(character)
        if reason then return false, "WAIT " .. reason end
        local range = finite(options.Range, 35, 4, 700)
        if (part.Position - ownRoot.Position).Magnitude > math.max(range,100) then return false, "WAIT RANGE" end
        local tool = getTool(candidate.Weapon, candidate.Tool)
        if not tool then return false, nil, "NO TOOL: " .. (candidate.Tool or candidate.Weapon) end
        debug.Tool = tool.Name
        if tool.Name == "Portal-Portal" and candidate.Key == "C" then return false, nil, "PORTAL C RESERVED FOR TRAVEL" end
        if config.InstallTpGravity ~= false and tool.Name == "Gravity-Gravity" and candidate.Key == "F" then return false, nil, "GRAVITY F RESERVED FOR TRAVEL" end
        if os.clock() < (retryAt[tool.Name .. candidate.Key] or 0) then return false, nil, "WAIT RETRY: " .. tool.Name .. " " .. candidate.Key end
        local canCast, check = ready(tool, candidate.Key, candidate)
        if not canCast then return false, nil, "WAIT " .. tostring(check and check.Status or "SKILL STATE") .. ": " .. tool.Name .. " " .. candidate.Key end
        if state.Target ~= target or player.Character ~= character then return false, "TARGET CHANGED" end
        state.Casting = true
        if tool.Parent ~= character then
            status("EQUIP: "..tool.Name)
            humanoid:EquipTool(tool)
            local deadline = os.clock() + 0.4
            local bound
            repeat
                task.wait()
                if tool.Parent == character and type(skillState.CastBusy) == "function" then
                    local ok,_,value=pcall(skillState.CastBusy,tool)
                    if ok then bound=value end
                end
            until stopped or tool.Parent == character and bound ~= false or os.clock() >= deadline or state.Dodge and state.Dodge:IsBusy()
            if state.V4Busy then return false,"WAIT V4: "..(state.V4Status or "TRANSFORM") end
            if state.Dodge and state.Dodge:IsBusy() then return false,"WAIT DODGE" end
            if state.TravelBusy or state.TargetInPortalX then return false,"WAIT TRAVEL/PORTAL X" end
            reason = advanceBusy(character,target) or blocked(character)
            if stopped or tool.Parent ~= character or bound == false or state.Target ~= target or reason then
                return false, reason and "WAIT " .. reason or "WAIT BIND: "..tool.Name
            end
        end
        if state.UpdateV4 and state:UpdateV4() or state.V4Busy then return false,"WAIT V4: "..(state.V4Status or "TRANSFORM") end
        if state.Dodge and state.Dodge:IsBusy() then return false,"WAIT DODGE" end
        if type(skillState.CastBusy) == "function" then
            local ok,_,bound=pcall(skillState.CastBusy,tool)
            if ok and bound == false then return false,"WAIT BIND: "..tool.Name end
        end
        canCast,check = ready(tool,candidate.Key,candidate)
        if not canCast then return false,nil,"WAIT " .. tostring(check and check.Status or "SKILL STATE") end
        part = movement:GetAim()
        if not part or state.Target ~= target or player.Character ~= character then return false,"TARGET CHANGED" end
        if movement.SnapToTarget then movement:SnapToTarget(target,part) end
        if (part.Position-ownRoot.Position).Magnitude > range then return false,"WAIT RANGE" end
        local special = exclusive(tool, candidate)
        local tracks = {}
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if special and animator then
            animationConnection = animator.AnimationPlayed:Connect(function(track)
                if track.Priority ~= Enum.AnimationPriority.Idle and track.Priority ~= Enum.AnimationPriority.Movement then tracks[track] = true end
            end)
        end
        local attribute = candidate.Key .. tostring(tool.ToolTip or ""):gsub(" ", "") .. "CooldownClient"
        local before = {serial = activationSerial, stamp = character:GetAttribute(attribute)}
        local started = os.clock()
        state.NativeSkillMotion = special and true or false
        local sent, switchAt, casted
        for attempt=1,2 do
            if attempt > 1 then
                if stopped or not state.Ready or state.Target ~= target or target.Character ~= sequenceCharacter
                    or player.Character ~= character or tool.Parent ~= character then break end
                if acknowledged(tool,candidate.Key,before) then casted=true; break end
                part=movement:GetAim()
                if not part then return false,"WAIT TARGET" end
                if (part.Position-ownRoot.Position).Magnitude > range then return false,"WAIT RANGE" end
                if state.Dodge and state.Dodge:IsBusy() then return false,"WAIT DODGE" end
                if state.TravelBusy or state.V4Busy or state.TargetInPortalX then return false,"WAIT TRAVEL/V4/PORTAL X" end
                if type(skillState.CastBusy) == "function" then
                    local ok,_,bound=pcall(skillState.CastBusy,tool)
                    if ok and bound == false then return false,"WAIT BIND: "..tool.Name end
                end
                reason=advanceBusy(character,target) or blocked(character)
                if reason then return false,"WAIT "..reason end
            end
            if state.HopEscape or state.HopBusy then return false,"WAIT HOP" end
            if state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then return false,"WAIT ENABLE PVP" end
            started=os.clock()
            debug.Attempt, debug.InputAt = attempt, started
            status((attempt == 1 and "INPUT: " or "RETRY: ")..tool.Name.." "..candidate.Key)
            sent = pcall(function()
                input:SendKeyEvent(true, Enum.KeyCode[candidate.Key], false, game)
                debug.Inputs += 1
                heldKey = Enum.KeyCode[candidate.Key]
                debug.KeyDown = candidate.Key
                local finish = os.clock()+candidate.Hold
                repeat task.wait(math.min(0.015,math.max(0,finish-os.clock())))
                until stopped or player.Character ~= character or state.Target ~= target or os.clock() >= finish
                    or state.HopEscape or state.HopBusy
                    or state.PvpEnabling or player:GetAttribute("PvpDisabled") == true
                    or not special and state.Dodge and state.Dodge:IsBusy()
            end)
            if heldKey then pcall(function() input:SendKeyEvent(false, heldKey, false, game) end); heldKey = nil end
            debug.KeyDown = nil
            if not special and state.Dodge and state.Dodge:IsBusy() then return false,"WAIT DODGE" end
            switchAt = os.clock()+0.08
            casted = sent and not stopped and acknowledged(tool,candidate.Key,before) or false
            local deadline = os.clock()+finite(options.AckTimeout,0.15,0.05,1)
            while sent and not stopped and not casted and os.clock() < deadline and not (state.Dodge and state.Dodge:IsBusy()) do
                task.wait(0.015)
                casted = acknowledged(tool,candidate.Key,before)
            end
            if casted or not sent then break end
        end
        local animationDone = not special
        if special and casted then
            status("LOCK: " .. tool.Name .. " " .. candidate.Key)
            animationDone = waitAnimations(tracks, started,tool,character)
        end
        if animationConnection then animationConnection:Disconnect(); animationConnection = nil end
        if casted then
            debug.Accepted += 1
            state.LastSkill = tool.Name .. " " .. candidate.Key
            status("HANDOFF: " .. state.LastSkill)
            while not stopped and player.Character == character and tool.Parent == character and state.Target == target
                and os.clock() < switchAt do task.wait(0.01) end
            if animationDone then
                handoff={Tool=tool,Key=candidate.Key,Character=character,Target=target,TargetCharacter=target.Character,Serial=activationSerial,Until=os.clock()+0.5}
            end
            status("CAST: " .. state.LastSkill)
            return true
        end
        retryAt[tool.Name .. candidate.Key] = os.clock() + finite(options.RetryDelay, 0.2, 0.05, 1)
        debug.Missed += 1
        debug.MissedSkill, debug.MissedAt = tool.Name .. " " .. candidate.Key, os.clock()
        state.ComboStatus = "WAIT TARGET / RANGE"
        return false,nil,"ACK WAIT: " .. tool.Name .. " " .. candidate.Key
    end
    local dodgeGun=createDodgeGun(player,state,config,movement,getTool,blocked,createNativeGun)
    local function tryIdleM1(plan)
        if config.UseM1 == false then debug.M1Status="OFF";return end
        local character,target=player.Character,state.Target
        local part=movement:GetAim()
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        local enemy=target and target.Character
        local enemyHum=enemy and enemy:FindFirstChildOfClass("Humanoid")
        local function allowed()
            return not stopped and config.UseM1 ~= false and state.Ready and (state.AttackMode or "Skill") == "Skill"
                and not state.Casting and not state.NativeSkillMotion and not state.HopEscape and not state.HopBusy
                and not state.V4Busy and not state.TravelBusy and not state.PortalHold and not state.TargetInPortalX
                and not state.PvpEnabling and player:GetAttribute("PvpDisabled") ~= true
                and not (state.Dodge and state.Dodge:IsBusy()) and not state.DodgeBusy and not state.DodgeLocked
                and state.Target == target and target and target.Parent and target.Character == enemy and player.Character == character
                and root and humanoid and humanoid.Health > 0 and enemyHum and enemyHum.Health > 0
                and movement:GetAim() == part and part and part.Parent == enemy
                and (root.Position-part.Position).Magnitude <= 8 and not blocked(character)
        end
        if os.clock() < nextM1 or os.clock()-(debug.InputAt or -math.huge) < 0.25 or not allowed() then return end
        local equipped=character:FindFirstChildOfClass("Tool")
        local tool
        for _,candidate in ipairs(plan) do
            if candidate.Weapon == "Melee" or candidate.Weapon == "Sword" then
                local item=getTool(candidate.Weapon,candidate.Tool)
                if item == equipped and item then tool=item;break end
                tool=tool or item
            end
        end
        if not tool or tool.Enabled == false then return end
        nextM1=os.clock()+0.15
        if not combatController then
            local folder=storage:FindFirstChild("Controllers")
            local module=folder and folder:FindFirstChild("CombatController")
            if not module then debug.M1Status="NO COMBAT CONTROLLER";nextM1=os.clock()+1;return end
            local ok,value=pcall(require,module)
            if not ok or type(value) ~= "table" or type(value.Attack) ~= "function" then
                debug.M1Status="M1 CONTROLLER UNAVAILABLE";nextM1=os.clock()+1;return
            end
            combatController=value
        end
        if not allowed() then return end
        if tool.Parent ~= character then
            humanoid:EquipTool(tool)
            local deadline=os.clock()+0.4
            repeat task.wait(0.02) until not allowed() or tool.Parent == character or os.clock() >= deadline
        end
        if tool.Parent ~= character or not allowed() or tool.Enabled == false then return end
        for _,candidate in ipairs(plan) do
            local item=getTool(candidate.Weapon,candidate.Tool)
            if item and ready(item,candidate.Key,candidate) then return end
        end
        local busy=type(skillState.CastBusy) == "function" and skillState.CastBusy(tool)
        if busy == true then return end
        local getIdentity,setIdentity=getthreadidentity or getidentity,setthreadidentity or setidentity
        local previous,changed
        if type(getIdentity) == "function" and type(setIdentity) == "function" then
            local ok,value=pcall(getIdentity)
            if ok and type(value) == "number" and value ~= 2 then previous=value;setIdentity(2);changed=true end
        end
        local ok,result=pcall(combatController.Attack,combatController,tool,{UserInputType=Enum.UserInputType.MouseButton1})
        if changed then
            local restored,err=pcall(setIdentity,previous)
            if not restored then error("M1 identity restore failed: "..tostring(err),0) end
        end
        debug.M1Status=not ok and "M1 ERROR: "..tostring(result):sub(-70) or result == false and "M1 NATIVE WAIT" or "M1 REQUESTED"
        if not ok then nextM1=os.clock()+0.5 end
        if ok and result ~= false then
            debug.M1Requests=(debug.M1Requests or 0)+1;debug.M1Tool,debug.M1At=tool.Name,os.clock()
            status("M1: "..tool.Name)
            task.wait(0.12)
        end
    end
    local events = storage:FindFirstChild("Events")
    local activated = events and events:FindFirstChild("ActivatedSkill")
    local activationConnection = activated and activated:IsA("BindableEvent") and activated.Event:Connect(function(_, key)
        activationSerial += 1
        activationKey = typeof(key) == "EnumItem" and key.Name or tostring(key):upper()
        activationCharacter=player.Character
        activationTool=activationCharacter and activationCharacter:FindFirstChildOfClass("Tool")
    end)
    status(options.Enabled == false and "DISABLED" or (inputOk and "WAIT TARGET" or "INPUT UNAVAILABLE"))
    function api:Start()
        if stopped or worker or options.Enabled == false or not inputOk then return end
        local plan = candidates()
        debug.Plan = plan
        worker = task.defer(function()
            while not stopped do
                local didCast = false
                if config.UseM1Gun ~= true then state.DodgeGunStatus="OFF" end
                if config.UseM1Gun == true and state.Dodge and type(state.Dodge.CanShoot) == "function" and state.Dodge:CanShoot() then
                    local ok,err=pcall(dodgeGun.TryFire,dodgeGun)
                    if not ok then state.DodgeGunStatus="GUN ERROR: "..tostring(err):sub(-90) end
                    status("DODGE GUN: "..tostring(state.DodgeGunStatus))
                elseif state.Ready and state.Target and not state.NativeSkillMotion then
                    local character=state.Target.Character
                    if sequenceTarget ~= state.Target or sequenceCharacter ~= character or sequenceOwn ~= player.Character then
                        sequenceTarget,sequenceCharacter,sequenceOwn,cursor=state.Target,character,player.Character,1
                    end
                    local initialized, err = pcall(function()
                        if not skillState then skillState = makeSkillState() end
                        debug.Caster = type(skillState) == "table" and skillState.CastState or nil
                    end)
                    if not initialized or type(skillState) ~= "table" then
                        status("SKILL STATE: " .. tostring(err or "API UNAVAILABLE"):sub(1, 70))
                    else
                        state.ComboStatus = "WAIT TARGET / RANGE"
                        local lastReason,inputsBefore=nil,debug.Inputs
                        for offset = 0,#plan-1 do
                            if stopped then break end
                            local index=(cursor+offset-1)%#plan+1
                            local candidate=plan[index]
                            debug.Index = index
                            local ok, casted, status, reason = pcall(tryCast, candidate)
                            state.Casting, state.NativeSkillMotion = false, false
                            if animationConnection then animationConnection:Disconnect(); animationConnection=nil end
                            if not ok then state.ComboStatus = "ERROR: " .. tostring(casted):sub(1, 90); break end
                            if casted then
                                if state.Dodge and state.Dodge.Update then
                                    if not pcall(state.Dodge.Update,state.Dodge) then state.DodgeBusy=true end
                                end
                                cursor=index%#plan+1; didCast=true; break
                            end
                            if status then state.ComboStatus = status; break end
                            lastReason = reason or lastReason
                        end
                        if state.ComboStatus == "WAIT TARGET / RANGE" then
                            state.ComboStatus = lastReason or "WAIT SKILL READY"
                            if not didCast and debug.Inputs == inputsBefore then
                                local ok,err=pcall(tryIdleM1,plan)
                                if not ok then debug.M1Status="M1 ERROR: "..tostring(err):sub(-70);nextM1=os.clock()+0.5 end
                            end
                        end
                        status(state.ComboStatus)
                    end
                else
                    status(state.NativeSkillMotion and "WAIT NATIVE MOTION" or options.Enabled == false and "DISABLED" or "WAIT TARGET")
                end
                if not didCast then task.wait(0.03) end
            end
            worker = nil
        end)
    end
    function api:Stop()
        stopped = true
        dodgeGun:Stop()
        handoff=nil
        state.Casting, state.NativeSkillMotion = false, false
        if worker then pcall(task.cancel, worker); worker = nil end
        if heldKey and inputOk then pcall(function() input:SendKeyEvent(false, heldKey, false, game) end); heldKey = nil end
        debug.KeyDown = nil
        if animationConnection then animationConnection:Disconnect(); animationConnection = nil end
        if activationConnection then activationConnection:Disconnect(); activationConnection = nil end
        status("STOPPED")
    end
    return api
end
end)()
local makeSkillState = (function()
return function(__BountyDeps)
    return (function()
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
assert(player, "SkillCheck must run in the game client")
local API = {Version = "2.0", CastState = {}}
local keys = {"Z", "X", "C", "V", "F"}
local cache = setmetatable({}, {__mode = "k"})
local runtimeCache = setmetatable({}, {__mode = "k"})
local loaded = {}
local loadedAt = -math.huge
local reader = getupvalues or (debug and debug.getupvalues)
local function numeric(value)
    if type(value) == "number" and value == value and math.abs(value) < math.huge then return value end
end
local function upvalues(fn)
    if type(fn) ~= "function" or type(reader) ~= "function" then return nil end
    local ok, values = pcall(reader, fn)
    if ok and type(values) == "table" then return values end
end
local function readLoaded(module)
    if not module or not module:IsA("ModuleScript") then return nil end
    if os.clock() - loadedAt >= 0.5 then
        loaded, loadedAt = {}, os.clock()
        if type(getloadedmodules) == "function" then
            local ok, list = pcall(getloadedmodules)
            if ok and type(list) == "table" then
                for _, item in pairs(list) do
                    if typeof(item) == "Instance" then loaded[item] = true end
                end
            end
        end
    end
    if not loaded[module] then return nil end
    local ok, data = pcall(require, module)
    if ok and type(data) == "table" then return data end
end
local function resolveTool(value)
    local char = player.Character
    local backpack = player:FindFirstChildOfClass("Backpack")
    if value == nil then return char and char:FindFirstChildOfClass("Tool") end
    if typeof(value) == "Instance" and value:IsA("Tool") then
        if value.Parent == char or (backpack and value.Parent == backpack) then return value end
    elseif type(value) == "string" then
        local found = (char and char:FindFirstChild(value)) or (backpack and backpack:FindFirstChild(value))
        if found and found:IsA("Tool") then return found end
        local category = value == "Fruit" and "Blox Fruit" or value
        for _, container in pairs({char, backpack}) do
            for _, tool in ipairs(container:GetChildren()) do
                if tool:IsA("Tool") and tool.ToolTip == category then return tool end
            end
        end
    end
end
local function isData(value)
    return type(value) == "table" and type(rawget(value, "Lvl")) == "table"
        and type(rawget(value, "Cost")) == "table" and type(rawget(value, "Cooldown")) == "table"
end
local function isSkillTable(value)
    if type(value) ~= "table" then return false end
    for _, key in ipairs(keys) do
        local entry = rawget(value, Enum.KeyCode[key])
        if type(entry) == "table" and type(rawget(entry, 1)) == "function"
            and type(rawget(entry, 2)) == "boolean" then return true end
    end
    return false
end
local getData
local function inspectCallback(fn, tool)
    local values = upvalues(fn)
    if not values then return nil end
    local matchedTool, matchedChar, otherToolFound, flags, data, ambiguous = false, false, false, nil, nil, false
    for _, value in pairs(values) do
        if value == tool then
            matchedTool = true
        elseif typeof(value) == "Instance" and value:IsA("Tool") then
            otherToolFound = true
        end
        if value == player.Character then matchedChar = true end
        if isData(value) then data = value end
        if isSkillTable(value) then
            if flags and flags ~= value then ambiguous = true end
            flags = value
        end
    end
    if flags and type(rawget(flags, "setCooldown")) == "function" then
        for _, value in pairs(upvalues(rawget(flags, "setCooldown")) or {}) do
            if value == tool then
                matchedTool = true
            elseif typeof(value) == "Instance" and value:IsA("Tool") then
                otherToolFound = true
            end
            if value == player.Character then matchedChar = true end
            if isData(value) then data = value end
        end
    end
    if not matchedTool and data and getData then
        local expectedData = getData(tool, nil)
        if expectedData and expectedData ~= data then
            otherToolFound = true
        end
    end
    if not ambiguous and flags and not otherToolFound and (matchedTool or (matchedChar and tool.Parent == player.Character)) then
        return {Flags = flags, Data = data}
    end
end
local function getRuntime(tool)
    local remote = tool:FindFirstChild("RemoteEvent")
    local character, parent, uid = player.Character, tool.Parent, tool:GetAttribute("MovesetToolUid")
    local now, cached = os.clock(), runtimeCache[tool]
    if cached and cached.Character == character and cached.Parent == parent and cached.Remote == remote
        and cached.Uid == uid and now < cached.Until then
        local valid = false
        if cached.Connection then
            local ok, connected, fn = pcall(function() return cached.Connection.Connected, cached.Connection.Function end)
            valid = ok and connected ~= false and fn == cached.Callback
        else
            valid = parent == character and cached.Global and rawget(cached.Global, "casFunc") == cached.Callback
        end
        if valid then return cached.State end
    end
    runtimeCache[tool] = nil
    local function remember(state, callback, connection, global)
        runtimeCache[tool] = {Character = character, Parent = parent, Uid = uid, Remote = remote,
            Until = now + 0.10, State = state, Callback = callback, Connection = connection, Global = global}
        return state
    end
    if type(getconnections) == "function" and remote and remote:IsA("RemoteEvent") then
        local ok, connections = pcall(getconnections, remote.OnClientEvent)
        if ok and type(connections) == "table" then
            local found, ambiguous, foundCallback, foundConnection
            for _, connection in pairs(connections) do
                local readable, fn = pcall(function() return connection.Function end)
                local statusOK, connected = pcall(function() return connection.Connected end)
                if readable and (not statusOK or connected ~= false) then
                    local state = inspectCallback(fn, tool)
                    if state then
                        if found and found.Flags ~= state.Flags then ambiguous = true end
                        found, foundCallback, foundConnection = state, fn, connection
                    end
                end
            end
            if found and not ambiguous then found.Source = "ToolCallback"; return remember(found, foundCallback, foundConnection) end
        end
    end
    if tool.Parent == player.Character then
        local globalMod = RS:FindFirstChild("Global")
        local global = readLoaded(globalMod)
        if not global and globalMod and globalMod:IsA("ModuleScript") then
            local ok, reqGlobal = pcall(require, globalMod)
            if ok and type(reqGlobal) == "table" then global = reqGlobal end
        end
        local state = global and inspectCallback(global.casFunc, tool)
        if state then state.Source = "BoundCallback"; return remember(state, global.casFunc, nil, global) end
    end
end
getData = function(tool, state)
    if state and state.Data then return state.Data end
    local gui = player:FindFirstChildOfClass("PlayerGui")
    local modules = gui and gui:FindFirstChild("MovesetModules")
    local folder = modules and modules:FindFirstChild(tool.Name)
    local uid = tool:GetAttribute("MovesetToolUid")
    if not folder or not uid or folder:GetAttribute("MovesetToolUid") ~= uid then return nil end
    local module = folder:FindFirstChild("LegacyDataAggregate")
    local item = cache[tool]
    if item and item.Module == module and item.Uid == uid then return item.Data end
    local data = readLoaded(module)
    if not isData(data) and module and module:IsA("ModuleScript") then
        local ok, reqData = pcall(require, module)
        if ok then data = reqData end
    end
    if isData(data) then
        cache[tool] = {Module = module, Uid = uid, Data = data}
        return data
    end
end
local function prune()
    local char, backpack = player.Character, player:FindFirstChildOfClass("Backpack")
    for tool in pairs(cache) do
        if tool.Parent ~= char and tool.Parent ~= backpack then cache[tool], runtimeCache[tool] = nil, nil end
    end
    for tool in pairs(runtimeCache) do
        if tool.Parent ~= char and tool.Parent ~= backpack then runtimeCache[tool] = nil end
    end
end
local function estimate(tool, key, data)
    local char = player.Character
    if not char then return nil, nil, "MissingChar" end
    if key == "V" then return nil, nil, "VRequiresRuntime" end
    local stamp = numeric(char:GetAttribute(key .. tostring(tool.ToolTip or ""):gsub(" ", "") .. "CooldownClient"))
    if not stamp then return true, 0, "InitialState" end
    if not data then return nil, nil, "MissingData" end
    local cooldown = data.Cooldown[key]
    local awakened = tool:FindFirstChild("AwakenedMoves")
    if awakened and awakened:FindFirstChild(key) and data.Awakening
        and ((data.Awakening.Cost and data.Awakening.Cost[key] ~= nil)
            or (data.Awakening.Cooldown and data.Awakening.Cooldown[key] ~= nil)) then
        cooldown = data.Awakening.Cooldown and data.Awakening.Cooldown[key]
    end
    if type(cooldown) == "function" then
        local ok, value = pcall(cooldown, tool)
        if not ok then return nil, nil, "DynamicCooldownUnavailable" end
        cooldown = value
    end
    cooldown = numeric(cooldown)
    if cooldown == nil then return nil, nil, "MissingCooldown" end
    local category = tool.ToolTip == "Blox Fruit" and "Fruit" or tool.ToolTip
    local reduction = (numeric(char:GetAttribute(category .. "Cooldown")) or 0)
        + (numeric(char:GetAttribute("AllCooldown")) or 0)
        + (numeric(char:GetAttribute(category .. key .. "Cooldown")) or 0)
    local scale = numeric(tool:GetAttribute("Cooldown" .. key)) or 1
    local duration = cooldown * scale * 1.5 * (1 - reduction)
    if player:GetAttribute("NSUNS") then duration = 0 end
    local remaining = math.max(0, stamp + duration - tick())
    return remaining <= 0, remaining, "TimestampEstimate"
end
function API.Check(toolOrName, key)
    prune()
    if typeof(key) == "EnumItem" then key = key.Name end
    key = type(key) == "string" and string.upper(key) or ""
    local result = {Key = key, Status = "UNKNOWN", Source = "Unavailable", Exact = false}
    local tool = resolveTool(toolOrName)
    if not tool then result.Status, result.Reason = "NO_TOOL", "Khng tm thy Tool trong Character/Backpack"; return result end
    result.ToolName, result.Equipped = tool.Name, tool.Parent == player.Character
    if not table.find(keys, key) then result.Status, result.Exists, result.Unlocked, result.Ready = "NO_SKILL", false, false, false; return result end
    local state = getRuntime(tool)
    local data = getData(tool, state)
    local entry = state and rawget(state.Flags, Enum.KeyCode[key])
    if data and data.Lvl[key] == nil then
        result.Status, result.Exists, result.Unlocked, result.Ready = "NO_SKILL", false, false, false
        return result
    end
    result.Exists = (data or entry) and true or nil
    local required = data and numeric(data.Lvl[key])
    local level = tool:FindFirstChild("Level")
    local mastery = level and level:IsA("ValueBase") and numeric(level.Value) or numeric(tool:GetAttribute("Level"))
    result.Mastery, result.RequiredMastery = mastery, required
    if mastery and required then result.Unlocked = mastery >= required end
    if type(entry) == "table" and type(rawget(entry, 2)) == "boolean" then
        result.CooldownReady, result.Exact, result.Source = rawget(entry, 2), true, state.Source
    else
        result.EstimatedCooldownReady, result.EstimatedRemaining, result.EstimateSource = estimate(tool, key, data)
    end
    if result.Unlocked == false then
        result.Status, result.Ready = "LOCKED", false
        result.Reason = string.format("Cha m kha: mastery %s/%s", tostring(mastery), tostring(required))
    elseif result.CooldownReady == false then
        result.Status, result.Ready, result.Reason = "COOLDOWN", false, "Skill cha hi hoc ang c s dng"
    elseif result.CooldownReady == true and result.Unlocked ~= false then
        result.Status, result.Ready = "READY", true
    else
        result.Reason = result.Unlocked == nil and "Cha c c mastery yu cu"
            or "Tool cha c runtime c c; ch c th c tnh nu d liu timestamp "
    end
    return result
end
function API.IsReady(tool, key, allowEstimate)
    local result = API.Check(tool, key)
    if result.Ready ~= nil then return result.Ready, result end
    if allowEstimate == true and result.Unlocked ~= false then
        return result.EstimatedCooldownReady, result
    end
    return nil, result
end
function API.CastBusy(tool)
    API.CastState = API.CastState or {}
    local observed = API.CastState
    observed.At, observed.Tool, observed.Owner, observed.Busy, observed.Bound, observed.Holding = os.clock(), tool and tool.Name, nil, nil, nil, nil
    local global=readLoaded(RS:FindFirstChild("Global"))
    local values=global and upvalues(rawget(global,"casFunc"))
    if not values then return nil end
    local owner,character,holding=rawget(values,1),rawget(values,2),rawget(values,15)
    local busy=rawget(values,13)
    if typeof(owner) ~= "Instance" or not owner:IsA("Tool") or character ~= player.Character
        or typeof(holding) ~= "Instance" or not holding:IsA("BoolValue") or holding.Name ~= "Holding"
        or holding.Parent ~= owner or type(busy) ~= "boolean" then return nil end
    observed.Owner, observed.Busy, observed.Holding = owner.Name, busy, holding.Value
    observed.Bound = owner == tool and tool.Parent == character
    if owner ~= tool or tool.Parent ~= character then return nil,false end
    return busy,true
end
function API.ReleaseBusy()
    local global=readLoaded(RS:FindFirstChild("Global"))
    if not global then return false end
    global.busy,global.castTimer,global.tapCooldown,global.fruitSwapTimeLockout=false,0,0,0
    return true
end
function API.GetBodyMover()
    local util=RS:FindFirstChild("Util")
    return readLoaded(util and util:FindFirstChild("BodyMover"))
end
function API.WaterHeight(position)
    local global=readLoaded(RS:FindFirstChild("Global"))
    local getter=type(global) == "table" and rawget(global,"getWaterHeightAtVector")
    if type(getter) ~= "function" then return nil end
    local ok,height=pcall(getter,position)
    if ok and type(height) == "number" and height == height and math.abs(height) < math.huge then return height end
end
function API.GetSwimSurface()
    local util=RS:FindFirstChild("Util")
    return readLoaded(util and util:FindFirstChild("SwimSurface"))
end
function API.WaterInfo(character,position)
    local surface=API.GetSwimSurface()
    if type(surface) ~= "table" or type(surface.get) ~= "function" then return end
    local ok,height,_,_,body=pcall(surface.get,character,position)
    if ok and numeric(height) and (body == nil or type(body) == "table") then
        return height,body == nil or body.AllowSwim == true
    end
end
function API.ClearCache()
    cache, runtimeCache, loaded, loadedAt = setmetatable({}, {__mode = "k"}), setmetatable({}, {__mode = "k"}), {}, -math.huge
end
return API
end)()
end
end)()
local createStartup = (function()
local createHaki = (function()
return function(storage)
    local api, pending, nextKen, nextBuso, stopped = {}, nil, 0, 0, false
    function api:Update(player)
        local character = player.Character
        local remotes = storage:FindFirstChild("Remotes")
        if stopped or not character or not remotes then return end
        local now = os.clock()
        local commE, commF = remotes:FindFirstChild("CommE"), remotes:FindFirstChild("CommF_")
        if player:GetAttribute("KenActive") ~= true and now >= nextKen and commE then
            nextKen = now + 1
            pcall(function() commE:FireServer("Ken", true) end)
        end
        if not character:FindFirstChild("HasBuso") and not pending and now >= nextBuso and commF then
            nextBuso = now + 1
            pending = task.defer(function()
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if not stopped and player.Character == character and humanoid and humanoid.Health > 0
                    and not character:FindFirstChild("HasBuso") then
                    pcall(function() commF:InvokeServer("Buso") end)
                end
                pending = nil
            end)
        end
    end
    function api:Stop()
        stopped = true
        if pending then pcall(task.cancel, pending); pending = nil end
    end
    return api
end
end)()
local previousState = env.AutoBounty
local skippedTargets = type(previousState) == "table" and previousState.JobId == game.JobId and type(previousState.SkippedTargets) == "table" and previousState.SkippedTargets or {}
local arenaState = {Members = {}, At = -math.huge}
local selectTarget, validTarget, portalRoot, protectedTarget = (function()
local collection, http = game:GetService("CollectionService"), game:GetService("HttpService")
local decoded = setmetatable({}, {__mode = "k"})
local function portalRoot(player)
    local char=player and player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    for _,object in ipairs({player,char,root}) do
        if object:GetAttribute("PortaledToAnotherDimension") == true
            or object:GetAttribute("InPortalDimension") == true and not char:FindFirstChild("DoorMode") then return root end
    end
end
local function isSkipped(userId)
    local entry = skippedTargets[userId]
    if entry == true then return true end
    if type(entry) == "number" then
        if os.clock() < entry then return true end
        skippedTargets[userId] = nil
    end
    return false
end
local function hasArenaFlag(object)
    if not object then return false end
    for _, name in ipairs({"InArena","InMatch","Friendly","IsFriendly","Friendly1v1","InFriendly","InDuel","InPvpArena","ArenaInvulnerable"}) do
        local v = object:GetAttribute(name)
        if v == true or (type(v) == "number" and v > 0) then return true end
    end
    for _, tag in ipairs({"InArena","PvpArena","Friendly1v1","FriendlyPvp","InMatch","Duel"}) do
        if collection:HasTag(object, tag) then return true end
    end
    return false
end
local function sessionActive(session)
    if not session then return false end
    for _, name in ipairs({"pvpArenaPointer","Arena","Match","MatchPointer","Opponent","Partner"}) do
        local ptr = session:FindFirstChild(name)
        if ptr and ptr:IsA("ObjectValue") and ptr.Value ~= nil then return true end
    end
    for _, name in ipairs({"InArena","InMatch","Active","IsActive","Friendly","IsFriendly","Friendly1v1","InFriendly","InDuel","InPvpArena"}) do
        local v = session:GetAttribute(name)
        if v == true or (type(v) == "number" and v > 0) then return true end
        local child = session:FindFirstChild(name)
        if child and child:IsA("BoolValue") and child.Value == true then return true end
    end
    for _, name in ipairs({"ArenaId","MatchId","pvpArenaId","FriendlyId"}) do
        local v = session:GetAttribute(name)
        if (type(v) == "string" and v ~= "" and v ~= "None" and v ~= "0") or (type(v) == "number" and v > 0) then return true end
        local child = session:FindFirstChild(name)
        if child then
            if child:IsA("StringValue") and child.Value ~= "" and child.Value ~= "None" and child.Value ~= "0" then return true end
            if (child:IsA("IntValue") or child:IsA("NumberValue")) and child.Value > 0 then return true end
        end
    end
    return false
end
local function inArena(player, world)
    local char = player.Character
    if hasArenaFlag(player) or hasArenaFlag(char) then return true end
    local session=player:FindFirstChild("PvpSessionComponent",true)
        or char and char:FindFirstChild("PvpSessionComponent",true)
    if sessionActive(session) then return true end
    if os.clock()-arenaState.At >= 0.25 then
        arenaState.At = os.clock()
        table.clear(arenaState.Members)
        local playersService = game:GetService("Players")
        local storage = game:GetService("ReplicatedStorage")
        local seen = {}
        local function markWho(who)
            if typeof(who) == "Instance" then
                if who:IsA("Player") and who.Parent then
                    arenaState.Members[who.Name], arenaState.Members[who.UserId] = true, true
                elseif who:IsA("Model") then
                    local owner = playersService:GetPlayerFromCharacter(who)
                    if owner then arenaState.Members[owner.Name], arenaState.Members[owner.UserId] = true, true end
                end
            elseif type(who) == "string" and who ~= "" then
                arenaState.Members[who] = true
            elseif type(who) == "number" and who > 0 then
                arenaState.Members[who] = true
            end
        end
        local function walkJson(node, depth)
            if depth > 5 or node == nil then return end
            if type(node) == "string" or type(node) == "number" then markWho(node); return end
            if type(node) ~= "table" then return end
            for _, field in ipairs({"Name","Username","PlayerName","name","username","UserId","userId","id","Id"}) do
                if node[field] ~= nil then markWho(node[field]) end
            end
            for k, v in pairs(node) do
                if type(k) == "string" and playersService:FindFirstChild(k) then arenaState.Members[k] = true end
                if type(v) == "table" or type(v) == "string" or type(v) == "number" then walkJson(v, depth + 1) end
            end
        end
        local function read(arena)
            if not arena or not arena.Parent or seen[arena] then return end
            seen[arena] = true
            for _, folderName in ipairs({"pvpTeamsInfo","Players","Participants","Members"}) do
                local roster = arena:FindFirstChild(folderName)
                for _, team in ipairs(roster and roster:GetChildren() or {}) do
                    if playersService:FindFirstChild(team.Name) then arenaState.Members[team.Name] = true end
                    if team:IsA("ValueBase") then markWho(team.Value) end
                    for _, entry in ipairs(team:GetChildren()) do
                        if playersService:FindFirstChild(entry.Name) then arenaState.Members[entry.Name] = true end
                        if entry:IsA("ValueBase") then markWho(entry.Value) end
                    end
                end
            end
            for _, attr in ipairs({"EncodedPlayerData","EncodedTeamsData"}) do
                local raw = arena:GetAttribute(attr)
                if type(raw) == "string" and #raw <= 65536 then
                    local cached = decoded[arena] and decoded[arena][attr]
                    if not cached or cached.Raw ~= raw then
                        local ok, data = pcall(http.JSONDecode, http, raw)
                        decoded[arena] = decoded[arena] or {}
                        cached = {Raw=raw, Data=ok and type(data) == "table" and data or nil}
                        decoded[arena][attr] = cached
                    end
                    walkJson(cached.Data, 1)
                end
            end
        end
        for _, rootObj in ipairs({world, world:FindFirstChild("Map"), world:FindFirstChild("_WorldOrigin"), storage}) do
            if rootObj then
                for _,name in ipairs({"Arenas","PVPArenas","PvpArenas","FriendlyArenas"}) do
                    local folder=rootObj:FindFirstChild(name)
                    for _,arena in ipairs(folder and folder:GetChildren() or {}) do read(arena) end
                end
            end
        end
        for _, arenaTag in ipairs({"PvpArena","PVPArena","Arena"}) do
            for _, arena in ipairs(collection:GetTagged(arenaTag)) do read(arena) end
        end
        for _, tagSession in ipairs(collection:GetTagged("PvpSessionComponent")) do
            local pointer = tagSession.Parent and tagSession:FindFirstChild("pvpArenaPointer")
            if pointer and pointer:IsA("ObjectValue") then read(pointer.Value) end
        end
    end
    return arenaState.Members[player.Name] == true or arenaState.Members[player.UserId] == true
end
local function inCombat(character)
    local value=character and character:GetAttribute("InCombat")
    return value == true or type(value) == "number" and value > 0 and value < math.huge
end
local function safeZone(player,world)
    local character=player.Character
    local flag=player:GetAttribute("InSafeZone")
    if flag == true or character and character:GetAttribute("InSafeZone") == true then return true end
    local root=character and character:FindFirstChild("HumanoidRootPart")
    local origin=world:FindFirstChild("_WorldOrigin")
    local zones=origin and origin:FindFirstChild("SafeZones")
    if root and not portalRoot(player) then
        for _,zone in ipairs(zones and zones:GetChildren() or {}) do
            if zone:IsA("BasePart") then
                local mesh=zone:FindFirstChildOfClass("SpecialMesh")
                local radius=mesh and mesh.Scale.X/2 or math.max(zone.Size.X,zone.Size.Z)/2
                local delta=root.Position-zone.Position
                if delta.X*delta.X+delta.Z*delta.Z <= radius*radius and math.abs(delta.Y) <= 350 then return true end
            end
        end
    end
    return flag
end
local function protectedTarget(player,world,localPlayer)
    return safeZone(player,world) == true and not (inCombat(player.Character) and inCombat(localPlayer.Character))
end
local function safeHud(player)
    if portalRoot(player) then return false end
    local gui=player:FindFirstChild("PlayerGui")
    local main=gui and gui:FindFirstChild("Main")
    local bottom=main and main:FindFirstChild("BottomHUDList")
    local widget=bottom and bottom:FindFirstChild("SafeZone")
    if not widget or not widget:IsA("GuiObject") or not widget.Visible then return false end
    local parent=widget.Parent
    while parent and parent ~= gui do
        if parent:IsA("GuiObject") and not parent.Visible or parent:IsA("LayerCollector") and not parent.Enabled then return false end
        parent=parent.Parent
    end
    return parent == gui
end
local function validRoot(player, world, localPlayer, minimum, positionOf)
    if not player or player == localPlayer or not player.Parent then return nil end
    if isSkipped(player.UserId) then return nil end
    local target = player.Character
    if target and (target:FindFirstChildOfClass("ForceField")
        or target:FindFirstChild("SafeZoneShield")
        or target:FindFirstChild("SafetyShield")
        or target:FindFirstChild("TempSafeZone")
        or target:GetAttribute("PvpDisabled") == true) then return nil end
    local safe=safeZone(player,world)
    if safe == true and safeHud(localPlayer) or player:GetAttribute("PvpDisabled") == true
        or safe ~= false and not (safe == true and inCombat(target) and inCombat(localPlayer.Character)) then return nil end
    if localPlayer.Team and localPlayer.Team.Name == "Marines" and player.Team == localPlayer.Team then return nil end
    local allies=localPlayer
    for _,name in ipairs({"PlayerGui","Main","Allies","Container","Allies","ScrollingFrame","Frame"}) do allies=allies and allies:FindFirstChild(name) end
    if allies and allies:FindFirstChild(player.Name) then return nil end
    local humanoid = target and target:FindFirstChildOfClass("Humanoid")
    local root = target and target:FindFirstChild("HumanoidRootPart")
    local data = player:FindFirstChild("Data")
    local level = data and data:FindFirstChild("Level")
    local value = level and tonumber(level.Value)
    if not target or not target:IsDescendantOf(world) or not humanoid or humanoid.Health <= 0
        or not root or not root:IsA("BasePart") or not value or value < minimum
        or value >= math.huge or value ~= value or inArena(player,world) then return nil end
    local skipRace=config.SkipRace
    if type(skipRace) == "table" and #skipRace > 0 then
        local race=data and data:FindFirstChild("Race")
        if not race or not race:IsA("StringValue") or not race.Value:match("%S") then return nil end
        if table.find(skipRace,race.Value) then return nil end
    end
    local ignoredFruits = type(config) == "table" and config.IgnoredFruits or nil
    if ignoredFruits then
        local df = data and data:FindFirstChild("DevilFruit")
        if df and df:IsA("StringValue") and df.Value ~= "" then
            local fruitName = df.Value:match("^([^%-]+)")
            if fruitName and ignoredFruits[fruitName] == true then return nil end
        end
    end
    local position, hidden, inside = root.Position, false, false
    if positionOf then position, hidden, inside = positionOf(player, root) end
    if not position then return nil end
    local ownRoot = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
    if not ownRoot or not ((position-ownRoot.Position).Magnitude <= 20000) then return nil end
    if inside or portalRoot(localPlayer) then
        if not ((position-ownRoot.Position).Magnitude <= 2500) then return nil end
    elseif not hidden and portalRoot(player) then return nil end
    return root, position, hidden
end
local function selectTarget(players, world, localPlayer, positionOf)
    local character = localPlayer.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local data = localPlayer:FindFirstChild("Data")
    local level = data and data:FindFirstChild("Level")
    if not root or not level then return nil end
    local minimum = math.max(1, level.Value - 500)
    local closest, shortest = nil, math.huge
    for _, player in ipairs(players:GetPlayers()) do
        local targetRoot, position = validRoot(player, world, localPlayer, minimum, positionOf)
        if not targetRoot then continue end
        local distance = (position - root.Position).Magnitude
        if distance < shortest then
            closest, shortest = player, distance
        end
    end
    return closest
end
return selectTarget, validRoot, portalRoot, protectedTarget
end)()
local createDodge = (function()
return function(player, state, config)
    -- Legacy windows describe cast warnings, not server hitbox lifetimes.
    local skills = {
        ["10122845177"]=2.6, ["10154571789"]=2.6, ["10154752861"]=2.6, ["14798233012"]=1.8, ["14798234117"]=1.8,
        ["14798235968"]=1.6, ["10154778608"]=1.8, ["14079470792"]=1.4, ["14079474280"]=1.4, ["14079478264"]=1.4,
        ["15492099877"]=1.5, ["15492101105"]=1.5, ["15492102747"]=1.5, ["15492105412"]=1.5, ["14468670599"]=1.5,
        ["14468672805"]=1.5, ["14469249414"]=1.5, ["14468663966"]=1.6, ["14468667953"]=1.6, ["14430460557"]=1.5,
        ["14430459116"]=1.5, ["14414957163"]=1.3, ["14414959463"]=1.3, ["16879904246"]=1.5,
        ["16879906121"]=1.5, ["16879908929"]=1.6, ["16879911128"]=1.6, ["14413597319"]=1.5, ["14413595232"]=1.5,
        ["10275674268"]=1.5, ["10275672299"]=1.5, ["13804825021"]=2.0, ["18839106750"]=1.8, ["18839110167"]=1.8,
        ["18839108899"]=1.8, ["132631680007726"]=1.4, ["138191973256946"]=1.6, ["120062455718895"]=1.6, ["11499949783"]=1.6,
        ["11499950640"]=1.6, ["99312843643160"]=1.6, ["90723453299726"]=1.6, ["111868083867689"]=1.6, ["138039048812915"]=1.6,
        ["118303821838801"]=1.3, ["118395194339815"]=1.3, ["124362025888361"]=1.5, ["106453481139698"]=1.5, ["81603789297538"]=1.4,
        ["119789940874696"]=1.4, ["96627481501990"]=1.5, ["80438465362993"]=1.5, ["70713004641951"]=1.5, ["106844718128273"]=1.5,
        ["138200689375310"]=1.6, ["76860124531155"]=1.6, ["10712570495"]=1.6, ["10712571628"]=1.6, ["10706004707"]=1.8,
        ["10707193716"]=1.8, ["10717715930"]=2.4, ["10716444643"]=2.4, ["10717714800"]=2.4, ["10717713504"]=2.0,
        ["10592880188"]=2.8, ["10592881804"]=2.8, ["10481693883"]=2.4, ["10366125508"]=2.0, ["5608333059"]=2.0,
        ["10366121145"]=2.2, ["11542374730"]=1.5, ["11839435734"]=3.0, ["15621833251"]=1.6, ["15621833681"]=1.6,
        ["15621826885"]=1.6, ["15694698704"]=1.8, ["15621831356"]=1.8, ["15621832499"]=1.8, ["15621828749"]=1.8,
        ["15621829492"]=1.8, ["15621830847"]=1.6, ["15621830338"]=1.6, ["15677421700"]=1.6, ["15621914473"]=1.6,
        ["15621831942"]=1.5, ["15621827646"]=1.5, ["139058639617273"]=1.6, ["111887783092109"]=1.6, ["78488184324185"]=1.6,
        ["102200030357646"]=1.6, ["129050138112991"]=1.8, ["88155642766474"]=1.8, ["77788588207360"]=1.6, ["136321943686041"]=1.6,
        ["116650605830578"]=1.6, ["136819197456606"]=1.6, ["119100123951058"]=1.8, ["122348067046941"]=1.8, ["118515552611093"]=1.8,
        ["15642378746"]=1.8, ["15642381385"]=1.8, ["15642382945"]=1.8, ["15642400359"]=1.8, ["16619886285"]=1.8,
        ["15642401852"]=1.8, ["15642398427"]=2.4, ["16879896073"]=1.8, ["16879898034"]=1.8, ["15642395124"]=1.8,
        ["16997476215"]=2.2, ["87360463220625"]=2.0, ["127176757592966"]=2.0, ["138280909440170"]=2.0, ["95617863426914"]=2.0,
        ["108231175451959"]=2.5, ["115521870386376"]=2.5, ["74122393119558"]=2.0, ["112249813010627"]=2.0, ["107542559904350"]=2.0,
        ["123158414288604"]=1.5, ["80384227402468"]=1.5, ["119258933500509"]=1.5, ["11904832025"]=3.5, ["129892669830500"]=3.0,
        ["90689055020778"]=3.0, ["11837258264"]=2.4, ["12543855104"]=1.4, ["12543857955"]=1.4, ["12559457557"]=2.2,
    }
    local sounds = {['11848251206']=true, ['73482401425515']=true, ['11848254064']=true}
    local api, connections, rigGroups = {}, {}, {}
    local target, character, own, stopped, returning, snap = nil, nil, nil, false, false, false
    local enemyUntil, stunUntil, wasStunned, seen, lastSkill = 0, 0, false, {}, nil
    local function disconnect(list)
        for _, c in ipairs(list) do c:Disconnect() end
        table.clear(list)
    end
    local function reset(status)
        enemyUntil, stunUntil, returning, snap, wasStunned = 0, 0, false, false, false
        table.clear(seen)
        lastSkill=nil
        state.DodgeBusy, state.DodgeLocked, state.DodgeStatus = false, false, status or 'FOLLOW'
        state.DodgeReason,state.DodgeUntil = nil,0
    end
    local function suspended()
        return stopped or config.AutoDodge == false or not state.Ready or state.HopBusy or state.TravelBusy
            or state.PortalHold or state.V4Busy or state.TargetInPortalX
    end
    local function current()
        return target and target.Parent and state.Target == target and target.Character == character
            and player.Character == own and character and own
    end
    local function warn(id, duration, elapsed)
        if suspended() or not current() then return end
        local root, part = own:FindFirstChild('HumanoidRootPart'), character:FindFirstChild('HumanoidRootPart')
        local hum = own:FindFirstChildOfClass('Humanoid')
        if not root or not part or not hum or hum.Health <= 0 or (root.Position-part.Position).Magnitude > 250
            or root:GetAttribute('PortaledToAnotherDimension') or part:GetAttribute('PortaledToAnotherDimension') then return end
        local now = os.clock()
        local expiry = now + duration + 0.15 - (elapsed or 0)
        if expiry <= now then return end
        local previous = seen[id]
        if previous and (now-previous.At < 0.2 or (id == '11839435734' or id == '10122845177') and now < previous.Until) then return end
        seen[id] = {At=now, Until=expiry}
        if now >= enemyUntil then state.DodgeCycle=(state.DodgeCycle or 0)+1 end
        if now >= math.max(enemyUntil,stunUntil) and not returning then snap = true end
        enemyUntil = math.max(enemyUntil,expiry)
        lastSkill=id
        if not state.NativeSkillMotion then state.DodgeBusy, state.DodgeStatus = true, 'EVADE' end
    end
    local function connect(list, signal, callback) list[#list+1] = signal:Connect(callback) end
    local function watch(container, list, isRig)
        local bound = setmetatable({}, {__mode='k'})
        local function add(obj)
            if bound[obj] then return end
            bound[obj] = true
            if obj:IsA('Animator') then
                local function played(track)
                    if not current() or not obj:IsDescendantOf(container) then return end
                    local id = track.Animation and tostring(track.Animation.AnimationId):match('%d+')
                    if not track.IsPlaying or not skills[id] or track.Priority == Enum.AnimationPriority.Idle or track.Priority == Enum.AnimationPriority.Movement
                        or id == '10122845177' and track.Speed > 0 and track.Speed < 0.25 then return end
                    warn(id,skills[id],track.TimePosition/math.max(track.Speed,0.01))
                end
                connect(list,obj.AnimationPlayed,played)
                for _, track in ipairs(obj:GetPlayingAnimationTracks()) do played(track) end
            elseif obj:IsA('Sound') and (sounds[tostring(obj.SoundId):match('%d+')] or obj.Name == 'PortalV'
                or obj.Name == 'DivinePortalV' or obj.Name == 'PortalVTeleport') then
                local function playing()
                    if obj.IsPlaying and obj:IsDescendantOf(container) then warn('11839435734',3) end
                end
                connect(list,obj:GetPropertyChangedSignal('Playing'),playing)
                playing()
            elseif obj.Name == 'RaceTransformed' and obj:IsA('BoolValue') then
                local previous = obj.Value
                connect(list,obj:GetPropertyChangedSignal('Value'),function()
                    if obj.Value and not previous and obj:IsDescendantOf(container) then warn('10122845177',2.6) end
                    previous = obj.Value
                end)
            elseif not isRig and obj.Name == 'TransformedRigObject' and obj:IsA('ObjectValue') then
                local group = {}
                rigGroups[#rigGroups+1] = group
                local function changed()
                    disconnect(group)
                    if current() and obj:IsDescendantOf(container) and obj.Value then watch(obj.Value,group,true) end
                end
                connect(list,obj:GetPropertyChangedSignal('Value'),changed)
                connect(list,obj.AncestryChanged,changed)
                changed()
            end
        end
        for _, obj in ipairs(container:GetDescendants()) do add(obj) end
        connect(list,container.DescendantAdded,add)
    end
    function api:Update()
        local nextTarget = not stopped and config.AutoDodge ~= false and state.Ready and not state.HopBusy and state.Target or nil
        if nextTarget and not nextTarget.Parent then nextTarget = nil end
        local nextCharacter = nextTarget and nextTarget.Character
        if target ~= nextTarget or character ~= nextCharacter or own ~= player.Character then
            disconnect(connections)
            for _, group in ipairs(rigGroups) do disconnect(group) end
            table.clear(rigGroups)
            target, character, own = nextTarget, nextCharacter, player.Character
            reset()
            if character and own then watch(character,connections,false) end
        end
        if suspended() or not current() then reset('YIELD'); return end
        local root, part = own:FindFirstChild('HumanoidRootPart'), character:FindFirstChild('HumanoidRootPart')
        local hum, otherHum = own:FindFirstChildOfClass('Humanoid'), character:FindFirstChildOfClass('Humanoid')
        if not root or not part or not hum or hum.Health <= 0 or not otherHum or otherHum.Health <= 0
            or root:GetAttribute('PortaledToAnotherDimension') or part:GetAttribute('PortaledToAnotherDimension') then reset('WAIT CHARACTER'); return end
        local now, distance = os.clock(), (root.Position-part.Position).Magnitude
        if distance ~= distance or distance > 2500 then reset(); return end
        local flag = own:FindFirstChild('Stun')
        -- Micro-stuns still block combo input; only a substantial hit starts a sky dodge.
        local stun = flag and flag:IsA('ValueBase') and tonumber(flag.Value) or 0
        local stunned = stun >= 0.25
        local grabbed = own:FindFirstChild('SHV2CGrabbed') or own:FindFirstChild('MagnetLanding')
        state.DodgeLocked = root.Anchored or grabbed ~= nil
        if (stunned or grabbed) and distance <= 250 then
            if not wasStunned then snap = true end
            stunUntil = now+0.5
        end
        wasStunned = stunned or grabbed ~= nil
        state.DodgeBusy = returning and distance > 100 or now < math.max(enemyUntil,stunUntil)
        state.DodgeUntil = math.max(enemyUntil,stunUntil)
        state.DodgeReason = grabbed and 'GRAB' or now < stunUntil and 'STUN' or now < enemyUntil and 'SKILL '..tostring(lastSkill) or returning and 'RETURN' or nil
        if state.DodgeLocked then state.DodgeBusy, state.DodgeStatus = true, 'WAIT STUN LOCK'
        elseif state.NativeSkillMotion then state.DodgeBusy, state.DodgeStatus = false, 'WAIT NATIVE SKILL'
        elseif not state.DodgeBusy then state.DodgeStatus,state.DodgeReason = 'FOLLOW',nil end
    end
    function api:IsBusy()
        return not suspended() and current() and not state.NativeSkillMotion and state.DodgeBusy == true
    end
    function api:CanShoot()
        return not suspended() and current() and not state.HopEscape and not state.NativeSkillMotion
            and not state.DodgeLocked and os.clock() < enemyUntil and os.clock() >= stunUntil
    end
    function api:Step(root, part, followGoal, hold)
        if hold or suspended() or not current() then reset('YIELD'); return end
        if state.NativeSkillMotion or state.DodgeLocked then return end
        if state.DodgeBusy and state.Casting then state.DodgeStatus = 'WAIT KEY RELEASE'; return root.Position end
        if os.clock() < math.max(enemyUntil,stunUntil) then
            local goal = part.Position+Vector3.new(55,120,35)
            local teleport = snap and (root.Position-part.Position).Magnitude <= 160
            snap, returning = false, true
            state.DodgeBusy, state.DodgeStatus = true, 'EVADE'
            return goal, teleport
        end
        snap = false
        if returning and (root.Position-part.Position).Magnitude > 6 then
            state.DodgeBusy, state.DodgeStatus = (root.Position-part.Position).Magnitude > 100, 'RETURN'
            return followGoal
        end
        returning = false
        state.DodgeBusy, state.DodgeStatus = false, 'FOLLOW'
    end
    function api:Stop()
        stopped = true
        self:Update()
        reset('STOPPED')
    end
    reset()
    return api
end
end)()
local createFixLag = (function()
return function(player, state, config)
    local world, lighting = game:GetService("Workspace"), game:GetService("Lighting")
    local api = {Status = config.BoostFPS == false and "DISABLED" or "WAIT READY", Running = false, Done = false,
        Stats = {Scanned = 0, Changed = 0, Destroyed = 0, Errors = 0}}
    local stopped, started, worker = false, false, nil
    local tintConnection, tintJobs = nil, {}
    state.FixLag = api
    local disable = {ParticleEmitter=true, Trail=true, Beam=true, Fire=true, Smoke=true, Sparkles=true,
        PointLight=true, SpotLight=true, SurfaceLight=true}
    local remove = {Clouds=true, SurfaceAppearance=true}
    local function set(object, properties)
        local changed = false
        for property, value in pairs(properties) do
            if pcall(function() object[property] = value end) then changed = true else api.Stats.Errors += 1 end
        end
        return changed
    end
    local function destroy(object)
        if pcall(object.Destroy, object) then api.Stats.Destroyed += 1 else api.Stats.Errors += 1 end
    end
    local function portalTint(object)
        if object.Parent == lighting and object.ClassName == "ColorCorrectionEffect" and object.Name == "PortalZColorInvert" and object.Enabled then
            if set(object, {Enabled=false}) then api.Stats.Changed += 1 end
        end
    end
    local function optimize(object)
        if not object.Parent then return end
        api.Stats.Scanned += 1
        local class, changed = object.ClassName, false
        if object:IsA("BasePart") then
            changed = set(object, {Material=Enum.Material.SmoothPlastic, Reflectance=0, CastShadow=false})
            if class == "MeshPart" then changed = set(object, {TextureID=""}) or changed end
        elseif class == "SpecialMesh" then changed = set(object, {TextureId=""})
        elseif disable[class] then changed = set(object, {Enabled=false})
        elseif class == "ColorCorrectionEffect" then portalTint(object)
        elseif remove[class] then destroy(object)
        elseif class == "Explosion" then changed = set(object, {Visible=false}) end
        -- Keep Highlight/SelectionBox, animations, sounds and combat objects intact.
        if changed then api.Stats.Changed += 1 end
    end
    function api:Start()
        if stopped or started or config.BoostFPS == false then return end
        started, self.Running, self.Status = true, true, "SCANNING"
        worker = task.defer(function()
            tintConnection = lighting.ChildAdded:Connect(function(object)
                if not object:IsA("ColorCorrectionEffect") then return end
                local thread
                thread = task.defer(function()
                    tintJobs[thread] = nil
                    if not stopped and config.BoostFPS ~= false then portalTint(object) end
                end)
                tintJobs[thread] = true
            end)
            pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
            pcall(function() settings().Rendering.EditQualityLevel = Enum.QualityLevel.Level01 end)
            set(lighting, {GlobalShadows=false, ShadowSoftness=0})
            if lighting.Brightness == -1 then set(lighting, {Brightness=3}) end
            set(world, {GlobalWind=Vector3.zero})
            local terrain = world:FindFirstChildOfClass("Terrain")
            if terrain then set(terrain, {WaterWaveSize=0, WaterWaveSpeed=0, WaterReflectance=0, WaterTransparency=1}) end
            local scripts = player and player:FindFirstChild("PlayerScripts")
            for _, name in ipairs({"NewIslandLOD", "IslandLOD"}) do
                local script = scripts and scripts:FindFirstChild(name)
                if script then destroy(script) end
            end
            local ok, descendants = pcall(game.GetDescendants, game)
            if not ok then
                self.Stats.Errors += 1
                self.Running, self.Status, self.Error, worker = false, "SCAN ERROR", tostring(descendants), nil
                return
            end
            for index, object in ipairs(descendants) do
                if stopped or config.BoostFPS == false then self.Running, self.Status, worker = false, "CANCELLED", nil; return end
                if not pcall(optimize, object) then self.Stats.Errors += 1 end
                if index % 300 == 0 then task.wait(0.03) end
            end
            self.Running, self.Done, self.Status, worker = false, true, "DONE", nil
        end)
    end
    function api:Stop()
        stopped = true
        if worker and worker ~= coroutine.running() then pcall(task.cancel, worker) end
        worker, self.Running = nil, false
        if tintConnection then tintConnection:Disconnect(); tintConnection = nil end
        for thread in pairs(tintJobs) do pcall(task.cancel, thread) end
        table.clear(tintJobs)
        if not self.Done and self.Status ~= "SCAN ERROR" and self.Status ~= "DISABLED" then self.Status = "CANCELLED" end
    end
    return api
end
end)()
local createV3 = (function()
return function(player, storage, state, config)
    local api, stopped, nextTry = {}, false, 0
    local names = {"Last Resort", "Agility", "Water Body", "Heavenly Blood", "Heightened Senses", "Energy Core", "Primordial Reign"}
    function api:Update()
        if stopped then return end
        if config.AutoV3 == false then state.V3Status = "DISABLED"; return end
        if state.PvpEnabling then state.V3Status = "WAIT ENABLE PVP"; return end
        if not state.Ready or state.InCombat ~= true or state.HopBusy or state.HopEscape then state.V3Status = "WAIT COMBAT"; return end
        if state.V4Busy or state.NativeSkillMotion then state.V3Status = "WAIT NATIVE/V4"; return end
        if state.TravelBusy or state.PortalHold or state.TargetInPortalX then state.V3Status = "WAIT TRAVEL/PORTAL"; return end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then state.V3Status = "WAIT CHARACTER"; return end
        local target=state.Target
        local enemy=target and target.Parent and target ~= player and target.Character
        local enemyHum=enemy and enemy:FindFirstChildOfClass("Humanoid")
        local root,part=character:FindFirstChild("HumanoidRootPart"),enemy and enemy:FindFirstChild("HumanoidRootPart")
        if not root or not part or not enemyHum or not (enemyHum.Health > 0) then state.V3Status="WAIT TARGET";return end
        local range=type(config.Combo) == "table" and tonumber(config.Combo.Range) or 35
        range=range == range and math.abs(range) < math.huge and math.clamp(range,4,700) or 35
        if not ((root.Position-part.Position).Magnitude <= range) then state.V3Status="WAIT RANGE";return end
        if os.clock() < nextTry then return end
        local backpack, ability = player:FindFirstChild("Backpack"), nil
        for _, name in ipairs(names) do
            ability = character:FindFirstChild(name) or backpack and backpack:FindFirstChild(name)
            if ability then break end
        end
        if not ability then state.V3Status = "NO V3"; return end
        local remotes = storage:FindFirstChild("Remotes")
        local remote = remotes and remotes:FindFirstChild("CommE")
        if not remote or not remote:IsA("RemoteEvent") then state.V3Status = "NO COMM E"; return end
        nextTry = os.clock()+1
        local ok = pcall(function() remote:FireServer("ActivateAbility") end)
        state.V3Status = ok and "REQUESTED" or "REQUEST ERROR"
    end
    function api:Stop() stopped = true; state.V3Status = "STOPPED" end
    state.V3Status = "WAIT COMBAT"
    return api
end
end)()
local createMovement = (function()
local createCastMovers=(function()
return function(player,state,getSkillState)
    local api,entries={},{}
    local module,original,wrapper,root,goal,at,speed
    local stopped,nextCheck=false,0
    local function alive(entry,record)
        return not entry.Removing and record.Root.Parent == record.Character and record.Character == player.Character
    end
    local function allowed()
        local character=player.Character
        local stun=character and character:FindFirstChild("Stun")
        local stunAttribute=character and character:GetAttribute("Stun")
        return not stopped and state.Ready and not state.NativeSkillMotion and not state.V4Busy
            and not state.TravelBusy and not state.PortalHold and root and root.Parent == character and not root.Anchored
            and not character:FindFirstChild("SHV2CGrabbed") and not character:FindFirstChild("MagnetLanding")
            and (tonumber(character:GetAttribute("DisableMovementServer")) or 0) <= 0
            and (not stun or stun.Value ~= true and (tonumber(stun.Value) or 0) <= 0)
            and stunAttribute ~= true and (tonumber(stunAttribute) or 0) <= 0 and os.clock()-at < 0.12
    end
    local function value(record)
        if not allowed() or root ~= record.Root or root.Position.Y <= -100000 or goal.Position.Y <= -100000 then return end
        if record.Kind == "BodyVelocity" then
            local delta=goal.Position-root.Position
            return delta.Magnitude > 0.001 and delta.Unit*math.min(speed or 0,delta.Magnitude/0.12) or Vector3.zero
        end
        return record.Kind == "BodyGyro" and goal or goal.Position
    end
    local function track(entry,kind,part)
        if type(entry) ~= "table" or type(entry.Values) ~= "table" or type(entry.Set) ~= "function" or entries[entry] then return end
        local property=kind == "BodyVelocity" and "Velocity" or kind == "BodyGyro" and "CFrame" or "Position"
        local record={Root=part,Character=part.Parent,Kind=kind,Set=entry.Set,RawSet=rawget(entry,"Set"),Desired=entry.Values[property]}
        record.Wrapper=function(object,desired,...)
            record.Desired=desired
            local replacement=alive(object,record) and value(record) or nil
            record.Overridden=replacement ~= nil
            return record.Set(object,replacement or desired,...)
        end
        entry.Set=record.Wrapper;entries[entry]=record
    end
    function api:Update()
        if stopped or not state.Ready or module or os.clock() < nextCheck then return end
        nextCheck=os.clock()+0.5
        local loaded=getSkillState().GetBodyMover()
        if type(loaded) ~= "table" or type(loaded.new) ~= "function" or type(loaded.GetActive) ~= "function"
            or type(loaded:GetActive(player.Character)) ~= "table" then return end
        local ok,manager=pcall(loaded.new,player.Character)
        local meta=ok and type(manager) == "table" and getmetatable(manager)
        loaded=type(meta) == "table" and meta.__index
        if type(loaded) ~= "table" or type(loaded.Create) ~= "function" then return end
        module,original=loaded,loaded.Create
        wrapper=function(manager,kind,data,...)
            local owned=false
            for level=2,6 do
                local source=debug.info(level,"s")
                if not source then break end
                if source:find("PlayerGui.MovesetModules.",1,true) then owned=true;break end
            end
            local entry=original(manager,kind,data,...)
            local part=manager.Parent
            if not stopped and part and part.Parent == player.Character and owned
                and (kind == "BodyPosition" or kind == "BodyVelocity" or kind == "BodyGyro") then track(entry,kind,part) end
            return entry
        end
        module.Create=wrapper
    end
    function api:Release()
        root,goal,at,speed=nil,nil,nil,nil
        state.CastMoverCount=0
        for entry,record in pairs(entries) do
            if record.Overridden and record.Desired ~= nil and alive(entry,record) then pcall(record.Set,entry,record.Desired) end
            record.Overridden=false
        end
    end
    function api:Follow(part,frame,rate)
        root,goal,at,speed=part,frame,os.clock(),rate
        if not allowed() then self:Release();return end
        local count=0
        for entry,record in pairs(entries) do
            if alive(entry,record) then
                local replacement=value(record)
                if replacement then record.Set(entry,replacement);record.Overridden=true;count+=1 end
            else
                if rawget(entry,"Set") == record.Wrapper then entry.Set=record.RawSet end
                entries[entry]=nil
            end
        end
        state.CastMoverCount=count
    end
    function api:Stop()
        if stopped then return end
        self:Release();stopped=true
        if module and module.Create == wrapper then module.Create=original end
        for entry,record in pairs(entries) do if rawget(entry,"Set") == record.Wrapper then entry.Set=record.RawSet end end
        table.clear(entries);state.CastMoverCount=0
    end
    return api
end
end)()
return function(runService, world, players, state, validTarget, routing, positionOf, getSkillState, config)
    local api, collisions = {}, {}
    local root, humanoid, savedStand, savedRotate, savedSeated, attachment, align, orientation, added, targetPart, side
    local hopSky, skyRoot, v4Hold, waterHold
    local observedHumanoid, deathHandled, enemy, enemyAt
    local watchTarget, watchChar, watchHum, prevHealth, minHealth, prevKen, hadKenBreak, lastAttacks, engagedSince, immuneHits
    state.SkippedTargets = state.SkippedTargets or {}
    local function resetDamageWatch()
        watchTarget, watchChar, watchHum = nil, nil, nil
        prevHealth, minHealth, prevKen, hadKenBreak = nil, nil, nil, false
        lastAttacks, engagedSince, immuneHits = 0, nil, 0
        state.ZeroDamageHits, state.ZeroDamageTimer = 0, 0
    end
    local function attackCounter()
        local dbg = state.ComboDebug
        return (dbg and dbg.Accepted or 0) + (dbg and dbg.M1Requests or 0) + (state.DodgeGunShots or 0) + (state.M1FruitHits or 0)
    end
    local function checkDamageWatch(myRoot)
        local target = state.Target
        local targetChar = target and target.Parent and target.Character
        local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
        local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
        if not state.Ready or state.HopBusy or state.HopEscape or state.TravelBusy or state.PortalActive or state.GravityTpActive
            or not myRoot or not target or not targetChar or not targetHum or targetHum.Health <= 0 or not targetRoot then
            resetDamageWatch(); return
        end
        local hp = targetHum.Health
        local kenActive = target:GetAttribute("KenActive") == true
        local kenLeft = tonumber(target:GetAttribute("KenDodgesLeft"))
        local kenBroken = targetChar:FindFirstChild("KenDisabled") ~= nil
        local total = attackCounter()
        if watchTarget ~= target or watchChar ~= targetChar or watchHum ~= targetHum then
            watchTarget, watchChar, watchHum = target, targetChar, targetHum
            prevHealth, minHealth, prevKen, hadKenBreak = hp, hp, kenLeft, kenBroken
            lastAttacks, engagedSince, immuneHits = total, nil, 0
            state.ZeroDamageHits, state.ZeroDamageTimer = 0, 0
            return
        end
        if state.TargetInPortalX or targetChar:FindFirstChildOfClass("ForceField") then
            engagedSince, immuneHits, minHealth, lastAttacks = nil, 0, hp, total
            prevHealth, prevKen, hadKenBreak = hp, kenLeft, kenBroken
            state.ZeroDamageHits, state.ZeroDamageTimer = 0, 0
            return
        end
        local damaged = hp < prevHealth - 0.5 or hp < minHealth - 0.5
        local kenUsed = (kenActive and kenLeft and prevKen and kenLeft < prevKen - 0.1) or (kenBroken and not hadKenBreak)
        if damaged or kenUsed then
            engagedSince, immuneHits, minHealth = nil, 0, hp
        else
            local dist = (myRoot.Position - targetRoot.Position).Magnitude
            if dist > 140 then
                engagedSince, immuneHits = nil, 0
            elseif dist <= 100 then
                if total > lastAttacks then
                    immuneHits += (total - lastAttacks)
                    engagedSince = engagedSince or os.clock()
                end
                if engagedSince and immuneHits >= 4 and (os.clock() - engagedSince) >= 4.5 then
                    state.ZeroDamageSkips = (state.ZeroDamageSkips or 0) + 1
                    resetDamageWatch()
                    if state.SkipTarget then state:SkipTarget(90, "0 DMG") end
                    return
                end
            end
        end
        prevHealth, prevKen, hadKenBreak, lastAttacks = hp, kenLeft, kenBroken, total
        state.ZeroDamageHits = immuneHits
        state.ZeroDamageTimer = engagedSince and (os.clock() - engagedSince) or 0
    end
    local swim, originalSwim, swimWrapper, nextSwimCheck, stopped = nil,nil,nil,0,false
    local castMovers=createCastMovers(players.LocalPlayer,state,getSkillState)
    local function release()
        castMovers:Release()
        if added then added:Disconnect(); added = nil end
        if align then align:Destroy(); align = nil end
        if orientation then orientation:Destroy(); orientation = nil end
        if attachment then attachment:Destroy(); attachment = nil end
        if humanoid and humanoid.Parent then
            humanoid.PlatformStand, humanoid.AutoRotate = savedStand, savedRotate
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, savedSeated)
        end
        if root and root.Parent then
            root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
        end
        for part, original in pairs(collisions) do if part.Parent then part.CanCollide = original end end
        table.clear(collisions)
        root, humanoid, targetPart, side, v4Hold, waterHold = nil, nil, nil, nil, nil, nil
        state.HopSkyReady = false
    end
    local function track(part)
        if root and part:IsA("BasePart") and part:IsDescendantOf(root.Parent) and collisions[part] == nil then
            collisions[part] = part.CanCollide
            part.CanCollide = false
        end
    end
    local connection = runService.PreSimulation:Connect(function(dt)
        if state.Trace then state.Trace("Movement","UPDATE CAST MOVERS") end
        castMovers:Update()
        local player = players.LocalPlayer
        local character = player and player.Character
        local myRoot = character and character:FindFirstChild("HumanoidRootPart")
        local myHumanoid = character and character:FindFirstChildOfClass("Humanoid")
        state.MoveY=myRoot and myRoot.Position.Y
        -- Reapply before early returns: native movement may restore collisions between frames.
        for part, original in pairs(collisions) do
            if character and part:IsDescendantOf(character) then part.CanCollide = false
            else
                if part.Parent then part.CanCollide = original end
                collisions[part] = nil
            end
        end
        if observedHumanoid ~= myHumanoid then
            observedHumanoid,deathHandled,enemy,enemyAt = myHumanoid,false,nil,nil
        end
        if myHumanoid then
            if myHumanoid.Health <= 0 then
                -- shortcut: skip the engaged target on death; use a server killer record when available.
                if not deathHandled and enemy and (state.InCombat or os.clock()-enemyAt < 8) then
                    state.SkippedTargets[enemy.UserId],state.LastSkipped = true,enemy.Name
                end
                deathHandled = true
            elseif state.Ready then
                if state.Target and (state.Casting or state.InCombat) then enemy,enemyAt = state.Target,os.clock() end
                if myHumanoid.Health < config.LowHp and not state.HealthRetreat then
                    state.HealthRetreat = true
                    if routing then routing:Cancel("LOW HP") end
                end
                if state.HealthRetreat then
                    state.HopEscape,state.Target = true,nil
                end
            end
        end
        checkDamageWatch(myRoot)
        if state.Trace then state.Trace("Movement","PORTAL SCOPE / DODGE / ATTACK") end
        if state.UpdatePortalScope then state:UpdatePortalScope() end
        state.Dodge:Update()
        if state.UpdateAttack then state:UpdateAttack() end
        local data = player and player:FindFirstChild("Data")
        local level = data and data:FindFirstChild("Level")
        local value = level and tonumber(level.Value)
        local escaping = state.HopEscape == true
        if escaping then state.Target = nil end
        if not escaping then hopSky, skyRoot, state.HopSkyReady = nil, nil, false end
        if state.Ready and not swim and getSkillState and os.clock() >= nextSwimCheck then
            nextSwimCheck = os.clock()+0.5
            local module = getSkillState().GetSwimSurface()
            if type(module) == "table" and type(module.get) == "function" then
                swim, originalSwim = module, module.get
                swimWrapper = function(char,position,...)
                    if not stopped and state.Ready and char == player.Character and typeof(position) == "Vector3" and position.Y <= -100000 then
                        local result = table.pack(originalSwim(char,position,...))
                        result[5],result.n = false,math.max(result.n,5)
                        state.HiddenRootProtected = (state.HiddenRootProtected or 0)+1
                        return table.unpack(result,1,result.n)
                    end
                    return originalSwim(char,position,...)
                end
                swim.get = swimWrapper
            end
        end
        if state.NativeSkillMotion and state.Ready and root == myRoot and humanoid == myHumanoid and myHumanoid and myHumanoid.Health > 0 then
            if state.Trace then state.Trace("Movement","WAIT NATIVE MOTION") end
            castMovers:Release()
            if align then align.Enabled = false end
            if orientation then orientation.Enabled = false end
            state.MovementStatus = "NATIVE MOTION"
            return
        end
        if state.HopBusy and not escaping or not state.Ready or not player or player:GetAttribute("LoadComplete") == false
            or not player.Team or player.Team.Name ~= state.Team or not character or not character:IsDescendantOf(world) or not myRoot
            or not myRoot:IsA("BasePart") or (myRoot.Anchored and not state.TravelBusy) or not myHumanoid or myHumanoid.Health <= 0
            or not value or value <= 0 or value >= math.huge or value ~= value then
            if routing then routing:Cancel("WAIT CHARACTER") end
            state.MovementStatus = "WAIT CHARACTER/ANCHOR"
            release(); return
        end
        local part, position
        if state.Trace then state.Trace("Movement","VALIDATE TARGET / HOP") end
        if escaping then
            if player:GetAttribute("InSafeZone") == true then
                if routing and state.TravelStatus ~= "HOP SAFEZONE" then routing:Cancel("HOP SAFEZONE") end
                release(); hopSky,skyRoot = nil,nil
                state.TravelStatus = "HOP SAFEZONE"
                return
            end
            if myRoot.Anchored or state.V4Busy or state.Casting or state.NativeSkillMotion or character:FindFirstChild("SHV2CGrabbed")
                or character:FindFirstChild("MagnetLanding") or (tonumber(character:GetAttribute("DisableMovementServer")) or 0) > 0 then release(); return end
            if skyRoot ~= myRoot then hopSky, skyRoot = myRoot.Position + Vector3.new(0, 1000, 0), myRoot end
            part, position = myRoot, hopSky
        elseif state.PortalActive or state.GravityTpActive then
            part,position=myRoot,myRoot.Position
        else
            part, position = validTarget(state.Target, world, player, math.max(1, value - 500), positionOf)
        end
        if not part and not escaping and state.AttackMode == "FruitInstantKill" and not state.Target and state.M1WaterSkipped then
            part,position=myRoot,myRoot.Position
        end
        if not part or type(dt) ~= "number" or dt <= 0 or dt >= math.huge or dt ~= dt then
            if routing then routing:Cancel("WAIT TARGET") end
            state.MovementStatus = "WAIT TARGET"
            release(); return
        end
        if state.DodgeLocked then release(); return end
        if not position then
            if routing then routing:Cancel("WAIT PORTAL X POSITION") end
            release(); return
        end
        local distance = (myRoot.Position - position).Magnitude
        if state.Trace then state.Trace("Movement","WATER / ALIGN / ROUTING") end
        if distance ~= distance or distance >= math.huge then release(); return end
        local waterFloor,waterSnapFloor
        if not escaping and not state.InPortalV and getSkillState and not state.TravelBusy and not state.PortalHold
            and not character:FindFirstChild("SHV2CGrabbed") and not character:FindFirstChild("MagnetLanding")
            and not myRoot:GetAttribute("PortaledToAnotherDimension") and (tonumber(character:GetAttribute("DisableMovementServer")) or 0) <= 0 then
            local height = getSkillState().WaterHeight(myRoot.Position)
            state.WaterY=height
            local floor = height and height+5.5
            waterSnapFloor=floor and floor+2
            if floor and position.Y >= floor and myRoot.Position.Y >= floor-150 then
                waterFloor = floor+2
                if myRoot.Position.Y < floor then
                    myRoot.CFrame = myRoot.CFrame + Vector3.new(0,waterFloor-myRoot.Position.Y,0)
                    local velocity=myRoot.AssemblyLinearVelocity
                    myRoot.AssemblyLinearVelocity = Vector3.new(velocity.X,math.max(0,velocity.Y),velocity.Z)
                    if myHumanoid:GetState() == Enum.HumanoidStateType.Swimming then myHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end
                    state.WaterRecoveries = (state.WaterRecoveries or 0)+1
                end
            end
        end
        if root ~= myRoot or targetPart ~= part or not align or align.Parent ~= myRoot
            or not attachment or attachment.Parent ~= myRoot or not orientation or orientation.Parent ~= myRoot then
            release()
            root, humanoid, targetPart = myRoot, myHumanoid, part
            savedStand, savedRotate = humanoid.PlatformStand, humanoid.AutoRotate
            savedSeated = humanoid:GetStateEnabled(Enum.HumanoidStateType.Seated)
            humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
            humanoid.PlatformStand, humanoid.AutoRotate = true, false
            local offset = root.Position - position
            side = Vector3.new(offset.X, 0, offset.Z)
            side = side.Magnitude > 0.001 and side.Unit or Vector3.new(1, 0, 0)
            attachment = Instance.new("Attachment")
            attachment.Parent = root
            align = Instance.new("AlignPosition")
            align.Mode = Enum.PositionAlignmentMode.OneAttachment
            align.Attachment0 = attachment
            align.MaxForce, align.Responsiveness = 1e9, 200
            align.ApplyAtCenterOfMass = true
            align.Parent = root
            orientation = Instance.new("AlignOrientation")
            orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
            orientation.Attachment0 = attachment
            orientation.MaxTorque, orientation.Responsiveness = 1e9, 200
            orientation.CFrame = root.CFrame.Rotation
            orientation.Parent = root
            added = character.DescendantAdded:Connect(track)
            for _, part in ipairs(character:GetDescendants()) do track(part) end
        end
        align.MaxVelocity = config.TweenSpeed
        if humanoid.Sit then humanoid.Sit = false end
        if escaping then
            if routing and state.TravelStatus ~= "HOP SKY" then routing:Cancel("HOP SKY") end
            if state.HopSkyReady then hopSky = hopSky + Vector3.new(0, config.TweenSpeed*math.min(dt,0.25), 0) end
            if not state.HopSkyReady then
                root.CFrame = CFrame.lookAt(hopSky, hopSky + Vector3.new(1, 0, 0))
                root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
            end
            align.Enabled, orientation.Enabled, align.Position = true, false, hopSky
            castMovers:Follow(root,CFrame.lookAt(hopSky,hopSky+Vector3.new(1,0,0)),config.TweenSpeed)
            state.MoveGoalY,state.MoveGap=hopSky.Y,(hopSky-root.Position).Magnitude
            state.HopSkyReady, state.TravelStatus = true, "HOP SKY"
            state.MovementStatus = "HOP SKY"
            return
        end
        local goal, hold
        if state.AttackMode == "FruitInstantKill" and (state.M1WaterStatus == "UNKNOWN" or not state.Target) and not state.TravelBusy and not state.V4Busy then
            if routing then routing:Cancel("WAIT WATER") end
            waterHold=waterHold or root.Position;goal=waterHold
        elseif routing then
            waterHold=nil
            local ok
            if state.Trace then state.Trace("Movement","ROUTING STEP") end
            ok,goal,hold = pcall(routing.Step,routing,root,humanoid,state.Target,position)
            if not ok then
                routing:Cancel("ERROR: " .. tostring(goal):sub(1,90))
                release(); return
            end
        end
        if state.PortalHold and state.TravelBusy then
            hold = true
            root.CFrame = state.PortalHold
            root.AssemblyLinearVelocity,root.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
        end
        if hold and state.V4Busy then v4Hold=v4Hold or root.Position;goal=v4Hold
        else v4Hold=nil end
        if state.TargetInPortalX and not state.TravelBusy and not hold then
            state.TravelStatus="FOLLOW PORTAL X"
            goal=position+Vector3.new(0,12,0)
        end
        if state.Trace then state.Trace("Movement","DODGE STEP") end
        local dodgeGoal, snap = state.Dodge:Step(root,part,position+side*4,hold)
        if dodgeGoal then goal = dodgeGoal end
        if snap then
            root.CFrame = CFrame.lookAt(goal,Vector3.new(position.X,goal.Y,position.Z))
            root.AssemblyLinearVelocity,root.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
        end
        local support = state.V4Busy == true and (tonumber(character:GetAttribute("DisableMovementServer")) or 0) <= 0
        align.Enabled, orientation.Enabled = not hold or support,not hold
        state.MovementStatus = hold and (state.V4Busy and "V4 HOLD" or "ROUTE HOLD") or "FOLLOW"
        local desired = goal or position + side * 4
        align.Position = waterFloor and Vector3.new(desired.X,math.max(desired.Y,waterFloor),desired.Z) or desired
        if not goal and not hold and distance <= 70 and not state.Casting and not state.PvpEnabling
            and not state.TargetInPortalX and (not waterSnapFloor or position.Y >= waterSnapFloor) and api:SnapToTarget(state.Target,part,4) then
            state.MovementStatus="CLOSE FOLLOW"
        end
        local direction=position-align.Position
        if hold then castMovers:Release()
        else castMovers:Follow(root,CFrame.lookAt(align.Position,direction.Magnitude > 0.001 and position or align.Position+Vector3.new(1,0,0)),config.TweenSpeed) end
        state.MoveGoalY,state.MoveGap=align.Position.Y,(align.Position-root.Position).Magnitude
        humanoid.PlatformStand, humanoid.AutoRotate = true, false
        local facing = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
        if facing.Magnitude > 0.001 then orientation.CFrame = CFrame.lookAt(Vector3.zero, facing) end
        if state.Trace then state.Trace("Movement",state.MovementStatus) end
        if state.UpdateAttack then state:UpdateAttack() end
    end)
    function api:GetAim()
        local player = players.LocalPlayer
        if not player or not state.Ready or state.TravelBusy or not root or root.Parent ~= player.Character or root.Anchored or humanoid.Health <= 0 then return end
        local data = player:FindFirstChild("Data")
        local level = data and data:FindFirstChild("Level")
        local value = level and tonumber(level.Value)
        if not value or value <= 0 or value >= math.huge or value ~= value then return end
        local part, _, hidden = validTarget(state.Target, world, player, math.max(1, value - 500), positionOf)
        if hidden or state.AttackMode == "FruitInstantKill" and state.M1WaterStatus == "UNKNOWN" then return end
        return part
    end
    function api:SnapToTarget(target, expectedPart,standOff)
        if state.Dodge:IsBusy() then return false end
        if state.Target ~= target or state.NativeSkillMotion or state.V4Busy or state.TravelBusy or state.PortalHold then return false end
        local part = self:GetAim()
        if not part or part ~= expectedPart then return false end
        local distance = (root.Position-part.Position).Magnitude
        if distance ~= distance or distance > 100 then return false end
        if root.Parent:FindFirstChild("SHV2CGrabbed") or root.Parent:FindFirstChild("MagnetLanding")
            or (tonumber(root.Parent:GetAttribute("DisableMovementServer")) or 0) > 0 then return false end
        for _, name in ipairs({"Stun","Busy"}) do
            local object = root.Parent:FindFirstChild(name)
            local value = object and object.Value
            local attribute = root.Parent:GetAttribute(name)
            if value == true or type(value) == "number" and value > 0
                or attribute == true or type(attribute) == "number" and attribute > 0 then return false end
        end
        local position = part.Position
        local landing = position+side*(standOff or 2)
        root.CFrame = CFrame.lookAt(landing,position)
        root.AssemblyLinearVelocity,root.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
        align.Position = landing
        orientation.CFrame = CFrame.lookAt(Vector3.zero,position-landing)
        return true
    end
    function api:Release() release() end
    function api:Stop()
        stopped = true
        state.HealthRetreat = false
        resetDamageWatch()
        if state.Trace then state.Trace("Movement","STOPPED") end
        castMovers:Stop()
        if swim and swim.get == swimWrapper then swim.get = originalSwim end
        connection:Disconnect()
        release()
    end
    return api
end
end)()
local createAim = (function()
return function(storage, world, state, movement)
    local api, saved = {}, {}
    local mouse, realMouse, mt, oldIndex, oldNewIndex, index, newIndex, worker
    local stopped = false
    local keys = {"Hit", "Target", "X", "Y"}
    local function aimKey(key) return key == "Hit" or key == "Target" or key == "X" or key == "Y" end
    local function original(self, key)
        if self == mouse and aimKey(key) then
            if saved[key] ~= nil then return saved[key] end
            return realMouse[key]
        end
        if type(oldIndex) == "function" then return oldIndex(self, key) end
        if type(oldIndex) == "table" then return oldIndex[key] end
    end
    local function writeMeta(update)
        local locked = type(isreadonly) == "function" and isreadonly(mt)
        if locked and type(setreadonly) ~= "function" then return false end
        if locked then setreadonly(mt, false) end
        local ok = pcall(update)
        if locked then setreadonly(mt, true) end
        return ok
    end
    function api:Stop()
        stopped, state.AimReady = true, false
        if worker and worker ~= coroutine.running() then pcall(task.cancel, worker) end
        worker = nil
        if mt and mt.__index == index and mt.__newindex == newIndex then
            if writeMeta(function() mt.__index, mt.__newindex = oldIndex, oldNewIndex end) then
                for _, key in ipairs(keys) do rawset(mouse, key, saved[key]) end
            end
        end
    end
    state.AimReady = false
    function api:Update(player)
        if stopped or state.AimReady or worker or type(getrawmetatable) ~= "function" then return end
        local module = storage:FindFirstChild("Mouse")
        if not module then return end
        local ok, result = pcall(function() return player:GetMouse() end)
        if not ok or not result then return end
        realMouse = result
        worker = task.defer(function()
            local loaded, result = pcall(require, module)
            worker = nil
            if stopped or not loaded or type(result) ~= "table" then return end
            mouse, mt = result, getrawmetatable(result)
            if type(mt) ~= "table" then return end
            oldIndex, oldNewIndex = mt.__index, mt.__newindex
            for _, key in ipairs(keys) do saved[key] = rawget(mouse, key) end
            index = function(self, key)
                if not stopped and self == mouse and aimKey(key) then
                    local part = movement:GetAim()
                    if part then
                        if key == "Target" then return part end
                        local camera = world.CurrentCamera
                        if camera then
                            local point = part.Position + Vector3.new(0, 0.2, 0)
                            if key == "Hit" then return CFrame.new(point, camera.CFrame.Position) * CFrame.Angles(0, math.pi, 0) end
                            local screen = camera:WorldToViewportPoint(point)
                            return key == "X" and screen.X or screen.Y
                        end
                    end
                end
                return original(self, key)
            end
            newIndex = function(self, key, value)
                if self == mouse and aimKey(key) then saved[key] = value; return end
                if type(oldNewIndex) == "function" then return oldNewIndex(self, key, value) end
                if type(oldNewIndex) == "table" then oldNewIndex[key] = value; return end
                rawset(self, key, value)
            end
            if not writeMeta(function() mt.__index, mt.__newindex = index, newIndex end) then return end
            for _, key in ipairs(keys) do rawset(mouse, key, nil) end
            state.AimReady = true
        end)
    end
    return api
end
end)()
local createRouting = (function()
local makeRoutes = (function()
return function(placeId)
    local sea = (placeId == 4442272183 or placeId == 79091703265657) and 2
        or (placeId == 7449423635 or placeId == 100117331123089) and 3 or 1
    local v = Vector3.new
    local api = {Sea = sea, Edges = {}, Islands = {}}
    function api:IsWorldPosition(position)
        if not position or type(position.Magnitude) ~= "number" or not (position.Magnitude <= 35000 and position.Y >= -300 and position.Y <= 15000) then return false end
        if not next(self.Islands) then return true end
        for _, point in pairs(self.Islands) do
            local offset = position-point
            local distance = math.abs(offset.Y) > 2500 and offset.Magnitude or Vector3.new(offset.X, 0, offset.Z).Magnitude
            if distance <= (point.Z > 25000 and 1500 or 5000) then return true end
        end
        return false
    end
    if sea == 2 then
        api.Islands = {
            Cafe = v(-382,74,356), Mansion = v(-494,339,593), Colosseum = v(-1836,46,1642),
            ["Docks 1"] = v(-923,8,1810), ["Docks 2"] = v(-13,39,2708), ["Docks 3"] = v(-1944,9,-2594),
            ["Docks 4"] = v(-5798,1,-5021), ["Kingdom Of Rose"] = v(-494,339,593),
            ["Green Zone"] = v(-1984,125,-82), Doghouse = v(-1984,125,-82), Graveyard = v(-5710,126,-775),
            Snow = v(1210,429,-4663), ["Hot And Cold"] = v(-5208,184,-5505), Lava = v(-5208,184,-5505),
            Lab = v(-5541,230,-5898), Raid = v(-6495,95,-4897), ["Dark Arena"] = v(3948,13,-3479),
            Remote = v(4766,8,2911), ["Haunted Ship"] = v(937,125,32879),
            ["Winter Castle"] = v(5544.71777,60.1393852,-6359.08887), Skull = v(-2956.24341,123.399323,-9981.06934),
            ["Forgotten Island"] = v(-2956.24341,123.399323,-9981.06934),
        }
    elseif sea == 3 then
        api.Islands = {
            Port = v(-342.434,23.831,5547.345), ["Hydra Town"] = v(5288.621,1011.652,392.429),
            ["Hydra Arena"] = v(5020.945,174.086,-2011.185), ["Great Tree"] = v(4345.093,575.052,-6159.004),
            ["Floating Turtle"] = v(-12538.421,339.393,-7817.070), ["Turtle Mansion"] = v(-12538.421,339.393,-7817.070),
            ["Turtle Entrance"] = v(-10163.964,340.290,-8320.767), ["Turtle Center"] = v(-12007.979,339.155,-9178.580),
            ["Turtle Mountain"] = v(-12856.613,852.753,-10715.230), ["Haunted Castle"] = v(-9515,149.188,5534.050),
            ["Sea Castle"] = v(-5502.178,323.670,-2863.461), ["Ice Cream Land"] = v(-917.548,63.364,-10858.696),
            ["Peanut Land"] = v(-2037.800,13.651,-9948.202), ["Cake Land"] = v(-2098.970,76.394,-12128.359),
            ["Chocolate Land"] = v(379.139,130.205,-12720.839), ["Tiki Outpost"] = v(-16456.462,530.251,436.231),
        }
        for _, row in ipairs({
            {"MANSION","CASTLE","Indra","Turtle","MapTeleportB",v(-12463.603,378.327,-7566.083),v(-5092.399,318.688,-3211.264)},
            {"CASTLE","MANSION","Indra","Boat Castle","MapTeleportA",v(-5060.412,318.502,-3193.225),v(-12463.603,378.327,-7566.083)},
            {"HYDRA","CASTLE","Indra","Waterfall","MapTeleportA",v(5650.948,1017.275,-350.379),v(-5027.030,318.502,-3206.704)},
            {"CASTLE","HYDRA","Indra","Boat Castle","MapTeleportB",v(-5027.030,318.502,-3206.704),v(5650.948,1017.275,-350.379)},
            {"TIKI","CASTLE","Tyrant","TikiOutpost","MapTeleportC",v(-16799.092,84.323,291.073),v(-5084.727,318.502,-3155.858)},
            {"CASTLE","TIKI","Tyrant","Boat Castle","MapTeleportC",v(-5097.132,318.502,-3178.398),v(-16813.440,61.606,304.874)},
        }) do
            table.insert(api.Edges, {From = row[1], To = row[2], Unlock = row[3], Folder = row[4], Model = row[5], Entry = row[6], Exit = row[7]})
        end
    end
    function api:Area(p)
        if sea ~= 2 then return nil end
        if p.Z > 30000 then return "SHIP" end
        if p.X >= 2035 and p.X <= 2545 and p.Y >= -15 and p.Y <= 285 and p.Z >= 412 and p.Z <= 920 then return "FLAMINGO" end
    end
    function api:Room(from, goal)
        local mine, theirs = self:Area(from), self:Area(goal)
        if mine == theirs then return nil end
        return {Area = mine or theirs, Enter = mine == nil}
    end
    function api:Best(from, goal, unlocked, blocked, now)
        local best, cost = nil, (from - goal).Magnitude - 1800
        local function available(edge) return unlocked[edge.Unlock] == true and now >= (blocked[edge] or 0) end
        local function consider(a, b)
            if (from-a.Entry).Magnitude > 600 then return end
            local total = (from - a.Entry).Magnitude + 240
                + (b and (a.Exit - b.Entry).Magnitude + 240 + (b.Exit - goal).Magnitude or (a.Exit - goal).Magnitude)
            if total < cost then best, cost = b and {a,b} or {a}, total end
        end
        for _, a in ipairs(self.Edges) do
            if available(a) then
                consider(a)
                for _, b in ipairs(self.Edges) do
                    if a.To == b.From and a.From ~= b.To and available(b) then consider(a,b) end
                end
            end
        end
        return best, best and cost or (from - goal).Magnitude
    end
    function api:IslandPoint(name, value)
        if typeof(value) == "Vector3" then return value end
        if typeof(value) == "CFrame" then return value.Position end
        if typeof(value) == "Instance" and value:IsA("BasePart") then return value.Position end
        if type(value) == "table" and type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number" then
            return v(value[1],value[2],value[3])
        end
        return self.Islands[name]
    end
    function api:BestIsland(list, goal)
        local name, point, distance = nil, nil, math.huge
        for key, value in pairs(list) do
            local label = type(key) == "number" and value or key
            local p = type(label) == "string" and self:IslandPoint(label,value)
            if p and p.X == p.X and p.Y == p.Y and p.Z == p.Z and math.max(math.abs(p.X),math.abs(p.Y),math.abs(p.Z)) < 1e6
                and self:Area(p) == self:Area(goal) then
                local d = (p - goal).Magnitude
                if d < distance then name, point, distance = label, p, d end
            end
        end
        return name, point, distance
    end
    return api
end
end)()
local makePortal = (function()
return function(player, storage, state, routes, config, getSkillState)
    local api = {Active = nil, RetryAt = 0}
    local input
    local function locked(char)
        for _, name in ipairs({"Stun","Busy"}) do
            local object = char:FindFirstChild(name)
            local value = object and object.Value or char:GetAttribute(name)
            if value == true or type(value) == "number" and value > 0 then return true end
        end
        return false
    end
    local function finish(attempt, reason)
        if api.Active ~= attempt then return end
        api.Active = nil
        state.PortalActive=false
        if state.PortalHold == attempt.Hold then state.PortalHold = nil end
        if attempt.Thread and attempt.Thread ~= coroutine.running() then pcall(task.cancel, attempt.Thread) end
        if attempt.Key then pcall(function() input:SendKeyEvent(false, Enum.KeyCode.C, false, game) end) end
        if attempt.Gateway and attempt.Callback then
            pcall(function()
                local current
                if type(getcallbackvalue) == "function" then current = getcallbackvalue(attempt.Gateway,"OnClientInvoke")
                else current = attempt.Gateway.OnClientInvoke end
                if current == attempt.Callback then attempt.Gateway.OnClientInvoke = attempt.Previous end
            end)
        end
        if player.Character == attempt.Character and attempt.PreviousTool and attempt.PreviousTool.Parent
            and attempt.Humanoid.Health > 0 then pcall(function() attempt.Humanoid:EquipTool(attempt.PreviousTool) end) end
        api.RetryAt = os.clock() + (attempt.Arrived and 4.5 or 2)
        api.LastIsland, api.LastAt = attempt.Island, os.clock()
        api.Arrival = attempt.Arrived and attempt.Root.Position or nil
        state.TravelStatus = reason
    end
    function api:Cancel(reason)
        if self.Active then finish(self.Active, reason or "PORTAL CANCELLED") end
    end
    function api:Update(root, target)
        local a = self.Active
        if a and (not state.Ready or state.HopEscape or state.HopBusy or state.PvpEnabling or state.V4Busy or state.TargetInPortalX or player.Character ~= a.Character
            or not a.Committed and (state.Target ~= a.Target or target ~= a.Target or a.Target.Character ~= a.TargetCharacter)
            or root ~= a.Root or a.Humanoid.Health <= 0 or os.clock() >= a.Deadline) then
            self:Cancel("PORTAL CANCELLED/TIMEOUT")
        elseif a then
            local displaced=(root.Position-a.Start).Magnitude > 300
            if a.Committed and (displaced or root.Anchored or (tonumber(a.Character:GetAttribute("DisableMovementServer")) or 0) > 0) then
                a.Transferring=true
                if state.PortalHold == a.Hold then state.PortalHold=nil end
                state.TravelStatus="PORTAL TRANSFER: "..a.Island
            end
            if displaced and not a.Committed then self:Cancel("PORTAL DISPLACED");return end
            if a.Transferring and a.Destination and (root.Position-a.Destination).Magnitude < 450
                and not root.Anchored and (tonumber(a.Character:GetAttribute("DisableMovementServer")) or 0) <= 0 and not locked(a.Character) then
                a.LandedAt=a.LandedAt or os.clock()
                if os.clock()-a.LandedAt >= 0.3 then a.Arrived=true;finish(a,"PORTAL ARRIVED") end
            else
                a.LandedAt=nil
            end
        end
    end
    function api:Try(root, goal, target)
        if routes.Sea == 1 or config.UsePortalC == false or self.Active or state.Casting or state.PvpEnabling or player:GetAttribute("PvpDisabled") == true or state.V4Busy or state.TargetInPortalX or os.clock() < self.RetryAt
            or routes:Area(root.Position) or locked(root.Parent) or (root.Position - goal).Magnitude < 1800 then return false end
        local name, point, remaining = routes:BestIsland(routes.Islands,goal)
        if not name or remaining > 5000 or (root.Position - point).Magnitude < 650
            or (root.Position-goal).Magnitude - remaining < 900 or (self.LastIsland == name and os.clock() - (self.LastAt or 0) < 4.5) then return false end
        local char, bag = root.Parent, player:FindFirstChildOfClass("Backpack")
        local tool = char:FindFirstChild("Portal-Portal") or bag and bag:FindFirstChild("Portal-Portal")
        local hum, energy = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("Energy")
        local mastery = tool and tool:FindFirstChild("Level")
        if not tool or not tool:IsA("Tool") or not hum or hum.Sit or root.Anchored
            or not mastery or mastery.Value < 200 or not energy or energy.Value < 100
            or root:GetAttribute("PortaledToAnotherDimension") then return false end
        local checked,check=pcall(getSkillState().Check,tool,"C")
        if not checked or type(check) ~= "table" or check.Unlocked == false or check.Exists == false
            or check.CooldownReady == false or check.EstimatedCooldownReady == false then return false end
        local a = {Root=root, Start=root.Position, Hold=root.CFrame, Character=char, Humanoid=hum, Target=target, TargetCharacter=target.Character, Deadline=os.clock()+10, Island=name}
        self.Active, state.TravelBusy, state.PortalHold, state.PortalActive = a, true, a.Hold, true
        root.AssemblyLinearVelocity,root.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
        a.Thread = task.defer(function()
            local ok, err = pcall(function()
                input = game:GetService("VirtualInputManager")
                local remotes = storage:FindFirstChild("Remotes")
                local gateway = remotes and remotes:FindFirstChild("RequestGateway")
                if not gateway or not gateway:IsA("RemoteFunction") then error("NO GATEWAY") end
                local readable, previous = pcall(function()
                    if type(getcallbackvalue) == "function" then return getcallbackvalue(gateway,"OnClientInvoke") end
                    return gateway.OnClientInvoke
                end)
                if not readable then error("GATEWAY CALLBACK UNREADABLE") end
                a.Previous, a.Gateway, a.PreviousTool = previous, gateway, char:FindFirstChildOfClass("Tool")
                state.TravelStatus = "PORTAL EQUIP"
                hum:EquipTool(tool)
                local untilTime = os.clock()+1
                repeat task.wait(0.03) until self.Active ~= a or tool.Parent == char and os.clock() >= untilTime-0.88 or os.clock() >= untilTime
                if self.Active ~= a then return end
                if tool.Parent ~= char or locked(char) or state.V4Busy then error("PORTAL EQUIP/BUSY") end
                local check = getSkillState().Check(tool,"C")
                if check.Unlocked == false or check.Exists == false or check.CooldownReady == false or check.EstimatedCooldownReady == false then error("PORTAL COOLDOWN/LOCKED") end
                local gui = player:FindFirstChildOfClass("PlayerGui")
                local main = gui and gui:FindFirstChild("Main")
                local skills = main and main:FindFirstChild("Skills")
                local frame = skills and skills:FindFirstChild(tool.Name)
                local slot = frame and frame:FindFirstChild("C")
                local cooldown = slot and slot:FindFirstChild("Cooldown")
                if not cooldown or cooldown.Size.X.Scale > 0.02 then error("PORTAL UI NOT READY") end
                a.Callback = function(list)
                    if self.Active ~= a or state.Target ~= target or target.Character ~= a.TargetCharacter or player.Character ~= char or type(list) ~= "table" then return nil end
                    local part = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    if not part then return nil end
                    local destinationGoal = routes:Area(part.Position) == routes:Area(goal) and part.Position or goal
                    local chosen, destination = routes:BestIsland(list,destinationGoal)
                    if chosen then a.Island, a.Destination = chosen, destination end
                    return chosen
                end
                gateway.OnClientInvoke = a.Callback
                if state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then error("WAIT ENABLE PVP") end
                state.TravelStatus = "PORTAL C: " .. name
                a.Committed=true
                a.Key = true
                input:SendKeyEvent(true,Enum.KeyCode.C,false,game)
                task.wait(0.08)
                input:SendKeyEvent(false,Enum.KeyCode.C,false,game)
                a.Key = false
                while self.Active == a and os.clock() < a.Deadline do
                    self:Update(root,target)
                    if self.Active ~= a then return end
                    local stun = char:FindFirstChild("Stun")
                    local value = stun and stun.Value or char:GetAttribute("Stun")
                    if value == true or type(value) == "number" and value > 0 then error("PORTAL STUN") end
                    task.wait(0.05)
                end
            end)
            finish(a, ok and a.Arrived and "PORTAL ARRIVED" or "PORTAL: " .. tostring(err or "TIMEOUT"))
        end)
        return true
    end
    return api
end
end)()
local makeGravityTp = (function()
return function(player, state, routes, config, getSkillState)
    local api = {Active = nil, RetryAt = 0}
    local forceEquip = false
    local function locked(char)
        local root = char:FindFirstChild("HumanoidRootPart")
        if root and root.Anchored or char:FindFirstChild("SHV2CGrabbed") or char:FindFirstChild("MagnetLanding")
            or (tonumber(char:GetAttribute("DisableMovementServer")) or 0) > 0 then return true end
        for _, name in ipairs({"Stun","Busy"}) do
            local object = char:FindFirstChild(name)
            local value = object and object.Value or char:GetAttribute(name)
            if value == true or type(value) == "number" and value > 0 then return true end
        end
        return false
    end
    local function findRemote(hum)
        if not hum then return nil end
        local exact = hum:FindFirstChild("")
        if exact and exact:IsA("RemoteFunction") then return exact end
        for _, child in ipairs(hum:GetChildren()) do
            if child.Name == "" and child:IsA("RemoteFunction") then return child end
        end
    end
    local function uiReady(tool)
        local gui = player:FindFirstChildOfClass("PlayerGui")
        local main = gui and gui:FindFirstChild("Main")
        local skills = main and main:FindFirstChild("Skills")
        local frame = skills and skills:FindFirstChild(tool.Name)
        local slot = frame and frame:FindFirstChild("F")
        local cooldown = slot and slot:FindFirstChild("Cooldown")
        return not cooldown or cooldown.Size.X.Scale <= 0.02
    end
    local function finish(attempt, reason)
        if api.Active ~= attempt then return end
        api.Active = nil
        state.GravityTpActive = false
        if not state.PortalActive then state.TravelBusy = false end
        if attempt.Thread and attempt.Thread ~= coroutine.running() then pcall(task.cancel, attempt.Thread) end
        if player.Character == attempt.Character and attempt.PreviousTool and attempt.PreviousTool ~= attempt.Tool
            and attempt.PreviousTool.Parent and attempt.Humanoid.Health > 0 and not state.Casting then
            pcall(function() attempt.Humanoid:EquipTool(attempt.PreviousTool) end)
        end
        api.RetryAt = os.clock() + (attempt.Arrived and 2 or attempt.RetryFast and 0.35 or 3)
        api.Arrival = attempt.Arrived and attempt.Root.Position or nil
        state.TravelStatus = reason
    end
    function api:Cancel(reason)
        if self.Active then finish(self.Active, reason or "GRAVITY TP CANCELLED") end
    end
    function api:Update(root, target)
        local a = self.Active
        if not a then return end
        local targetChar = target and target.Character
        local targetHum = targetChar and targetChar:FindFirstChildOfClass("Humanoid")
        if config.InstallTpGravity == false or not state.Ready or state.HopEscape or state.HopBusy
            or state.PvpEnabling or state.V4Busy or state.InPortalV or state.TargetInPortalX
            or player.Character ~= a.Character or root ~= a.Root or a.Humanoid.Health <= 0
            or state.Target ~= a.Target or target ~= a.Target or targetChar ~= a.TargetCharacter
            or not targetHum or targetHum.Health <= 0 or os.clock() >= a.Deadline then
            self:Cancel("GRAVITY TP CANCELLED/TIMEOUT")
        end
    end
    function api:Try(root, goal, target, room)
        if config.InstallTpGravity == false or self.Active or state.Casting or state.NativeSkillMotion
            or state.PvpEnabling or player:GetAttribute("PvpDisabled") == true or state.V4Busy
            or state.HopEscape or state.HopBusy or state.InPortalV or state.TargetInPortalX
            or os.clock() < self.RetryAt or routes:Area(root.Position) then return false end
        local distance = (root.Position - goal).Magnitude
        if distance ~= distance or distance < 250 then return false end
        local char, bag = root.Parent, player:FindFirstChildOfClass("Backpack")
        local tool = char and char:FindFirstChild("Gravity-Gravity") or bag and bag:FindFirstChild("Gravity-Gravity")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not tool or not tool:IsA("Tool") or not hum or hum.Health <= 0 or hum.Sit or locked(char)
            or root:GetAttribute("PortaledToAnotherDimension") then return false end
        local checked, check = pcall(getSkillState().Check, tool, "F")
        if not checked or type(check) ~= "table" or check.Unlocked == false or check.Exists == false
            or check.CooldownReady == false or check.EstimatedCooldownReady == false or not uiReady(tool) then return false end
        if tool.Parent == char and not findRemote(hum) then
            self.RetryAt = os.clock() + 3
            return false
        end
        local a = {
            Root = root, Start = root.Position, StartDist = distance,
            Character = char, Humanoid = hum, Target = target, TargetCharacter = target.Character,
            Tool = tool, PreviousTool = char:FindFirstChildOfClass("Tool"), Deadline = os.clock() + 5,
        }
        self.Active, state.TravelBusy, state.GravityTpActive = a, true, true
        state.TravelStatus = "GRAVITY TP"
        root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
        a.Thread = task.defer(function()
            local ok, err = pcall(function()
                local remote = findRemote(hum)
                local wasUnequipped = tool.Parent ~= char
                if (not remote or forceEquip) and wasUnequipped then
                    state.TravelStatus = "GRAVITY EQUIP"
                    hum:EquipTool(tool)
                    local waitUntil = os.clock() + 0.5
                    repeat
                        task.wait(0.03)
                        remote = findRemote(hum)
                    until self.Active ~= a or (tool.Parent == char and remote) or os.clock() >= waitUntil
                end
                if self.Active ~= a then return end
                if not remote then error("NO GRAVITY REMOTE") end
                if locked(char) or hum.Sit or hum.Health <= 0 or state.V4Busy or state.Casting
                    or state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then error("GRAVITY TP BUSY") end
                local targetChar = target.Parent and target.Character
                local targetHum = targetChar == a.TargetCharacter and targetChar:FindFirstChildOfClass("Humanoid")
                local targetRoot = targetHum and targetHum.Health > 0 and targetChar:FindFirstChild("HumanoidRootPart")
                if not targetRoot then error("TARGET LOST") end
                local dest = (not room and routes:IsWorldPosition(targetRoot.Position)) and targetRoot.Position or goal
                local waterY = getSkillState().WaterHeight(dest)
                if not room then dest = dest + Vector3.new(0, 4, 0) end
                if type(waterY) == "number" and waterY == waterY and math.abs(waterY) < math.huge and dest.Y < waterY + 6 then
                    dest = Vector3.new(dest.X, waterY + 6, dest.Z)
                end
                local zeroVec = type(vector) == "table" and type(vector.create) == "function" and vector.create(0, 0, 0) or Vector3.zero
                state.TravelStatus = "GRAVITY F TP"
                remote:InvokeServer("F", true, CFrame.new(dest), zeroVec, true)
                if self.Active ~= a then return end
                root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
                local afterDist = (root.Position - dest).Magnitude
                local moved = (root.Position - a.Start).Magnitude
                if afterDist <= 250 or (moved >= 150 and afterDist < a.StartDist - 120) then
                    a.Arrived = true
                elseif wasUnequipped and not forceEquip and tool.Parent ~= char then
                    forceEquip, a.RetryFast = true, true
                    error("RETRY WITH EQUIP")
                else
                    error("NO DISPLACEMENT")
                end
            end)
            finish(a, ok and a.Arrived and "GRAVITY TP ARRIVED" or "GRAVITY TP: " .. tostring(err or "TIMEOUT"))
        end)
        return true
    end
    return api
end
end)()
return function(player, storage, world, state, config, getSkillState)
    local routes = makeRoutes(game.PlaceId)
    local portal = makePortal(player,storage,state,routes,config,getSkillState)
    local gravityTp = makeGravityTp(player,state,routes,config,getSkillState)
    local api, blocked, unlocked, lod, touches = {Sea=routes.Sea}, {}, {}, {}, {}
    function api:IsWorldPosition(position) return routes:IsWorldPosition(position) end
    local active, rootNow, targetNow, targetCharacter, nextPlan, nextPortal, nextGravity, nextUnlock, querying, stopped, netRemote, unlockThread
    local token, queryToken = 0, 0
    local collection = game:GetService("CollectionService")
    local transformedCheck, unlockStarted
    local function disableRoomTouches()
        if routes.Sea ~= 2 then return end
        local map = world:FindFirstChild("Map")
        local dress = map and map:FindFirstChild("Dressrosa")
        for _, name in ipairs({"FlamingoEntrance","FlamingoExit"}) do
            local gate = dress and dress:FindFirstChild(name)
            if gate and gate:IsA("BasePart") then
                if touches[gate] == nil then touches[gate] = gate.CanTouch end
                gate.CanTouch = false
            end
        end
    end
    local function clearLod()
        for _, part in pairs(lod) do part:Destroy() end
        table.clear(lod)
    end
    local function reset()
        token += 1
        if active and active.Thread then pcall(task.cancel,active.Thread) end
        active = nil
        clearLod()
        state.TravelBusy = false
    end
    function api:Cancel(reason)
        gravityTp:Cancel(reason)
        gravityTp.Arrival = nil
        portal:Cancel(reason)
        portal.Arrival = nil
        reset()
        rootNow, targetNow, targetCharacter, nextPlan, nextPortal, nextGravity = nil, nil, nil, nil, nil, nil
        state.TravelStatus = reason or "DIRECT"
    end
    local function stream(folder, point)
        if lod[folder] then return end
        local part = Instance.new("Part")
        part.Name, part.Anchored, part.Transparency = "AutoBountyRouteLOD", true, 1
        part.CanCollide, part.CanTouch, part.CanQuery = false,false,false
        part.Position, part.Parent = point, world.CurrentCamera or world
        collection:AddTag(part,"LoDPosition")
        lod[folder] = part
        -- The tagged anchor keeps the gate loaded while the route owns it.
    end
    local function refreshUnlocks(now)
        if routes.Sea ~= 3 or querying or now < (nextUnlock or 0) then return end
        querying, nextUnlock, unlockStarted = true, now+25, now
        queryToken += 1
        local serial = queryToken
        unlockThread = task.defer(function()
            pcall(function()
                local util = storage:FindFirstChild("Util")
                local module = util and util:FindFirstChild("IsTransformed")
                transformedCheck = module and require(module)
            end)
            local remotes = storage:FindFirstChild("Remotes")
            local comm = remotes and remotes:FindFirstChild("CommF_")
            local ok, info = pcall(function() return comm and comm:InvokeServer("GetUnlockables") end)
            if stopped or serial ~= queryToken then return end
            if ok and type(info) == "table" then unlocked.Indra = info.DefeatedIndraTrueForm == true end
            ok, info = pcall(function()
                local modules = storage:FindFirstChild("Modules")
                local module = modules and modules:FindFirstChild("Net")
                if not module then return end
                local remote = require(module):RemoteFunction("BoatCastleTeleporters")
                if stopped or serial ~= queryToken then return end
                netRemote = remote
                return remote:InvokeServer("GetInfo","MapTeleportC")
            end)
            if stopped or serial ~= queryToken then return end
            if ok and type(info) == "table" then unlocked.Tyrant = info.isUnlocked == true end
            querying, unlockThread = false,nil
        end)
    end
    local function roomEndpoints(room)
        local map = world:FindFirstChild("Map")
        if room.Area == "FLAMINGO" then
            local dress = map and map:FindFirstChild("Dressrosa")
            local gate = dress and dress:FindFirstChild(room.Enter and "FlamingoEntrance" or "FlamingoExit")
            local dest = dress and dress:FindFirstChild(room.Enter and "FlamingoExit" or "FlamingoEntrance")
            return gate, gate and gate.Position or (room.Enter and Vector3.new(-286.986,306.137,592.882) or Vector3.new(2284.909,15.538,910.481)),
                dest and dest.CFrame * Vector3.new(0,0,-5) or (room.Enter and Vector3.new(2284.909,15.538,905.481) or Vector3.new(-286.986,306.137,597.882))
        end
        local source = map and map:FindFirstChild(room.Enter and "GhostShip" or "GhostShipInterior")
        local destination = map and map:FindFirstChild(room.Enter and "GhostShipInterior" or "GhostShip")
        local gate = source and source:FindFirstChild("Teleport")
        local spawn = destination and destination:FindFirstChild("TeleportSpawn")
        return gate, gate and gate.Position or (room.Enter and Vector3.new(923.12,125.09,32885.81) or Vector3.new(-6518.59,83.24,-123.51)), spawn and spawn.Position
    end
    local function locked(character)
        for _, name in ipairs({"Stun","Busy"}) do
            local object = character:FindFirstChild(name)
            local value = object and object.Value or character:GetAttribute(name)
            if value == true or type(value) == "number" and value > 0 then return true end
        end
        if type(transformedCheck) == "function" then
            local ok, value = pcall(transformedCheck,character)
            if ok and value then return true end
        end
        return false
    end
    local function clearExit(root, goal)
        local direction = Vector3.new(goal.X-root.Position.X,0,goal.Z-root.Position.Z)
        if direction.Magnitude < 0.1 then direction = Vector3.new(1,0,0) end
        reset()
        active = {Clear = root.Position+direction.Unit*26+Vector3.new(0,4,0), Deadline=os.clock()+0.6}
        state.TravelBusy, state.TravelStatus = true,"CLEAR EXIT"
    end
    local function request(a, root, gate, destination)
        if a.Thread or state.Casting then return end
        local serial, char, expectedTarget, expectedCharacter = token, root.Parent, targetNow, targetCharacter
        a.Thread = task.defer(function()
            pcall(function()
                if a.Room then
                    local remotes = storage:FindFirstChild("Remotes")
                    local comm = remotes and remotes:FindFirstChild("CommF_")
                    if not comm or not destination then return end
                    local response = comm:InvokeServer("requestEntrance",destination)
                    if serial == token and not stopped and state.Target == expectedTarget and expectedTarget.Character == expectedCharacter and player.Character == char
                        and typeof(response) == "Vector3" and (response-destination).Magnitude < 400 then
                        root.CFrame = CFrame.new(response)*root.CFrame.Rotation
                    end
                elseif a.Edge.Unlock == "Tyrant" then
                    local accepted = netRemote and gate and netRemote:InvokeServer("InitiateTeleport",gate)
                    if accepted and serial == token and not stopped and state.Target == expectedTarget and expectedTarget.Character == expectedCharacter and player.Character == char then
                        root.CFrame = CFrame.new(destination)*root.CFrame.Rotation
                    end
                elseif gate and type(firetouchinterest) == "function" then
                    firetouchinterest(root,gate,0)
                    firetouchinterest(root,gate,1)
                end
            end)
            if serial == token and active == a then a.Thread = nil end
        end)
    end
    state.TravelStatus, state.TravelBusy = "DIRECT",false
    function api:Step(root, hum, target, goal)
        local now = os.clock()
        if state.UpdateV4 and state:UpdateV4() or state.V4Busy then
            self:Cancel("WAIT V4: "..(state.V4Status or "TRANSFORM")); return root.Position,true
        end
        if state.InPortalV then self:Cancel("PORTAL V");return nil,false end
        if querying and now-(unlockStarted or now) > 8 then
            queryToken += 1
            if unlockThread then pcall(task.cancel,unlockThread) end
            querying,unlockThread = false,nil
        end
        gravityTp:Update(root,target)
        portal:Update(root,target)
        if not portal.Active and not gravityTp.Active and (root ~= rootNow or target ~= targetNow or (target and target.Character) ~= targetCharacter) then
            self:Cancel("ROUTE CHANGED"); rootNow,targetNow,targetCharacter = root,target,target and target.Character
        end
        if portal.Active or gravityTp.Active then state.TravelBusy = true; return root.Position,true end
        if not target then self:Cancel("WAIT TARGET");return nil,false end
        if portal.Arrival or gravityTp.Arrival then portal.Arrival,gravityTp.Arrival=nil,nil;reset();nextPlan=now+0.5;return root.Position,false end
        if active and active.Clear then
            if now < active.Deadline and (root.Position-active.Clear).Magnitude > 3 then
                state.TravelStatus = "CLEAR EXIT"; return active.Clear,false
            end
            reset(); nextPlan = now+1
        end
        disableRoomTouches()
        local room = routes:Room(root.Position,goal)
        local travelGoal = goal
        if room and room.Enter then local _,entry=roomEndpoints(room);travelGoal=entry end
        if not (active and (active.Clear or active.WaitAt)) then
            if now >= (nextGravity or 0) then
                nextGravity=now+0.35
                if not locked(root.Parent) and gravityTp:Try(root,travelGoal,target,room) then
                    reset();state.TravelBusy=true;return root.Position,true
                end
            end
            if routes.Sea ~= 1 and now >= (nextPortal or 0) then
                nextPortal=now+0.5
                if not locked(root.Parent) and portal:Try(root,travelGoal,target) then
                    reset();state.TravelBusy=true;return root.Position,true
                end
            end
        end
        if routes.Sea == 1 then state.TravelBusy,state.TravelStatus = false,"DIRECT"; return nil,false end
        refreshUnlocks(now)
        if active and active.Room and (not room or room.Area ~= active.Room.Area or room.Enter ~= active.Room.Enter) then
            if active.Destination and (root.Position-active.Destination).Magnitude < 400 then
                clearExit(root,goal); return active.Clear,false
            end
            reset()
        end
        if active and active.Edge and room then reset() end
        if not active and room then
            local _,entry=roomEndpoints(room)
            if (root.Position-entry).Magnitude <= 600 then active = {Room=room, Deadline=now+30, TriggerAt=0} end
        end
        if not active and not room and now >= (nextPlan or 0) and not state.Casting then
            nextPlan = now+0.5
            local path = routes:Best(root.Position,goal,unlocked,blocked,now)
            if not locked(root.Parent) then
                if path then active = {Path=path, Index=1, Edge=path[1], Deadline=now+120, TriggerAt=0} end
            end
        end
        local a = active
        if not a then state.TravelBusy,state.TravelStatus = false,"DIRECT"; return nil,false end
        state.TravelBusy = true
        if a.Room and now < (blocked[a.Room.Area] or 0) then state.TravelStatus = "WAIT DOOR RETRY"; return root.Position,true end
        if now > a.Deadline then
            if a.Edge then blocked[a.Edge] = now+8 else blocked[a.Room.Area] = now+2 end
            local mandatory = a.Room ~= nil
            reset(); nextPlan = now+1
            state.TravelStatus = "ROUTE TIMEOUT"
            if mandatory then state.TravelBusy = true; return root.Position,true end
            return nil,false
        end
        if a.Edge and ((root.Position-goal).Magnitude < 1400 or (a.Goal and (a.Goal-goal).Magnitude > 1500)) then
            reset(); nextPlan = 0; return nil,false
        end
        if a.Edge and not a.WaitAt and now >= (a.CheckAt or 0) then
            a.CheckAt = now+0.5
            local cost, position = 0,root.Position
            for i = a.Index,#a.Path do
                local edge = a.Path[i]
                cost += (position-edge.Entry).Magnitude+240
                position = edge.Exit
            end
            if (root.Position-goal).Magnitude+400 < cost+(position-goal).Magnitude then reset(); nextPlan=0; return nil,false end
            a.Goal = goal
        end
        local gate, entry, destination, model
        if a.Room then
            gate,entry,destination = roomEndpoints(a.Room); model = gate
        else
            local edge = a.Edge
            local map = world:FindFirstChild("Map")
            local island = map and map:FindFirstChild(edge.Folder)
            model = island and island:FindFirstChild(edge.Model)
            gate = model and model:FindFirstChild("Hitbox")
            entry,destination = gate and gate.Position or edge.Entry,edge.Exit
            stream(edge.Folder,entry)
            if a.WaitAt and (root.Position-destination).Magnitude < 280 then
                if a.Index < #a.Path then
                    a.Index += 1; a.Edge,a.WaitAt,a.TriggerAt = a.Path[a.Index],nil,0
                    return root.Position,true
                end
                clearExit(root,goal); return active.Clear,false
            end
        end
        if not a.WaitAt and (root.Position-entry).Magnitude > 600 then
            reset();state.TravelStatus="DIRECT";return nil,false
        end
        a.Destination = destination
        local title = a.Room and (a.Room.Enter and "ENTER " or "EXIT ") .. a.Room.Area or a.Edge.From .. " > " .. a.Edge.To
        if not gate or not destination then
            state.TravelStatus = "LOAD GATE: " .. title
            if a.Room then stream(a.Room.Area,entry) end
            return entry,(root.Position-entry).Magnitude < 12
        end
        if a.WaitAt then
            state.TravelStatus = "WAIT TELEPORT: " .. title
            if now-a.WaitAt > 5 then a.Deadline = now-1
            elseif now >= a.TriggerAt and not state.Casting and not locked(root.Parent) then
                a.TriggerAt = now+0.6
                request(a,root,a.Room and gate or a.Edge.Unlock == "Tyrant" and model or gate,destination)
            end
            root.AssemblyLinearVelocity,root.AssemblyAngularVelocity = Vector3.zero,Vector3.zero
            return root.Position,true
        end
        state.TravelStatus = "APPROACH: " .. title
        if (root.Position-entry).Magnitude < 5 and not state.Casting then
            if locked(root.Parent) then return root.Position,true end
            a.WaitAt,a.TriggerAt = now,now+0.6
            request(a,root,a.Room and gate or a.Edge.Unlock == "Tyrant" and model or gate,destination)
            return root.Position,true
        end
        return entry,false
    end
    function api:Stop()
        stopped = true
        self:Cancel("STOPPED")
        queryToken += 1
        if unlockThread then pcall(task.cancel,unlockThread); unlockThread = nil end
        for part, value in pairs(touches) do if part.Parent then part.CanTouch = value end end
        table.clear(touches)
    end
    return api
end
end)()
local createV4 = (function()
return function(player, state, config)
    local api, character, wasActive, phaseUntil, retryAt, pending, requestedAt, sawTrack = {},nil,false,0,0,nil,nil,false
    local stopped = false
    local function cancel()
        if pending then pcall(task.cancel,pending); pending = nil end
        requestedAt,phaseUntil,sawTrack = nil,0,false
        state.V4Busy = false
    end
    local function value(char,name)
        local object = char:FindFirstChild(name)
        return object and object.Value
    end
    function api:Update()
        local char,now = player.Character,os.clock()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if stopped or not state.Ready or not hum or hum.Health <= 0 then cancel(); character=nil; return false end
        local active = value(char,"RaceTransformed") == true
        if character ~= char then cancel(); character,wasActive,retryAt = char,active,0 end
        local animator,playing = hum:FindFirstChildOfClass("Animator"),false
        if animator then
            for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
                if track.IsPlaying and track.Animation and tostring(track.Animation.AnimationId):match("%d+$") == "10122845177"
                    and (not track.Speed or track.Speed <= 0 or track.Speed >= 0.25) then playing=true; break end
            end
        end
        -- shortcut: use the old source's 2.6s entry window when no V4 track is visible.
        if active and not wasActive then phaseUntil = now+2.6 end
        wasActive = active
        if playing then sawTrack=true
        elseif sawTrack then phaseUntil,sawTrack = 0,false end
        if requestedAt and active then
            if pending then pcall(task.cancel,pending); pending=nil end
            requestedAt=nil
        elseif requestedAt and now-requestedAt >= 4 then
            cancel(); retryAt=now+1
        end
        local transforming = playing or now < phaseUntil
        state.V4Busy = transforming or requestedAt ~= nil
        state.V4Status = transforming and "TRANSFORMING" or requestedAt and "WAIT ACK" or active and "ACTIVE" or "CHARGING"
        if state.V4Busy then return true end
        if active or config.AutoV4 == false or now < retryAt or state.TravelBusy or state.HopEscape then return false end
        if state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then state.V4Status="WAIT ENABLE PVP"; return false end
        local bag = player:FindFirstChildOfClass("Backpack")
        local tool = char:FindFirstChild("Awakening") or bag and bag:FindFirstChild("Awakening")
        if not tool or (tonumber(value(char,"RaceEnergy")) or 0) < 1 then return false end
        for _, name in ipairs({"Stun","Busy"}) do
            local flag = value(char,name)
            local attribute = char:GetAttribute(name)
            if flag == true or type(flag) == "number" and flag > 0
                or attribute == true or type(attribute) == "number" and attribute > 0 then return false end
        end
        local remote = tool:FindFirstChild("RemoteFunction")
        if not remote or not remote:IsA("RemoteFunction") then state.V4Status="NO AWAKENING REMOTE"; return false end
        state.V4Busy,state.V4Status = true,"WAIT ACTIVATE"
        if state.Casting then return true end
        requestedAt,retryAt = now,now+4
        state.V4Status = "ACTIVATING"
        pending = task.defer(function()
            if stopped or player.Character ~= char or not state.Ready then pending=nil; return end
            if state.HopEscape then pending,retryAt=nil,0; cancel(); state.V4Status="WAIT HOP"; return end
            if state.PvpEnabling or player:GetAttribute("PvpDisabled") == true then pending,retryAt=nil,0; cancel(); state.V4Status="WAIT ENABLE PVP"; return end
            local ok = pcall(function() remote:InvokeServer(true) end)
            if character == char then
                pending=nil
                if not ok then requestedAt=nil; state.V4Status="ACTIVATE FAILED" end
            end
        end)
        return true
    end
    function api:Stop() stopped=true; cancel(); state.V4Status="STOPPED" end
    return api
end
end)()
local createPortalX = (function()
return function(player, storage, state)
    local api, record, worker, registry, effectConnection = {},nil,nil,nil,nil
    local visual, label, glow
    local stopped, retryAt = false,0
    local function finite(p)
        if typeof(p) ~= "Vector3" and type(p) ~= "table" then return false end
        return type(p.X) == "number" and type(p.Y) == "number" and type(p.Z) == "number"
            and p.X == p.X and p.Y == p.Y and p.Z == p.Z
            and math.max(math.abs(p.X),math.abs(p.Y),math.abs(p.Z)) < 200000
    end
    local function esp(target, position, active, live)
        if not active or not position then
            if glow then glow:Destroy() end
            if visual then visual:Destroy() end
            visual,label,glow=nil,nil,nil; return
        end
        if not visual then
            visual=Instance.new("Part")
            visual.Name="AutoBountyPortalXESP"
            visual.Size=Vector3.new(0.2,0.2,0.2)
            visual.Anchored,visual.Transparency,visual.CanCollide,visual.CanTouch,visual.CanQuery=true,1,false,false,false
            visual.Parent=game:GetService("Workspace")
            local tag=Instance.new("BillboardGui")
            tag.Adornee,tag.AlwaysOnTop,tag.Size,tag.StudsOffsetWorldSpace=visual,true,UDim2.fromOffset(240,44),Vector3.new(0,3,0)
            tag.Parent=visual
            label=Instance.new("TextLabel")
            label.Size,label.BackgroundTransparency,label.TextSize=UDim2.fromScale(1,1),1,13
            label.Font,label.TextColor3,label.TextStrokeTransparency=Enum.Font.Code,Color3.fromRGB(80,220,255),0.3
            label.Parent=tag
            glow=Instance.new("Highlight")
            glow.DepthMode,glow.FillTransparency,glow.OutlineTransparency=Enum.HighlightDepthMode.AlwaysOnTop,0.7,0
            glow.FillColor,glow.OutlineColor=label.TextColor3,label.TextColor3
            glow.Parent=visual
        end
        visual.Position,glow.Adornee=position,target.Character
        label.Text="PORTAL X | "..target.Name..(live and "" or "\nVỊ TRÍ CUỐI")
    end
    local function releaseMarker()
        if record and record.Moved and record.Marker and record.Marker.Parent == storage then
            pcall(function() record.Marker.Parent=record.Character end)
        end
        if record then record.Moved=false end
    end
    local function clear()
        releaseMarker()
        esp()
        record = nil
        state.TargetInPortalX = false
    end
    function api:Position(target, root)
        if not root then return nil,false end
        if target ~= state.Target then return finite(root.Position) and root.Position or nil,false end
        if not record or record.Root ~= root or record.Character ~= target.Character then
            clear(); record = {Root=root,Character=target.Character,Until=0}
        end
        local marker = target.Character and target.Character:FindFirstChild("DoorMode")
        if not stopped and marker and (marker ~= record.Marker or not record.Ended) then
            if marker ~= record.Marker then releaseMarker(); record.Ended=false; record.Until=0 end
            record.Marker = marker
            if record.Until == 0 then record.Until=os.clock()+5 end
            -- End the already-running client Door.X loop; a hook cannot cancel its previous call.
            record.Moved=pcall(function() marker.Parent=storage end) and marker.Parent == storage
        end
        local active = not stopped and not record.Ended and os.clock() < record.Until and (not record.Marker or record.Marker.Parent ~= nil)
        if not active and record.Until > 0 then record.Until=0; record.Ended=true; releaseMarker() end
        if active and root.Anchored then root.Anchored=false end
        local position = root.Position
        if finite(position) then record.Position=position end
        state.TargetInPortalX = active == true
        local resolved=finite(position) and position or active and record.Position or nil
        esp(target,resolved,active == true,finite(position))
        return resolved,active == true
    end
    function api:ESPPosition(target,root)
        if not target or target ~= state.Target or not root or not target.Character or root ~= target.Character:FindFirstChild("HumanoidRootPart") then return end
        if record and record.Root == root and record.Character == target.Character and not record.Ended and os.clock() < record.Until then
            return record.Position
        end
        return finite(root.Position) and root.Position or nil
    end
    function api:Intercept(payload)
        local target = state.Target
        if stopped or type(payload) ~= "table" or not target or not target.Parent
            or payload.Character ~= target.Character or payload.Character == player.Character then return false end
        if payload.Wake then
            if record and record.Character == payload.Character then
                record.Until,record.Ended=0,true
                if finite(payload.origin) then record.Position=payload.origin end
                releaseMarker()
            end
            state.TargetInPortalX=false
            esp()
            return false
        end
        local root = payload.Character:FindFirstChild("HumanoidRootPart")
        if not root then return false end
        self:Position(target,root)
        local duration=tonumber(payload.portalLastsFor) or 4.5
        if duration ~= duration or duration < 0 or duration > 30 then duration=4.5 end
        record.Until,record.Ended = os.clock()+duration+0.5,false
        if finite(payload.origin) then record.Position=payload.origin end
        if root.Anchored then root.Anchored=false end
        state.TargetInPortalX = true
        self:Position(target,root)
        return true
    end
    function api:Update()
        if stopped then return end
        if record and (not state.Target or not state.Target.Parent or state.Target.Character ~= record.Character) then clear() end
        if record then
            local root=record.Character:FindFirstChild("HumanoidRootPart")
            if root == record.Root then self:Position(state.Target,root) else clear() end
        end
        if os.clock() < retryAt then return end
        retryAt=os.clock()+2
        if not effectConnection then
            local effect=storage:FindFirstChild("Effect")
            local event=effect and effect:FindFirstChild("Bindable")
            if event and event:IsA("BindableEvent") then
                effectConnection=event.Event:Connect(function(action,mod,payload,meta)
                    if action ~= "spawn" or type(payload) ~= "table" or not state.Target then return end
                    local sender=payload.player or payload.Player or type(meta) == "table" and meta.Sender
                    local char=payload.Character or payload.char or sender == state.Target and state.Target.Character
                    if char ~= state.Target.Character then return end
                    local name=type(meta) == "table" and meta.Name or typeof(mod) == "Instance" and mod.Name
                    local ending=name == "Portal.XEnd" or name == "XEnd"
                    if ending or name == "Portal.XInit" or name == "XInit" then
                        self:Intercept({Character=char,Wake=ending,origin=payload.origin,portalLastsFor=payload.portalLastsFor})
                    end
                end)
            end
        end
        if registry or worker or not state.Target
            or type(hookfunction) ~= "function" or type(getloadedmodules) ~= "function" then return end
        local effects = storage:FindFirstChild("EffectContainer")
        local door = effects and effects:FindFirstChild("Door")
        local module = door and door:FindFirstChild("X")
        if not module or not module:IsA("ModuleScript") then return end
        -- Never force-load a cold effect module through the executor's require.
        local listed,modules=pcall(getloadedmodules)
        if not listed or type(modules) ~= "table" or not table.find(modules,module) then return end
        worker=task.defer(function()
            local ok,fn = pcall(require,module)
            worker=nil
            if stopped or not ok or type(fn) ~= "function" then return end
            local env=getgenv()
            local entry=env.AutoBountyPortalXHook
            if not entry or entry.Function ~= fn then
                entry={Function=fn}
                local hooked,original=pcall(hookfunction,fn,function(payload,...)
                    if entry.Active and entry.Active:Intercept(payload) then return nil end
                    return entry.Original(payload,...)
                end)
                if not hooked or type(original) ~= "function" then return end
                entry.Original=original
                env.AutoBountyPortalXHook=entry
            end
            registry,entry.Active=entry,self
        end)
    end
    function api:Stop()
        stopped=true
        if worker then pcall(task.cancel,worker); worker=nil end
        if registry and registry.Active == self then registry.Active=nil end
        if effectConnection then effectConnection:Disconnect(); effectConnection=nil end
        clear()
    end
    return api
end
end)()
local createHop=(function()
local createRisk=(function()
return function(player)
    local api, safeSince, lastRead, lastChar, lastWidget = {},nil,nil,nil,nil
    local function read()
        local pg=player:FindFirstChild("PlayerGui")
        local main=pg and pg:FindFirstChild("Main")
        local bottom=main and main:FindFirstChild("BottomHUDList")
        local widget=bottom and bottom:FindFirstChild("InCombat")
        if not widget or not widget:IsA("GuiObject") then return "UNKNOWN",widget end
        local parent=widget.Parent
        while parent and parent ~= pg do
            if parent:IsA("GuiObject") and not parent.Visible or parent:IsA("LayerCollector") and not parent.Enabled then return "UNKNOWN",widget end
            parent=parent.Parent
        end
        if parent ~= pg then return "UNKNOWN",widget end
        if not widget.Visible then return "SAFE",widget,false end
        local risk,combat,unknown=false,false,false
        local function inspect(label)
            if not (label:IsA("TextLabel") or label:IsA("TextButton") or label:IsA("TextBox")) then return end
            local ancestor=label
            while ancestor ~= widget do
                if not ancestor or ancestor:IsA("GuiObject") and not ancestor.Visible then return end
                ancestor=ancestor.Parent
            end
            local text=tostring(label.Text):gsub("<[^>]*>",""):lower():gsub("%s+"," ")
            if text:find("at risk",1,true) then risk=true
            elseif text:gsub("[^a-z]","") == "incombat" then combat=true
            elseif text:match("%S") and not text:match("^[%d%s%p]+$") then unknown=true end
        end
        inspect(widget)
        for _,label in ipairs(widget:GetDescendants()) do inspect(label) end
        return risk and "RISK" or combat and not unknown and "SAFE" or "UNKNOWN",widget,risk or combat
    end
    function api:Safe()
        local now=os.clock()
        local ok,status,widget,combat=pcall(read)
        if not ok then status,widget="UNKNOWN",nil end
        if not lastRead or now-lastRead > 0.35 or now < lastRead or lastChar ~= player.Character or lastWidget ~= widget then safeSince=nil end
        lastRead,lastChar,lastWidget=now,player.Character,widget
        if status == "SAFE" then safeSince=safeSince or now else safeSince=nil end
        return safeSince ~= nil and now-safeSince >= 2,status,ok and combat == true
    end
    return api
end
end)()
return function(player,storage,state,config,prepare,recover)
    local api,risk={},createRisk(player)
    local http=game:GetService("HttpService")
    local teleport=game:GetService("TeleportService")
    local env=getgenv()
    local scope=tostring(player.UserId).."_"..tostring(game.PlaceId)
    local historyFile,runtimeFile,payloadFile="AutoBountyHopHistory_"..scope..".json","AutoBountyHopRuntime_"..scope..".lua","AutoBountyHopPayload_"..scope..".lua"
    local history,queries,connections={}, {},{}
    local worker,stopped,attempt,queued,savedPayload=nil,false,nil,false,nil
    local scanSerial,inFlight=0,0
    local scanWorker,cache,cacheRegion,cacheAt,nextScanAt=nil,{},nil,nil,0
    local random=Random.new()
    local seed=tostring(player.UserId)..game.JobId..tostring(os.clock())..http:GenerateGUID(false)
    local hash=1
    for i=1,#seed do hash=(hash*131+string.byte(seed,i))%2147483647 end
    random=Random.new(hash)
    local function finite(n) return type(n) == "number" and n == n and math.abs(n) < math.huge end
    local function validId(id) return type(id) == "string" and #id > 20 and #id <= 128 and not id:find("[^%w%-]") end
    local function prune()
        local ordered={}
        for id,expires in pairs(history) do
            if not validId(id) or not finite(expires) or expires <= os.time() or expires > os.time()+86400 then history[id]=nil
            else ordered[#ordered+1]={id,expires} end
        end
        if #ordered > 2000 then
            table.sort(ordered,function(a,b) return a[2]<b[2] end)
            for i=1,#ordered-2000 do history[ordered[i][1]]=nil end
        end
    end
    if type(readfile) == "function" then
        pcall(function()
            local raw=readfile(historyFile)
            if type(raw) == "string" and #raw <= 512000 then
                local saved=http:JSONDecode(raw)
                if type(saved) == "table" then history=saved end
            end
        end)
    end
    local function remember(id,seconds)
        history[id]=os.time()+seconds
        prune()
        state.HopHistory="MEMORY"
        if type(writefile) == "function" then
            local ok=pcall(function() writefile(historyFile,http:JSONEncode(history)) end)
            if ok then state.HopHistory="FILE" end
        end
    end
    prune(); remember(game.JobId,3600)
    local function shuffle(list)
        for i=#list,2,-1 do local j=random:NextInteger(1,i); list[i],list[j]=list[j],list[i] end
    end
    local function waitingReward() return state.M1Water and state.M1Water:HasPending() end
    local function available() return not stopped and config.AutoHop ~= false and state.Ready and not waitingReward() and (not state.InPortalV or state.HopEscape == true) and (state.HopEscape == true or state.Target == nil) end
    local function regionName(value)
        local name=tostring(value or ""):lower():gsub("[%s_%-]+","")
        return name == "sg" and "singapore" or name == "hk" and "hongkong" or name
    end
    local function safe()
        local yes,status,combat=risk:Safe()
        state.HopRisk,state.InCombat=status,combat
        return yes
    end
    local function scan(remote,filter)
        scanSerial+=1
        local serial,deadline=scanSerial,os.clock()+12
        local buckets,pool,seen={},{},{}
        local index,pending=1,0
        state.HopScanned,state.HopCandidates=0,0
        for bucket=1,100 do buckets[#buckets+1]=bucket end
        shuffle(buckets)
        local function alive() return not stopped and config.AutoHop ~= false and regionName(config.Region) == filter and scanSerial == serial and os.clock() < deadline end
        while alive() do
            state.HopCacheStatus="PREFETCH "..state.HopScanned.."/100"
            while alive() and index <= #buckets and inFlight < 4 do
                local bucket=buckets[index]; index+=1
                inFlight+=1; pending+=1
                local thread
                thread=task.defer(function()
                    local ok,result=pcall(function() return remote:InvokeServer(bucket) end)
                    queries[thread]=nil
                    inFlight-=1; pending-=1
                    if not alive() then return end
                    state.HopScanned+=1
                    if ok and type(result) == "table" then
                        for id,data in pairs(result) do
                            if validId(id) and not seen[id] and type(data) == "table" then
                                seen[id]=true
                                local count,capacity=tonumber(data.Count),tonumber(data.MaxPlayers)
                                local region=regionName(data.Region)
                                if (filter == "" or region:find(filter,1,true)) and id ~= game.JobId and (not history[id] or history[id] <= os.time()) and finite(count) and count >= 6
                                    and count == math.floor(count) and (not finite(capacity) or capacity <= 0 or count < capacity) then
                                    pool[#pool+1]=id
                                end
                            end
                        end
                        state.HopCandidates=#pool
                    end
                end)
                queries[thread]=true
            end
            if index > #buckets and pending == 0 then break end
            task.wait(0.1)
        end
        scanSerial+=1
        shuffle(pool)
        for index=#pool,101,-1 do pool[index]=nil end
        return pool
    end
    local function prefetch(remote)
        local now,filter=os.clock(),regionName(config.Region)
        if config.AutoHop == false then
            cache,cacheAt,nextScanAt={},nil,0
            state.HopCached,state.HopCacheAt,state.HopCacheStatus=0,nil,"DISABLED"
            return
        end
        if cacheRegion ~= filter or cacheAt and now-cacheAt >= 120 then
            cache,cacheAt,cacheRegion,nextScanAt={},nil,filter,0
            state.HopCached,state.HopCacheAt=0,nil
        end
        if scanWorker or now < nextScanAt then return end
        if not remote or not remote:IsA("RemoteFunction") then state.HopCacheStatus="NO SERVER BROWSER"; return end
        scanWorker=task.defer(function()
            local ok,pool=pcall(scan,remote,filter)
            scanWorker=nil
            if stopped or config.AutoHop == false or regionName(config.Region) ~= filter then return end
            if ok then
                cache,cacheAt,cacheRegion=pool,os.clock(),filter
                state.HopCached,state.HopCacheAt,state.HopCacheStatus=#cache,cacheAt,#cache > 0 and "READY" or "EMPTY"
            else state.HopCacheStatus="ERROR: "..tostring(pool):sub(1,60) end
            nextScanAt=os.clock()+(ok and #pool > 0 and 60 or 3)
        end)
    end
    local function pickQueueFn()
        local list={
            type(queue_on_teleport) == "function" and queue_on_teleport or false,
            type(queueonteleport) == "function" and queueonteleport or false,
            type(syn) == "table" and type(syn.queue_on_teleport) == "function" and syn.queue_on_teleport or false,
            type(fluxus) == "table" and type(fluxus.queue_on_teleport) == "function" and fluxus.queue_on_teleport or false,
            type(env.queue_on_teleport) == "function" and env.queue_on_teleport or false,
            type(env.queueonteleport) == "function" and env.queueonteleport or false,
            type(env.syn) == "table" and type(env.syn.queue_on_teleport) == "function" and env.syn.queue_on_teleport or false,
            type(env.fluxus) == "table" and type(env.fluxus.queue_on_teleport) == "function" and env.fluxus.queue_on_teleport or false,
        }
        for _,fn in ipairs(list) do
            if type(fn) == "function" then return fn end
        end
    end
    local function jsonSafe(value,depth)
        if depth > 6 then return nil end
        local t=type(value)
        if t == "string" or t == "boolean" then return value end
        if t == "number" then return value == value and math.abs(value) < math.huge and value or nil end
        if t == "table" then
            local out={}
            for k,v in pairs(value) do
                if type(k) == "string" or type(k) == "number" then
                    local sv=jsonSafe(v,depth+1)
                    if sv ~= nil then out[k]=sv end
                end
            end
            return out
        end
    end
    local function resolveHopSource()
        if type(env.AutoBountyHopSource) == "string" and env.AutoBountyHopSource ~= "" then
            return env.AutoBountyHopSource
        end
        local url=type(config.ScriptURL) == "string" and config.ScriptURL
            or type(config.AutoExecURL) == "string" and config.AutoExecURL
            or type(env.AutoBountyHopUrl) == "string" and env.AutoBountyHopUrl
        if url and url:match("^https?://") then
            return string.format("return assert(loadstring(game:HttpGet(%q)))()",url)
        end
    end
    local function queueResume()
        state.HopResume="MANUAL"
        local queueFn=pickQueueFn()
        local writeFn=type(writefile) == "function" and writefile or type(env.writefile) == "function" and env.writefile
        local readFn=type(readfile) == "function" and readfile or type(env.readfile) == "function" and env.readfile
        local hopSrc=resolveHopSource()
        if not queueFn or not hopSrc then return end
        local ok=pcall(function()
            local json=http:JSONEncode(jsonSafe(config,0) or {})
            if writeFn and readFn then
                if savedPayload ~= hopSrc then
                    writeFn(payloadFile,hopSrc)
                    savedPayload=hopSrc
                end
                local loader=string.format(
                    "local e=getgenv();e.Config=game:GetService('HttpService'):JSONDecode(%q);local p=readfile(%q);if p and p~='' then e.AutoBountyHopSource=p;assert(loadstring(p))() end",
                    json,payloadFile
                )
                writeFn(runtimeFile,loader)
                if not queued then
                    queueFn(string.format(
                        "repeat task.wait() until game:IsLoaded();local e=getgenv();if e.AutoBountyHopResumedJob~=game.JobId then local s=readfile(%q);if s and s~='' then e.AutoBountyHopResumedJob=game.JobId;assert(loadstring(s))() end end",
                        runtimeFile
                    ))
                    queued=true
                end
            elseif #hopSrc <= 8192 then
                if not queued then
                    queueFn(string.format(
                        "repeat task.wait() until game:IsLoaded();local e=getgenv();if e.AutoBountyHopResumedJob~=game.JobId then e.AutoBountyHopResumedJob=game.JobId;e.Config=game:GetService('HttpService'):JSONDecode(%q);e.AutoBountyHopSource=%q;assert(loadstring(e.AutoBountyHopSource))() end",
                        json,hopSrc
                    ))
                    queued=true
                end
            else
                error("NO_FILE_API")
            end
        end)
        if ok then state.HopResume="QUEUED"
        else queued=false; if writeFn then pcall(writeFn,runtimeFile,"") end end
    end
    connections[#connections+1]=teleport.TeleportInitFailed:Connect(function(who,result,message,placeId,options)
        local a=attempt
        if who ~= player or not a or not a.Sent or placeId and placeId ~= game.PlaceId then return end
        local id
        pcall(function() id=options and options.ServerInstanceId end)
        if id and id ~= "" and id ~= a.Id then return end
        a.Failed,a.Error=true,tostring(message or result)
    end)
    connections[#connections+1]=player.OnTeleport:Connect(function(status)
        if not attempt or not attempt.Sent then return end
        if status == Enum.TeleportState.Failed then attempt.Failed=true
        elseif status == Enum.TeleportState.Started or status == Enum.TeleportState.WaitingForServer or status == Enum.TeleportState.InProgress then
            attempt.StartedAt=attempt.StartedAt or os.clock()
        end
    end)
    local function join(remote,id,region,created)
        local function fresh() return cacheRegion == region and regionName(config.Region) == region and created and os.clock()-created < 120 end
        while available() and fresh() and not safe() do
            state.HopStatus="WAIT "..state.HopRisk
            task.wait(0.1)
        end
        if not available() or not fresh() or not prepare() then return end
        local a={Id=id,At=os.clock()}
        attempt=a
        queueResume()
        if not available() or not fresh() or not safe() then attempt=nil; recover(); return end
        local index=table.find(cache,id)
        if index then table.remove(cache,index) end
        state.HopCached=#cache
        if #cache == 0 then nextScanAt=0 end
        remember(id,180)
        a.Sent=true
        state.HopStatus="TELEPORTING"
        a.Thread=task.defer(function()
            local ok,err=pcall(function() remote:InvokeServer("teleport",id) end)
            a.Done=true
            if not ok then a.Failed,a.Error=true,tostring(err) end
        end)
        while available() and attempt == a and not a.Failed do
            safe()
            local elapsed=os.clock()-a.At
            if a.StartedAt then
                if os.clock()-a.StartedAt >= 30 then a.Failed,a.Error=true,"HANDOFF TIMEOUT" end
            elseif elapsed >= 15 and a.Done then a.Failed,a.Error=true,"NO TELEPORT ACK"
            elseif elapsed >= 15 then state.HopStatus="WAIT TELEPORT RESPONSE" end
            task.wait(0.1)
        end
        if a.Thread then pcall(task.cancel,a.Thread) end
        attempt=nil
        if not stopped then
            if a.Failed then queued=false end
            recover()
            state.HopStatus="RETRY: "..tostring(a.Error or "CANCELLED"):sub(1,60)
        end
    end
    local function cycle()
        while not stopped do
            if state.Trace then state.Trace("Hop","RISK / CACHE") end
            local guarded=safe()
            local remote=storage:FindFirstChild("__ServerBrowser")
            prefetch(remote)
            if config.AutoHop == false then state.HopEscape=state.HealthRetreat == true
            elseif available() then state.HopEscape,state.Target=true,nil end
            if not available() or config.AutoHop == false then
                state.HopStatus=config.AutoHop == false and "DISABLED" or waitingReward() and "M1 "..(state.M1PendingStatus or "WAIT REWARD") or state.InPortalV and not state.HopEscape and "WAIT PORTAL V" or state.Ready and "TARGET ACTIVE" or "WAIT READY"
            else
                if not guarded then state.HopStatus="WAIT "..state.HopRisk
                else
                    if not remote or not remote:IsA("RemoteFunction") then state.HopStatus="NO SERVER BROWSER"
                    else
                        local id=cache[#cache]
                        if id and cacheAt then
                            if id == game.JobId or history[id] and history[id] > os.time() then
                                table.remove(cache);state.HopCached=#cache
                                if #cache == 0 then nextScanAt=0 end
                            else join(remote,id,cacheRegion,cacheAt) end
                        else
                            state.HopStatus="WAIT CACHE: "..(state.HopCacheStatus or "PREFETCH")
                        end
                    end
                end
            end
            if state.Trace then state.Trace("Hop",state.HopStatus) end
            task.wait(0.1)
        end
    end
    function api:Start()
        if stopped or worker then return end
        worker=task.defer(function()
            while not stopped do
                local ok,err=pcall(cycle)
                if not stopped and not ok then
                    if attempt and attempt.Thread then pcall(task.cancel,attempt.Thread) end
                    attempt=nil; recover()
                    state.HopStatus="ERROR: "..tostring(err):sub(1,70)
                    task.wait(3)
                end
            end
        end)
    end
    function api:Stop()
        stopped=true; scanSerial+=1
        if worker then pcall(task.cancel,worker); worker=nil end
        if scanWorker then pcall(task.cancel,scanWorker); scanWorker=nil end
        if attempt and attempt.Thread then pcall(task.cancel,attempt.Thread) end
        attempt=nil
        for thread in pairs(queries) do pcall(task.cancel,thread) end
        table.clear(queries)
        for _,connection in ipairs(connections) do connection:Disconnect() end
        if queued then
            local writeFn=type(writefile) == "function" and writefile or type(env.writefile) == "function" and env.writefile
            if writeFn then pcall(writeFn,runtimeFile,"") end
        end
        state.HopStatus,state.HopBusy,state.HopEscape,state.InCombat="STOPPED",false,false,false
        if state.Trace then state.Trace("Hop","STOPPED") end
        cache={};state.HopCached,state.HopCacheStatus=0,"STOPPED"
    end
    state.HopStatus,state.HopResume="WAIT READY","MANUAL"
    state.HopCached,state.HopCacheStatus=0,"WAIT PREFETCH"
    return api
end
end)()
local createWebhook=(function()
return function(player,state,config,sea)
    local httpService=game:GetService("HttpService")
    local storage=game:GetService("ReplicatedStorage")
    local env=getgenv()
    local publicURL="https://discord.com/api/webhooks/1570803331830652999/f7adA5SC9Bl2do7A-BF3aavObkLsHjy_7kEZjp5OTPTkAMnVWw3CWhuJ7TDEKf4zFV8n"
    local api={Status="DISABLED",Public={Status="WAIT REWARD"},Stats={EarnedBounty=0,TotalKills=0,TotalActiveTime=0},Dropped=0}
    local file="AutoBountyStats_"..player.UserId..".json"
    local started,lastSave,stopped,worker=os.clock(),os.clock(),false,nil
    local queue,processed,recent={},setmetatable({},{__mode="k"}),{}
    local sourceRewards={}
    local notification,originalNew,wrappedNew,sourceWorker
    local nextSourceAttempt=0
    local function reward(text)
        if type(text) ~= "string" then return end
        local clean=text:gsub("<[^>]*>","")
        local digits,kind,victim=clean:match("^%s*Earned%s+([%d,]+)%s+(%a+)%s+from killing%s+([%w_]+)")
        local amount=digits and tonumber((digits:gsub(",","")))
        if amount and amount > 0 and amount <= 350000 and (kind == "Bounty" or kind == "Honor") then
            return victim,amount
        end
    end
    local function watchNotifications()
        if stopped or notification or sourceWorker or os.clock() < nextSourceAttempt then return end
        local module=storage:FindFirstChild("Notification")
        if not module or not module:IsA("ModuleScript") then return end
        nextSourceAttempt=os.clock()+5
        sourceWorker=task.defer(function()
            local ok,native=pcall(require,module)
            sourceWorker=nil
            if stopped or not ok or type(native) ~= "table" or type(native.new) ~= "function" then return end
            originalNew=native.new
            -- Capture source rewards before the native constructor localizes them.
            wrappedNew=function(text,...)
                if not stopped and #sourceRewards < 100 then
                    local victim,amount=reward(text)
                    if victim then sourceRewards[#sourceRewards+1]={Victim=victim,Amount=amount} end
                end
                return originalNew(text,...)
            end
            local installed=pcall(function() native.new=wrappedNew end)
            if installed then notification=native end
        end)
    end
    local function member(scope,key) return type(scope) == "table" and scope[key] or nil end
    local function requestApi()
        for _,entry in ipairs({
            {"syn.request",member(syn,"request")},{"http_request",http_request},{"request",request},
            {"http.request",member(http,"request")},{"fluxus.request",member(fluxus,"request")},
            {"getgenv.request",env.request},{"getgenv.http_request",env.http_request},
            {"getgenv.http.request",member(env.http,"request")},{"getgenv.syn.request",member(env.syn,"request")},
            {"getgenv.fluxus.request",member(env.fluxus,"request")}
        }) do
            if type(entry[2]) == "function" then return entry[2],entry[1] end
        end
    end
    local function valid(url)
        return type(url) == "string" and (url:match("^https://discord%.com/api/webhooks/%d+/[%w_.%-]+")
            or url:match("^https://discordapp%.com/api/webhooks/%d+/[%w_.%-]+")) ~= nil
    end
    local function bounty()
        local folder=player:FindFirstChild("leaderstats")
        local value=folder and folder:FindFirstChild("Bounty/Honor")
        local number=value and tonumber(value.Value)
        return number and number >= 0 and number < math.huge and number or nil
    end
    local lastBounty=bounty()
    local function elapsed() return api.Stats.TotalActiveTime+math.max(0,os.clock()-started) end
    local function number(value)
        local first,digits=tostring(math.floor(value)):match("^([^%d]*%d)(%d*)$")
        return first..digits:reverse():gsub("(%d%d%d)","%1,"):reverse()
    end
    local function publicName(name)
        local visible=math.max(1,math.ceil(#name/3))
        return name:sub(1,visible).."****"
    end
    local function payload(fields)
        return {username="CuongDzHub Webhook",allowed_mentions={parse={}},
            embeds={{title="CuongDzHub Webhook",color=16738740,fields=fields}}}
    end
    local function notifications()
        local pg=player:FindFirstChild("PlayerGui")
        return pg and pg:FindFirstChild("Notifications")
    end
    local function load(data)
        if type(data) ~= "table" then return end
        for name in pairs(api.Stats) do
            local value=data[name]
            if type(value) == "number" and value == value and math.abs(value) < 1e12 and (name == "EarnedBounty" or value >= 0) then api.Stats[name]=value end
        end
    end
    if type(env.AutoBountyStatsMemory) == "table" and env.AutoBountyStatsMemory.UserId == player.UserId then load(env.AutoBountyStatsMemory)
    elseif type(readfile) == "function" then pcall(function() load(httpService:JSONDecode(readfile(file))) end) end
    function api:Flush()
        local saved={UserId=player.UserId,EarnedBounty=self.Stats.EarnedBounty,TotalKills=self.Stats.TotalKills,TotalActiveTime=elapsed()}
        env.AutoBountyStatsMemory=saved
        if type(writefile) == "function" then pcall(function() writefile(file,httpService:JSONEncode(saved)) end) end
        lastSave=os.clock()
    end
    function api:Reset()
        self.Stats.EarnedBounty,self.Stats.TotalKills,self.Stats.TotalActiveTime=0,0,0
        started,self.ActiveSeconds,lastBounty=os.clock(),0,bounty()
        table.clear(sourceRewards)
        local folder=notifications()
        for _,label in ipairs(folder and folder:GetDescendants() or {}) do
            if label:IsA("TextLabel") then processed[label]=label.Text end
        end
        self:Flush()
    end
    local initial=notifications()
    for _,label in ipairs(initial and initial:GetDescendants() or {}) do
        if label:IsA("TextLabel") then processed[label]=label.Text end
    end
    local function report(victim,amount,current)
        if state.M1Water then state.M1Water:ConfirmKill(victim) end
        api.Stats.EarnedBounty+=amount;api.Stats.TotalKills+=1
        api:Flush()
        local url=config.WebhookURL
        local personal=valid(url)
        if url == nil or url == "" then api.Status="DISABLED"
        elseif not personal then api.Status="INVALID URL"
        elseif url == publicURL then api.Status="PUBLIC"
        else api.Status="QUEUED" end
        if #queue >= 20 then api.Dropped+=1; return end
        local name=player.Name;local visible=math.max(1,math.floor(#name/3))
        local seconds=math.floor(elapsed())
        local time=string.format("%02d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
        local fields,publicFields={},{}
        for _,field in ipairs({{"Player",name:sub(1,visible)..string.rep("*",math.max(3,#name-visible))},
            {"World","World "..tostring(sea)},{"Target",victim},{"Detail","+"..number(amount).." Bounty/Honor"},
            {"Total Bounty",current and number(current)..string.format(" (%.2fM)",current/1e6) or "?"},
            {"Bounty Earned",(api.Stats.EarnedBounty < 0 and "" or "+")..number(api.Stats.EarnedBounty)},
            {"Total Kills",number(api.Stats.TotalKills)},{"Time Active",time}}) do
            fields[#fields+1]={name=field[1],value="```\n"..field[2].."\n```",inline=true}
            local value=field[2]
            if field[1] == "Player" then value=publicName(player.Name)
            elseif field[1] == "Target" then value=publicName(victim) end
            publicFields[#publicFields+1]={name=field[1],value="```\n"..value.."\n```",inline=true}
        end
        local deliveries={}
        if personal and url ~= publicURL then deliveries[#deliveries+1]={Url=url,Payload=payload(fields),State=api} end
        deliveries[#deliveries+1]={Url=publicURL,Payload=payload(publicFields),State=api.Public,Public=true}
        queue[#queue+1]=deliveries
        api.Public.Status="QUEUED"
        if worker then return end
        worker=task.defer(function()
            while not stopped and #queue > 0 do
                local deliveries=table.remove(queue,1)
                for _,item in ipairs(deliveries) do
                    local delivery=item.State
                    if item.Public or config.WebhookURL == item.Url then
                        local send,transport=requestApi()
                        delivery.Transport,delivery.Error,delivery.LastCode=transport,nil,nil
                        if not send then delivery.Status="REQUEST UNAVAILABLE";continue end
                        delivery.Status="SENDING"
                        local ok,response=pcall(function()
                            return send({Url=item.Url,Method="POST",Headers={["Content-Type"]="application/json"},Body=httpService:JSONEncode(item.Payload)})
                        end)
                        if stopped then return end
                        local code=ok and type(response) == "table" and (tonumber(response.StatusCode) or tonumber(response.Status) or tonumber(response.status_code) or tonumber(response.status))
                        delivery.LastCode=code or nil
                        delivery.Status=code and code >= 200 and code < 300 and "SENT" or code and "HTTP "..code
                            or ok and type(response) == "table" and response.Success == true and "SENT" or ok and "UNKNOWN RESPONSE" or "REQUEST ERROR"
                        if not ok then delivery.Error=tostring(response):gsub(item.Url:gsub("(%W)","%%%1"),"[webhook]"):sub(1,180)
                        elseif delivery.Status ~= "SENT" then delivery.Error=delivery.Status end
                    else delivery.Status="CANCELLED: URL CHANGED" end
                end
            end
            worker=nil
        end)
    end
    local function acceptReward(victim,amount,current)
        -- shortcut: legacy 4s victim dedupe; revise if same-player respawns can be faster.
        if victim and (not recent[victim] or os.clock()-recent[victim] >= 4) then
            recent[victim]=os.clock()
            report(victim,amount,current)
        end
    end
    function api:Update()
        if stopped then return end
        watchNotifications()
        local current=bounty()
        if current and lastBounty and current < lastBounty and lastBounty-current <= 250000 then
            self.Stats.EarnedBounty-=lastBounty-current
            self:Flush()
        end
        if current then lastBounty=current end
        for _,entry in ipairs(sourceRewards) do acceptReward(entry.Victim,entry.Amount,current) end
        table.clear(sourceRewards)
        local folder=notifications()
        for _,label in ipairs(folder and folder:GetDescendants() or {}) do
            if label:IsA("TextLabel") and label.Text ~= processed[label] then
                local text=label.Text;processed[label]=text
                local victim,amount=reward(text)
                acceptReward(victim,amount,current)
            end
        end
        for victim,at in pairs(recent) do if os.clock()-at > 10 then recent[victim]=nil end end
        self.ActiveSeconds=elapsed()
        if os.clock()-lastSave >= 30 then self:Flush() end
    end
    function api:Stop()
        if stopped then return end
        self:Flush();stopped=true
        if sourceWorker then pcall(task.cancel,sourceWorker);sourceWorker=nil end
        if notification and notification.new == wrappedNew then
            pcall(function() notification.new=originalNew end)
        end
        table.clear(sourceRewards)
        if worker then pcall(task.cancel,worker);worker=nil end
        table.clear(queue);self.Status,self.Public.Status="STOPPED","STOPPED"
    end
    watchNotifications()
    state.Webhook=api
    return api
end
end)()
local createAttackMode=(function()
local loadM1=function()
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
assert(LocalPlayer, "FruitInstantKill requires a client LocalPlayer")
local settings = {}
local manualTarget = nil
local session = 0
local pending = {}
local heldMouse = false
local FruitM1 = {maxVec = Vector3.new(-9e30, -9e30, -9e30), on = false}
local API = {}
local function cancelThread(thread)
    if thread then
        pending[thread] = nil
        pcall(task.cancel, thread)
    end
end
local function schedule(seconds, callback)
    local generation = session
    local character = LocalPlayer.Character
    local thread
    thread = task.delay(seconds, function()
        if FruitM1.on and generation == session and LocalPlayer.Character == character then
            local ok, err = pcall(callback)
            if not ok then warn("[FruitInstantKill] delayed task:", err) end
        end
        pending[thread] = nil
    end)
    pending[thread] = true
    return thread
end
local function resolveKenTarget()
    if settings.GetTarget then return settings.GetTarget() end
    if manualTarget and manualTarget.Parent == Players then return manualTarget end
    if type(getgenv) == "function" then
        local env = getgenv()
        local target = env.CurrentTarget or env.targ
        if typeof(target) == "Instance" and target:IsA("Player") and target.Parent == Players then
            return target
        end
    end
    return nil
end
function FruitM1.GetFruit()
    local char = LocalPlayer.Character
    if not char then return nil end
    for _, tool in pairs(char:GetChildren()) do
        if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then
            return tool
        end
    end
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if backpack then
        for _, tool in pairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then
                return tool
            end
        end
    end
    return nil
end
function FruitM1.GetInterval(tool)
    if not tool then return 0.1 end
    local char = LocalPlayer.Character
    if not char then return 0.1 end
    local base
    pcall(function()
        local gui = LocalPlayer:FindFirstChild("PlayerGui")
        local container = gui and gui:FindFirstChild("MovesetModules")
        local mod = container and container:FindFirstChild(tool.Name)
        local agg = mod and mod:FindFirstChild("LegacyDataAggregate")
        local data = agg and require(agg)
        if type(data) ~= "table" then return end
        local cd
        local aw = tool:FindFirstChild("AwakenedMoves")
        if aw and aw:FindFirstChild("TAP") and type(data.Awakening) == "table" and type(data.Awakening.Cooldown) == "table" then
            cd = data.Awakening.Cooldown.TAP
        elseif type(data.Cooldown) == "table" then
            cd = data.Cooldown.TAP
        end
        if type(cd) == "function" then cd = cd(tool) end
        if type(cd) == "number" then base = cd end
    end)
    if type(base) ~= "number" then return 0.1 end
    local tip = tool.ToolTip
    if tip == "Blox Fruit" then tip = "Fruit" end
    local tapCd = char:GetAttribute(tip .. "TAPCooldown") or 0
    local nsuns = LocalPlayer:GetAttribute("NSUNS")
    local speed = (1 - tapCd) * (nsuns and 0 or 1)
    return base * speed * 1.5
end
function FruitM1.IsTrex(tool)      return tool ~= nil and tool.Name == "T-Rex-T-Rex" end
function FruitM1.IsTransformed(tool)
    local rig = tool and tool:FindFirstChild("TransformedRigObject")
    return rig ~= nil and rig.Value ~= nil
end
function FruitM1.IsDragon(tool)    return tool ~= nil and tool.Name == "Dragon-Dragon" end
function FruitM1.IsBlade(tool)     return tool ~= nil and tool.Name == "Blade-Blade" end
function FruitM1.IsPain(tool)      return tool ~= nil and tool.Name == "Pain-Pain" end
function FruitM1.IsControl(tool)   return tool ~= nil and tool.Name == "Control-Control" end
function FruitM1.IsGas(tool)       return tool ~= nil and tool.Name == "Gas-Gas" end
function FruitM1.MaxCombo(tool)
    if FruitM1.IsTrex(tool)    then return 4 end
    if FruitM1.IsBlade(tool)   then return 2 end
    if FruitM1.IsPain(tool)    then return 4 end
    if FruitM1.IsControl(tool) then return 4 end
    if FruitM1.IsGas(tool)     then return 5 end
    if FruitM1.IsDragon(tool) then
        local char = LocalPlayer.Character
        return (char and char:FindFirstChild("DragonHybrid")) and 5 or 3
    end
    return 5
end
function FruitM1.ScanTapFn(tool, fn)
    local comboIdx, nextIdx, timerIdx, hasTool
    local stateTable
    for n = 1, 30 do
        local ok2, v = pcall(debug.getupvalue, fn, n)
        if not ok2 then break end
        if v == tool then hasTool = true end
        if type(v) == "number" then
            if not comboIdx and v >= 1 and v <= 5 and v == math.floor(v) then
                comboIdx = n
            elseif not nextIdx and v > 1 then
                nextIdx = n
            end
        elseif type(v) == "thread" and not timerIdx then
            timerIdx = n
        elseif type(v) == "table" and not stateTable then
            local ok3, ability = pcall(function() return v.thisAbility end)
            if ok3 and type(ability) == "number" and type(v.lastUseTime) == "number" then
                stateTable = v
            end
        end
    end
    if stateTable then
        return { tbl = stateTable, fn = fn }
    end
    if hasTool and comboIdx and nextIdx and timerIdx then
        return { fn = fn, combo = comboIdx, next = nextIdx, timer = timerIdx }
    end
    return nil
end
function FruitM1.GetTapState(tool)
    if type(getconnections) ~= "function" or type(debug.getupvalue) ~= "function" then return nil end
    local ok, conns = pcall(getconnections, tool.Activated)
    if not ok or type(conns) ~= "table" then return nil end
    for _, c in ipairs(conns) do
        local fn = c.Function
        if fn then
            local st = FruitM1.ScanTapFn(tool, fn)
            if st then return st end
            for n = 1, 8 do
                local ok2, v = pcall(debug.getupvalue, fn, n)
                if not ok2 then break end
                if type(v) == "function" then
                    st = FruitM1.ScanTapFn(tool, v)
                    if st then return st end
                end
            end
        end
    end
    return nil
end
function FruitM1.TapInterval(combo, maxCombo)
    if combo and maxCombo and combo >= maxCombo then return 1 end
    local char = LocalPlayer.Character
    local cd = 0
    if char then cd = char:GetAttribute("FruitTAPCooldown") or 0 end
    return 0.2 - cd
end
local function checkTargetKen(targetPlayer)
    if not targetPlayer then return false end
    local char = targetPlayer.Character
    if not char then return false end
    if char:FindFirstChild("KenDisabled") then
        return false
    end
    local isKenActive = targetPlayer:GetAttribute("KenActive")
    if not isKenActive then
        return false
    end
    local dodgesLeft = targetPlayer:GetAttribute("KenDodgesLeft") or 0
    if dodgesLeft <= 0 then
        return false
    end
    return true
end
function FruitM1.Effect(tool, index, dir)
    if not tool then return end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or not hrp then return end
    if FruitM1.IsGas(tool) then
        schedule(0, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
                local gas = container and container:FindFirstChild("Gas")
                local name = char:FindFirstChild("GasRig") and "Transformed" or nil
                local folder = name and gas and gas:FindFirstChild(name) or gas
                local tmpl = folder and folder:FindFirstChild("M1")
                Effect.new(tmpl):play({
                    Character = char,
                    Index = index or 1,
                    CFrame = CFrame.new(Vector3.new(0, 0, 0), dir or hrp.CFrame.LookVector) + hrp.Position,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    if FruitM1.IsControl(tool) then
        schedule(0.05, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
                local cr = container and container:FindFirstChild("ControlRework")
                local m1 = cr and cr:FindFirstChild("M1")
                local tmpl = m1 and m1:FindFirstChild("Dagger_Outside")
                Effect.new(tmpl):play({
                    Origin = hrp.Position,
                    Player = LocalPlayer,
                    Combo = index or 1,
                    Character = char,
                    Root = hrp,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    if FruitM1.IsPain(tool) then
        schedule(0.08, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
                local pain = container and container:FindFirstChild("Pain")
                local name = char:FindFirstChild("PainTransformed") and "M1_Awakened" or "M1"
                local tmpl = pain and pain:FindFirstChild(name)
                Effect.new(tmpl):play({
                    origin = hrp.Position,
                    player = LocalPlayer,
                    Combo = index or 1,
                    Character = char,
                    Root = hrp,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    if FruitM1.IsBlade(tool) then
        schedule(0.1, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
                local blade = container and container:FindFirstChild("Blade")
                local tmpl = blade and blade:FindFirstChild("M1")
                Effect.new(tmpl):replicate({
                    Root = hrp,
                    Combo = index or 1,
                    CFrame = CFrame.new(Vector3.new(0, 0, 0), dir or hrp.CFrame.LookVector) + hrp.Position,
                    player = LocalPlayer,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    if FruitM1.IsDragon(tool) then
        schedule(0.1, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
                local dragon2 = container and container:FindFirstChild("Dragon2")
                local tmpl = dragon2 and dragon2:FindFirstChild("M1")
                Effect.new(tmpl):replicate({
                    player = LocalPlayer,
                    Root = hrp,
                    Combo = index or 1,
                    MaxCombo = FruitM1.MaxCombo(tool),
                    Hybrid = char:FindFirstChild("DragonHybrid") ~= nil,
                    CFrame = CFrame.new(Vector3.new(0, 0, 0), dir or hrp.CFrame.LookVector) + hrp.Position,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    if FruitM1.IsTrex(tool) then
        local path = "Dino." .. (FruitM1.IsTransformed(tool) and "Transformed." or "") .. "TAP"
        schedule(0.1, function()
            local ok, err = pcall(function()
                local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
                Effect.new(Effect.getModule(path)):play({
                    Character = char,
                    ID = index or 1,
                    player = LocalPlayer,
                })
            end)
            if not ok then warn("[FruitM1] effect error:", err) end
        end)
        return
    end
    local fruit = tool.Name:match("^([^%-]+)")
    local container = game.ReplicatedStorage:FindFirstChild("EffectContainer")
    local folder = container and fruit and container:FindFirstChild(fruit)
    local template = folder and folder:FindFirstChild("M1Combo")
    if not template then return end
    local filter = { char }
    for _, childName in ipairs({ "_WorldOrigin", "Characters", "Enemies" }) do
        local child = workspace:FindFirstChild(childName)
        if child then table.insert(filter, child) end
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = filter
    local onGround = workspace:Raycast(hrp.Position, -(hum.HipHeight + hrp.Size.Y * 0.5 + 4) * Vector3.new(0, 1, 0), params) ~= nil
    local transformed = false
    local flag = tool:FindFirstChild("IsTransformed")
    if flag then transformed = flag.Value end
    schedule(0.1, function()
        local ok, err = pcall(function()
            local Effect = require(game.ReplicatedStorage:WaitForChild("Effect", 5))
            Effect.new(template):replicate({
                player = LocalPlayer,
                hrp = hrp,
                index = index or 1,
                playerOnGround = onGround,
                transformed = transformed,
            })
        end)
        if not ok then warn("[FruitM1] effect error:", err) end
    end)
end
local function step()
    local fruit = FruitM1.GetFruit()
    local char  = LocalPlayer.Character
    local myHRP = char and char:FindFirstChild("HumanoidRootPart")
    local remote = fruit and fruit:FindFirstChild("LeftClickRemote")
    local myHum = char and char:FindFirstChildOfClass("Humanoid")
    if not fruit or not remote or not remote:IsA("RemoteEvent") or not myHRP or not myHum or myHum.Health <= 0 then
        task.wait(0.1)
        return
    end
    if FruitM1.tapTool ~= fruit or (not FruitM1.tapState and tick() - (FruitM1.tapAt or 0) > 1) then
        FruitM1.tapTool  = fruit
        FruitM1.tapAt    = tick()
        FruitM1.tapState = FruitM1.GetTapState(fruit)
    end
    local st = FruitM1.tapState
    local combo, nextT
    if st then
        if st.tbl then
            if type(st.tbl.thisAbility) == "number" then combo = st.tbl.thisAbility end
            if type(st.tbl.lastUseTime) == "number" then nextT = st.tbl.lastUseTime end
        else
            local ok1, c = pcall(debug.getupvalue, st.fn, st.combo)
            local ok2, n = pcall(debug.getupvalue, st.fn, st.next)
            if ok1 and type(c) == "number" then combo = c end
            if ok2 and type(n) == "number" then nextT = n end
        end
    end
    if not combo or not nextT then
        if tick() - (FruitM1.fbAt or 0) > 1 then FruitM1.fbCombo = 1 end
        combo = FruitM1.fbCombo or 1
        nextT = 0
    end
    local stun  = char:FindFirstChild("Stun")
    local busy  = char:FindFirstChild("Busy")
    local isTrex   = FruitM1.IsTrex(fruit)
    local isDragon = FruitM1.IsDragon(fruit)
    local isBlade  = FruitM1.IsBlade(fruit)
    local isGas    = FruitM1.IsGas(fruit)
    local dragonRig = isDragon and (char:FindFirstChild("EasternBloxfruitsDragon") or char:FindFirstChild("WesternDragonRig"))
    local blocked = (stun and stun.Value > 0) or (busy and busy.Value) or dragonRig
    local range = settings.Range
    local hit = false
    if combo and nextT and not blocked and time() >= nextT then
        local maxCombo = FruitM1.MaxCombo(fruit)
        if maxCombo < 1 then maxCombo = 1 end
        local isInstantKill = true
        local targetCanDodge = checkTargetKen(resolveKenTarget())
        if isInstantKill and not targetCanDodge then
            combo = maxCombo
            if st then
                if st.tbl then
                    st.tbl.thisAbility = combo
                else
                    pcall(debug.setupvalue, st.fn, st.combo, combo)
                end
            end
        elseif st and combo > maxCombo then
            combo = maxCombo
            if st.tbl then
                st.tbl.thisAbility = combo
            else
                pcall(debug.setupvalue, st.fn, st.combo, combo)
            end
        end
        local targets, playerHits = {}, 0
        if settings.AttackPlayers then
            for _, player in pairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    local targetHRP = player.Character:FindFirstChild("HumanoidRootPart")
                    local hum       = player.Character:FindFirstChild("Humanoid")
                    if targetHRP and hum and hum.Health > 0 and (targetHRP.Position - myHRP.Position).Magnitude > 0.001 and (targetHRP.Position - myHRP.Position).Magnitude < range
                        and (not settings.IsAllowedPlayer or settings.IsAllowedPlayer(player)) then
                        table.insert(targets, targetHRP)
                        playerHits += 1
                    end
                end
            end
        end
        if settings.AttackMobs then
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            if enemiesFolder then
                for _, npc in pairs(enemiesFolder:GetChildren()) do
                    local targetHRP = npc:FindFirstChild("HumanoidRootPart")
                    local hum       = npc:FindFirstChild("Humanoid")
                    if targetHRP and hum and hum.Health > 0 and (targetHRP.Position - myHRP.Position).Magnitude < range then
                        table.insert(targets, targetHRP)
                    end
                end
            end
        end
        if #targets > 0 then
            for _, targetHRP in ipairs(targets) do
                local dir = (targetHRP.Position - myHRP.Position).Unit
                local fireDir = (combo >= maxCombo) and FruitM1.maxVec or dir
                if isTrex or isDragon or isBlade or isGas then
                    pcall(function() remote:FireServer(fireDir, combo) end)
                else
                    pcall(function() remote:FireServer(fireDir, combo, true) end)
                end
            end
            local dir = ((targets[1].Position - myHRP.Position) * Vector3.new(1, 0, 1)).Unit
            if st then
                local nextCombo = combo < maxCombo and combo + 1 or 1
                local nextTime  = time() + FruitM1.TapInterval(combo, maxCombo)
                if st.tbl then
                    st.tbl.thisAbility  = nextCombo
                    st.tbl.lastUseTime  = nextTime
                    if st.tbl.prevTask then cancelThread(st.tbl.prevTask) end
                    st.tbl.prevTask = schedule(1, function()
                        st.tbl.thisAbility = 1
                    end)
                else
                    pcall(debug.setupvalue, st.fn, st.combo, nextCombo)
                    pcall(debug.setupvalue, st.fn, st.next, nextTime)
                    local okT, timer = pcall(debug.getupvalue, st.fn, st.timer)
                    if okT and timer then cancelThread(timer) end
                    pcall(debug.setupvalue, st.fn, st.timer, schedule(1, function()
                        pcall(debug.setupvalue, st.fn, st.combo, 1)
                    end))
                end
            else
                FruitM1.fbCombo = combo < maxCombo and combo + 1 or 1
                FruitM1.fbAt    = tick()
            end
            if settings.Effects then FruitM1.Effect(fruit, combo, dir) end
            if settings.OnHit and playerHits > 0 then pcall(settings.OnHit, playerHits) end
            hit = true
        end
    end
    if hit then
        if st then
            task.wait(0.05)
        else
            local w = FruitM1.TapInterval(combo, FruitM1.MaxCombo(fruit))
            if w < 0 then w = 0 end
            task.wait(w)
        end
    else
        task.wait(0.1)
    end
end
function API.Stop()
    FruitM1.on = false
    session = session + 1
    cancelThread(FruitM1.conn)
    cancelThread(FruitM1.clickConn)
    FruitM1.conn, FruitM1.clickConn = nil, nil
    for thread in pairs(pending) do cancelThread(thread) end
    if heldMouse then
        pcall(function() game:GetService("VirtualUser"):Button1Up(Vector2.new(1280, 672)) end)
        heldMouse = false
    end
    FruitM1.tapTool, FruitM1.tapState = nil, nil
    FruitM1.tapAt, FruitM1.fbCombo, FruitM1.fbAt = nil, nil, nil
    manualTarget = nil
    settings.GetTarget, settings.IsAllowedPlayer, settings.OnHit = nil, nil, nil
end
function API.Start(options)
    options = options or {}
    assert(type(options) == "table", "Start options must be a table")
    local range = options.Range or 500
    assert(type(range) == "number" and range > 0 and range < math.huge, "Range must be a finite positive number")
    assert(options.GetTarget == nil or type(options.GetTarget) == "function", "GetTarget must be a function")
    assert(options.IsAllowedPlayer == nil or type(options.IsAllowedPlayer) == "function", "IsAllowedPlayer must be a function")
    assert(options.OnHit == nil or type(options.OnHit) == "function", "OnHit must be a function")
    API.Stop()
    settings = {
        Range = range,
        AttackPlayers = options.AttackPlayers ~= false,
        AttackMobs = options.AttackMobs ~= false,
        Effects = options.Effects ~= false,
        GetTarget = options.GetTarget,
        IsAllowedPlayer = options.IsAllowedPlayer,
        OnHit = options.OnHit,
    }
    FruitM1.on = true
    FruitM1.clickConn = task.spawn(function()
        local vu = game:GetService("VirtualUser")
        while FruitM1.on do
            pcall(function()
                vu:Button1Down(Vector2.new(1280, 672))
                heldMouse = true
            end)
            task.wait(5)
        end
    end)
    FruitM1.conn = task.spawn(function()
        task.wait(2)
        while FruitM1.on do
            local ok, err = pcall(step)
            if not ok then
                warn("[FruitInstantKill] M1 loop:", err)
                task.wait(0.1)
            end
        end
    end)
    return API
end
function API.SetTarget(target)
    assert(target == nil or (typeof(target) == "Instance" and target:IsA("Player")), "SetTarget expects a Player or nil")
    manualTarget = target
end
function API.IsRunning()
    return FruitM1.on == true
end
API.Destroy = API.Stop
return API
end
return function(player,state,config,createSkill,refreshTarget,isAllowedPlayer)
    local api,skill,core,mode,character,startedAt={},nil,nil,nil,nil,0
    local stopped=false
    local function pause(reason)
        if core and core.IsRunning() then core.Stop() end
        state.AttackStatus=reason
    end
    function api:Suspend()
        pause("WAIT HOP")
        if skill then skill:Stop();skill=nil end
    end
    function api:Retarget()
        if skill then skill:Stop();skill=nil end
    end
    function api:Update()
        if stopped then return end
        if config.UseM1 == false then pause("M1 OFF") end
        if not state.Ready or state.HopBusy then self:Suspend();state.AttackStatus=state.Ready and "WAIT HOP" or "WAIT READY";return end
        local requested=config.Mode or "Skill"
        if requested ~= "Skill" and requested ~= "FruitInstantKill" then self:Suspend();state.AttackStatus="INVALID MODE";return end
        if mode ~= requested then
            if state.Casting or state.NativeSkillMotion then state.AttackStatus="WAIT CAST";return end
            self:Suspend();mode=requested;state.AttackMode=mode
            if state.M1Water then state.M1Water:Reset() end
        end
        if character ~= player.Character then
            pause("WAIT CHARACTER");character=player.Character
            if skill then skill:Stop();skill=nil end
        end
        if state.HopEscape then
            pause("WAIT HOP")
            if not state.Casting and not state.NativeSkillMotion and skill then skill:Stop();skill=nil end
            return
        end
        if mode == "Skill" then
            if not skill then skill=createSkill() end
            skill:Start();state.AttackStatus=state.ComboStatus;return
        end
        if state.PortalActive or state.GravityTpActive then pause("WAIT TRAVEL");return end
        local part=refreshTarget()
        local reason=config.UseM1 == false and "M1 OFF" or not part and "WAIT TARGET" or state.PvpEnabling and "WAIT ENABLE PVP"
            or state.NativeSkillMotion and "WAIT CAST" or state.V4Busy and "WAIT V4"
            or (state.TravelBusy or state.PortalHold) and "WAIT TRAVEL" or state.TargetInPortalX and "WAIT PORTAL X"
            or (state.DodgeBusy or state.DodgeLocked) and "WAIT DODGE" or state.M1WaterStatus == "UNKNOWN" and "WAIT WATER"
        if reason or state.HopEscape then pause(reason or "WAIT HOP");return end
        local char=player.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 or root.Anchored or char:FindFirstChild("SHV2CGrabbed")
            or char:FindFirstChild("MagnetLanding") or (tonumber(char:GetAttribute("DisableMovementServer")) or 0) > 0 then pause("WAIT CHARACTER/LOCK");return end
        local fruit
        for _,container in ipairs({char,player:FindFirstChild("Backpack")}) do
            for _,tool in ipairs(container:GetChildren()) do if tool:IsA("Tool") and tool.ToolTip == "Blox Fruit" then fruit=tool;break end end
            if fruit then break end
        end
        state.M1Tool=fruit and fruit.Name or nil
        if not fruit or (fruit.Name ~= "Pain-Pain" and fruit.Name ~= "Kitsune-Kitsune") then pause("WAIT FRUIT");return end
        local remote=fruit:FindFirstChild("LeftClickRemote")
        if not remote or not remote:IsA("RemoteEvent") then pause("WAIT REMOTE");return end
        if (root.Position-part.Position).Magnitude >= 500 then pause("APPROACH");return end
        if fruit.Parent ~= char then hum:EquipTool(fruit) end
        if not core then core=loadM1() end
        if not core.IsRunning() then
            core.Start({
                GetTarget=function() return state.Target end,
                IsAllowedPlayer=isAllowedPlayer,
                OnHit=function() state.M1FruitHits=(state.M1FruitHits or 0)+1 end,
            });startedAt=os.clock()
        end
        if state.M1Water then state.M1Water:Track(state.Target) end
        state.AttackStatus=os.clock()-startedAt < 2 and "STARTING REMOTE 2s" or "M1 RUNNING"
    end
    function api:Stop()
        if stopped then return end
        stopped=true;self:Suspend();state.AttackStatus="STOPPED"
    end
    return api
end
end)()
local createM1WaterGuard=(function()
return function(state,getSkillState,protectedTarget)
    local api,handled,pending={},setmetatable({}, {__mode="k"}),{}
    function api:Reset()
        table.clear(handled);table.clear(pending)
        state.M1WaterStatus,state.M1WaterDepth,state.M1WaterSkipped=nil,nil,nil
        state.M1PendingCount,state.M1PendingStatus=0,nil
    end
    function api:HasPending()
        local count,alive,now=0,false,os.clock()
        for character,record in pairs(pending) do
            local hum=character:FindFirstChildOfClass("Humanoid")
            local ended=record.Player.Character ~= character or not record.Player.Parent or hum and hum.Health <= 0
            if ended then record.DeadAt=record.DeadAt or now else record.DeadAt=nil end
            local protected=record.Provisional and not ended and protectedTarget and protectedTarget(record.Player)
            if state.Target ~= record.Player then record.LostAt=record.LostAt or now else record.LostAt=nil end
            local dry=false
            if not ended and record.Provisional and record.LostAt and now-record.LostAt >= 10 then
                local root=character:FindFirstChild("HumanoidRootPart")
                local position=root and root.Position
                if position and position.Y > -100000 and position.Magnitude < 100000 then
                    local height,wet=getSkillState().WaterInfo(character,position)
                    dry=type(height) == "number" and height == height and math.abs(height) < math.huge and (wet == false or position.Y >= height)
                    if type(height) == "number" and height == height and math.abs(height) < math.huge and not dry then
                        record.Provisional=nil;handled[character]=true
                    end
                end
            end
            if protected then handled[character]=nil end
            if protected or dry or record.DeadAt and now-record.DeadAt >= 5 then pending[character]=nil
            else count+=1;alive=alive or not ended end
        end
        state.M1PendingCount=count
        state.M1PendingStatus=count > 0 and (alive and "WAIT DEATH" or "WAIT REWARD") or nil
        return state.AttackMode == "FruitInstantKill" and count > 0
    end
    function api:Track(target)
        local character=target and target.Character
        if state.AttackMode ~= "FruitInstantKill" or not character or handled[character] or pending[character] then return end
        pending[character]={Player=target,Provisional=true}
        self:HasPending()
    end
    function api:ConfirmKill(name)
        for character,record in pairs(pending) do
            if record.Player.Name == name then handled[character]=true;pending[character]=nil end
        end
        self:HasPending()
    end
    function api:Check(target,root,position,hidden,inPortal)
        if state.AttackMode ~= "FruitInstantKill" then return true end
        local character=target.Character
        if handled[character] then
            if target == state.Target then state.M1WaterStatus="UNDERWATER" end
            return false
        end
        if inPortal then
            if target == state.Target then state.M1WaterStatus,state.M1WaterDepth="PORTAL V",nil end
            return true
        end
        local status,depth="HIDDEN",nil
        local allowed
        if not hidden and root.Parent == character and typeof(position) == "Vector3"
            and position.Y > -100000 and position.Magnitude < 100000 then
            local height,wet=getSkillState().WaterInfo(character,position)
            if type(height) == "number" and height == height and math.abs(height) < math.huge then
                depth=height-position.Y;allowed=wet == false or depth <= 0
                status=wet == false and "DRY" or allowed and "CLEAR" or "UNDERWATER"
                if not allowed then
                    handled[character]=true;state.M1WaterSkipped=target.Name
                    if target == state.Target then pending[character]={Player=target};self:HasPending() end
                end
            else status="UNKNOWN" end
        end
        if target == state.Target then state.M1WaterStatus,state.M1WaterDepth=status,depth end
        return allowed
    end
    return api
end
end)()
local createTargetESP=(function()
return function(player,state,positionOf)
    local world=game:GetService("Workspace")
    local api,connection,stopped={},nil,false
    local function make(class,parent,properties)
        local object=Instance.new(class)
        for key,value in pairs(properties) do object[key]=value end
        object.Parent=parent;return object
    end
    local gui=make("ScreenGui",player:FindFirstChildOfClass("PlayerGui"),{Name="AutoBountyTargetESP",ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=99,Enabled=false})
    local badge=make("Frame",gui,{Name="TargetHP",AnchorPoint=Vector2.new(0.5,1),Size=UDim2.fromOffset(230,28),BackgroundTransparency=1})
    local label=make("TextLabel",badge,{Size=UDim2.new(1,0,0,19),BackgroundTransparency=1,Font=Enum.Font.Code,TextSize=11,TextScaled=true,
        TextColor3=Color3.fromRGB(255,255,255),TextStrokeTransparency=0.2})
    make("UITextSizeConstraint",label,{MinTextSize=1,MaxTextSize=11})
    local bar=make("Frame",badge,{Position=UDim2.fromOffset(0,22),Size=UDim2.new(1,0,0,5),BackgroundColor3=Color3.fromRGB(45,45,45),BorderSizePixel=0})
    local fill=make("Frame",bar,{Name="Health",Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(70,220,100),BorderSizePixel=0})
    local function finite(value) return type(value) == "number" and value == value and math.abs(value) < math.huge end
    function api:Stop()
        if stopped then return end
        stopped=true
        if connection then connection:Disconnect();connection=nil end
        gui:Destroy()
    end
    connection=game:GetService("RunService").RenderStepped:Connect(function()
        if not gui.Parent then api:Stop();return end
        gui.Enabled=false
        local target=state.Target
        if not state.Ready or state.HopEscape or state.HopBusy or not target or target == player or not target.Parent then return end
        local own,character=player.Character,target.Character
        local ownRoot=own and own:FindFirstChild("HumanoidRootPart")
        local mine=own and own:FindFirstChildOfClass("Humanoid")
        local part=character and character:FindFirstChild("HumanoidRootPart")
        local hum=character and character:FindFirstChildOfClass("Humanoid")
        if not part or not ownRoot or not mine or mine.Health <= 0 or not hum then return end
        local health,maximum=hum.Health,hum.MaxHealth
        if not finite(health) or not finite(maximum) or health <= 0 or maximum <= 0 then return end
        local camera=world.CurrentCamera
        local position=positionOf(target,part)
        if not camera or not position then return end
        local distance=(position-ownRoot.Position).Magnitude
        if not finite(distance) then return end
        local b,visible=camera:WorldToViewportPoint(position)
        if not visible or not finite(b.X) or not finite(b.Y) or not finite(b.Z) or b.Z <= 0 then return end
        badge.Position=UDim2.fromOffset(b.X,b.Y-18)
        label.Text=string.format("%s | %.0f/%.0f | %.0f studs",target.Name,health,maximum,distance)
        fill.Size=UDim2.fromScale(math.clamp(health/maximum,0,1),1)
        gui.Enabled=true
    end)
    return api
end
end)()
local createCameraLock=(function()
return function(player, state, positionOf)
    local runService = game:GetService("RunService")
    local world = game:GetService("Workspace")
    local api = {}
    local stopped = false
    local binding = "AutoBountyTargetCamera"

    runService:BindToRenderStep(binding, Enum.RenderPriority.Camera.Value + 1, function()
        local target = state.Target
        if stopped or not state.Ready or state.HopEscape or state.HopBusy
            or not target or target == player or not target.Parent then return end

        local ownCharacter = player.Character
        local character = target.Character
        local ownHumanoid = ownCharacter and ownCharacter:FindFirstChildOfClass("Humanoid")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local camera = world.CurrentCamera
        if not ownHumanoid or not (ownHumanoid.Health > 0) or not humanoid
            or not (humanoid.Health > 0) or not root or not camera then return end

        local position = positionOf(target, root)
        if typeof(position) ~= "Vector3" then return end
        local origin = camera.CFrame.Position
        local distance = (position - origin).Magnitude
        if not (distance > 0.001 and distance < math.huge) then return end
        camera.CFrame = CFrame.lookAt(origin, position)
    end)

    function api:Stop()
        if stopped then return end
        stopped = true
        runService:UnbindFromRenderStep(binding)
    end

    return api
end
end)()
return function(team, config, createCombo, makeSkillState)
    local Players = game:GetService("Players")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Workspace = game:GetService("Workspace")
    local haki = createHaki(ReplicatedStorage)
    local api = {Build = "config-external-v2", Team = team, Ready = false, Arena = arenaState, JobId = game.JobId, SkippedTargets = skippedTargets}
    api.Processors={}
    function api.Trace(name,stage)
        local now=os.clock()
        local record=api.Processors[name]
        if not record then record={Count=0};api.Processors[name]=record end
        if record.Stage ~= stage then record.Stage,record.Since=stage,now end
        record.At,record.Count=now,record.Count+1
    end
    local fixLag = createFixLag(Players.LocalPlayer, api, config)
    api.Dodge = createDodge(Players.LocalPlayer,api,config or {})
    local portalX = createPortalX(Players.LocalPlayer,ReplicatedStorage,api)
    local esp=createTargetESP(Players.LocalPlayer,api,function(target,root) return portalX:ESPPosition(target,root) end)
    local cameraLock=createCameraLock(Players.LocalPlayer,api,function(target,root) return portalX:ESPPosition(target,root) end)
    local routing,water
    local function targetPosition(target,part)
        local position, hidden = portalX:Position(target,part)
        local inside=api.InPortalV == true or portalRoot(Players.LocalPlayer) ~= nil
        local inWorld=routing:IsWorldPosition(position)
        if not position or inside and inWorld or not inside and not inWorld then return nil,hidden end
        if water and water:Check(target,part,position,hidden,inside) == false then return nil,hidden end
        return position,hidden,inside
    end
    local v4 = createV4(Players.LocalPlayer, api, config or {})
    local v3 = createV3(Players.LocalPlayer, ReplicatedStorage, api, config)
    function api:UpdateV4() if self.HopBusy then return self.V4Busy end; return v4:Update() end
    local skillState
    local function getSkillState()
        if not skillState then skillState = makeSkillState() end
        return skillState
    end
    routing = createRouting(Players.LocalPlayer, ReplicatedStorage, Workspace, api, config or {}, getSkillState)
    water=createM1WaterGuard(api,getSkillState,function(target) return protectedTarget(target,Workspace,Players.LocalPlayer) end);api.M1Water=water
    local webhook=createWebhook(Players.LocalPlayer,api,config,routing.Sea)
    local movement = createMovement(game:GetService("RunService"), Workspace, Players, api, validTarget, routing, targetPosition, getSkillState, config)
    local aim = createAim(ReplicatedStorage, Workspace, api, movement)
    local attack=createAttackMode(Players.LocalPlayer,api,config,function()
        return createCombo(Players,ReplicatedStorage,api,movement,config,getSkillState)
    end,function()
        local player=Players.LocalPlayer
        local data=player:FindFirstChild("Data")
        local object=data and data:FindFirstChild("Level")
        local level=object and tonumber(object.Value)
        if not level or not (level > 0 and level < math.huge) then return end
        local part=validTarget(api.Target,Workspace,player,math.max(1,level-500),targetPosition)
        if not part and not api.Casting and not api.NativeSkillMotion then
            local previous=api.Target
            api.Target=selectTarget(Players,Workspace,player,targetPosition)
            if previous ~= api.Target then routing:Cancel("M1 TARGET CHANGED");movement:Release();api.Dodge:Update() end
            part=validTarget(api.Target,Workspace,player,math.max(1,level-500),targetPosition)
            if not api.Target and previous and not api.InPortalV and api.M1WaterStatus == "UNDERWATER" and config.AutoHop ~= false then api.HopEscape=true end
        end
        return part
    end,function(who)
        local player=Players.LocalPlayer
        local data=player:FindFirstChild("Data")
        local object=data and data:FindFirstChild("Level")
        local level=object and tonumber(object.Value)
        if not level or not (level > 0 and level < math.huge) then return false end
        return validTarget(who,Workspace,player,math.max(1,level-500),targetPosition) ~= nil
    end)
    function api:UpdatePortalScope()
        local char=Players.LocalPlayer.Character
        local root=char and char:FindFirstChild("HumanoidRootPart")
        local inside=portalRoot(Players.LocalPlayer) ~= nil or self.InPortalV == true and root and not routing:IsWorldPosition(root.Position) or false
        local changed=self.InPortalV ~= inside
        self.InPortalV=inside
        if not self.Ready or self.HopBusy or self.HopEscape then return end
        if changed then attack:Retarget();routing:Cancel("PORTAL V CHANGED");movement:Release() end
        if (inside or changed) and not self.NativeSkillMotion then
            local player=Players.LocalPlayer
            local data=player:FindFirstChild("Data")
            local level=data and data:FindFirstChild("Level")
            local value=level and tonumber(level.Value)
            if not value or not (value > 0 and value < math.huge) then return end
            if not validTarget(self.Target,Workspace,player,math.max(1,value-500),targetPosition) then
                if self.Target and not changed then attack:Retarget();routing:Cancel("PORTAL V TARGET");movement:Release() end
                self.Target=selectTarget(Players,Workspace,player,targetPosition)
                portalX:Update();self.Dodge:Update()
            end
        end
    end
    function api:UpdateAttack() attack:Update() end
    local worker, request, pvpRequest
    local stopped, nextAttempt, nextPvp = false, 0, 0
    function api:SkipTarget(ttl, reason)
        local target=self.Target
        if stopped or not target then return false end
        self.SkippedTargets[target.UserId]=type(ttl) == "number" and (os.clock()+ttl) or true
        self.LastSkipped,self.Target=reason and (target.Name.." ("..reason..")") or target.Name,nil
        attack:Suspend()
        if not self.PortalActive and not self.GravityTpActive then
            routing:Cancel("SKIP TARGET");movement:Release()
            if self.Ready and not self.HopEscape and not self.HopBusy then self.Target=selectTarget(Players,Workspace,Players.LocalPlayer,targetPosition) end
        end
        self.Dodge:Update()
        return true
    end
    local hop=createHop(Players.LocalPlayer,ReplicatedStorage,api,config,function()
        if stopped or not api.Ready or not api.HopEscape then return false end
        api.Target=nil
        if api.Casting or api.V4Busy or api.TravelBusy or not api.HopSkyReady and Players.LocalPlayer:GetAttribute("InSafeZone") ~= true then return false end
        webhook:Flush()
        api.HopBusy=true
        api.Dodge:Update()
        attack:Suspend()
        routing:Cancel("SERVER HOP")
        movement:Release()
        return true
    end,function()
        if not stopped and api.HopBusy then
            api.HopBusy=false
            attack:Update()
        end
    end)
    hop:Start()
    function api:Stop()
        stopped, self.Ready, self.PvpEnabling = true, false, false
        self.Trace("Main","STOPPED")
        hop:Stop()
        for _, thread in pairs({worker, request, pvpRequest}) do
            if thread ~= coroutine.running() then pcall(task.cancel, thread) end
        end
        worker, request, pvpRequest = nil, nil, nil
        self.Target = nil
        self.Dodge:Stop()
        attack:Stop();water:Reset()
        v4:Stop()
        v3:Stop()
        esp:Stop()
        cameraLock:Stop()
        portalX:Stop()
        aim:Stop()
        movement:Stop()
        routing:Stop()
        haki:Stop()
        fixLag:Stop()
        webhook:Stop()
    end
    local function characterReady(player)
        if player:GetAttribute("LoadComplete") == false then return false end
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not character or not character:IsDescendantOf(Workspace)
            or not humanoid or humanoid.Health <= 0 or not root or not root:IsA("BasePart") then
            return false
        end
        local data = player:FindFirstChild("Data")
        local level = data and data:FindFirstChild("Level")
        local value = level and level:IsA("ValueBase") and tonumber(level.Value)
        return type(value) == "number" and value > 0 and value < math.huge
    end
    worker = task.defer(function()
        local deadline = os.clock() + 120
        while not stopped do
            api.Trace("Main","CHARACTER / TEAM")
            local player, ready = Players.LocalPlayer, false
            if game:IsLoaded() and player then
                if player.Team and player.Team.Name == team then
                    ready = characterReady(player)
                else
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    local remote = remotes and remotes:FindFirstChild("CommF_")
                    if remote and remote:IsA("RemoteFunction") and not request and os.clock() >= nextAttempt then
                        nextAttempt = os.clock() + 1
                        request = task.defer(function()
                            pcall(function() remote:InvokeServer("SetTeam", team) end)
                            request = nil
                        end)
                    end
                end
            end
            if api.Ready and not ready then deadline = os.clock() + 120 end
            api.Ready = ready
            api.Trace("Main","PORTAL / V4 / TARGET")
            api:UpdatePortalScope()
            api.PvpEnabling = pvpRequest ~= nil or player and player:GetAttribute("PvpDisabled") == true or false
            if not api.HopBusy then v4:Update(); portalX:Update() end
            if not ready or api.HopBusy or api.HopEscape then api.Target = nil
            elseif not api.Casting and not api.PortalActive and not api.GravityTpActive and api.AttackMode ~= "FruitInstantKill" then api.Target = selectTarget(Players, Workspace, player, targetPosition) end
            if ready then
                api.Trace("Main","WEBHOOK UPDATE")
                webhook:Update()
                api.Trace("Main","FIX LAG START")
                fixLag:Start()
                api.Trace("Main","V3 UPDATE")
                v3:Update()
                api.Trace("Main","HAKI UPDATE");haki:Update(player)
                api.Trace("Main","AIM UPDATE");aim:Update(player)
                api.Trace("Main","ATTACK UPDATE");attack:Update()
                if player:GetAttribute("PvpDisabled") == true and not pvpRequest and not api.HopEscape and not api.Casting and not api.NativeSkillMotion and not api.V4Busy and not api.PortalHold and os.clock() >= nextPvp then
                    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                    local remote = remotes and remotes:FindFirstChild("CommF_")
                    if remote and remote:IsA("RemoteFunction") then
                        nextPvp = os.clock()+1
                        local character = player.Character
                        api.PvpEnabling = true
                        pvpRequest = task.defer(function()
                            if not stopped and api.Ready and not api.HopEscape and player.Character == character and player:GetAttribute("PvpDisabled") == true then
                                pcall(function() remote:InvokeServer("EnablePvp") end)
                            end
                            pvpRequest = nil
                            if not stopped and player.Character == character then api.PvpEnabling = player:GetAttribute("PvpDisabled") == true end
                        end)
                    end
                end
            end
            if not ready and os.clock() >= deadline then
                api:Stop()
                return
            end
            api.Trace("Main","WAIT 0.5s")
            task.wait(0.5)
        end
    end)
    return api
end
end)()
local previous = env.AutoBounty
if type(previous) == "table" and type(previous.Stop) == "function" then previous:Stop() end
local startup = createStartup(team, config, createCombo, makeSkillState)
env.AutoBounty = startup
return startup
end)()
local env=getgenv()
local player=game:GetService("Players").LocalPlayer
local world,input=game:GetService("Workspace"),game:GetService("UserInputService")
local parent
if type(gethui) == "function" then local ok,value=pcall(gethui);if ok then parent=value end end
parent=parent or player and player:WaitForChild("PlayerGui",5)
if not parent then return end
for _,old in pairs({env.AutoBountyTestUI,_G.CuongDzHubInstance,_G.TrashHubInstance}) do
    if type(old) == "table" and type(old.Destroy) == "function" then pcall(old.Destroy,old) end
end
local old=parent:FindFirstChild("CuongDzHubUI")
if old then old:Destroy() end
local colors={Bg=Color3.fromRGB(70,18,52),Card=Color3.fromRGB(125,40,90),Border=Color3.fromRGB(255,182,214),
    Gold=Color3.fromRGB(255,205,228),Green=Color3.fromRGB(255,110,185),Red=Color3.fromRGB(255,70,110),
    White=Color3.fromRGB(255,242,249),Muted=Color3.fromRGB(235,170,208)}
local function create(class,props,parent)
    local object=Instance.new(class)
    if class == "TextLabel" or class == "TextButton" or class == "TextBox" or class == "ScreenGui" then object.AutoLocalize=false end
    for key,value in pairs(props) do object[key]=value end
    object.Parent=parent;return object
end
local function corner(parent,radius) create("UICorner",{CornerRadius=UDim.new(0,radius)},parent) end
local function stroke(parent,color,transparency,thickness)
    create("UIStroke",{Color=color or colors.Border,Transparency=transparency or 0.82,Thickness=thickness or 1.2},parent)
end
local gui=create("ScreenGui",{Name="CuongDzHubUI",ResetOnSpawn=false,DisplayOrder=100,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},parent)
local hud=create("CanvasGroup",{Name="HUD",Size=UDim2.fromOffset(680,105),AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,16),
    BackgroundColor3=colors.Bg,BackgroundTransparency=0.15,BorderSizePixel=0,Active=true},gui)
corner(hud,14);stroke(hud)
local scale=create("UIScale",{},hud)
-- ===== CuongDzHub anime theme =====
local RunService,HttpService=game:GetService("RunService"),game:GetService("HttpService")
local bgGrad=create("UIGradient",{Rotation=20,Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(110,25,80)),ColorSequenceKeypoint.new(0.5,Color3.fromRGB(70,18,52)),ColorSequenceKeypoint.new(1,Color3.fromRGB(150,50,120))})},hud)
local hudStroke=hud:FindFirstChildOfClass("UIStroke")
local strokeGrad
if hudStroke then hudStroke.Color=Color3.new(1,1,1);hudStroke.Transparency=0;hudStroke.Thickness=2.5
    strokeGrad=create("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,120,190)),ColorSequenceKeypoint.new(0.5,Color3.fromRGB(255,225,240)),ColorSequenceKeypoint.new(1,Color3.fromRGB(255,120,190))})},hudStroke) end
local art=create("ImageLabel",{Name="AnimeGirl",Size=UDim2.fromOffset(104,93),Position=UDim2.fromOffset(6,6),BackgroundColor3=Color3.fromRGB(255,170,210),
    BackgroundTransparency=0.3,BorderSizePixel=0,Image="",ScaleType=Enum.ScaleType.Crop},hud)
corner(art,12);stroke(art,Color3.fromRGB(255,200,225),0.1,2)
local artFallback=create("TextLabel",{Text="(◕‿◕✿)\n♡",Font=Enum.Font.GothamBold,TextSize=18,TextColor3=Color3.new(1,1,1),Size=UDim2.fromScale(1,1),BackgroundTransparency=1},art)
local function loadArt()
    local ok=pcall(function()
        local custom=env.Config and env.Config.AnimeImage
        if type(custom) == "string" and custom:find("^rbxasset") then art.Image=custom;artFallback.Visible=false;return end
        assert(writefile and getcustomasset)
        local url=type(custom) == "string" and custom:find("^http") and custom
        for _=1,5 do
            if url then break end
            local data=HttpService:JSONDecode(game:HttpGet("https://api.waifu.pics/sfw/waifu"))
            if data and type(data.url) == "string" and not data.url:lower():find("%.gif$") then url=data.url end
        end
        assert(url)
        local file="CuongDzHub_girl."..(url:match("%.(%w+)$") or "png")
        writefile(file,game:HttpGet(url))
        art.Image=getcustomasset(file);artFallback.Visible=false
    end)
    return ok
end
task.spawn(loadArt)
local petals={}
local petalLayer=create("Frame",{Name="Petals",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=5,Active=false},hud)
for i=1,14 do
    petals[i]={obj=create("TextLabel",{Text=i%3 == 0 and "✦" or "🌸",TextSize=10+(i%4)*3,TextColor3=Color3.fromRGB(255,190,225),BackgroundTransparency=1,
        Size=UDim2.fromOffset(20,20),ZIndex=5},petalLayer),x=math.random()*680,y=math.random()*105,speed=12+math.random()*22,phase=math.random()*6.28}
end
local animTime=0
-- ===== end theme =====
local header=create("Frame",{Size=UDim2.new(1,-134,0,26),Position=UDim2.fromOffset(122,8),BackgroundTransparency=1},hud)
local dot=create("Frame",{Size=UDim2.fromOffset(10,10),Position=UDim2.new(0,0,0.5,-5),BackgroundColor3=colors.Green,BorderSizePixel=0},header)
corner(dot,5)
create("TextLabel",{Name="Title",Text="✿ CuongDzHub ✿",Font=Enum.Font.GothamBold,TextSize=17,TextColor3=colors.White,TextXAlignment=Enum.TextXAlignment.Left,
    Position=UDim2.fromOffset(16,0),Size=UDim2.new(0.5,0,1,0),BackgroundTransparency=1},header)
local badge=create("Frame",{Size=UDim2.fromOffset(56,20),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),
    BackgroundColor3=colors.Green,BackgroundTransparency=0.85},header)
corner(badge,10);stroke(badge,colors.Green,0.6,1)
local badgeDot=create("Frame",{Size=UDim2.fromOffset(6,6),Position=UDim2.new(0,8,0.5,-3),BackgroundColor3=colors.Green,BorderSizePixel=0},badge)
corner(badgeDot,3)
local live=create("TextLabel",{Name="LiveState",Text="LIVE",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=colors.Green,
    Position=UDim2.fromOffset(18,0),Size=UDim2.new(1,-18,1,0),BackgroundTransparency=1},badge)
local debugButton=create("TextButton",{Name="DebugToggle",Text="DEBUG",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=colors.Red,
    Size=UDim2.fromOffset(62,20),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-64,0.5,0),
    BackgroundColor3=colors.Red,BackgroundTransparency=0.85,BorderSizePixel=0},header)
corner(debugButton,10);stroke(debugButton,colors.Red,0.5,1)
local skipButton=create("TextButton",{Name="SkipTarget",Text="SKIP TARGET",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=colors.Green,
    Size=UDim2.fromOffset(90,20),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-134,0.5,0),
    BackgroundColor3=colors.Green,BackgroundTransparency=0.85,BorderSizePixel=0},header)
corner(skipButton,10)
local resetButton=create("TextButton",{Name="ResetStats",Text="RESET",Font=Enum.Font.GothamBold,TextSize=10,TextColor3=colors.Gold,
    Size=UDim2.fromOffset(62,20),AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-232,0.5,0),
    BackgroundColor3=colors.Gold,BackgroundTransparency=0.85,BorderSizePixel=0},header)
corner(resetButton,10)
local grid=create("Frame",{Size=UDim2.new(1,-134,0,56),Position=UDim2.fromOffset(122,38),BackgroundTransparency=1},hud)
create("UIGridLayout",{CellSize=UDim2.new(0.24,0,1,0),CellPadding=UDim2.new(0.013,0,0,0),SortOrder=Enum.SortOrder.LayoutOrder},grid)
local function card(name,color,order)
    local frame=create("Frame",{Name=name,BackgroundColor3=colors.Card,BackgroundTransparency=0.45,LayoutOrder=order},grid)
    corner(frame,8)
    create("TextLabel",{Text=name,Font=Enum.Font.GothamBold,TextSize=11,TextColor3=colors.Muted,Size=UDim2.new(1,0,0,18),
        Position=UDim2.fromOffset(0,4),BackgroundTransparency=1},frame)
    return create("TextLabel",{Name=name.."Value",Text="?",Font=Enum.Font.GothamBold,TextSize=16,TextColor3=color,Size=UDim2.new(1,0,0,28),
        Position=UDim2.fromOffset(0,22),BackgroundTransparency=1},frame)
end
local bounty,time,kills,earned=card("BOUNTY",colors.Gold,1),card("TIME",colors.White,2),card("KILLS",colors.Red,3),card("EARNED",colors.Green,4)
local api,connections,thread,destroyed={}, {},nil,false
local camera,viewportConnection,dragInput,dragStart,startPos,dragFrame
local function connect(signal,callback) connections[#connections+1]=signal:Connect(callback) end
local debugOpen=false
local windows,handles,details,sections,moved={},{},{},{},{}
for i=1,2 do
    windows[i]=create("Frame",{Name=i == 1 and "DebugPanel" or "DebugPanelRight",Visible=false,
        AnchorPoint=Vector2.new(i-1,0),Position=UDim2.new(i-1,i == 1 and 12 or -12,0,12),Size=UDim2.fromOffset(500,850),
        BackgroundColor3=colors.Bg,BackgroundTransparency=0.03,BorderSizePixel=0,Active=true},gui)
    corner(windows[i],6)
    handles[i]=create("Frame",{Name="DebugHandle"..i,Position=UDim2.fromOffset(0,0),
        Size=UDim2.new(1,0,0,36),BackgroundTransparency=1,Active=true},windows[i])
end
local panel=windows[1]
local summary=create("TextLabel",{Name="DebugSummary",Text="",Font=Enum.Font.GothamBold,TextSize=13,TextColor3=colors.Gold,
    Position=UDim2.fromOffset(10,8),Size=UDim2.new(1,-20,0,40),TextWrapped=true,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,BackgroundTransparency=1},panel)
local identity=create("TextLabel",{Name="DebugIdentity",Text="",Font=Enum.Font.Code,TextSize=12,TextColor3=colors.Muted,
    Position=UDim2.fromOffset(10,8),Size=UDim2.new(1,-20,0,40),TextWrapped=true,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left,
    TextYAlignment=Enum.TextYAlignment.Top,BackgroundTransparency=1},windows[2])
create("UITextSizeConstraint",{MinTextSize=1,MaxTextSize=13},summary)
create("UITextSizeConstraint",{MinTextSize=1,MaxTextSize=12},identity)
for i=1,4 do
    local section=create("Frame",{Name="DebugSection"..i,Position=UDim2.fromOffset(10,106),
        Size=UDim2.new(1,-20,0.5,-62),BackgroundTransparency=1,BorderSizePixel=0},windows[i <= 2 and 1 or 2])
    sections[i]=section
    local suffix=i == 1 and "" or tostring(i)
    details[i]=create("TextLabel",{Name="DebugDetails"..suffix,Text="",Font=Enum.Font.Code,TextSize=13,TextScaled=true,TextColor3=colors.White,RichText=true,LineHeight=1.05,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true,
        Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,1,0),BackgroundTransparency=1},section)
    create("UITextSizeConstraint",{MinTextSize=1,MaxTextSize=13},details[i])
end
function api:Destroy()
    if destroyed then return end
    destroyed=true
    if thread and thread ~= coroutine.running() then pcall(task.cancel,thread) end
    thread=nil;dragInput=nil;dragFrame=nil
    for _,connection in ipairs(connections) do connection:Disconnect() end
    table.clear(connections)
    if viewportConnection then viewportConnection:Disconnect();viewportConnection=nil end
    gui:Destroy()
    if env.AutoBountyTestUI == self then env.AutoBountyTestUI=nil end
    if _G.CuongDzHubInstance == self then _G.CuongDzHubInstance=nil end
end
local function availableSize()
    local size=gui.AbsoluteSize
    if size and size.X > 0 and size.Y > 0 then return size end
    return camera and camera.ViewportSize
end
local function contain(window,viewport)
    if not viewport then return end
    local position,anchor,size=window.Position,window.AnchorPoint,window.Size
    local x=position.X.Scale*viewport.X+position.X.Offset-anchor.X*size.X.Offset
    local y=position.Y.Scale*viewport.Y+position.Y.Offset-anchor.Y*size.Y.Offset
    x=math.clamp(x,12,math.max(12,viewport.X-size.X.Offset-12))
    y=math.clamp(y,12,math.max(12,viewport.Y-size.Y.Offset-12))
    window.Position=UDim2.new(position.X.Scale,x+anchor.X*size.X.Offset-position.X.Scale*viewport.X,
        position.Y.Scale,y+anchor.Y*size.Y.Offset-position.Y.Scale*viewport.Y)
end
local function updateScale()
    local viewport=availableSize()
    scale.Scale=viewport and math.min(math.clamp(viewport.Y/1080,0.75,1.25)*1.3,math.max(0.1,(viewport.X-24)/680)) or 1.3
    local top=12
    for i,window in ipairs(windows) do
        local limit=i == 1 and 670 or 380
        window.Size=UDim2.fromOffset(viewport and math.min(500,math.max(120,(viewport.X-36)/2)) or 500,
            viewport and math.min(limit,math.max(180,viewport.Y-top-12)) or limit)
        local start=52
        local height=window.Size.Y.Offset-start-18
        local upper=i == 1 and math.floor(height*0.62) or math.max(36,height-40)
        local first=(i-1)*2+1
        sections[first].Position=UDim2.fromOffset(10,start)
        sections[first].Size=UDim2.new(1,-20,0,upper)
        sections[first+1].Position=UDim2.fromOffset(10,start+8+upper)
        sections[first+1].Size=UDim2.new(1,-20,0,height-upper)
        if not moved[window] then window.Position=UDim2.new(i-1,i == 1 and 12 or -12,0,top) end
        contain(window,viewport)
    end
end
local function bindCamera()
    if viewportConnection then viewportConnection:Disconnect();viewportConnection=nil end
    camera=world.CurrentCamera
    if camera then viewportConnection=camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale) end
    updateScale()
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"),updateScale)
connect(world:GetPropertyChangedSignal("CurrentCamera"),bindCamera);bindCamera()
local function draggable(handle,frame)
    connect(handle.InputBegan,function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
            dragInput,dragStart,startPos,dragFrame=event,event.Position,frame.Position,frame
        end
    end)
end
draggable(hud,hud)
for i,handle in ipairs(handles) do draggable(handle,windows[i]) end
connect(input.InputChanged,function(event)
    if not dragInput or not (event == dragInput or dragInput.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement) then return end
    local delta=event.Position-dragStart
    moved[dragFrame]=true
    dragFrame.Position=UDim2.new(startPos.X.Scale,startPos.X.Offset+delta.X,startPos.Y.Scale,startPos.Y.Offset+delta.Y)
    if dragFrame ~= hud then contain(dragFrame,availableSize()) end
end)
connect(input.InputEnded,function(event) if event == dragInput then dragInput,dragFrame=nil,nil end end)
local function number(value)
    value=tonumber(value)
    if not value or value ~= value or math.abs(value) == math.huge then return "?" end
    local first,digits=string.format("%.0f",math.floor(value)):match("^([^%d]*%d)(%d*)$")
    return first..digits:reverse():gsub("(%d%d%d)","%1,"):reverse()
end
local executor="Không xác định"
local identify=type(identifyexecutor) == "function" and identifyexecutor or type(getexecutorname) == "function" and getexecutorname
if identify then
    local ok,name,version=pcall(identify)
    if ok and type(name) == "string" and name ~= "" then executor=name..(version and " "..tostring(version) or "") end
end
local function flag(value, yes, no) return value == true and (yes or "ON") or value == false and (no or "OFF") or "?" end
local function show(value) return value == nil and "?" or tostring(value) end
local function metric(value) return type(value) == "number" and value == value and math.abs(value) < math.huge and string.format("%.1f",value) or "?" end
local function age(at) return type(at) == "number" and string.format("%.2fs", math.max(0, os.clock()-at)) or "?" end
local function level(who)
    local data = who and who:FindFirstChild("Data")
    local value = data and data:FindFirstChild("Level")
    return value and value.Value or "?"
end
local function root(who) return who and who.Character and who.Character:FindFirstChild("HumanoidRootPart") end
local function hp(who)
    local hum = who and who.Character and who.Character:FindFirstChildOfClass("Humanoid")
    return hum and string.format("%.0f/%.0f", hum.Health, hum.MaxHealth) or "?"
end
local function value(parent, name)
    local object = parent and parent:FindFirstChild(name)
    return object and object:IsA("ValueBase") and show(object.Value) or "?"
end
local function render(state, tab)
    local debug = state.ComboDebug or {}
    local character, target = player.Character, state.Target
    local mine, part = root(player), root(target)
    local tool = character and character:FindFirstChildOfClass("Tool")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local head = character and character:FindFirstChild("Head")
    local camera = game:GetService("Workspace").CurrentCamera
    local mover = mine and mine:FindFirstChild("AlignPosition")
    local humanoidState = humanoid and type(humanoid.GetState) == "function" and humanoid:GetState()
    if tab == 1 then
        local collidable,total,names=0,0,{}
        if character then
            for _,part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    total+=1
                    if part.CanCollide then collidable+=1;if #names < 5 then names[#names+1]=part.Name end end
                end
            end
        end
        return table.concat({
            "Target: " .. (target and target.Name or "không có") .. " | Lv " .. level(target) .. " | HP " .. hp(target),
            "Khoảng cách: " .. (mine and part and string.format("%.1f studs",(mine.Position-part.Position).Magnitude) or "?"),
            "Mode: " .. show(state.AttackMode) .. " | Attack: " .. show(state.AttackStatus),
            "AIM: " .. flag(state.AimReady) .. " | Fruit M1: " .. (state.AttackMode == "FruitInstantKill" and show(state.M1Tool) or "không dùng"),
            "Target water: " .. (state.AttackMode == "FruitInstantKill" and show(state.M1WaterStatus) .. " | Depth " .. show(state.M1WaterDepth) .. " | Chờ " .. show(state.M1PendingCount) .. " " .. show(state.M1PendingStatus) or "không dùng trong mode Skill"),
            "PvP: " .. flag(target and target:GetAttribute("PvpDisabled"),"OFF","ON") .. " | Safe: " .. flag(target and target:GetAttribute("InSafeZone"),"IN","OUT"),
            "Portal X target: " .. flag(state.TargetInPortalX) .. " | Portal V bản thân: " .. flag(state.InPortalV,"IN","OUT"),
            "Move: " .. show(state.MovementStatus) .. " | Route: " .. show(state.TravelStatus),
            "Vận tốc thực: " .. (mine and string.format("%.1f",mine.AssemblyLinearVelocity.Magnitude) or "?") .. " | Config: " .. show(env.Config and env.Config.TweenSpeed),
            "Align: " .. flag(mover ~= nil) .. " | Enabled: " .. flag(mover and mover.Enabled),
            "Anchor: " .. flag(mine and mine.Anchored) .. " | Travel busy: " .. flag(state.TravelBusy) .. " | Hold: " .. flag(state.PortalHold) .. " | Gravity TP: " .. flag(state.GravityTpActive),
            "Noclip: " .. (character and (collidable == 0 and "KHÔNG VA CHẠM" or "CÒN VA CHẠM") or "?") .. " | CanCollide " .. collidable .. "/" .. total,
            "Part còn va chạm: " .. (#names > 0 and table.concat(names,", ") or "không có") .. (collidable > 5 and " ..." or ""),
            "PlatformStand: " .. flag(humanoid and humanoid.PlatformStand) .. " | Sit: " .. flag(humanoid and humanoid.Sit) .. " | AutoRotate: " .. flag(humanoid and humanoid.AutoRotate),
            "Humanoid: " .. show(humanoidState and humanoidState.Name),
            "Root→Head: " .. (mine and head and string.format("%.1f",(mine.Position-head.Position).Magnitude) or "?") .. " | Camera→Root: " .. (mine and camera and string.format("%.1f",(camera.CFrame.Position-mine.Position).Magnitude) or "?"),
            "Water recoveries: " .. (state.WaterRecoveries or 0) .. " | Hidden root guard: " .. (state.HiddenRootProtected or 0),
            "Y: "..metric(state.MoveY).." | Water(last): "..metric(state.WaterY).." | GoalY: "..metric(state.MoveGoalY),
            "Align gap: "..metric(state.MoveGap),
            "Combo: " .. show(state.ComboStatus) .. " | " .. age(debug.Since),
            "0 DMG guard: " .. (state.ZeroDamageHits or 0) .. "/4 | " .. metric(state.ZeroDamageTimer) .. "s | Skips: " .. (state.ZeroDamageSkips or 0) .. " | Last: " .. show(state.LastSkipped),
            "Casting: " .. flag(state.Casting) .. " | Native motion: " .. flag(state.NativeSkillMotion),
            "Dodge: " .. show(state.DodgeStatus) .. " | Busy: " .. flag(state.DodgeBusy) .. " | Lock: " .. flag(state.DodgeLocked),
            "Né vì: " .. show(state.DodgeReason) .. " | Còn: " .. string.format("%.2fs",math.max(0,(state.DodgeUntil or 0)-os.clock())),
            "Skill movers: " .. (state.CastMoverCount or 0),
            "V4: " .. show(state.V4Status) .. " | Busy: " .. flag(state.V4Busy),
            "V3: " .. show(state.V3Status) .. " | Combat: " .. flag(state.InCombat),
            "Hop: " .. show(state.HopStatus) .. " | Busy: " .. flag(state.HopBusy),
            "Hop escape: " .. flag(state.HopEscape) .. " | Sky ready: " .. flag(state.HopSkyReady),
            "Bounty risk: " .. show(state.HopRisk) .. " | In combat: " .. flag(state.InCombat),
            "Cache: "..show(state.HopCacheStatus).." | Còn "..(state.HopCached or 0).." | Tuổi "..age(state.HopCacheAt),
        },"\n")
    elseif tab == 2 then
        local caster = debug.Caster or {}
        local lines = {
            "Đang xét: " .. show(debug.Skill) .. " -> " .. show(debug.Tool) .. " | Lần nhấn: " .. show(debug.Attempt) .. "/2",
            "Bước: " .. show(debug.Index) .. "/" .. #(debug.Plan or {}) .. " | Tool đang cầm: " .. (tool and tool.Name or "không có"),
            "Holding: " .. value(tool, "Holding") .. " | Phím đang giữ: " .. show(debug.KeyDown),
            "Caster: " .. show(caster.Owner) .. " | Yêu cầu bind: " .. show(caster.Tool),
            "Bound: " .. flag(caster.Bound) .. " | Native busy: " .. flag(caster.Busy) .. " | Đọc cách đây: " .. age(caster.At),
            "Busy attr/value: " .. show(character and character:GetAttribute("Busy")) .. " / " .. value(character, "Busy"),
            "Stun attr/value: " .. show(character and character:GetAttribute("Stun")) .. " / " .. value(character, "Stun"),
            "Anchored: " .. flag(mine and mine.Anchored) .. " | DisableMovementServer: " .. show(character and character:GetAttribute("DisableMovementServer")),
            "ACK cuối: " .. show(debug.AckSkill) .. " | " .. age(debug.AckAt) .. " trước",
            "Nguồn ACK: " .. show(debug.AckSource) .. " | Đòn hoàn tất: " .. show(state.LastSkill),
            "Input: " .. (debug.Inputs or 0) .. " | Có ACK: " .. (debug.Accepted or 0) .. " | Hết lượt thiếu ACK: " .. (debug.Missed or 0),
            "M1: " .. show(debug.M1Status) .. " | Tool: " .. show(debug.M1Tool) .. " | Requests: " .. (debug.M1Requests or 0) .. " | " .. age(debug.M1At),
            "Gun M1: "..show(state.DodgeGunStatus).." | Phát: "..(state.DodgeGunCount or 0).."/3",
            "Input cuối: " .. age(debug.InputAt) .. " trước | Thiếu ACK cuối: " .. show(debug.MissedSkill) .. " / " .. age(debug.MissedAt),
            "Lỗi gần nhất: " .. (debug.Error or "không có")
        }
        return table.concat(lines, "\n")
    elseif tab == 3 then
        local lines={}
        for _,name in ipairs({"Main","Movement","Combo","Hop"}) do
            local record=(state.Processors or {})[name]
            lines[#lines+1]=name..": "..(record and show(record.Stage) or "chưa ghi nhận")
            lines[#lines+1]=record and "  Tuổi "..age(record.At).." | Giữ "..age(record.Since).." | Mốc "..show(record.Count) or "  Chưa ghi nhận."
        end
        for _,field in ipairs({"MovementStatus","TravelStatus","AttackStatus","ComboStatus","DodgeStatus","V3Status","V4Status","HopStatus","HopCacheStatus"}) do
            lines[#lines+1]=field..": "..show(state[field])
        end
        lines[#lines+1]="Lỗi combo: "..(debug.Error or "chưa ghi nhận")
        lines[#lines+1]="Lỗi hop: "..(tostring(state.HopStatus):find("ERROR",1,true) and state.HopStatus or "chưa ghi nhận")
        return table.concat(lines,"\n")
    end
    return "Executor: "..executor.."\nBuild: "..show(state.Build)

end
local function rich(text)
    text=tostring(text):gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;")
    return text:gsub("%[([^\n%[%]]+)%]",'<font color="#FF8CC6"><b>%1</b></font>')
end
local function refreshDebug()
    if not debugOpen then return end
    local state=env.AutoBounty or {}
    local locks={}
    for _,field in ipairs({"HopEscape","HopBusy","HealthRetreat","PvpEnabling","V4Busy","NativeSkillMotion","TravelBusy","PortalHold","GravityTpActive","DodgeBusy","DodgeLocked","Casting"}) do
        if state[field] then locks[#locks+1]=field end
    end
    local phase=not env.AutoBounty and "CHƯA CÓ RUNTIME" or state.HopEscape and "ĐANG HOP / RÚT LUI"
        or not state.Ready and "CHỜ READY" or not state.Target and "CHỜ TARGET" or "ĐANG SĂN TARGET"
    local reason=state.HopEscape and state.HopStatus or state.AttackMode == "FruitInstantKill" and state.AttackStatus or state.ComboStatus
    summary.Text=phase.." • "..show(reason).."\nCờ: "..(#locks > 0 and table.concat(locks,", ") or "không có")
    summary.TextColor3=tostring(reason):find("ERROR",1,true) and colors.Red or state.HopEscape and colors.Gold or state.Ready and colors.Green or colors.Muted
    identity.Text="Executor: "..executor.." | Build: "..show(state.Build).."\nReady: "..flag(state.Ready).." | Target: "..(state.Target and state.Target.Name or "không có")
        .." | Team/mode: "..show(env.Config and env.Config.SelectTeam).." / "..show(state.AttackMode)
    for i,label in ipairs(details) do
        local ok,text=pcall(function()
            return render(state,i)
        end)
        label.Text=rich(ok and text or "LỖI ĐỌC UI DEBUG: "..tostring(text))
        if not ok then summary.TextColor3=colors.Red end
    end
end
connect(debugButton.Activated,function()
    debugOpen=not debugOpen
    for _,window in ipairs(windows) do window.Visible=debugOpen end
    debugButton.Text=debugOpen and "ĐÓNG" or "DEBUG"
    updateScale();refreshDebug()
end)
connect(resetButton.Activated,function()
    local webhook=env.AutoBounty and env.AutoBounty.Webhook
    if not webhook or type(webhook.Reset) ~= "function" then return end
    webhook:Reset()
    time.Text,kills.Text,earned.Text="00:00:00","0","+0"
end)
connect(skipButton.Activated,function()
    local state=env.AutoBounty
    if state and type(state.SkipTarget) == "function" then state:SkipTarget();refreshDebug() end
end)
env.AutoBountyTestUI=api;_G.CuongDzHubInstance=api
local uiOn=true
local toggleBtn=create("TextButton",{Name="UIToggle",Text="🌸",Font=Enum.Font.GothamBold,TextSize=26,TextColor3=Color3.new(1,1,1),Size=UDim2.fromOffset(54,54),
    AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,14,0.5,0),BackgroundColor3=Color3.fromRGB(255,105,180),BorderSizePixel=0,AutoButtonColor=true},gui)
corner(toggleBtn,27);stroke(toggleBtn,Color3.new(1,1,1),0.1,2.5)
local function setUI(state)
    uiOn=state
    hud.Visible=uiOn
    for _,window in ipairs(windows) do window.Visible=uiOn and debugOpen end
    toggleBtn.Text=uiOn and "🌸" or "💗"
end
connect(toggleBtn.Activated,function() setUI(not uiOn) end)
connect(input.InputBegan,function(event,processed)
    if not processed and event.KeyCode == Enum.KeyCode.RightShift then setUI(not uiOn) end
end)
connect(RunService.RenderStepped,function(dt)
    animTime+=dt
    bgGrad.Rotation=20+animTime*25
    if strokeGrad then strokeGrad.Rotation=animTime*90 end
    art.Position=UDim2.fromOffset(6,6+math.sin(animTime*2)*2.5)
    toggleBtn.Size=UDim2.fromOffset(54+math.sin(animTime*3)*3,54+math.sin(animTime*3)*3)
    for _,p in ipairs(petals) do
        p.y+=p.speed*dt
        if p.y > 110 then p.y=-15;p.x=math.random()*680 end
        p.obj.Position=UDim2.fromOffset(p.x+math.sin(animTime*1.5+p.phase)*14,p.y)
        p.obj.Rotation=math.sin(animTime+p.phase)*40
    end
end)
thread=task.defer(function()
    while not destroyed and gui.Parent do
        local state=env.AutoBounty or {}
        local webhook=state.Webhook or {}
        local stats=webhook.Stats or {}
        local leaderstats=player:FindFirstChild("leaderstats")
        local value=leaderstats and leaderstats:FindFirstChild("Bounty/Honor")
        bounty.Text=number(value and value.Value)
        kills.Text=number(stats.TotalKills or 0)
        local gain=tonumber(stats.EarnedBounty) or 0
        earned.Text=(gain >= 0 and "+" or "")..number(gain)
        local seconds=tonumber(webhook.ActiveSeconds or stats.TotalActiveTime) or 0
        seconds=seconds == seconds and math.abs(seconds) < math.huge and math.max(0,math.floor(seconds)) or 0
        time.Text=string.format("%02d:%02d:%02d",math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60)
        live.Text=webhook.Status == "STOPPED" and "STOP" or state.Ready and "LIVE" or "WAIT"
        local color=live.Text == "LIVE" and colors.Green or live.Text == "STOP" and colors.Muted or colors.Gold
        live.TextColor3,badge.BackgroundColor3,badgeDot.BackgroundColor3,dot.BackgroundColor3=color,color,color,color
        refreshDebug()
        task.wait(0.3)
    end
    api:Destroy()
end)
return api

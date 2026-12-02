local directory=assert(debug.getinfo(1,'S').source:sub(2):match('^(.*[/\\])'))
local dll=directory..'../native/fpmci_capacity.dll'
local function bind(name)
    return assert(package.loadlib(dll,'fpmci_capacity_'..name))
end

local supported=bind('supported')
if supported()~=1 then
    print('[FPMCICarryCapacity] Unsupported game or UE4SS build. Capacity updates skipped.\n')
    return
end
local applyFlare,applyWeapon=bind('flare'),bind('weapon')

local candidates={}
local epoch=0

local function read(fn)
    local ok,value=pcall(fn)
    if ok then return value end
end

local function valid(object)
    return object and read(function() return object:IsValid() end)==true
end

local function address(object)
    if valid(object) then return read(function() return object:GetAddress() end) end
end

local function count(array,limit)
    local total=read(function() return array:GetArrayNum() end) or read(function() return #array end)
    if type(total)=='number' and total%1==0 and total>=0 and total<=limit then return total end
end

local function missionFor(aircraft,aircraftAddress)
    local world=read(function() return aircraft:GetWorld() end)
    if not valid(world) or valid(read(function() return world.NetDriver end)) then return end
    local name=read(function() return world:GetFullName() end)
    local mission=type(name)=='string' and name:match('%.(PL_Mission[%w_]*)$')
    if not mission then return end
    local instance=read(function() return world.OwningGameInstance end)
    if not valid(instance) then return end
    local players=read(function() return instance.LocalPlayers end)
    if count(players,4)~=1 then return end
    local controller=read(function() return players[1].PlayerController end)
    local controllerAddress=address(controller)
    if not controllerAddress then return end
    local pawnAddress=address(read(function() return controller.Pawn end))
    if pawnAddress==aircraftAddress or
        (not pawnAddress and address(read(function() return aircraft.Controller end))==controllerAddress) then
        return mission
    end
end

local reported=0
local function report(plane,mission,resource,base,maximum,remaining)
    if reported>=1024 then return end
    reported=reported+1
    print(('[FPMCICarryCapacity] map=%s aircraft=%s %s base=%d maximum=%d remaining=%d\n'):format(
        mission,plane,resource,base,maximum,remaining))
end

local function update(entry)
    local aircraft=entry.aircraft
    if not valid(aircraft) then
        candidates[entry.address]=nil
        return
    end
    local mission=missionFor(aircraft,entry.address)
    if not mission then return end
    local activator=read(function() return aircraft.PlayerWeaponActivator end)
    local activatorAddress=address(activator)
    if not activatorAddress then return end
    if entry.activator~=activatorAddress then
        entry.activator=activatorAddress
        entry.flare={}
        entry.weapons={}
    end

    local manager=read(function() return activator.WeaponManager end)
    local managerAddress=address(manager)
    if managerAddress then
        local hud=read(function() return activator:GetFlareCount() end)
        if type(hud)=='number' then
            local identity,maximum,base,remaining=applyFlare(
                activatorAddress,entry.address,managerAddress,hud,entry.flare.identity or 0,entry.flare.maximum or 0)
            if identity then
                entry.flare={identity=identity,maximum=maximum}
                report(entry.plane,mission,'FLR',base,maximum,remaining)
            end
        end
    end

    local equipment=read(function() return activator.EquippedWeapons end)
    local equipmentAddress=address(equipment)
    if not equipmentAddress then return end
    local configs=read(function() return equipment.Configs end)
    local total=count(configs,16)
    if not total then return end
    for index=1,total do
        local config=read(function() return configs[index] end)
        local default=config and read(function() return config.WeaponClassDefaultObject end)
        local defaultAddress=address(default)
        local id=defaultAddress and read(function() return default.WeaponID end)
        if type(id)=='number' and id>2 then
            local hud=read(function() return activator:GetWeaponCount(index-1) end)
            if type(hud)=='number' then
                local previous=entry.weapons[index]
                if previous and (previous.default~=defaultAddress or previous.equipment~=equipmentAddress) then
                    previous=nil
                end
                local identity,maximum,base,remaining=applyWeapon(
                    activatorAddress,entry.address,equipmentAddress,total,index-1,defaultAddress,id,hud,
                    previous and previous.identity or 0,previous and previous.maximum or 0)
                if identity then
                    entry.weapons[index]={identity=identity,maximum=maximum,default=defaultAddress,equipment=equipmentAddress}
                    report(entry.plane,mission,('SP[index=%d,id=%d]'):format(index-1,id),base,maximum,remaining)
                end
            end
        end
    end
end

RegisterLoadMapPreHook(function()
    epoch=epoch+1
    candidates={}
end)

RegisterBeginPlayPostHook(function(context)
    local aircraft=read(function() return context:get() end) or context
    local aircraftAddress=address(aircraft)
    if not aircraftAddress then return end
    local name=read(function() return aircraft:GetClass():GetFName():ToString() end)
    if type(name)~='string' or not name:match('^BP_PlayerPlane_') then return end

    local entry=candidates[aircraftAddress] or {aircraft=aircraft,address=aircraftAddress,plane=name}
    candidates[aircraftAddress]=entry
    local generation=epoch
    ExecuteInGameThreadAfterFrames(1,function()
        if generation==epoch then update(entry) end
    end)
end)

-- A rearm can reuse the live aircraft and reinitialize its unscaled counts.
LoopInGameThreadAfterFrames(8,function()
    for _,entry in pairs(candidates) do update(entry) end
end)

print('[FPMCICarryCapacity] Player carry capacity enabled.\n')

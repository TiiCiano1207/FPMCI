-- Bound this Lua producer for the lifetime of the game process.
local emitLog=print
local remainingLogBytes=512*1024
local function print(message)
    local line=tostring(message):sub(1,4096)
    if #line+1>remainingLogBytes then return end
    remainingLogBytes=remainingLogBytes-#line-1
    emitLog(line)
end
-- FPMCI instance-only integration derived from AC8ProximityFuse v0.0.2.
local dir=assert(debug.getinfo(1,'S').source:sub(2):match('^(.*[/\\])'))
local enabled=dofile(dir..'settings.lua')
local Core=dofile(dir..'core.lua')
local M={};local started=false
local function safe(fn)local ok,v=pcall(fn);if ok then return v end end
local function valid(o)return o~=nil and safe(function()return o:IsValid()end)==true end
local function id(o)return o:GetAddress()end
local function flying(o)
 if not valid(o)then return false end
 return safe(function()return not o.bHidden and not o.bCollided end)==true
  and safe(function()return o.WeaponMovement.bSimulationEnabled end)~=false
end
local notices=0
local function report(err)
 if notices<8 then notices=notices+1;print('[FPMCIFuse] '..tostring(err)..'\n')end
end
local telemetry,tracedKinds=0,{}
local function trace(message)
 if telemetry>=32 then return end
 telemetry=telemetry+1
 print('[FPMCIFuse] '..message..'\n')
end
local function className(o)
 local class=safe(function()return o:GetClass()end)
 if valid(class)then return safe(function()return class:GetFName():ToString()end)end
end
local core=Core.new({id=id,valid=valid,flying=flying,get=function(o,k)return o[k]end,
 set=function(o,k,v)o[k]=v end,after=function(n,fn)ExecuteInGameThreadAfterFrames(n,fn)end,report=report},enabled)
local aircraft={};local tracked={};local destroying={};local burstTargets={}
local mapEpoch=0
local poolReported=false
local function contextObject(context)
 return safe(function()return context:get()end) or context
end
local function arrayCount(array,limit)
 local n=safe(function()return array:GetArrayNum()end) or safe(function()return #array end)
 if type(n)=='number'and n%1==0 and n>=0 and n<=limit then return n end
end
local function same(a,b)
 return valid(a)and valid(b)and id(a)==id(b)
end
local function missionAircraft(world)
 if not valid(world)or valid(safe(function()return world.NetDriver end))then return end
 local full=safe(function()return world:GetFullName()end)
 if type(full)=='string'then return full:match('%.(PL_Mission[%w_]*)$')end
end
local function localPawn()
 for address,plane in pairs(aircraft)do
  if not valid(plane)then aircraft[address]=nil
  else
   local world=safe(function()return plane:GetWorld()end)
   local mission=missionAircraft(world)
   if mission then
    local instance=safe(function()return world.OwningGameInstance end)
    local players=valid(instance)and safe(function()return instance.LocalPlayers end)
    if players and arrayCount(players,4)==1 then
     local controller=safe(function()return players[1].PlayerController end)
     local pawn=valid(controller)and safe(function()return controller.Pawn end)
     if same(pawn,plane)then return plane,mission end
    end
   end
  end
 end
end
local poolNames={'ActiveWeapons','SpawnedWeapons'}
local function collect(player,mission)
 local current={};local sizes={}
 local act=safe(function()return player.PlayerWeaponActivator end)
 if not valid(act)then return current end
 for _,name in ipairs(poolNames)do
  local arr=safe(function()return act[name]end)
  local n=arr and arrayCount(arr,512)
  sizes[#sizes+1]=name..'='..tostring(n)
  if n then
   for i=1,n do
    local w=safe(function()return arr[i]end)
    if flying(w)then
     local address=id(w)
     if not current[address]then
      local class=className(w)
      local t=class and class:lower():match('^bp_plwp_([a-z0-9]+)_[a-z0-9]+_c$')
      if t and enabled[t]and enabled[t].enabled then current[address]={weapon=w,kind=t}end
     end
    end
   end
  end
 end
 if not poolReported then
  poolReported=true
  trace('LOCAL_PLAYER map='..mission..' '..table.concat(sizes,' '))
 end
 return current
end
local function relativePosition(w,target)
 return safe(function()
  local a,b=w:K2_GetActorLocation(),target:K2_GetActorLocation()
  local x,y,z=b.X-a.X,b.Y-a.Y,b.Z-a.Z
  local squared=x*x+y*y+z*z
  if squared<math.huge then return {x=x,y=y,z=z,distance=math.sqrt(squared)} end
 end)
end
local function distanceBetweenSamples(previous,current)
 local dx,dy,dz=current.x-previous.x,current.y-previous.y,current.z-previous.z
 local lengthSquared=dx*dx+dy*dy+dz*dz
 if lengthSquared<=0 or lengthSquared>=math.huge then return end
 local fraction=-(previous.x*dx+previous.y*dy+previous.z*dz)/lengthSquared
 if fraction<=0 or fraction>=1 then return end
 local x,y,z=previous.x+fraction*dx,previous.y+fraction*dy,previous.z+fraction*dz
 return math.sqrt(x*x+y*y+z*z)
end
local function check(entry,previous)
 local w=entry.weapon
 local target=safe(function()return w.TargetToHome end)
 if not valid(target)then target=safe(function()return w.WeaponMovement.HomingTarget end)end
 if not valid(target)then return end
 local hp=safe(function()return target:GetHealth()end)
 if type(hp)=='number'and hp<=0 then return end
 local sample=relativePosition(w,target)
 local targetID=safe(function()return id(target)end)
 entry.sample,entry.targetID=sample,targetID
 local distance
 if sample then
  distance=sample.distance
 else
  local squared=safe(function()return w.DistanceFromTargetSquared end)
  if type(squared)~='number' or not (squared>=0 and squared<math.huge)then return end
  distance=math.sqrt(squared)
 end
 local currentDistance=distance
 local setting=enabled[entry.kind]
 local limit=setting.trigger*100
 local crossed=false
 if distance>limit and sample and targetID and previous and previous.kind==entry.kind
  and previous.targetID==targetID and previous.sample and previous.sample.distance>limit then
  local closest=distanceBetweenSamples(previous.sample,sample)
  if closest and closest<=limit then distance=closest;crossed=true end
 end
 local ok,armed=pcall(core.trigger,w,entry.kind,distance,crossed)
 if not ok then report(armed)
 elseif armed then
  burstTargets[id(w)]={target=target,address=targetID,health=hp,kind=entry.kind,
   name=safe(function()return target:GetFullName()end)}
  trace(string.format('ARMED type=%s missile=%s source=%s nearest=%.1fm current=%.1fm threshold=%.1fm blast=%.1fm damage=%.1f',
   entry.kind,tostring(id(w)),crossed and 'between-frames' or 'sample',distance/100,currentDistance/100,
   setting.trigger,setting.blast,setting.damage))
 end
end
local skipIdleSample=false
local function step()
 if not next(tracked)then
  skipIdleSample=not skipIdleSample
  if skipIdleSample then return end
 end
 local player,mission=localPawn()
 local current=player and collect(player,mission)or {}
 -- Restore instances that leave the player's active pools while still valid.
 for addr,entry in pairs(tracked)do
  if not current[addr]then
   burstTargets[addr]=nil
   if valid(entry.weapon)then
    local ok,err=pcall(core.finish,entry.weapon);if not ok then report(err)end
   else core.forget(addr)end
  end
 end
 local previous=tracked
 tracked=current
 for addr,entry in pairs(current)do
  if not tracedKinds[entry.kind]then
   tracedKinds[entry.kind]=true
   trace('TRACKING type='..entry.kind)
  end
  check(entry,previous[addr])
 end
end
local function restore(context)
 local w=safe(function()return context:get()end)
 if not valid(w)then return end
 local addr=id(w)
 destroying[addr]=nil
 burstTargets[addr]=nil
 local ok,err=pcall(core.finish,w);if not ok then report(err)end
 tracked[addr]=nil
end
local function observeBurst(addr,entry)
 local target=entry.target
 local token=mapEpoch
 ExecuteInGameThreadAfterFrames(4,function()
  if token~=mapEpoch then return end
  local after
  if valid(target)and id(target)==entry.address and
   safe(function()return target:GetFullName()end)==entry.name then
   after=safe(function()return target:GetHealth()end)
  end
  trace(string.format('OUTCOME type=%s missile=%s target=%s healthBefore=%s healthAfter=%s distanceAtDestroy=%s',
   entry.kind,tostring(addr),tostring(entry.name),tostring(entry.health),tostring(after),
   entry.atDestroy and string.format('%.1fm',entry.atDestroy.distance/100)or 'unavailable'))
 end)
end
function M.start()
 if started then return end
 local kinds={}
 for t,v in pairs(enabled)do if v.enabled then kinds[#kinds+1]=t end end
 if #kinds==0 then started=true;return end
 table.sort(kinds)
 assert(type(LoopInGameThreadAfterFrames)=='function'and type(RegisterHook)=='function','Fuse requires game-thread hooks')
 RegisterBeginPlayPostHook(function(context)
  local actor=contextObject(context)
  if not valid(actor)then return end
  local name=className(actor)
  if name and name:match('^BP_PlayerPlane_') and missionAircraft(safe(function()return actor:GetWorld()end))then
   aircraft[id(actor)]=actor
   skipIdleSample=true
  end
 end)
 RegisterHook('/Script/Live.LiveWeaponBase:OnWeaponDestroyed',function(context)
  local w=safe(function()return context:get()end)
  if valid(w)then
   local addr=id(w)
   local ok,token=pcall(core.prepare_destroy,w)
   if ok then
    destroying[addr]=token
    local burst=burstTargets[addr]
    if token and burst and valid(burst.target)then burst.atDestroy=relativePosition(w,burst.target)end
   else report(token)end
  end
 end,function(context)
  local w=safe(function()return context:get()end)
  if valid(w)then
   local addr=id(w);local token=destroying[addr];destroying[addr]=nil
   local burst=burstTargets[addr];burstTargets[addr]=nil
   if token then
    trace('DESTROYED armed missile='..tostring(addr))
    if burst then observeBurst(addr,burst)end
    local ok,err=pcall(core.finish,w,token);if not ok then report(err)end
   end
   tracked[addr]=nil
  end
 end)
 -- Restoration precedes engine initialization, never overwrites fresh new-use data.
 RegisterHook('/Script/Live.LiveWeaponBase:OnInitialized',restore)
 RegisterLoadMapPreHook(function()
  mapEpoch=mapEpoch+1
  telemetry=0;tracedKinds={};poolReported=false;skipIdleSample=false
  for _,entry in pairs(tracked)do if valid(entry.weapon)then
   local ok,err=pcall(core.finish,entry.weapon);if not ok then report(err)end
  end end
  tracked={};destroying={};burstTargets={};aircraft={};core.clear()
 end)
 -- A shot can originate in native code without invoking the reflected fire hook.
 LoopInGameThreadAfterFrames(1,step)
 started=true
 print('[FPMCIFuse] Mission tracking enabled for '..table.concat(kinds,',')..'\n')
end
return M

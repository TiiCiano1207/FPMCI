local hooks={};local jobs={};local frame=0
local log={}
local output=print
print=function(line)log[#log+1]=line;output(line)end
local cfg={msl={enabled=true,trigger=30,blast=50,damage=30},qaam={enabled=false,trigger=30,blast=50,damage=30},sasm={enabled=false,trigger=30,blast=50,damage=30}}
local realDofile=dofile
dofile=function(path)if path:match('settings.lua$')then return cfg end;return realDofile(path)end
local function object(t)t.IsValid=function()return true end;return t end
local function weapon(addr,token)
 local w=object({addr=addr,bHidden=false,bCollided=false,WeaponMovement=object({bSimulationEnabled=true}),
 bShouldDetonateOnMiss=false,ProximityFuseRadiusSquared=0,ProximityFuseDuration=0,ExplosionRadius=0,AreaOfEffectDamage=0,
 MaxHomingAngle=75,MaxHomingAngleNotCaptured=75,LifeTime=9,HomingForesightAmount=.7})
 w.GetAddress=function(self)return self.addr end
 w.GetClass=function()return object({GetFName=function()return {ToString=function()return 'BP_plwp_'..token..'_a0_C'end}end})end
 w.K2_GetActorLocation=function()return {X=0,Y=0,Z=0}end
 w.TargetToHome=object({GetHealth=function()return 100 end,K2_GetActorLocation=function()return {X=DISTANCE,Y=0,Z=0}end})
 return w
end
local player=object({PlayerWeaponActivator=object({ActiveWeapons={},SpawnedWeapons={}})})
local world=object({GetFullName=function()return 'World /Game/Maps/Ingame/Mission004/PL_Mission004.PL_Mission004'end,
 OwningGameInstance=object({LocalPlayers={{PlayerController=object({Pawn=player})}}})})
player.GetWorld=function()return world end
player.GetAddress=function()return 900 end
player.GetClass=function()return object({GetFName=function()return {ToString=function()return 'BP_PlayerPlane_PP0032_f18e_C'end}end})end
ExecuteInGameThreadAfterFrames=function(n,fn)jobs[#jobs+1]={due=frame+n,fn=fn}end
RegisterHook=function(path,pre,post)hooks[path]={pre,post}end
RegisterLoadMapPreHook=function(fn)map=fn end
RegisterBeginPlayPostHook=function(fn)begin=fn end
LoopInGameThreadAfterFrames=function(n,fn)assert(n==1);step=fn end
local function advance(n)
 for i=1,n do
  frame=frame+1;local ready={};local waiting={}
  for _,j in ipairs(jobs)do if j.due<=frame then ready[#ready+1]=j else waiting[#waiting+1]=j end end
  jobs=waiting;for _,j in ipairs(ready)do j.fn()end
  step()
 end
end
local function hook(name,phase,w)hooks['/Script/Live.'..name][phase]({get=function()return w end})end
local m=realDofile(TEST_ROOT..'/main.lua');m.start();m.start()
begin({get=function()return player end})
local foreign=weapon(1,'msl');DISTANCE=1000
advance(40)
assert(foreign.MaxHomingAngle==75 and foreign.ExplosionRadius==0)
local mine=weapon(2,'msl');local off=weapon(3,'qaam');local sasm=weapon(4,'sasm');sasm.ExplosionRadius=5000;sasm.AreaOfEffectDamage=30
local health=100
mine.TargetToHome.GetHealth=function()return health end
mine.TargetToHome.GetAddress=function()return 901 end
mine.TargetToHome.GetFullName=function()return 'TestTarget' end
player.PlayerWeaponActivator.ActiveWeapons={mine,off,sasm}
DISTANCE=10000;advance(650)
assert(mine.MaxHomingAngle==75)
DISTANCE=2000;advance(1)
assert(mine.MaxHomingAngle==0 and off.MaxHomingAngle==75 and off.ExplosionRadius==0 and sasm.ExplosionRadius==5000)
hook('LiveWeaponBase:OnWeaponDestroyed',1,mine)
assert(mine.MaxHomingAngle==75 and mine.ExplosionRadius==5000 and mine.AreaOfEffectDamage==30)
health=70
hook('LiveWeaponBase:OnWeaponDestroyed',2,mine)
assert(mine.ExplosionRadius==0 and mine.AreaOfEffectDamage==0)
mine.LifeTime=20;mine.MaxHomingAngle=100;mine.bHidden=true;advance(4)
assert(mine.LifeTime==20 and mine.MaxHomingAngle==100)
assert(log[#log]:find('healthBefore=100 healthAfter=70 distanceAtDestroy=20.0m',1,true))
map();advance(3)
assert(mine.HomingForesightAmount==.7)
print('PASS local player ownership, mixed enabled/disabled weapons, original SASM, flight longer than 300 frames, pre-destruction restoration and map epoch')
begin(player)

local function target(addr,y)
 return object({
  GetAddress=function()return addr end,
  K2_GetActorLocation=function()return {X=0,Y=y,Z=0}end
 })
end
local function pass(addr,y,switchTarget)
 local w=weapon(addr,'msl')
 local x=-3100
 w.K2_GetActorLocation=function()return {X=x,Y=0,Z=0}end
 w.TargetToHome=target(70,y)
 player.PlayerWeaponActivator.ActiveWeapons=setmetatable(
  {w,GetArrayNum=function()return 1 end},
  {__len=function()error('TArray length requires GetArrayNum')end})
 advance(2)
 assert(not w.bShouldDetonateOnMiss)
 if switchTarget then w.TargetToHome=target(71,y) end
 x=3100
 advance(1)
 return w
end
local crossed=pass(10,0,false)
assert(crossed.bShouldDetonateOnMiss and crossed.ExplosionRadius==5000 and crossed.LifeTime==0.001)
hook('LiveWeaponBase:OnWeaponDestroyed',1,crossed)
hook('LiveWeaponBase:OnWeaponDestroyed',2,crossed)
assert(not crossed.bShouldDetonateOnMiss and crossed.ExplosionRadius==0 and crossed.LifeTime==9)
local walkedPast=pass(11,3100,false)
assert(not walkedPast.bShouldDetonateOnMiss and walkedPast.LifeTime==9)
local retargeted=pass(12,0,true)
assert(not retargeted.bShouldDetonateOnMiss and retargeted.LifeTime==9)
print('PASS inter-frame crossing, outside-radius pass, target change and immediate-expiry restoration')
map()
DISTANCE=1000
local online=weapon(13,'msl')
player.PlayerWeaponActivator.ActiveWeapons={online}
world.NetDriver=object({})
begin(player);advance(4)
assert(online.LifeTime==9 and online.ExplosionRadius==0)
print('PASS authored missile discovered without fire/init hooks, offline ownership and world reset')

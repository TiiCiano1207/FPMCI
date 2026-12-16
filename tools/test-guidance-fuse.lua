-- Lua 5.4. Run from AC8SourceInit/Scripts with a staged settings file.
local spec=require('selected_spec')
local core=require('patch_core')
local values=require('guidance_values')
local settings=require('fuse.settings')
local rows={}
local data={IsValid=function()return true end,FindRow=function(_,k)return rows[k]end}
for _,p in ipairs(spec.patches) do
    assert(p.field=='HomingForesightAmount' and not rows[p.row])
    local k=p.row:match('^BP_plwp_([^_]+)_') or p.row:match('(%u+)$')
    assert(values[k:upper()]==p.after)
    rows[p.row]={[p.field]=p.before}
end
assert(#spec.patches==32)
local result=core.apply(data,spec.patches)
assert(result.ok and result.verified==32)
assert(core.apply(data,spec.patches).written==0)
local n=0
for key,setting in pairs(settings) do
    n=n+1
    for _,crossed in ipairs({false,true}) do
        local w={bShouldDetonateOnMiss=false,ProximityFuseRadiusSquared=0,ProximityFuseDuration=0,
            ExplosionRadius=0,AreaOfEffectDamage=0,MaxHomingAngle=1,MaxHomingAngleNotCaptured=1,
            LifeTime=9,HomingForesightAmount=values[key:upper()]}
        local old={}
        for k,v in pairs(w)do old[k]=v end
        local callback
        local api={id=function()return 1 end,get=function(o,k)return o[k]end,
            set=function(o,k,v)o[k]=v end,after=function(_,f)callback=f end,
            valid=function()return true end,flying=function()return true end,report=error}
        local fuse=require('fuse.core').new(api,settings)
        assert(not fuse.trigger(w,key,setting.trigger*100+1,crossed))
        assert(fuse.trigger(w,key,1,crossed)==setting.enabled)
        if setting.enabled then
            assert(w.HomingForesightAmount==old.HomingForesightAmount)
            assert(w.AreaOfEffectDamage==setting.damage and w.ExplosionRadius==setting.blast*100)
            if callback then callback() end
            local token=assert(fuse.prepare_destroy(w))
            assert(fuse.finish(w,token))
            if callback then callback() end
        end
        for k,v in pairs(old)do assert(w[k]==v,k)end
        assert(core.apply(data,spec.patches).written==0)
    end
end
assert(n==11)
local fake={a={v=0},b=setmetatable({},{__index=function()return 0 end,__newindex=function()error('fixture')end})}
local fail=core.apply({IsValid=data.IsValid,FindRow=function(_,k)return fake[k]end},
    {{row='a',field='v',before=0,after=1},{row='b',field='v',before=0,after=1}})
assert(not fail.ok and fake.a.v==0)
-- Drive the shipped entry point with an isolated UE4SS fixture.
local function noop()end
RegisterLoadMapPreHook=noop
RegisterBeginPlayPostHook=noop
RegisterHook=noop
local loops=0
LoopInGameThreadAfterFrames=function()loops=loops+1 end
local init,bootstrap
RegisterInitGameStatePreHook=function(f)init=f end
ExecuteInGameThreadAfterFrames=function(_,f)bootstrap=f end
local function valid()return true end
local objects={}
local function object(t)
    t.IsValid=valid
    t.GetAddress=function()return tostring(t)end
    return t
end
local engine=object{GameViewport=object{World=object{OwningGameInstance=object{ReferencedObjects={}}}}}
FindFirstOf=function()return engine end
local spec=require('selected_spec')
local fields={}
for _,p in ipairs(spec.patches) do fields[p.row]=object{[p.field]=p.before} end
for _,p in ipairs(spec.profiles) do
    objects[p.path]=object{IsAnyClass=valid,GetFullName=function()return 'Class '..p.path end,
        GetCDO=function()return fields[p.row]end}
end
objects[spec.tablePath]=object{
    GetRowStruct=function()return object{GetFullName=function()return 'ScriptStruct /Script/Live.LiveWeaponSettingsDataTable'end}end,
    FindRow=function(_,key)return fields['table:'..key]end}
LoadAsset=function(path)return objects[path]end
StaticFindObject=LoadAsset
local reports=0
local output=print
print=function(s)
    assert(not s:find('FAILED'),s)
    if s:find('SOURCE_APPLIED') then assert(s:find('verified=32 '),s);reports=reports+1 end
end
dofile('./main.lua')
bootstrap()
init({get=function()return object{GetFullName=function()return '/Game/Maps/Ingame/test'end}end})
assert(reports==2)
local any=false
for _,v in pairs(require('fuse.settings'))do any=any or v.enabled end
assert(loops==(any and 1 or 0))
for _,p in ipairs(spec.patches)do assert(fields[p.row][p.field]==p.after)end
print=output

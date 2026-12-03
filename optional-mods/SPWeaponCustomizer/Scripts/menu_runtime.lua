return function(dir,defs,paths,log)
    local build=dofile(dir..'build.lua')
    local plan=dofile(dir..'menu_plan.lua')
    local planeIDs=dofile(dir..'plane_ids.lua')
    local byCode={};local allowedByCode={}
    for _,d in ipairs(defs.aircraft) do
        byCode[d.code]=d
        if d.nativeSlots then
            local allowed={};for id,path in pairs(paths.weapons) do allowed[id]=path end
            for slot,id in pairs(d.nativeSlots) do
                assert(d.original[slot]==id,'Invalid native weapon definition')
                allowed[id]=true
            end
            allowedByCode[d.code]=allowed
        else allowedByCode[d.code]=paths.weapons end
    end
    local saved={};local persisted={}
    local statePath=dir..'../MenuLoadouts.ini'
    local file=io.open(statePath,'r')
    if file then
        for line in file:lines() do
            local code,a,b,c=line:match('^(PP[%w_]+)=(%d+),(%d+),(%d+)$')
            if code and byCode[code] then
                local ids={tonumber(a),tonumber(b),tonumber(c)};local good=true
                for _,id in ipairs(ids) do if not allowedByCode[code][id] then good=false end end
                for slot,id in pairs(byCode[code].nativeSlots or {}) do if ids[slot]~=id then good=false end end
                if ids[1]==ids[2] or ids[1]==ids[3] or ids[2]==ids[3] then good=false end
                if good then byCode[code].target=ids;saved[code]=ids;persisted[code]=ids end
            end
        end
        file:close()
    end
    local restored=0
    for code,ids in pairs(saved) do
        restored=restored+1
        log('LOADOUT restored '..code..' physical-slots='..table.concat(ids,',')..' model='..tostring(byCode[code].model or 'default'))
    end
    log('LOADOUT saved aircraft mappings='..restored)
    local function persist(d)
        local old=persisted[d.code]
        if old and old[1]==d.target[1] and old[2]==d.target[2] and old[3]==d.target[3] then return end
        saved[d.code]={table.unpack(d.target)}
        local temp=statePath..'.tmp';local backup=statePath..'.bak'
        local f=assert(io.open(temp,'w'),'Cannot save menu loadout')
        local wrote,writeError=pcall(function()
            assert(f:write('# Managed by the in-game weapon menu. Do not edit while the game is running.\n'))
            for _,entry in ipairs(defs.aircraft) do
                local ids=saved[entry.code]
                if ids then assert(f:write(entry.code..'='..table.concat(ids,',')..'\n')) end
            end
        end)
        local closed,closeError=f:close()
        if not wrote or not closed then os.remove(temp);error(writeError or closeError or 'Cannot finish menu loadout save') end
        local existing=io.open(statePath,'r')
        if existing then
            existing:close();os.remove(backup)
            assert(os.rename(statePath,backup),'Cannot back up menu loadout')
        end
        local ok,err=os.rename(temp,statePath)
        if not ok then if existing then os.rename(backup,statePath) end;error(err) end
        persisted[d.code]={table.unpack(d.target)}
    end
    local function start(applySelection,isOnline,applyPreview,cancelPreview)
        local library=dir..'../native/spwmenu_runtime.dll'
        local function load(name)
            local fn,err=package.loadlib(library,'luaopen_spwmenu_'..name)
            return assert(fn,'Cannot load native export '..name..': '..tostring(err)..'; install the complete 2.9 package')
        end
        assert(load('version29')(true),'Native DLL version mismatch; install the complete SPWeaponCustomizer 2.9 package')
        assert(load(build.export)(true),'Native build mismatch; reinstall the complete SPWeaponCustomizer package')
        log('BUILD Lua/native matched '..build.id)
        local init=load('observer');init()
        local ready=load('ready');assert(ready(true),'Native menu build verification failed')
        local poll,commit,abort=load('poll'),load('commit'),load('abort')
        local enable,disable=load('enable'),load('disable')
        local preview=load('preview')
        local refreshAnchors=load('anchors')
        -- Physical slots decided natively from the rack atlas (slot_plan.lua).
        -- Any failure or an implausible answer keeps the standard plan below.
        local labSlots
        do
            local ok,fn=pcall(package.loadlib,library,'luaopen_spwmenu_slot_plan')
            local loaded,planner=false,nil
            if ok and type(fn)=='function' then loaded,planner=pcall(function()return dofile(dir..'slot_plan.lua')(dir,build,fn,allowedByCode)end) end
            if loaded and type(planner)=='function' then labSlots=planner
            else log('LAYOUT slot planner unavailable; standard slot order used') end
        end        local orderedPlanes={};for plane in pairs(planeIDs) do orderedPlanes[#orderedPlanes+1]=plane end
        table.sort(orderedPlanes)
        local lastAnchors
        local function publishAnchors()
            local lines={}
            for _,plane in ipairs(orderedPlanes) do
                local d=byCode[planeIDs[plane]]
                if d then lines[#lines+1]=plane..' '..d.target[1]..' '..d.target[2]..' '..d.target[3]..'\n' end
            end
            local text=table.concat(lines)
            if text==lastAnchors then return end
            local f=assert(io.open(dir..'../native/preview-anchors.txt','w'))
            local wrote,writeError=f:write(text)
            local closed,closeError=f:close()
            assert(wrote and closed,writeError or closeError or 'Cannot write preview anchors')
            assert(refreshAnchors(true),'Native preview anchor publication failed')
            lastAnchors=text
        end
        local function syncAnchors()
            local ok,err=pcall(publishAnchors)
            if not ok then log('PREVIEW anchor update skipped; weapon menu remains active: '..tostring(err)) end
            return ok
        end
        syncAnchors()
        local onlineState
        LoopInGameThreadAfterFrames(1,function()
            local online=isOnline()
            if online~=onlineState then
                onlineState=online
                if online then
                    disable()
                    if cancelPreview then pcall(cancelPreview) end
                else enable() end
            end
            if online then return end
            if preview(true) then
                local ok,err=pcall(function()
                    local f=assert(io.open(dir..'../native/preview-request.txt','r'))
                    local value=f:read('*a');f:close()
                    local plane,id,slot,first,second,groupFirst,groupSecond=value:match('^(%d+) (%d+) (%d+) (%d+) (%d+) (%d+) (%d+)%s*$')
                    if not plane then plane,id,slot,first,second=value:match('^(%d+) (%d+) (%d+) (%d+) (%d+)%s*$') end
                    assert(plane,'Invalid preview request')
                    local d=assert(byCode[planeIDs[tonumber(plane)]],'Unknown preview aircraft')
                    applyPreview(d,tonumber(id),tonumber(slot),tonumber(first),tonumber(second),tonumber(groupFirst),tonumber(groupSecond))
                end)
                if not ok then log('PREVIEW skipped: '..tostring(err)) end
            end
            if not poll(true) then return end
            local rollback
            local ok,err=pcall(function()
                local f=assert(io.open(dir..'../native/selection-request.txt','r'))
                local text=f:read('*a');f:close()
                local plane,first,second,mode=text:match('^(%d+) (%d+) (%d+) (%d+)%s*$')
                if not plane then plane,first,second=text:match('^(%d+) (%d+) (%d+)%s*$') end
                assert(plane and (mode==nil or mode=='1'),'Invalid native menu request')
                local d=assert(byCode[planeIDs[tonumber(plane)]],'Unknown aircraft')
                local planned,target=false,nil
                -- In-mission resupply keeps the standard plan (fewest slot changes on a live aircraft).
                if labSlots and mode~='1' then planned,target=pcall(labSlots,d,tonumber(plane),tonumber(first),tonumber(second)) end
                if not planned or not target then
                    target=plan(d.target,d.original,tonumber(first),tonumber(second),allowedByCode[d.code],d.nativeSlots)
                end
                local afterCommit
                rollback,afterCommit=applySelection(d,target,mode=='1' and 'resupply' or nil)
                syncAnchors()
                if not commit(true) then error('Game declined confirmation or selection changed') end
                rollback=nil
                if afterCommit then
                    local finished,finishError=pcall(afterCommit)
                    if not finished then log('MENU post-confirm update failed: '..tostring(finishError)) end
                end
                local savedOK,saveError=pcall(persist,d)
                if not savedOK then log('MENU SAVE failed: '..tostring(saveError)) end
                log('MENU APPLIED '..d.section..' SP1='..first..' SP2='..second..' slots='..table.concat(d.target,','))
            end)
            if not ok then
                abort()
                if rollback then local restored,why=pcall(rollback);if not restored then log('MENU ROLLBACK failed: '..tostring(why)) end end
                syncAnchors()
                log('MENU selection rejected: '..tostring(err))
            end
        end)
        local supplyOK,supplyResult=pcall(function()return load('resupply_enable')(true)end)
        log('RESUPPLY menu='..(supplyOK and supplyResult and 'active' or 'unavailable; existing menus retained'))
        log('SPWeaponCustomizer 2.9 in-game menu connected')
    end
    return {start=start}
end

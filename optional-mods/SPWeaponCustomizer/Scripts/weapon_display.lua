-- Display models for replacement TLS/EMLB/IEWS in the mission: two models at the
-- mounts the weapon fires from, decided natively when the player's weapons are
-- initialized (the hangar preview shows the same pair). Internal-bay aircraft show
-- none. This module only hands the three model meshes to native once per session
-- and runs the bounded native display pass on the game thread every 30 frames.
local dir=assert(debug.getinfo(1,'S').source:sub(2):match('^(.*[/\\])'))
return function(log,defs)
    local build=dofile(dir..'build.lua')
    local native={}
    for _,key in ipairs({'init','tick','needs_assets'}) do
        local ok,fn=pcall(package.loadlib,dir..'../native/spwmenu_runtime.dll','luaopen_spwmenu_display_'..key)
        if not ok or type(fn)~='function' then log('DISPLAY native bridge unavailable; replacement TLS/EMLB/IEWS show no model');return nil end
        native[key]=fn
    end
    local reports,seen=0,{}
    local function report(s)
        if seen[s] or reports>=24 then return end
        seen[s]=true;reports=reports+1;log('DISPLAY '..s)
    end
    local paths={
        [28]='/Game/Vehicles/Weapons/w_tls_x0/Model/SM_w_tls_x0.SM_w_tls_x0',
        [45]='/Game/Vehicles/Weapons/w_eml_x0/Model/SM_w_eml_x0.SM_w_eml_x0',
        [41]='/Game/Vehicles/Weapons/w_iews_x0/Model/SM_w_iews_x0.SM_w_iews_x0',
    }
    local function handAssets()
        local lines={'DMA1 '..build.id}
        for _,id in ipairs({28,45,41}) do
            local ok,mesh=pcall(LoadAsset,paths[id])
            local okName,full=pcall(function()return mesh:IsValid() and mesh:GetFullName()end)
            if ok and okName and type(full)=='string' and full:lower()==('StaticMesh '..paths[id]):lower() then
                lines[#lines+1]=string.format('%d %x %s',id,mesh:GetAddress(),paths[id]:match('%.([^%.]+)$'))
            end
        end
        local f=assert(io.open(dir..'../native/display-assets.txt','wb'),'cannot write display asset handoff')
        local wrote=f:write(table.concat(lines,'\n')..'\n');local closed=f:close()
        assert(wrote and closed,'display asset handoff write failed')
        -- unified AAM/AGM models (native model_unify.hpp): five meshes and each aircraft's family.
        local unify={'UMA1 '..build.id}
        for _,leaf in ipairs({'SM_w_4aam_a0','SM_w_4aam_f0','SM_w_4aam_r0','SM_w_8agm_a0','SM_w_4agm_r0'}) do
            local path='/Game/Vehicles/Weapons/'..leaf:sub(4)..'/Model/'..leaf..'.'..leaf
            local ok,mesh=pcall(LoadAsset,path)
            local okName,full=pcall(function()return mesh:IsValid() and mesh:GetFullName()end)
            if ok and okName and type(full)=='string' and full:lower()==('StaticMesh '..path):lower() then
                unify[#unify+1]=string.format('M %s %x',leaf,mesh:GetAddress())
            end
        end
        for _,d in ipairs(defs and defs.aircraft or {}) do
            local family=tostring(d.model or 'US'):upper()
            if family=='US' or family=='EU' or family=='RU' then unify[#unify+1]='F '..d.code..' '..family end
        end
        local u=assert(io.open(dir..'../native/model-assets.txt','wb'),'cannot write model asset handoff')
        local uw=u:write(table.concat(unify,'\n')..'\n');local uc=u:close()
        assert(uw and uc,'model asset handoff write failed')
        return #lines-1
    end
    local M={}
    -- Game thread, after the verified native menu core has started.
    function M.start()
        local ok,enabled=pcall(function()return native.init(true)==true end)
        if not ok or not enabled then log('DISPLAY native start declined; replacement TLS/EMLB/IEWS show no model');return false end
        pcall(handAssets) -- families for the unified AAM/AGM layout before the first sortie
        local assetRequests,timer=0,nil
        timer=LoopInGameThreadAfterFrames(30,function()
            local okTick,err=pcall(function()
                if native.needs_assets(true)==true then
                    if assetRequests<5 then
                        assetRequests=assetRequests+1
                        report('mesh handoff '..handAssets()..'/3 for the display models')
                    end
                else assetRequests=0 end
                native.tick(true)
            end)
            if not okTick then report('display loop stopped: '..tostring(err));CancelDelayedAction(timer) end
        end)
        log('DISPLAY active: replacement TLS/EMLB/IEWS shown as two models in hangar and mission; internal-bay aircraft show none')
        return true
    end
    return M
end

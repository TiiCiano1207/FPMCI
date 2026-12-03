return function(defs,mounts,log)
    local byName={}
    for _,d in ipairs(defs.aircraft) do
        byName['BP_PlayerPlane_'..d.code..'_C']=d
    end
    if next(byName)==nil then return end
    -- Diagnostics only: one MAP line per loaded world (mission, restart or hangar),
    -- written when its first player-class aircraft begins play.
    local lastWorld
    local function markWorld(world,d)
        local address=world:GetAddress()
        if address==lastWorld then return end
        lastWorld=address
        local full=tostring(world:GetFullName() or '')
        log('MAP '..(full:match('([^%./ ]+)$') or 'unknown')..' first aircraft '..d.section)
    end
    RegisterBeginPlayPreHook(function(context)
        local ok,err=pcall(function()
            local actor=context
            -- UE4SS hook arguments may be wrapped, depending on the callback API.
            local got,value=pcall(function()return context:get()end)
            if got and value then actor=value end
            if not actor or not actor:IsValid() then return end
            local name=actor:GetClass():GetFullName():match('([^%. ]+)$')
            local d=byName[name]
            if not d then return end
            local world=actor:GetWorld()
            if not world or not world:IsValid() then return end
            if world.NetDriver and world.NetDriver:IsValid() then return end
            pcall(markWorld,world,d)
            if d.target[1]==d.original[1] and d.target[2]==d.original[2] and d.target[3]==d.original[3] then return end
            mounts.prepare(d,actor)
        end)
        if not ok then log('BEGIN PRE failed: '..tostring(err)) end
    end)
    log('Aircraft BeginPlay pre-hook registered')
end

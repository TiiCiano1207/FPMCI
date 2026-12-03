-- SPWeaponCustomizer 2.9: physical slots for a menu selection, decided by the native
-- module from the rack atlas (lab_layout.hpp): a selected default weapon sits in its
-- own slot, each replacement goes to the rack group that suits it best, an unused
-- slot gets its default weapon back. The answer is checked here; nil keeps the
-- standard plan (menu_plan.lua).
return function(dir,build,slotPlan,allowedByCode)
    local query=dir..'../native/slot-query.txt'
    local answer=dir..'../native/slot-plan.txt'
    return function(d,plane,first,second)
        local nativeSlot=0
        for slot in pairs(d.nativeSlots or {}) do nativeSlot=slot end
        local line=string.format('SPQ1 %s %d %d %d %d %d %d %d\n',build.id,plane,d.target[1],d.target[2],d.target[3],first,second,nativeSlot)
        os.remove(answer)
        local f=io.open(query,'wb')
        if not f then return nil end
        local wrote=f:write(line)
        if not f:close() or not wrote then os.remove(query);return nil end
        local planned=slotPlan(true)==true
        os.remove(query)
        if not planned then return nil end
        local r=io.open(answer,'rb')
        if not r then return nil end
        local text=r:read('*a');r:close();os.remove(answer)
        local id,a,b,c=text:match('^SPP1 (%S+) (%d+) (%d+) (%d+)%s*$')
        if id~=build.id then return nil end
        local t={tonumber(a),tonumber(b),tonumber(c)}
        local allowed=allowedByCode[d.code];local hasFirst,hasSecond=false,second==0
        for i=1,3 do
            if not allowed[t[i]] and d.original[i]~=t[i] then return nil end
            if t[i]==first then hasFirst=true end
            if second~=0 and t[i]==second then hasSecond=true end
        end
        if not hasFirst or not hasSecond or t[1]==t[2] or t[1]==t[3] or t[2]==t[3] then return nil end
        for slot,id in pairs(d.nativeSlots or {}) do if t[slot]~=id then return nil end end
        return t
    end
end
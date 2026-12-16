-- Clone the selected patch set; the pinned original specification stays immutable.
local original=require('source_spec')
local mode=require('config').missile_mode
assert(mode=='guidance','Unsupported missile mode')
local values=require('guidance_values')
local counts={MSL=5,QAAM=2,SAAM=3,['2AAM']=1,['4AAM']=2,['6AAM']=2,HCAA=5,HPAA=3,HVAA=2,LAAM=3,SASM=2,STORY=1,EASY=1}
for key in pairs(counts)do
 local v=values[key]
 assert(type(v)=='number' and v==v and v>=0 and v<=1,'Invalid guidance value: '..key)
end
for key in pairs(values)do assert(counts[key],'Unknown guidance value: '..tostring(key))end
local patches,seen,rows={},{},{}
for _,patch in ipairs(original.patches)do
 if patch.field=='HomingForesightAmount' then
  local row=patch.row
  local key=row=='table:C.STORY' and 'STORY' or row=='table:EASY' and 'EASY' or row:match('^BP_plwp_([a-z0-9]+)_[a-z0-9]+$')
  key=key and key:upper()
  assert(key and counts[key] and not rows[row],'Unknown or duplicate guidance profile: '..row)
  rows[row]=true
  seen[key]=(seen[key] or 0)+1
  patches[#patches+1]={row=row,field=patch.field,before=patch.before,after=values[key]}
 end
end
for key,count in pairs(counts)do assert(seen[key]==count,'Guidance profile count changed: '..key)end
assert(#patches==32,'Guidance specification changed')
return {profiles=original.profiles,tablePath=original.tablePath,patches=patches}

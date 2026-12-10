local _,ns=...
ns.Equipment={}
function ns.Equipment.New(api)
 return {Snapshot=function()
  local slots={};local names={};local complete=true
  for _,slot in ipairs({16,17,18})do
   local ok,id=pcall(api.GetInventoryItemID,'player',slot)
   if not ok or not ns.Capabilities.IsPublic(id,api) then complete=false;slots[#slots+1]=slot..':unknown'
   elseif id==nil then slots[#slots+1]=slot..':empty'
   elseif ns.Number(id) then
    local linkOK,link=pcall(api.GetInventoryItemLink,'player',slot)
    if linkOK and ns.Capabilities.IsPublic(link,api) and type(link)=='string' then slots[#slots+1]=slot..':'..(link:match('item:([^|]+)') or id);names[#names+1]=link else slots[#slots+1]=slot..':'..id;names[#names+1]='Item '..id;complete=false end
   else complete=false;slots[#slots+1]=slot..':unknown' end
  end
  -- Temporary weapon enchants (rogue poisons) at the moment of the snapshot, as
  -- 'te=16.<enchantID>,17.<enchantID>'. 0 means an enchant whose ID is not readable.
  local fn=api.GetWeaponEnchantInfo
  if type(fn)=='function' then
   local ok,hasMain,_,_,mainID,hasOff,_,_,offID=pcall(fn)
   if ok then
    local parts={}
    local function add(slot,has,id)
     if ns.Capabilities.IsPublic(has,api) and has then
      local readable=ns.Capabilities.IsPublic(id,api) and ns.Number(id) and id%1==0
      parts[#parts+1]=slot..'.'..(readable and string.format('%d',id) or '0')
     end
    end
    add(16,hasMain,mainID);add(17,hasOff,offID)
    if #parts>0 then slots[#slots+1]='te='..table.concat(parts,',')end
   end
  end
  return {id=table.concat(slots,';'),name=#names>0 and table.concat(names,' / ') or 'Unarmed / unreadable equipment',complete=complete}
 end}
end

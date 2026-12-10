-- Rogue poisons: damage goes to the hand that carried the poison at combat start.
local ns={}
for _,f in ipairs({'Namespace','Capabilities','Settings','Storage','SpellRules','WeaponAttribution','Records','Categories','Stats','Reports','Equipment','UI/ViewModel'})do assert(loadfile('TitanApproxDPS/'..f..'.lua'))('x',ns)end
local api={C_Item={GetItemInfoInstant=function(id)return id,'','','INVTYPE_WEAPON',nil,2 end}}
local INSTANT,DEADLY,MIND=8680,2818,{instant=323,deadly=7,mind=35,unknownA=9001,unknownB=9002}
local function groups(te,spellID,class,origin,gear)
 local db=ns.Storage.Open({},'p');db:Character().class=class or 'ROGUE'
 local profile=(gear or '16:10:0;17:11:0;18:empty')..(te and (';te='..te) or '')
 db:UpsertContribution({receiptID='1',profile=profile,mode='pve',damage=50,seconds=10,spells={{spellID=spellID,origin=origin or 'player',damage={value=50}}}})
 local out={};local total=0
 for _,g in ipairs(ns.Reports.Build(db,'all',api).groups)do out[#out+1]=g;total=total+g.damage end
 assert(#out==1 and total==50 and db:Character().totalDamage==50,'poison changed totals')
 return out[1]
end
local function target(g)return g.slot or (g.category=='dual_wield' and 'pair') or g.category end

-- Known poison on one hand.
assert(target(groups('16.'..MIND.instant,INSTANT))==16,'instant on main hand')
assert(target(groups('17.'..MIND.instant,INSTANT))==17,'instant on off hand')
-- Different poisons: each damage spell finds its own hand.
assert(target(groups('16.'..MIND.instant..',17.'..MIND.deadly,INSTANT))==16)
assert(target(groups('16.'..MIND.instant..',17.'..MIND.deadly,DEADLY))==17)
assert(target(groups('16.'..MIND.mind..',17.'..MIND.instant,INSTANT))==17,'mind-numbing hand ruled out')
-- Same poison on both hands: the pair.
local both=groups('16.'..MIND.instant..',17.'..MIND.instant,INSTANT);assert(target(both)=='pair' and both.profile=='pair:16:10:0:17:11:0')
-- Unknown enchant IDs: one enchanted hand is the only source; same unknown ID on both is the pair.
assert(target(groups('16.'..MIND.unknownA,INSTANT))==16,'only enchanted hand')
assert(target(groups('16.0',INSTANT))==16,'unreadable ID on the only enchanted hand')
assert(target(groups('16.'..MIND.unknownA..',17.'..MIND.unknownA,INSTANT))=='pair')
-- Not provable: stays with the spells.
assert(target(groups('16.'..MIND.unknownA..',17.'..MIND.unknownB,INSTANT))=='unclassified','two different unknown enchants')
assert(target(groups('16.0,17.0',INSTANT))=='unclassified','two unreadable enchants')
assert(target(groups('16.'..MIND.mind,INSTANT))=='unclassified','known non-matching poison')
assert(target(groups('16.'..MIND.deadly,INSTANT))=='unclassified','known different damage poison')
assert(target(groups(nil,INSTANT))=='unclassified','older fights without enchant evidence')
assert(target(groups('16.'..MIND.instant,INSTANT,'ROGUE','unknown'))=='unclassified','player origin required')
assert(target(groups('16.'..MIND.instant,INSTANT,'WARRIOR'))=='unclassified','rogue only')
assert(target(groups('16.'..MIND.instant,INSTANT,nil,nil,'16:empty;17:11:0;18:empty'))=='unclassified','enchant on an empty slot ignored')
-- Simulator IDs count as the same family.
assert(target(groups('16.'..MIND.instant,8679))==16 and target(groups('17.'..MIND.deadly,2823))==17)
-- Poison damage is ability damage, not an auto attack, and the enchant segment never becomes a slot.
local g=groups('16.'..MIND.instant,INSTANT);assert(g.abilityDamage==50 and g.autoDamage==0)
local slots=ns.WeaponAttribution.Slots('16:10:0;17:11:0;18:20:0;te=16.323,17.7','',api)
assert(slots[16].variant=='10:0' and slots[17].variant=='11:0' and slots[18].variant=='20:0' and slots[16].tempEnchant==323 and slots[17].tempEnchant==7)
print('PASS rogue poisons: per-hand and pair attribution from combat-start enchants, unproven damage unassigned')

-- Equipment snapshot records temporary enchants.
local function snap(info)
 local a={GetInventoryItemID=function(_,s)if s==16 then return 10 elseif s==17 then return 11 end end,
  GetInventoryItemLink=function(_,s)if s==16 then return '|cff1eff00|Hitem:10:0|h[A]|h|r' elseif s==17 then return '|cff1eff00|Hitem:11:0|h[B]|h|r' end end,
  GetWeaponEnchantInfo=info}
 return ns.Equipment.New(a).Snapshot().id
end
assert(snap(function()return true,1000,10,323,true,1000,10,35 end)=='16:10:0;17:11:0;18:empty;te=16.323,17.35')
assert(snap(function()return false,nil,nil,nil,true,1000,10,nil end)=='16:10:0;17:11:0;18:empty;te=17.0','unreadable ID kept as 0')
assert(snap(function()return false,nil,nil,nil,false end)=='16:10:0;17:11:0;18:empty','no enchants, no segment')
assert(snap(nil)=='16:10:0;17:11:0;18:empty' and snap(function()error('x')end)=='16:10:0;17:11:0;18:empty','API missing or failing')
print('PASS equipment snapshot records poison enchant IDs per hand')

-- Data tab shows the raw evidence.
local db=ns.Storage.Open({},'p');local c=db:Character()
assert(ns.ViewModel.LatestEnchants(c):find('No fight',1,true))
db:UpsertContribution({receiptID='1',profile='16:10:0;17:11:0;18:empty;te=16.323,17.9001',mode='pve',damage=1,seconds=1,spells={}})
local text=ns.ViewModel.LatestEnchants(c)
assert(text=='Main hand ID 323 (Instant Poison), Off hand ID 9001 (not a known poison)',text)
db:UpsertContribution({receiptID='2',profile='16:10:0;17:11:0;18:empty',mode='pve',damage=1,seconds=1,spells={}})
assert(ns.ViewModel.LatestEnchants(c):find('None on either hand',1,true))
print('PASS Data tab lists the enchant IDs of the latest fight')

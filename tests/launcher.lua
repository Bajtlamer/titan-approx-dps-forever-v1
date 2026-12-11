-- Launcher summary: equipped weapons only, and Titan Panel is optional.
local ns={}
for _,f in ipairs({'Namespace','Capabilities','Settings','Style','Storage','SpellRules','WeaponAttribution','Records','Categories','Stats','Reports','Equipment','Summary','Titan','Minimap'})do assert(loadfile('TitanApproxDPS/'..f..'.lua'))('x',ns)end
C_Spell={IsRangedAutoAttackSpell=function(id)return id==75 end}
local BOW='|cff1eff00|Hitem:20:0|h[Green Bow]|h|r'
local OLD_BOW='|cff1eff00|Hitem:21:0|h[Old Bow]|h|r'
local AXE='|cffffffff|Hitem:30:0|h[Plain Axe]|h|r'
local worn={[16]={30,AXE},[18]={20,BOW}}
GetInventoryItemID=function(_,slot)return worn[slot] and worn[slot][1] end
GetInventoryItemLink=function(_,slot)return worn[slot] and worn[slot][2] end

local db=ns.Storage.Open({},'p');ns.store=db;local c=db:Character();c.class='HUNTER'
local CURRENT='16:30:0;17:empty;18:20:0';local OLD='16:30:0;17:empty;18:21:0'
c.profiles[CURRENT]=AXE..' / '..BOW;c.profiles[OLD]=AXE..' / '..OLD_BOW
-- Current bow: Auto Shot plus an unassigned spell and pet damage in the same fight.
db:UpsertContribution({receiptID='a',profile=CURRENT,mode='pve',damage=600,seconds=20,spells={
 {spellID=75,origin='player',damage={value=300}},{spellID=999,origin='player',damage={value=200}},{spellID=998,origin='summon',damage={value=100}}}})
db:UpsertContribution({receiptID='b',profile=OLD,mode='pve',damage=400,seconds=20,spells={{spellID=75,origin='player',damage={value=400}}}})
db.saved.settings.mode='all'

local full=ns.Reports.Build(db,'all');assert(#full.groups==4,'window keeps every group, got '..#full.groups)
local groups=ns.Summary.WornGroups('all')
assert(#groups==2,'only the two equipped weapons, got '..#groups)
assert(groups[1].slot==16 and groups[1].empty and groups[1].name=='Main hand: '..AXE,'equipped weapon without fights is listed as a placeholder')
assert(groups[2].profile=='slot:18:20:0' and groups[2].damage==300 and not groups[2].empty,'equipped bow carries its report')
for _,g in ipairs(groups)do assert(g.slot,'non-weapon category leaked: '..tostring(g.name))end

-- Tooltip text: equipped weapons only.
local lines={};local tip={rules={},ruleCount=0}
function tip:AddLine(s)lines[#lines+1]=s end
function tip:AddDoubleLine(a,b)lines[#lines+1]=a..' '..b end
ns.Summary.Render(tip);local text=table.concat(lines,'\n')
assert(text:find('Green Bow',1,true) and text:find('Plain Axe',1,true),'equipped weapons shown')
assert(not text:find('Old Bow',1,true),'unequipped weapon must not appear')
assert(not text:find('Your spells',1,true) and not text:find('Your pet',1,true),'categories stay in the detailed window')
assert(text:find('No recorded fights with this weapon',1,true),'placeholder hint')

-- Hiding a weapon filters the detailed reports, never the equipped summary.
ns.Reports.SetHidden(db,'slot:18:20:0',true)
assert(#ns.Summary.WornGroups('all')==2 and not ns.Summary.WornGroups('all')[2].empty,'hidden equipped weapon still listed')
ns.Reports.SetHidden(db,'slot:18:20:0',false)

-- Shields and other non-weapons in the off hand are skipped.
C_Item={GetItemInfoInstant=function(id)if id==40 then return id,nil,nil,'INVTYPE_SHIELD',nil,4 end;return id,nil,nil,'INVTYPE_WEAPON',nil,2 end}
worn[17]={40,'|cffffffff|Hitem:40:0|h[Buckler]|h|r'}
assert(#ns.Summary.WornGroups('all')==2,'shield is not a weapon')
worn={};C_Item=nil
assert(#ns.Summary.WornGroups('all')==0,'nothing equipped, nothing listed')
print('PASS launcher summary lists only equipped weapons, with placeholders and no categories')

-- Right-click menu: equipped weapons only, link to the detailed window.
worn={[16]={30,AXE},[18]={20,BOW}}
local buttons={};local node={}
function node:CreateTitle()return self end
function node:CreateButton(label)buttons[#buttons+1]=label;return self end
function node:CreateRadio()return self end
function node:CreateCheckbox(label)buttons[#buttons+1]=label;return self end
MenuUtil={CreateContextMenu=function(_,f)f(nil,node)end};ns.recorder={paused=false}
local function menuHas(label)for _,b in ipairs(buttons)do if b==label then return true end end end
local function menuIndex(label)for i,b in ipairs(buttons)do if b==label then return i end end end
ns.Titan.present=false;ns.Summary.Menu({})
local first,last=menuIndex('Equipped weapon results'),menuIndex('Spells, pet and other damage: detailed reports')
assert(first and last,'equipped results and window link')
for i=first+1,last-1 do assert(buttons[i]~=('Ranged: '..OLD_BOW) and not buttons[i]:find('Your ',1,true),'menu weapon list leaked '..buttons[i])end
assert(not menuHas('Show minimap launcher'),'no minimap toggle without Titan')
print('PASS right-click menu lists equipped weapons only')

-- Titan detection and launcher availability.
local frames={}
local function object()return setmetatable({},{__index=function(_,k)
 if k=='SetShown'then return function(s,v)s.shown=v end end
 if k=='GetWidth' or k=='GetHeight'then return function()return 140 end end
 if k=='CreateTexture' or k=='CreateMaskTexture'then return function()return object()end end
 return function()end end})end
CreateFrame=function()local f=object();frames[#frames+1]=f;return f end;Minimap=object();UIParent=object()
local created
local ldb={NewDataObject=function(_,name,obj)created=name;return obj end}
local api={LibStub={GetLibrary=function(_,lib)if lib=='LibDataBroker-1.1'then return ldb end end},C_AddOns={IsAddOnLoaded=function(name)return name=='Titan'end}}
ns.store.saved.settings.minimap=false
-- Without Titan: no plugin, minimap button forced visible and not toggleable.
ns.Titan.Initialize({});assert(ns.Titan.present==false and ns.Titan.broker==nil)
ns.Minimap.Initialize();assert(ns.Minimap.button.shown==true,'minimap launcher must stay visible without Titan')
assert(ns.Minimap.Toggle()==false and ns.Minimap.button.shown==true and ns.store.saved.settings.minimap==false,'toggle refused without Titan')
-- LibDataBroker from another display without Titan still leaves the minimap button visible.
ns.Titan.broker=nil;ns.Titan.Initialize({LibStub=api.LibStub});assert(created=='TitanApproxDPS' and ns.Titan.present==false)
-- With Titan: plugin registered, minimap follows the setting.
ns.Titan.broker=nil;created=nil;ns.Titan.Initialize(api)
assert(ns.Titan.present==true and created=='TitanApproxDPS','Titan plugin registered')
assert(ns.Titan.broker.text:find('lifetime',1,true),'plugin text shows lifetime')
ns.Minimap.Apply();assert(ns.Minimap.button.shown==false,'minimap hidden by setting when Titan is present')
assert(ns.Minimap.Toggle()==true and ns.Minimap.button.shown==true and ns.store.saved.settings.minimap==true)
buttons={};ns.Summary.Menu({});assert(menuHas('Show minimap launcher'),'minimap toggle offered with Titan')
-- Older clients expose the global IsAddOnLoaded instead of C_AddOns.
assert(ns.Titan.Detect({IsAddOnLoaded=function(n)return n=='Titan'end})==true and ns.Titan.Detect({})==false)
print('PASS Titan Panel optional: autodetected plugin, minimap launcher always available without it')

-- Dual wield: the pair group carries the swings; neither hand is credited alone.
local DAGGER='|cff1eff00|Hitem:31:0|h[Cross Dagger]|h|r'
C_Item={GetItemInfoInstant=function(id)return id,nil,nil,'INVTYPE_WEAPON',nil,2 end}
worn={[16]={30,AXE},[17]={31,DAGGER},[18]={20,BOW}}
local rogue=ns.Storage.Open({},'r');ns.store=rogue;local rc=rogue:Character();rc.class='ROGUE'
local DW='16:30:0;17:31:0;18:20:0';rc.profiles[DW]=AXE..' / '..DAGGER..' / '..BOW
rogue:UpsertContribution({receiptID='dw',profile=DW,mode='pve',damage=500,seconds=20,spells={
 {spellID=6603,origin='player',damage={value=300}},{spellID=11294,origin='player',damage={value=200}}}})
rogue.saved.settings.mode='all'
local dw=ns.Summary.WornGroups('all')
assert(#dw==4 and dw[3].profile=='pair:16:30:0:17:31:0' and dw[3].damage==300 and dw[3].autoDamage==300,'pair group after the off hand')
assert(dw[1].slot==16 and dw[1].autoDamage==0 and dw[1].abilityDamage==200,'main hand keeps only its abilities')
assert(dw[2].slot==17 and dw[2].empty,'off hand is never credited on its own')
lines={};ns.Summary.Render(tip);text=table.concat(lines,'\n')
assert(text:find('Both hands: '..AXE..' + '..DAGGER,1,true),'pair heading shown')
assert(text:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):find('Weapon pair lifetime 300',1,true) and not text:find('Lifetime damage in this category',1,true),'pair lifetime label')
assert(text:find('see Both hands below',1,true) and text:find('listed under Both hands',1,true),'hand rows point to the pair')
rogue:Character().records=nil;rogue:Character().recordsBackfilled=1;rogue:BackfillRecords()
assert(rogue:Character().records.weapons['pair:16:30:0:17:31:0'].fightDamage.value==300 and rogue:Character().recordsBackfilled==2,'records backfilled for the pair')
C_Item=nil
print('PASS dual wield: swings shown for the weapon pair, no split invented, records backfilled')

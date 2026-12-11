local _,ns=...
-- Launcher summary shared by the Titan Panel plugin and the minimap button:
-- hover tooltip and right-click menu list only the weapons equipped right now.
-- Spells, pet and other damage categories stay in the detailed reports window.
local T={};ns.Summary=T
local S=ns.Style
local colors=S.colors
local function number(v)return ns.DamageNumber(v)end
local function colored(value,color)return S.Color(value,color)end
local function metric(value,color)
 return colored(value,value=='Unavailable' and colors.unavailable or color)
end
local function pair(left,leftColor,right,rightColor)
 return metric(left,leftColor)..colored(' / ',colors.separator)..metric(right,rightColor)
end
local spellName=ns.SpellName
local function scopeName(mode)return ({all='All fights',pve='PvE',pvp='PvP',mixed='Mixed PvE/PvP',unknown='Combat type not verified'})[mode] or mode end
local function separator(tip)
 tip:AddLine(' ');S.Style(tip,'hint')
 local name=tip.GetName and tip:GetName();local line=name and _G[name..'TextLeft'..tip:NumLines()]
 if line then
  local rule=tip.rules[tip.ruleCount+1]
  if not rule then rule=tip:CreateTexture(nil,'ARTWORK');rule:SetColorTexture(.55,.55,.55,.7);rule:SetHeight(1);tip.rules[#tip.rules+1]=rule end
  tip.ruleCount=tip.ruleCount+1;rule:ClearAllPoints();rule:SetPoint('LEFT',line,'LEFT',0,-4);rule:SetPoint('RIGHT',tip,'RIGHT',-12,0);rule:Show()
 end
end
-- Row helpers: each line gets a color per value type and one of three text levels.
local function title(tip,text)
 local r,g,b=S.rgb(colors.title);tip:AddLine(text,r,g,b);S.Style(tip,'title')
end
local function hint(tip,text)
 local r,g,b=S.rgb(colors.hint);tip:AddLine(text,r,g,b,true);S.Style(tip,'hint')
end
local function row(tip,label,value,level,labelColor)
 local r,g,b=S.rgb(labelColor or colors.label)
 tip:AddDoubleLine(label,value,r,g,b,1,1,1);S.Style(tip,'body',level or 'body')
end
local MAX_SPELLS=3
local SLOT_LABELS={[16]='Main hand',[17]='Off hand',[18]='Ranged'}
-- Weapons equipped right now, as report profile ids. Shields, held items and
-- unreadable slots are not weapons and are left out.
function T.Worn(api)
 api=api or _G
 local snapshot=ns.Equipment.New(api).Snapshot()
 local slots=ns.WeaponAttribution.Slots(snapshot.id,snapshot.name,api)
 local out={}
 for _,slot in ipairs({16,17,18})do local s=slots[slot]
  if s and s.id and not s.nonweapon then out[#out+1]={profile='slot:'..slot..':'..s.variant,slot=slot,name=SLOT_LABELS[slot]..': '..s.name}end
  -- Dual wield: auto-attack swings are recorded for the pair (see WeaponAttribution).
  local main,off=slots[16],slots[17]
  if slot==17 and main and main.id and not main.nonweapon and off and off.id and off.weapon==true then
   out[#out+1]={profile='pair:16:'..main.variant..':17:'..off.variant,pair=true,category='dual_wield',name='Both hands: '..main.name..' + '..off.name}
  end
 end
 return out
end
-- Report groups for the equipped weapons, in slot order. Hidden flags only filter
-- the detailed reports, so an equipped weapon is always listed here. A weapon
-- without fights in the current scope gets an empty placeholder group.
function T.WornGroups(mode,api)
 local report=ns.Reports.Build(ns.store,mode,api,true)
 local byProfile={};for _,g in ipairs(report.groups)do byProfile[g.profile]=g end
 local out={}
 for _,w in ipairs(T.Worn(api))do
  out[#out+1]=byProfile[w.profile] or {profile=w.profile,name=w.name,slot=w.slot,pair=w.pair,kind=ns.Categories.Of(w),empty=true,damage=0,lifetimeDamage=0,autoDamage=0,abilityDamage=0,unattributed=0,spells={}}
 end
 return out,report
end
function T.Render(tip)
 local c=ns.store:Character();if not c then return end
 local mode=ns.store.saved.settings.mode;local groups,report=T.WornGroups(mode)
 title(tip,'Titan Approx DPS '..ns.version)
 row(tip,'Character lifetime',metric(number(report.characterDamage),colors.lifetime),'primary',colors.title)
 local best=c.records and c.records.character and c.records.character.fightDamage
 if best then row(tip,'Best fight (protected)',metric(number(best.value),colors.record))end
 hint(tip,'Scope: '..scopeName(mode)..' | Equipped weapons only')
 if report.preservedDamage>0 then hint(tip,'Includes '..number(report.preservedDamage)..' protected damage from earlier history.')end
 local pairShown=false;for _,g in ipairs(groups)do if g.profile:find('^pair:')then pairShown=true end end
 for _,g in ipairs(groups)do
  separator(tip)
  local kind=g.kind or 'other'
  local rr,rg,rb=1,1,1
  tip:AddDoubleLine(g.name,colored(ns.Categories and ns.Categories.Label(kind) or kind,colors.kind[kind] or colors.kind.other),rr,rg,rb,1,1,1);S.Style(tip,'title','hint')
  local isPair=g.profile:find('^pair:')~=nil
  if g.empty then hint(tip,(g.slot==17 and pairShown) and 'Dual-wield swings cannot be split by hand: see Both hands below.' or isPair and 'No recorded dual-wield swings with this pair in this scope yet.' or 'No recorded fights with this weapon in this scope yet.')else
  local st=g.stats and g.stats.period
  if st and st.n>0 then
   local value=metric(string.format('%.1f',st.typical),colors.dps)
   row(tip,'Typical DPS',value,'primary',colors.title)
   local spread=st.spread and (' | +/-'..string.format('%.0f%%',st.spread*100)) or ''
   hint(tip,st.n..(st.n==1 and ' fight, confidence ' or ' fights, confidence ')..colored(st.confidence,colors.confidence[st.confidence] or colors.unavailable)..spread)
   if st.recentMedian then row(tip,'Recent DPS (last '..st.recentCount..')',metric(string.format('%.1f',st.recentMedian),colors.dps))end
   local life=g.stats.lifetime
   if life.n~=st.n and life.typical then row(tip,'Typical DPS, all periods ('..life.n..' fights)',metric(string.format('%.1f',life.typical),colors.dps))end
  else
   row(tip,'Typical DPS',metric('Unavailable',colors.dps),'primary',colors.title)
   hint(tip,'Needs fights of at least 10 seconds.')
  end
  if g.records and (g.records.fightDamage or g.records.fightDPS) then
   local bestFight=g.records.fightDamage and number(g.records.fightDamage.value) or 'Unavailable'
   local bestDps=g.records.fightDPS and string.format('%.1f',g.records.fightDPS.value) or 'Unavailable'
   row(tip,'Best fight / Best DPS (protected)',pair(bestFight,colors.record,bestDps,colors.record))
  end
  row(tip,isPair and 'Weapon pair lifetime' or g.slot and 'Weapon lifetime' or 'Lifetime damage in this category',metric(number(g.lifetimeDamage),colors.lifetime))
  if g.lifetimeDamage~=g.damage then row(tip,'Report period damage',metric(number(g.damage),colors.damage))end
  row(tip,'Auto-attacks / abilities',pair(number(g.autoDamage),colors.damage,number(g.abilityDamage),colors.ability))
  if g.slot==16 and pairShown and g.autoDamage==0 then hint(tip,'Dual-wield swings are listed under Both hands.')end
  for i,spell in ipairs(g.spells)do
   if i>MAX_SPELLS then break end
   local share=spell.percent and string.format('%.1f%%',spell.percent) or 'Unavailable'
   row(tip,spellName(spell.spellID),pair(number(spell.damage),colors.damage,share,colors.percent))
  end
  if #g.spells>MAX_SPELLS then hint(tip,'+'..(#g.spells-MAX_SPELLS)..' more spells: right click > Equipped weapon results lists all of them.')end
  if #g.spells==0 then hint(tip,'No readable spell breakdown for this damage')end
  if g.unattributed>0 then row(tip,'Damage without spell details',metric(number(g.unattributed),colors.damage))end
  if g.overlap then local wr,wg,wb=S.rgb(colors.warning);tip:AddLine('Native spell breakdown is inconsistent; totals kept without weapon assignment.',wr,wg,wb,true);S.Style(tip,'hint')end
  end
 end
 if #groups==0 then hint(tip,'No readable equipped weapon.')end
 separator(tip)
 hint(tip,'Percentages use the damage total of each weapon. Typical DPS counts fights of 10 seconds or more.')
 hint(tip,'Left click: detailed reports with spells, pet and other damage. Right click: settings and filters.')
end
function T.Show(owner)
 if not ns.store then return end
 if not T.tooltip then
  T.tooltip=CreateFrame('GameTooltip','TitanApproxDPSSummary',UIParent,'GameTooltipTemplate');T.tooltip.rules={};T.tooltip.ruleCount=0
 end
 local tip=T.tooltip;T.owner=owner
 for _,r in ipairs(tip.rules)do r:Hide()end;tip.ruleCount=0
 tip:SetOwner(owner or UIParent,'ANCHOR_NONE');tip:ClearAllPoints()
 local bottom=owner and owner.GetBottom and owner:GetBottom();local height=UIParent:GetHeight()
 if type(bottom)=='number' and bottom<height/2 then tip:SetPoint('BOTTOMLEFT',owner,'TOPLEFT',0,4)else tip:SetPoint('TOPLEFT',owner or UIParent,'BOTTOMLEFT',0,-4)end
 tip:ClearLines();T.Render(tip);tip:Show()
end
function T.Hide()T.owner=nil;if T.tooltip then T.tooltip:Hide()end end
function T.Refresh()
 if not ns.store then return end
 if ns.Titan and ns.Titan.Refresh then ns.Titan.Refresh()end
 if T.owner then T.Show(T.owner)end
end
function T.Menu(owner)
 T.Hide()
 if not MenuUtil or not MenuUtil.CreateContextMenu then ns.Window.Show('Data');return end
 MenuUtil.CreateContextMenu(owner or UIParent,function(_,root)
  root:CreateTitle('Titan Approx DPS '..ns.version)
  root:CreateTitle('Character lifetime: '..number(ns.store:Character().totalDamage))
  local others={};for key,other in pairs(ns.store.saved.characters)do if key~=ns.store.id then others[#others+1]=other end end
  if #others>0 then local characters=root:CreateButton('Other character lifetime totals');for _,other in ipairs(others)do characters:CreateTitle((other.name or 'Recorded character')..': '..number(other.totalDamage))end end
  local results=root:CreateButton('Equipped weapon results');if results.SetScrollMode then results:SetScrollMode(350)end
  local worn=T.WornGroups(ns.store.saved.settings.mode)
  for _,g in ipairs(worn)do
   local group=g;local entry=results:CreateButton(group.name);if entry.SetScrollMode then entry:SetScrollMode(350)end
   if group.empty then entry:CreateTitle('No recorded fights with this weapon in this scope yet.')end
   if group.lifetimeDamage~=group.damage then entry:CreateTitle('Weapon lifetime (all report periods): '..number(group.lifetimeDamage))end
   if not group.empty then entry:CreateTitle('Report damage: '..number(group.damage))end
   for _,s in ipairs(group.spells)do entry:CreateTitle(spellName(s.spellID)..': '..number(s.damage)..' ('..(s.percent and string.format('%.1f%%',s.percent) or 'Unavailable')..')')end
  end
  if #worn==0 then results:CreateTitle('No readable equipped weapon.')end
  results:CreateButton('Spells, pet and other damage: detailed reports',function()ns.Window.Show('Overview')end)
  local rules=root:CreateButton('Ability rules');if rules.SetScrollMode then rules:SetScrollMode(350)end
  local class=ns.store:Character().class;local list=ns.SpellRules.List(class)
  rules:CreateTitle('Recorded class: '..(class or 'Not verified'))
  rules:CreateTitle('Weapon totals include associated abilities.')
  rules:CreateTitle('Unlisted spell IDs stay unresolved.')
  rules:CreateTitle('Dual-wield swings require hand evidence.')
  for _,rule in ipairs(list)do
   local entry=rules:CreateButton(rule.name..': '..ns.SpellRules.TargetLabel(rule)..' ('..#rule.ids..' IDs)')
   if entry.SetScrollMode then entry:SetScrollMode(350)end
   entry:CreateTitle('Supported spell IDs: '..table.concat(rule.ids,', '))
   entry:CreateTitle('Requires a verified player-origin record.')
  end
  if #list==0 then rules:CreateTitle('No class-specific ability rules for this class.')end
  if class=='ROGUE' then rules:CreateTitle('Instant and Deadly Poison: hand carrying the poison at combat start.')end
  local filters=root:CreateButton('Report scope')
  for _,value in ipairs({'all','pve','pvp','mixed','unknown'})do local mode=value
   filters:CreateRadio(scopeName(mode),function()return ns.store.saved.settings.mode==mode end,function()ns.store.saved.settings.mode=mode;T.Refresh()end)
  end
  local visibility=root:CreateButton('Weapons in detailed reports');if visibility.SetScrollMode then visibility:SetScrollMode(350)end
  visibility:CreateTitle('Hiding preserves weapon and character lifetime data.')
  visibility:CreateTitle('Equipped weapons always stay in this summary.')
  local c=ns.store:Character();local keys={};local labels={};for _,g in ipairs(ns.Reports.Build(ns.store,'all',nil,true).groups)do keys[#keys+1]=g.profile;labels[g.profile]=g.name end;table.sort(keys)
  for _,key in ipairs(keys)do local profile=key
   visibility:CreateCheckbox(labels[profile],function()return not(c.reportHidden and c.reportHidden[profile])end,function()ns.Reports.SetHidden(ns.store,profile,not(c.reportHidden and c.reportHidden[profile]));T.Refresh()end)
  end
  visibility:CreateButton('Show all weapons',function()for key in pairs(c.reportHidden or {})do ns.Reports.SetHidden(ns.store,key,false)end;T.Refresh()end)
  local reset=root:CreateButton('Start fresh weapon reports')
  reset:CreateTitle('Reset current weapon/spell reports only.')
  reset:CreateTitle('Character and weapon lifetime records are kept.')
  reset:CreateButton('Confirm fresh reports',function()if ns.ResetWeaponReports then ns.ResetWeaponReports()end end)
  if ns.Minimap.Shown and ns.Minimap.Shown()then root:CreateButton('Reset minimap position',function()ns.Minimap.ResetPosition()end)end
  local fights=root:CreateButton('Recent test fights');if fights.SetScrollMode then fights:SetScrollMode(350)end
  local fightCount=0
  for i=#c.history,math.max(1,#c.history-19),-1 do local receipt=c.receipts[c.history[i]]
   if receipt and (receipt.reportGeneration or 0)==(c.reportGeneration or 0)then
    fightCount=fightCount+1;local r=receipt;local context=r.context or {};local entry=fights:CreateButton((context.targetName or 'Target not recorded')..' - '..number(r.damage)..' damage');if entry.SetScrollMode then entry:SetScrollMode(350)end
    entry:CreateTitle('Native session: '..tostring(r.nativeSessionID or 'Not recorded'))
    entry:CreateTitle('Source: local player only; party totals excluded')
    entry:CreateTitle('Target at combat start: '..(context.targetName or 'Not recorded'))
    entry:CreateTitle('Target changes: '..tostring(context.targetChanges or 'Not recorded'))
    entry:CreateTitle('Grouped: '..(context.grouped==true and 'Yes' or context.grouped==false and 'No' or 'Not recorded'))
    for _,spell in ipairs(r.spells)do entry:CreateTitle(spellName(spell.spellID)..' [spell '..spell.spellID..']: '..number(spell.damage.value)..' ('..(spell.origin or 'source not recorded')..')')end
   end
  end
  if fightCount==0 then fights:CreateTitle('No completed fights in this report period.')end
  root:CreateCheckbox('Record completed fights' ,function()return not ns.recorder.paused end,function()ns.recorder:Pause(not ns.recorder.paused);if not ns.recorder.paused and ns.Rebaseline then ns.Rebaseline()end end)
  -- Without Titan Panel the minimap button is the only launcher, so it cannot be hidden.
  if ns.Titan and ns.Titan.present then root:CreateCheckbox('Show minimap launcher',function()return ns.store.saved.settings.minimap end,function()ns.Minimap.Toggle()end)end
  root:CreateButton('Export statistics',function()ns.TransferView.Show(false)end)
  root:CreateButton('Import statistics',function()ns.TransferView.Show(true)end)
  root:CreateButton('Detailed reports',function()ns.Window.Show('Overview')end)
  root:CreateButton('Diagnostics',function()ns.Window.Show('Data')end)
 end)
end

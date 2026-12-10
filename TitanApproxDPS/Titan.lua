local _,ns=...
-- Optional Titan Panel integration. The addon runs on its own with the minimap
-- launcher; when Titan Panel is loaded, the same summary tooltip and menu are
-- registered as a Titan plugin through the LibDataBroker library Titan ships.
local T={};ns.Titan=T
local function loaded(api,name)
 local fn=api.C_AddOns and api.C_AddOns.IsAddOnLoaded or api.IsAddOnLoaded
 if type(fn)~='function' then return false end
 local ok,value=pcall(fn,name);return ok and value and true or false
end
function T.Detect(api)
 api=api or _G
 return loaded(api,'Titan') or type(api.TitanUtils_GetPlugin)=='function'
end
function T.Initialize(api)
 api=api or _G
 T.present=false
 local stub=api.LibStub;local ldb=stub and stub.GetLibrary and stub:GetLibrary('LibDataBroker-1.1',true)
 -- Any LibDataBroker display can show the plugin; only Titan Panel counts as a launcher
 -- that replaces the minimap button.
 if ldb then
  local S=ns.Summary
  T.broker=T.broker or ldb:NewDataObject('TitanApproxDPS',{type='data source',label='Approx DPS',text='Lifetime',icon='Interface\\AddOns\\TitanApproxDPS\\Artwork\\AddonIcon',
   OnEnter=S.Show,OnLeave=S.Hide,OnClick=function(owner,button)if button=='RightButton'then S.Menu(owner)else S.Hide();ns.Window.Toggle()end end})
  T.present=T.broker~=nil and T.Detect(api)
 end
 T.Refresh()
end
function T.Refresh()
 if not T.broker or not ns.store then return end
 local c=ns.store:Character();if c then T.broker.text=ns.DamageNumber(c.totalDamage)..' lifetime'end
end

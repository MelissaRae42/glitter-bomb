local _,G=...
-- Only cast single-target ranks. Group prayers also satisfy the reminder.
local buffs={
 {key="prFort",name="Power Word: Fortitude",icon="Spell_Holy_WordFortitude",
  ranks={10938,10937,2791,1245,1244,1243},also={21562,21564,"Prayer of Fortitude"}},
 {key="prFire",name="Inner Fire",icon="Spell_Holy_InnerFire",
  ranks={10952,10951,1006,602,7128,588}},
 {key="prSpirit",name="Divine Spirit",icon="Spell_Holy_DivineSpirit",
  ranks={27841,14819,14818,14752},also={27681,"Prayer of Spirit"}},
 {key="prShadow",name="Shadow Protection",icon="Spell_Shadow_AntiShadow",
  ranks={10958,10957,976},also={27683,"Prayer of Shadow Protection"}},
}
local lookup={}
for _,b in ipairs(buffs) do
 lookup[b.name]=b
 for _,id in ipairs(b.ranks) do lookup[id]=b end
 for _,id in ipairs(b.also or {}) do lookup[id]=b end
end
local function learn()
 local known=IsPlayerSpell or IsSpellKnown or (C_SpellBook and C_SpellBook.IsSpellInSpellBook)
 for _,b in ipairs(buffs) do
  b.spells={}
  if known then
   for _,id in ipairs(b.ranks) do
    local ok,has=pcall(known,id)
    if ok and has then b.spells[1]=id break end
   end
  end
 end
end
local function scan()
 local found={}
 for i=1,40 do
  local name,id,icon,n,expiry
  if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
   local a=C_UnitAuras.GetBuffDataByIndex("player",i)
   if not a then break end
   name,id,icon,n,expiry=a.name,a.spellId,a.icon,a.applications,a.expirationTime
  elseif UnitBuff then
   local title,art,count,_,_,ends,_,_,_,spell=UnitBuff("player",i)
   if not title then break end
   name,id,icon,n,expiry=title,spell,art,count,ends
  else return nil end
  local b=lookup[id] or lookup[name]
  if b then
   local ends=expiry and expiry>0 and expiry or nil
   if not ends or ends>GetTime() then
    found[b]={name=name or b.name,icon=icon,charges=n and n>0 and n or nil,ends=ends}
   end
  end
 end
 return found
end
function G.attachPriest(d,tab)
 for _,b in ipairs(buffs) do b.display=tab(b.key,"center",b.name,b.icon) end
 local low
 local function update()
  local ok,found=pcall(scan)
  if not ok then found=nil end
  local combat=InCombatLockdown()
  local ready=not combat and d.alerts and not UnitIsDeadOrGhost("player")
  for _,b in ipairs(buffs) do
   local a=found and found[b]
   local left=a and a.ends and math.ceil(a.ends-GetTime())
   local text=not found and "--" or b.spells[1] and "Missing" or "Unlearned"
   local lines={b.name}
   if a then
    text=left and ("%d:%02d"):format(math.floor(left/60),left%60) or "Active"
    lines={a.name,"Remaining   "..text}
    if b.key=="prFire" and a.charges then
     text=a.charges.." • "..text
     lines[3]="Charges   "..a.charges
    end
   end
   b.display(text,lines,a and a.icon)
   if not combat then
    G.buffChoice(b.key,"Cast "..b.name,b.icon,b.spells,ready and d[b.key.."Alert"] and found and not a,d)
   end
   if not left or left>30 then b.warned=nil
   elseif ready and d.prSoon and d[b.key.."Alert"] and b.warned~=a.ends then
    b.warned=a.ends
    G.alert(b.key.."Soon",a.name.." has "..left.." seconds left.")
   end
   if b.key=="prFire" then
    local n=a and a.charges
    if not n or n>d.prLimit then low=false
    elseif ready and d.prLow and not low then
     low=true
     G.alert("prLow","Your halo needs a polish! Inner Fire charges left: "..n)
    end
   end
  end
 end
 learn()
 local events=CreateFrame("Frame")
 for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","SPELLS_CHANGED","UNIT_AURA","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST"}) do
  events:RegisterEvent(event)
 end
 events:SetScript("OnEvent",function(_,event,unit)
  if event=="UNIT_AURA" and unit~="player" then return end
  if event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then learn() end
  update()
 end)
 return update
end

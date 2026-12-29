local _, Suite = ...
Suite:RegisterFile("Notifications", function(...)
local GlitterCore = Suite.core
local addon,G=...
local skin={}
G.skin=skin
local painters={}
local palette
local function blend(a,b,k)
 return {a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k}
end
function skin.apply(index)
 local theme=G.themes[index] or G.themes[1]
 local base,text,accent=theme[2],theme[3],theme[4]
 palette={
  base=base,text=text,accent=accent,black={.012,.009,.022},
  side=blend(base,accent,.075),raised=blend(base,accent,.14),
  selected=blend(base,accent,.28),line=blend(base,accent,.48),
  disabled={.57,.57,.57},
  muted=blend(base,text,.8),shine=blend(accent,{1,1,1},.54),
 }
 for _,paint in ipairs(painters) do paint(palette) end
end

-- Bind once per persistent widget. Recolor existing regions in place.
local function bind(paint,widget)
 if widget and GlitterCore:IsSettingsFrame(widget) then
  paint(GlitterCore.settingsPalette)
  return
 end
 painters[#painters+1]=paint
 paint(palette)
end
function skin.text(t,role)
 if GlitterCore:IsSettingsFrame(t) then
  local _,size=t:GetFont()
  GlitterCore:StyleText(t,size or 14)
 else
  GlitterCore:ApplySharedFont(t,nil,nil,true)
 end
 bind(function(p) t:SetTextColor(unpack(p[role])) end,t)
end
local function paint(t,role,alpha)
 bind(function(p)
  local c=p[role]
  t:SetColorTexture(c[1],c[2],c[3],alpha or 1)
 end,t)
 return t
end
function skin.fill(frame,role)
 local t=frame:CreateTexture(nil,"BACKGROUND")
 t:SetAllPoints()
 return paint(t,role)
end
local function rect(f,layer,x,y,w,h,role,alpha)
 local t=f:CreateTexture(nil,layer)
 t:SetSize(w,h)
 t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
 return paint(t,role,alpha)
end
function skin.rule(f,x,y,w)
 rect(f,"BORDER",x,y,w,1,"line",.68)
end
local function rim(f,w,h,inset,role,opacity,layer)
 local i=inset
 local width,height=w-2*i,h-2*i
 rect(f,layer,i,i,width,1,role,opacity)
 rect(f,layer,i,h-i-1,width,1,role,opacity)
 rect(f,layer,i,i+1,1,height-2,role,opacity)
 rect(f,layer,w-i-1,i+1,1,height-2,role,opacity)
end
local function star(f,x,y,size,role)
 local t=f:CreateTexture(nil,"OVERLAY")
 t:SetPoint("CENTER",f,"TOPLEFT",x,-y)
 t:SetSize(size,size)
 t:SetTexture("Interface\\AddOns\\"..addon.."\\Art\\Sparkle")
 t:SetBlendMode("ADD")
 bind(function(p) t:SetVertexColor(unpack(p[role])) end,t)
end
local function jewel(f,x,y,r)
 -- Faceted diamond with a bright upper half and a pin of white light.
 for dy=-r,r do
  local n=r-math.abs(dy)
  rect(f,"ARTWORK",x-n,y+dy,n*2+1,1,dy<0 and "shine" or "accent")
 end
 star(f,x,y,4*r,"shine")
end
function skin.frame(f,w,h,small)
 skin.fill(f,"base")
 if GlitterCore:IsSettingsFrame(f) then
  rim(f,w,h,0,"line",1,"BORDER")
  return
 end
 -- Keep the outer trim outside the content so child frames cannot cover it.
 for i=1,5 do rim(f,w,h,-4-i,"accent",.08/i,"BACKGROUND") end
 rim(f,w,h,-4,"black",1,"BORDER")
 rim(f,w,h,-3,"accent",.9,"BORDER")
 rim(f,w,h,-2,"line",1,"BORDER")
 rim(f,w,h,-1,"black",1,"BORDER")
 rim(f,w,h,2,"line",.75,"BORDER")
 for _,x in ipairs({0,w}) do
  for _,y in ipairs({0,h}) do
   local dx=x==0 and 1 or -1
   local dy=y==0 and 1 or -1
   rect(f,"ARTWORK",x==0 and 0 or w-31,y+dy*3,31,1,"shine",.8)
   rect(f,"ARTWORK",x+dx*3,y==0 and 0 or h-19,1,19,"accent",.85)
   jewel(f,x,y,small and 3 or 5)
  end
 end
 local mid=w/2
 rect(f,"ARTWORK",mid-47,-3,94,1,"shine")
 jewel(f,mid,-2,small and 3 or 5)
 for _,dir in ipairs({-1,1}) do star(f,mid+dir*17,-2,9,"shine") end
end
function skin.sidebar(f,divider)
 skin.fill(f,"side")
 if GlitterCore:IsSettingsFrame(f) then
  rect(f,"BORDER",166,0,1,600,"line")
  skin.rule(f,12,67,142)
  return
 end
 rect(f,"BORDER",166,0,1,600,"line")
 skin.rule(f,12,67,142)
 skin.rule(f,12,divider or 473,142)

end
function skin.control(b,w,h,nav,disabled)
 if GlitterCore:IsSettingsFrame(b) then
  local p=GlitterCore.settingsPalette
  local bg=b:CreateTexture(nil,"BACKGROUND")
  bg:SetTexture("Interface\\AddOns\\GlitterSuite\\Art\\UI\\Button.tga")
  bg:SetAllPoints()
  local function update()
   bg:SetVertexColor(unpack(disabled and p.side or b.selected and p.selected or b.over and p.line or p.raised))
  end
  update()
  b:SetScript("OnEnter",function() b.over=true update() end)
  b:SetScript("OnLeave",function() b.over=false update() end)
  b:SetScript("OnHide",function() b.over=false update() end)
  return function(active) b.selected=active update() end
 end
 local bg=b:CreateTexture(nil,"BACKGROUND")
 bg:SetAllPoints()
 if disabled then
  bg:SetColorTexture(.11,.11,.11,.68)
  rim(b,w,h,0,"disabled",.36,"BORDER")
  return function() end
 end
 local edge=rect(b,"BORDER",0,0,nav and 3 or 1,h,"line")
 rim(b,w,h,0,"line",.78,"BORDER")
 rect(b,"ARTWORK",2,1,w-4,1,"shine",.22)
 local function update(p)
  bg:SetColorTexture(unpack((b.selected or b.over) and p.selected or p.raised))
  edge:SetColorTexture(unpack((b.selected or b.over) and p.accent or p.line))
 end
 bind(update)
 b:SetScript("OnEnter",function() b.over=true update(palette) end)
 b:SetScript("OnLeave",function() b.over=false update(palette) end)
 b:SetScript("OnHide",function() b.over=false update(palette) end)
 return function(active) b.selected=active update(palette) end
end
function skin.button(b,w)
 skin.control(b,w,26)
 local caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 caption:SetPoint("CENTER")
 caption:SetWidth(w-8)
 caption:SetMaxLines(1)
 b:SetFontString(caption)
 skin.text(caption,"text")
 b:SetPushedTextOffset(0,-1)
 return caption
end
function skin.alert(f)
 skin.frame(f,446,84,true)
 rim(f,446,84,5,"line",.32,"BORDER")
 rect(f,"BORDER",16,18,48,48,"accent")
 rect(f,"BORDER",17,19,46,46,"black")
 rect(f,"BORDER",71,15,1,52,"line")
 rect(f,"BORDER",79,73,354,2,"raised")
 skin.text(f.title,"accent")
 skin.text(f.body,"text")
 paint(f.timer,"accent")
 for i,starTexture in ipairs(f.glints) do
  local index=i
  bind(function(p) GlitterCore:TintArtwork(starTexture,GlitterCore:ThemeColor(index),.3) end)
 end
end

function skin.checkbox(b)
 b:SetSize(32,32)
 if GlitterCore:IsSettingsFrame(b) then
  local function switch(name)
   local t=b:CreateTexture(nil,"ARTWORK")
   t:SetTexture(name=="SwitchOn" and GlitterCore:SwitchTexture() or "Interface\\AddOns\\GlitterSuite\\Art\\UI\\"..name..".tga")
   t:SetSize(29,15)
   t:SetPoint("CENTER")
   return t
  end
  b:SetNormalTexture(switch("SwitchOff"))
  b:SetCheckedTexture(switch("SwitchOn"))
  return
 end
 rect(b,"BACKGROUND",7,7,18,18,"line")
 rect(b,"BORDER",8,8,16,16,"black")
 local mark=rect(b,"ARTWORK",11,11,10,10,"accent")
 b:SetCheckedTexture(mark)
 local focus=rect(b,"OVERLAY",7,7,18,18,"shine",.22)
 b:SetHighlightTexture(focus)
end

function skin.input(input,width)
 input:SetFontObject("GameFontHighlight")
 input:SetTextInsets(7,7,0,0)
 skin.fill(input,"side")
 for _,side in ipairs({"TOP","BOTTOM"}) do
  local t=input:CreateTexture(nil,"BORDER")
  t:SetHeight(1)
  t:SetPoint(side.."LEFT")
  t:SetPoint(side.."RIGHT")
  paint(t,side=="TOP" and "line" or "accent")
 end
 for _,side in ipairs({"LEFT","RIGHT"}) do
  local t=input:CreateTexture(nil,"BORDER")
  t:SetWidth(1)
  t:SetPoint("TOP"..side)
  t:SetPoint("BOTTOM"..side)
  paint(t,"line")
 end
 skin.text(input,"text")
end

-- The notebook can resize continuously. Anchor trim to edges and mount each
-- jewel on its own point so dragging never allocates replacement textures.
function skin.flexFrame(f)
 skin.fill(f,"base")
 for _,spec in ipairs({{-4,"black"},{-3,"accent"},{-2,"line"},{-1,"black"},{2,"line"}}) do
  local i,role=spec[1],spec[2]
  for _,side in ipairs({"TOP","BOTTOM"}) do
   local t=f:CreateTexture(nil,"BORDER")
   t:SetHeight(1)
   local y=side=="TOP" and -i or i
   t:SetPoint(side.."LEFT",f,side.."LEFT",i,y)
   t:SetPoint(side.."RIGHT",f,side.."RIGHT",-i,y)
   paint(t,role)
  end
  for _,side in ipairs({"LEFT","RIGHT"}) do
   local t=f:CreateTexture(nil,"BORDER")
   t:SetWidth(1)
   local x=side=="LEFT" and i or -i
   t:SetPoint("TOP"..side,f,"TOP"..side,x,-i)
   t:SetPoint("BOTTOM"..side,f,"BOTTOM"..side,x,i)
   paint(t,role)
  end
 end
 for _,point in ipairs({"TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT","TOP"}) do
  local mount=CreateFrame("Frame",nil,f)
  mount:SetSize(1,1)
  mount:SetPoint("CENTER",f,point)
  jewel(mount,0,0,5)
 end
end

end)

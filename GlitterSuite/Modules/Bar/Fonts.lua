local _, Suite = ...
Suite:RegisterFile("Bar", function(...)
local GlitterCore = Suite.core
local _,G=...
local folder="Interface\\AddOns\\GlitterBombFonts\\"
local function catalog(d)
 local list,seen={},{}
 local function add(name,path)
  if type(path)~="string" or path=="" then return end
  local key=path:lower():gsub("/","\\")
  if seen[key] then return end
  seen[key]=true
  list[#list+1]={name,path}
 end
 for _,font in ipairs(G.fonts) do add(unpack(font)) end
 for _,file in ipairs(d.customFonts or {}) do add(file,folder..file) end
 local media=LibStub and LibStub("LibSharedMedia-3.0",true)
 if media then
  for _,name in ipairs(media:List("font")) do add(name,media:Fetch("font",name,true)) end
 end
 return list
end

function G.fontPicker(parent,d,refresh,button,label)
 local initial=G.fonts[d.font] or G.fonts[1]
 d.fontPath=d.fontPath or initial[2]
 d.fontName=d.fontName or initial[1]
 local box=CreateFrame("Frame",nil,parent)
 box:SetSize(448,424)
 box:SetPoint("TOPLEFT",-6,-46)
 box:SetFrameLevel(parent:GetFrameLevel()+12)
 box:EnableMouse(true)
 G.skin.frame(box,448,424,true)
 box:Hide()
 local list,rows,page={}, {},1
 local count=7
 local title=label(box,15,13,"Bar and notes fonts")
 local status=label(box,14,397,"")
 local probe=box:CreateFontString(nil,"OVERLAY","GameFontNormal")
 probe:Hide()
 local opener
 local function updateName() opener:SetText("Font   /   "..d.fontName.."     >") end
 local function selectFont(font)
  if not font then return end
  if not probe:SetFont(font[2],d.fontSize,"") then
   status:SetText("Can't load font. Check the filename and restart WoW.")
   return
  end
  d.fontName,d.fontPath=font[1],font[2]
  if G.refreshNoteFonts then G.refreshNoteFonts() end
  updateName()
  box:Hide()
  refresh()
  return true
 end
 local function draw()
  local pages=math.ceil(#list/count)
  page=math.max(1,math.min(page,pages))
  title:SetText(("Bar and notes fonts     %d / %d"):format(page,pages))
  for i,row in ipairs(rows) do
   local font=list[(page-1)*count+i]
   row.font=font
   row:SetShown(font~=nil)
   if font then
    row.name:SetText((font[2]==d.fontPath and "> " or "")..font[1])
    local ok=row.sample:SetFont(font[2],15,"")
    row.sample:SetText(ok and "Move 1.24 mi" or "Unavailable")
   end
  end
 end
 for i=1,count do
  local row=CreateFrame("Button",nil,box)
  row:SetSize(420,29)
  row:SetPoint("TOPLEFT",14,-41-(i-1)*31)
  G.skin.control(row,420,29)
  row.name=label(row,8,7,"")
  row.name:SetWidth(246)
  row.name:SetJustifyH("LEFT")
  row.name:SetMaxLines(1)
  row.sample=label(row,263,6,"")
  row:SetScript("OnClick",function(self) selectFont(self.font) end)
  rows[i]=row
 end
 button(box,14,265,100,"Previous",function() page=page-1 draw() end)
 button(box,120,265,100,"Next",function() page=page+1 draw() end)
 button(box,334,265,100,"Close",function() box:Hide() end)
 label(box,14,304,"Custom font   •   Interface/AddOns/GlitterBombFonts/")
 label(box,14,326,"Copy a .ttf there, restart WoW, then enter its filename.")
 local input=CreateFrame("EditBox",nil,box)
 input:SetSize(271,24)
 G.skin.input(input,271)
 input:SetPoint("TOPLEFT",19,-355)
 input:SetAutoFocus(false)
 local function addFile()
  local file=input:GetText():match("^%s*(.-)%s*$")
  if not file:lower():match("^[^/\\:|]+%.ttf$") or file:find("..",1,true) then
   status:SetText("Enter a filename such as Sparkles.ttf.")
   return
  end
  if selectFont({file,folder..file}) then
   d.customFonts=d.customFonts or {}
   for _,old in ipairs(d.customFonts) do if old==file then return end end
   table.insert(d.customFonts,file)
  end
 end
 input:SetScript("OnEnterPressed",addFile)
 input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 button(box,304,355,130,"Add & use",addFile)
 box:SetScript("OnHide",function() input:ClearFocus() end)
 parent:SetScript("OnHide",function() box:Hide() end)
 opener=button(parent,0,141,434,"",function()
  list=catalog(d)
  page=1
  for i,font in ipairs(list) do
   if font[2]==d.fontPath then page=math.ceil(i/count) break end
  end
  status:SetText("")
  draw()
  box:Show()
 end)
 updateName()
end

end)

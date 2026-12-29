local _, Suite = ...
Suite:RegisterFile("Notepad", function(...)
local GlitterCore = Suite.core
local _,G=...
-- Never pass user-provided WoW texture, link or color sequences to a preview.
local function literal(s) return (s:gsub("|","||")) end
local function inline(s)
 local accent=GlitterCore:ThemeHex()
 local secondary=GlitterCore:ThemeHex(GlitterCore:ThemeColor(2))
 local tertiary=GlitterCore:ThemeHex(GlitterCore:ThemeColor(3))
 local function prose(text)
  return (text:gsub("%*%*(.-)%*%*","|cff"..accent.."%1|r")
              :gsub("%*([^*]+)%*","|cff"..secondary.."%1|r")
              :gsub("%[([^%]]+)%]%(([^%)]+)%)","|cff"..secondary.."%1|r (%2)"))
 end
 local result,pos={},1
 while true do
  local a,b,code=s:find("`([^`]+)`",pos)
  if not a then break end
  result[#result+1]=prose(s:sub(pos,a-1))
  result[#result+1]="|cff"..tertiary..code.."|r"
  pos=b+1
 end
 result[#result+1]=prose(s:sub(pos))
 return table.concat(result)
end

function G.markdownBlocks(source)
 local blocks,fenced={},false
 local function add(kind,text)
  local last=blocks[#blocks]
  if last and last.kind==kind and kind~="heading" and kind~="subheading" and #last.text+#text<1900 then
   last.text=last.text.."\n"..text
  else
   blocks[#blocks+1]={kind=kind,text=text}
  end
 end
 for raw in (source:gsub("\r\n?","\n").."\n"):gmatch("([^\n]*)\n") do
  local line=literal(raw)
  local marks,heading=line:match("^(#+)%s+(.+)")
  local check,task=line:match("^%s*[-*+]%s+%[([ xX])%]%s+(.*)")
  if line:match("^%s*```") then fenced=not fenced
  elseif fenced then add("code",line)
  elseif marks and #marks<=6 then add(#marks==1 and "heading" or "subheading",inline(heading))
  elseif check then add("body",(check==" " and "[ ] " or "|cff"..GlitterCore:ThemeHex().."[x]|r ")..inline(task))
  elseif line:match("^%s*>") then add("quote",">  "..inline(line:gsub("^%s*>%s?","")))
  elseif line:match("^%s*[-+*]%s+") then add("body","•  "..inline(line:gsub("^%s*[-+*]%s+","")))
  else add("body",inline(line)) end
 end
 return blocks
end

function G.noteFont(region,extra)
 local d=Suite.character.modules.Notepad
 local size=d.fontSize+(extra or 0)
 if not region:SetFont(d.fontPath or G.fonts[1][2],size,"") then
  region:SetFont(STANDARD_TEXT_FONT,size,"")
 end
end

function G.notePreview(parent)
 local scroll=CreateFrame("ScrollFrame",nil,parent,"UIPanelScrollFrameTemplate")
 scroll:SetSize(411,269)
 scroll:SetPoint("TOPLEFT",249,-147)
 G.skin.fill(scroll,"side")
 local content=CreateFrame("Frame",nil,scroll)
 content:SetSize(411,269)
 scroll:SetScrollChild(content)
 scroll:Hide()
 local pool={}
 local styles={
  heading={"GameFontNormalLarge","accent"},subheading={"GameFontNormal","shine"},
  quote={"GameFontHighlight","muted"},code={"GameFontHighlightSmall","shine"},
  body={"GameFontHighlight","text"}
 }
 local width,height=411,269
 local function resize(w,h)
  width,height=w,h
  scroll:SetSize(w,h)
  content:SetWidth(w)
 end
 local function draw(source,preserve)
  local offset=preserve and scroll:GetVerticalScroll() or 0
  scroll:Show()
  local used,y={},10
  for _,block in ipairs(G.markdownBlocks(source)) do
   local kind=block.kind
   local style=styles[kind]
   pool[kind]=pool[kind] or {}
   used[kind]=(used[kind] or 0)+1
   local line=pool[kind][used[kind]]
   if not line then
    line=content:CreateFontString(nil,"OVERLAY",style[1])
    line:SetJustifyH("LEFT")
    G.skin.text(line,style[2])
    pool[kind][used[kind]]=line
   end
   G.noteFont(line,kind=="heading" and 4 or kind=="subheading" and 2 or 0)
   line:SetWidth(width-(kind=="quote" and 38 or 24))
   line:ClearAllPoints()
   line:SetPoint("TOPLEFT",kind=="quote" and 24 or 10,-y)
   line:SetText(block.text)
   line:Show()
   y=y+math.max(12,line:GetStringHeight())+6
  end
  for kind,lines in pairs(pool) do
   for i=(used[kind] or 0)+1,#lines do lines[i]:Hide() end
  end
  content:SetHeight(math.max(height,y+8))
  scroll:SetVerticalScroll(math.min(offset,math.max(0,y+8-height)))
 end
 return scroll,draw,resize
end

end)

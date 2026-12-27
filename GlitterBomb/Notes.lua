local _,G=...
local skin=G.skin
local window
local function clean(value,default)
 local s=value:match("^%s*(.-)%s*$")
 return s~="" and s or default
end
local function folderOf(note) return clean(note.folder,"Inbox") end
local function titleOf(note)
 return clean(note.title,clean(note.body:match("^[^\r\n]*"),"Untitled note"))
end
-- Records live directly in the account SavedVariables table. Selection uses a
-- permanent ID, never a row number that changes with search or pagination.
function G.noteBook(db)
 db.items=db.items or {}
 db.serial=db.serial or 0
 local book={}
 function book.add(folder)
  db.serial=db.serial+1
  local item={id=db.serial,title="",folder=folder or "Inbox",body="",archived=false}
  table.insert(db.items,1,item)
  db.selected=item.id
  return item
 end
 function book.folders()
  local names,seen={},{}
  for _,item in ipairs(db.items) do
   local name=folderOf(item)
   if not item.archived and not seen[name] then
    names[#names+1]=name
    seen[name]=true
   end
  end
  table.sort(names)
  return names
 end
 function book.find(query,folder,archive)
  local result={}
  local q=clean(query,""):lower()
  for _,item in ipairs(db.items) do
   if (not not item.archived)==archive and (not folder or folderOf(item)==folder) then
    local text=item.title.."\n"..item.body.."\n"..folderOf(item)
    if q=="" or text:lower():find(q,1,true) then result[#result+1]=item end
   end
  end
  return result
 end
 return book
end

local function build()
 GlitterNotesDB=GlitterNotesDB or {}
 local db=GlitterNotesDB
 local book=G.noteBook(db)
 if #db.items==0 then book.add() end
 local f=CreateFrame("Frame","GlitterBombNotesWindow",UIParent)
 local prefs=GlitterBombDB
 local minW,minH=640,390
 local maxW=math.max(minW,UIParent:GetWidth()-24)
 local maxH=math.max(minH,UIParent:GetHeight()-24)
 local width=math.max(minW,math.min(maxW,prefs.notesWidth or 704))
 local height=math.max(minH,math.min(maxH,prefs.notesHeight or 472))
 f:SetResizable(true)
 f:SetResizeBounds(minW,minH,maxW,maxH)
 f:SetSize(width,height)
 f:SetPoint("CENTER")
 f:SetFrameStrata("DIALOG")
 f:SetClampedToScreen(true)
 f:SetMovable(true)
 f:EnableMouse(true)
 f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",function(self) self:StartMoving() end)
 f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
 skin.flexFrame(f)
 local typefaces={}
 local function font(region,extra)
  typefaces[region]=extra or 0
  G.noteFont(region,extra)
 end
 table.insert(UISpecialFrames,"GlitterBombNotesWindow")
 local function label(x,y,text,role,style)
  local t=f:CreateFontString(nil,"OVERLAY",style or "GameFontHighlightSmall")
  t:SetPoint("TOPLEFT",x,-y)
  skin.text(t,role or "muted")
  font(t,style and 2 or 0)
  t:SetText(text)
  return t
 end
 local function button(x,y,width,title,fn)
  local b=CreateFrame("Button",nil,f)
  b:SetSize(width,26)
  b:SetPoint("TOPLEFT",x,-y)
  font(skin.button(b,width))
  b:SetText(title)
  b:SetScript("OnClick",fn)
  return b
 end
 local function field(x,y,width)
  local e=CreateFrame("EditBox",nil,f)
  e:SetSize(width,24)
  e:SetPoint("TOPLEFT",x,-y)
  e:SetAutoFocus(false)
  skin.input(e,width)
  font(e)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
  return e
 end
 label(20,19,"Glitter Notes","accent","GameFontNormalLarge")
 label(249,19,"Autosaves as you type")
 local close=button(656,12,28,"×",function() f:Hide() end)
 local divider=f:CreateTexture(nil,"BORDER")
 divider:SetHeight(1)
 divider:SetPoint("TOPLEFT",18,-48)
 divider:SetPoint("TOPRIGHT",-18,-48)
 divider:SetColorTexture(1,1,1,.2)
 label(20,55,"SEARCH")
 local search=field(20,80,207)
 local folderButton=button(20,113,207,"All folders",nil)
 local titleLabel=label(249,55,"TITLE")
 local title=field(249,80,203)
 local folderLabel=label(530,55,"FOLDER")
 local folder=field(530,80,120)
 local assignButton=button(654,79,30,"v")
 local previewButton=button(249,113,108,"Preview")
 local preview,drawPreview,resizePreview=G.notePreview(f)
 local hint=label(369,116,"Markdown preview")
 local pad=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
 pad:SetSize(411,269)
 pad:SetPoint("TOPLEFT",249,-147)
 skin.fill(pad,"side")
 local body=CreateFrame("EditBox",nil,pad)
 body:SetMultiLine(true)
 body:SetMaxLetters(0)
 body:SetHeight(1)
 body:SetAutoFocus(false)
 body:SetFontObject("GameFontHighlight")
 body:SetWidth(411)
 body:SetTextInsets(9,9,8,8)
 skin.text(body,"text")
 font(body)
 pad:SetScrollChild(body)
 pad:EnableMouse(true)
 pad:SetScript("OnMouseDown",function() body:SetFocus() end)
 body:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 body:SetScript("OnCursorChanged",function(self,_,y,_,height)
  if not self:HasFocus() then return end
  local top=pad:GetVerticalScroll()
  local pos=-y
  if pos<top then pad:SetVerticalScroll(math.max(0,pos-6))
  elseif pos+height+8>top+pad:GetHeight() then
   pad:SetVerticalScroll(pos+height+8-pad:GetHeight())
  end
 end)
 local empty=label(260,183,"No matching notes.","text")
 local archiveButton=button(554,429,130,"Archive",nil)
 local archiveView=button(395,429,148,"View archive",nil)
 local pageLabel=label(102,393,"")
 local current,filter,archived,page,loading=nil,nil,false,1,false
 local rows={}
 local pageSize=8
 local render,selectNote
 local function list() return book.find(search:GetText() or "",filter,archived) end
 local function clearFocus()
  for _,e in ipairs({search,title,folder,body}) do e:ClearFocus() end
 end
 local dropdown
 local function loadNote(item)
  if dropdown then dropdown:Hide() end
  preview:Hide()
  previewButton:SetText("Preview")
  loading=true
  current=item
  if item then db.selected=item.id end
  for _,widget in ipairs({titleLabel,title,folderLabel,folder,assignButton,hint,pad,archiveButton,previewButton}) do
   widget:SetShown(item~=nil)
  end
  empty:SetShown(not item)
  title:SetText(item and item.title or "")
  folder:SetText(item and folderOf(item) or "")
  body:SetText(item and item.body or "")
  for _,e in ipairs({title,folder,body}) do e:SetCursorPosition(0) end
  pad:SetVerticalScroll(0)
  loading=false
 end
 render=function(items)
  items=items or list()
  local pages=math.max(1,math.ceil(#items/pageSize))
  page=math.max(1,math.min(pages,page))
  pageLabel:SetText(page.." / "..pages)
  folderButton:SetText(archived and "Archive" or (filter or "All folders").."   >")
  archiveView:SetText(archived and "Back to notes" or "View archive")
  archiveButton:SetText(archived and "Restore" or "Archive")
  for i,b in ipairs(rows) do
   local note=i<=pageSize and items[(page-1)*pageSize+i] or nil
   b.note=note
   b:SetShown(note~=nil)
   if note then
    b:SetText(titleOf(note))
    b.mark(note==current)
   end
  end
 end
 selectNote=function(id)
  local items=list()
  local index=1
  for i,item in ipairs(items) do if item.id==id then index=i break end end
  page=math.ceil(index/pageSize)
  loadNote(items[index])
  render(items)
 end
 local function addRow(i)
  local b=CreateFrame("Button",nil,f)
  b:SetSize(207,26)
  b:SetPoint("TOPLEFT",20,-147-(i-1)*29)
  b.mark=skin.control(b,207,26,true)
  local caption=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  caption:SetPoint("LEFT",9,0)
  caption:SetWidth(190)
  caption:SetMaxLines(1)
  caption:SetJustifyH("LEFT")
  skin.text(caption,"text")
  font(caption)
  b:SetFontString(caption)
  b:SetScript("OnClick",function(self) clearFocus() selectNote(self.note.id) end)
  rows[i]=b
 end
 local prevButton=button(20,386,65,"Prev",function() page=page-1 render() end)
 local nextButton=button(162,386,65,"Next",function() page=page+1 render() end)
 local function edit(e,key)
  e:SetScript("OnTextChanged",function(self,user)
   if loading or not user or not current then return end
   current[key]=self:GetText()
   if key=="folder" and filter then filter=nil end
   if key~="body" or current.title=="" or search:GetText()~="" then render() end
  end)
 end
 edit(title,"title")
 edit(body,"body")
 edit(folder,"folder")
 folder:SetScript("OnEditFocusLost",function()
  if current and not loading then
   current.folder=folderOf(current)
   folder:SetText(current.folder)
   render()
  end
 end)
 search:SetScript("OnTextChanged",function(_,user)
  if user then selectNote(db.selected) end
 end)
 -- Reuse a single popup for filtering and assigning folders.
 local assigning,folderPage,choices=false,1,{}
 dropdown=CreateFrame("Frame",nil,f)
 dropdown:SetSize(218,266)
 dropdown:SetFrameLevel(f:GetFrameLevel()+20)
 dropdown:EnableMouse(true)
 skin.frame(dropdown,218,266,true)
 dropdown:Hide()
 local menuRows={}
 local function menuButton(x,y,w,text,fn)
  local b=CreateFrame("Button",nil,dropdown)
  b:SetSize(w,26)
  b:SetPoint("TOPLEFT",x,-y)
  font(skin.button(b,w))
  b:SetText(text)
  b:SetScript("OnClick",fn)
  return b
 end
 local function drawMenu()
  folderPage=math.max(1,math.min(folderPage,math.ceil(#choices/7)))
  for i,row in ipairs(menuRows) do
   local option=choices[(folderPage-1)*7+i]
   row.option=option
   row:SetShown(option~=nil)
   if option then row:SetText(option.label) end
  end
 end
 local function choose(self)
  dropdown:Hide()
  local option=self.option
  if assigning then
   if not current then return end
   if option.create then folder:SetFocus() folder:HighlightText() return end
   current.folder=option.name
   folder:SetText(option.name)
   filter=nil
   search:SetText("")
   selectNote(current.id)
  else
   archived=false
   filter=option.name
   selectNote(db.selected)
  end
 end
 for i=1,7 do menuRows[i]=menuButton(9,10+(i-1)*31,200,"",choose) end
 menuButton(9,230,62,"Prev",function() folderPage=folderPage-1 drawMenu() end)
 menuButton(77,230,62,"Next",function() folderPage=folderPage+1 drawMenu() end)
 menuButton(145,230,64,"Close",function() dropdown:Hide() end)
 local function openMenu(move)
  if dropdown:IsShown() and assigning==move then dropdown:Hide() return end
  clearFocus()
  assigning,folderPage=move,1
  choices={move and {label="+ New folder",create=true} or {label="All folders"}}
  local names=book.folders()
  local inbox=false
  for _,name in ipairs(names) do
   if name=="Inbox" then inbox=true end
   choices[#choices+1]={name=name,label=name}
  end
  if move and not inbox then choices[#choices+1]={name="Inbox",label="Inbox"} end
  dropdown:ClearAllPoints()
  dropdown:SetPoint("TOPLEFT",f,"TOPLEFT",move and width-239 or 20,move and -110 or -math.min(145,height-275))
  drawMenu()
  dropdown:Show()
 end
 folderButton:SetScript("OnClick",function() openMenu(false) end)
 assignButton:SetScript("OnClick",function() openMenu(true) end)

 previewButton:SetScript("OnClick",function()
  clearFocus()
  dropdown:Hide()
  if not current then return end
  if preview:IsShown() then
   preview:Hide()
   pad:Show()
   previewButton:SetText("Preview")
  else
   pad:Hide()
   drawPreview(current.body)
   previewButton:SetText("Edit")
  end
 end)
 local newButton=button(20,429,207,"+ New note",function()
  clearFocus()
  archived=false
  search:SetText("")
  selectNote(book.add(filter).id)
  title:SetFocus()
 end)
 archiveView:SetScript("OnClick",function()
  clearFocus()
  archived=not archived
  filter=nil
  search:SetText("")
  selectNote(db.selected)
 end)
 archiveButton:SetScript("OnClick",function()
  if not current then return end
  clearFocus()
  current.archived=not archived
  if archived then
   archived=false
   filter=nil
   search:SetText("")
  end
  selectNote(current.id)
 end)
 f:SetScript("OnHide",function()
  clearFocus()
  dropdown:Hide()
  f:StopMovingOrSizing()
 end)
 local function place(widget,x,y)
  widget:ClearAllPoints()
  widget:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
 end
 local function layout(w,h)
  width,height=w,h
  local editorWidth,editorHeight=w-293,h-203
  pad:SetSize(editorWidth,editorHeight)
  body:SetWidth(editorWidth)
  resizePreview(editorWidth,editorHeight)
  if preview:IsShown() and current then drawPreview(current.body,true) end
  place(close,w-48,12)
  title:SetWidth(w-437)
  place(folderLabel,w-174,55)
  place(folder,w-174,80)
  place(assignButton,w-50,79)
  place(archiveView,w-318,h-43)
  place(archiveButton,w-159,h-43)
  place(newButton,20,h-43)
  place(prevButton,20,h-86)
  place(nextButton,162,h-86)
  place(pageLabel,99,h-83)
  local first=(page-1)*pageSize+1
  for i,b in ipairs(rows) do if b.note and b.note==current then first=first+i-1 break end end
  pageSize=math.max(1,math.floor((h-235)/29))
  page=math.ceil(first/pageSize)
  for i=#rows+1,pageSize do addRow(i) end
  render()
 end
 local grip=CreateFrame("Button",nil,f)
 grip:SetSize(22,22)
 grip:SetPoint("BOTTOMRIGHT",-4,4)
 grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
 grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
 grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
 grip:SetScript("OnMouseDown",function(_,key)
  if key=="LeftButton" then dropdown:Hide() f:StartSizing("BOTTOMRIGHT") end
 end)
 grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing() end)
 f:SetScript("OnSizeChanged",function(_,w,h)
  prefs.notesWidth,prefs.notesHeight=w,h
  layout(w,h)
 end)
 G.refreshNoteFonts=function()
  for region,extra in pairs(typefaces) do G.noteFont(region,extra) end
  if preview:IsShown() and current then drawPreview(current.body,true) end
 end
 layout(width,height)
 selectNote(db.selected)
 return f
end

function G.toggleNotes()
 if not window then window=build()
 else window:SetShown(not window:IsShown()) end
end
SLASH_GLITTERBOMBNOTES1="/gbnotes"
SlashCmdList.GLITTERBOMBNOTES=G.toggleNotes

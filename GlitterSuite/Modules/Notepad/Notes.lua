local _, Suite = ...
Suite:RegisterFile("Notepad", function(...)
local GlitterCore = Suite.core
local _,G=...
local skin=G.skin
local window
local function clean(value,default)
 local s=type(value)=="string" and value:match("^%s*(.-)%s*$") or ""
 return s~="" and s or default
end
local function literal(s) return (s:gsub("|","||")) end
local function titleOf(note)
 return clean(note.title,clean(note.body:match("^[^\r\n]*"),"Untitled note"))
end
-- Canonical paths are case-insensitive; both Bear's slash and > work.
local function tagPath(raw)
 local s=clean(raw,""):gsub("^#+",""):gsub("#+$",""):gsub(">", "/"):lower()
 local parts={}
 for rawPart in s:gmatch("[^/]+") do
  local part=clean(rawPart,"")
  if part~="" then parts[#parts+1]=part end
 end
 if #parts==0 then return nil end
 return table.concat(parts,"/")
end
local function tagsFromField(text)
 local tags,seen={},{}
 for part in (text or ""):gmatch("[^,\r\n]+") do
  -- A comma separates tags; multiple short hashtags also work.
  if part:find("%s+#") and part:match("^%s*#") then
   for word in part:gmatch("#([^#]+)") do
    local tag=tagPath(word)
    if tag and not seen[tag] then tags[#tags+1]=tag seen[tag]=true end
   end
  else
   local tag=tagPath(part)
   if tag and not seen[tag] then tags[#tags+1]=tag seen[tag]=true end
  end
 end
 return tags
end
local function inlineTags(body,add)
 local fenced=false
 for rawLine in (body.."\n"):gmatch("([^\n]*)\n") do
  local line=rawLine
  if line:match("^%s*```") then fenced=not fenced
  elseif not fenced then
   line=line:gsub("`[^`]*`"," ")
   -- A hashtag may start a line or follow whitespace/punctuation, but
   -- Markdown headings (# followed by space) and URL fragments aren't tags.
   local pos=1
   line=" "..line
   while true do
    local start,hash=line:find("[%s%(%[%{]#",pos)
    if not hash then break end
    local first=hash+1
    local token=line:sub(first):match("^([^%s#%]%)}<,;!?\"']+)")
    if token then
     local closing=line:find("#",first,true)
     if closing and closing>first and not line:sub(closing-1,closing-1):match("%s") and
      (closing==#line or line:sub(closing+1,closing+1):match("[%s%p]")) then
      token=line:sub(first,closing-1)
      pos=closing+1
     else pos=first+#token end
     local tag=tagPath(token:gsub("[%.:]+$",""))
     if tag then add(tag) end
    else pos=first end
   end
  end
 end
end

function G.noteBook(db)
 db.items=type(db.items)=="table" and db.items or {}
 db.serial=tonumber(db.serial) or 0
 for _,item in ipairs(db.items) do db.serial=math.max(db.serial,tonumber(item.id) or 0) end
 local used={}
 for _,item in ipairs(db.items) do
  if type(item.id)~="number" or used[item.id] then db.serial=db.serial+1 item.id=db.serial end
  used[item.id]=true
  item.title=type(item.title)=="string" and item.title or ""
  item.body=type(item.body)=="string" and item.body or ""
  local tags,seen={},{}
  local function add(raw)
   local tag=tagPath(raw)
   if tag and not seen[tag] then tags[#tags+1]=tag seen[tag]=true end
  end
  if type(item.tags)=="table" then for _,tag in ipairs(item.tags) do add(tag) end
  elseif type(item.tags)=="string" then for _,tag in ipairs(tagsFromField(item.tags)) do add(tag) end end
  if item.folder then add(item.folder) end
  item.tags=tags
  item.folder=nil
 end
 local book={}
 local cache=setmetatable({},{__mode="k"})
 function book.tags(item)
  local old=cache[item]
  if old and old.body==item.body and old.title==item.title and old.manual==item.tags then return old.tags end
  local tags,seen={},{}
  local function add(tag)
   if not seen[tag] then seen[tag]=true tags[#tags+1]=tag end
  end
  for _,tag in ipairs(item.tags) do add(tag) end
  inlineTags(item.title,add)
  inlineTags(item.body,add)
  table.sort(tags)
  cache[item]={body=item.body,title=item.title,manual=item.tags,tags=tags}
  return tags
 end
 function book.setTags(item,text) item.tags=tagsFromField(text) end
 function book.add(tag)
  db.serial=db.serial+1
  local item={id=db.serial,title="",body="",tags=tag and {tag} or {},archived=false}
  table.insert(db.items,1,item)
  db.selected=item.id
  return item
 end
 function book.delete(item) item.deleted=true end
 function book.restore(item) item.deleted=nil end
 function book.purge(item)
  if not item.deleted then return false end
  for i,record in ipairs(db.items) do if record==item then table.remove(db.items,i) return true end end
  return false
 end
 function book.find(query,filter,mode)
  local result={}
  local q=clean(query,""):lower()
  for _,item in ipairs(db.items) do
   local inView=mode=="trash" and item.deleted or mode=="archive" and item.archived and not item.deleted or mode=="notes" and not item.archived and not item.deleted
   if inView then
    local tags=book.tags(item)
    local matches=not filter or filter=="" and #tags==0
    if filter and filter~="" then
     for _,tag in ipairs(tags) do if tag==filter or tag:sub(1,#filter+1)==filter.."/" then matches=true break end end
    end
    if matches and (q=="" or (item.title.."\n"..item.body.."\n"..table.concat(tags," ")):lower():find(q,1,true)) then result[#result+1]=item end
   end
  end
  return result
 end
 function book.tree()
  local root={}
  for _,item in ipairs(db.items) do
   if not item.archived and not item.deleted then
    local counted={}
    for _,tag in ipairs(book.tags(item)) do
     local branch,path=root,""
     for part in tag:gmatch("[^/]+") do
      path=path=="" and part or path.."/"..part
      local node=branch[part]
      if not node then node={name=part,path=path,count=0,children={}} branch[part]=node end
      if not counted[path] then node.count=node.count+1 counted[path]=true end
      branch=node.children
     end
    end
   end
  end
  return root
 end
 return book
end

local function build()
 Suite.account.notes=Suite.account.notes or {}
 local db=Suite.account.notes
 local book=G.noteBook(db)
 local prefs=Suite.character.modules.Notepad
 local f=CreateFrame("Frame","GlitterNotepadWindow",UIParent)
 local minW,minH=math.min(720,UIParent:GetWidth()-24),math.min(400,UIParent:GetHeight()-24)
 local maxW,maxH=math.max(minW,UIParent:GetWidth()-24),math.max(minH,UIParent:GetHeight()-24)
 local width=math.max(minW,math.min(maxW,prefs.notesWidth or 860))
 local height=math.max(minH,math.min(maxH,prefs.notesHeight or 520))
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
 local function font(region,extra) typefaces[region]=extra or 0 G.noteFont(region,extra) end
 table.insert(UISpecialFrames,"GlitterNotepadWindow")
 local function place(widget,x,y)
  widget:ClearAllPoints()
  widget:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
 end
 local function label(x,y,text,role,extra)
  local t=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  place(t,x,y)
  skin.text(t,role or "muted") font(t,extra)
  t:SetText(text)
  return t
 end
 local function button(x,y,w,title,fn)
  local b=CreateFrame("Button",nil,f)
  b:SetSize(w,26) place(b,x,y)
  font(skin.button(b,w))
  b:SetText(title) b:SetScript("OnClick",fn)
  return b
 end
 local function field(x,y,w)
  local e=CreateFrame("EditBox",nil,f)
  e:SetSize(w,24) place(e,x,y)
  e:SetAutoFocus(false) skin.input(e,w) font(e)
  e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
  e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
  return e
 end
 local tx,nx,ex=16,172,366
 label(16,15,"Glitter Notepad","accent",6)
 label(245,19,"Autosaves as you type")
 local close=button(width-44,10,28,"X",function() f:Hide() end)
 local divider=f:CreateTexture(nil,"BORDER")
 divider:SetHeight(1) divider:SetPoint("TOPLEFT",16,-46) divider:SetPoint("TOPRIGHT",-16,-46)
 local accent=GlitterCore:SharedTheme()[4]
 divider:SetColorTexture(accent[1],accent[2],accent[3],.45)
 label(tx,57,"NOTEBOOK","accent")
 label(nx,57,"SEARCH","accent")
 local search=field(nx,80,178)
 local titleLabel=label(ex,57,"TITLE","accent")
 local title=field(ex,80,240)
 local tagLabel=label(ex,112,"TAGS   (comma separated, or #tags in notes)","accent")
 local tags=field(ex,134,240)
 local previewButton=button(ex,166,92,"Preview")
 local preview,drawPreview,resizePreview=G.notePreview(f)
 place(preview,ex,200)
 local pad=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
 place(pad,ex,200) skin.fill(pad,"side")
 local body=CreateFrame("EditBox",nil,pad)
 body:SetMultiLine(true) body:SetMaxLetters(0) body:SetHeight(1)
 body:SetAutoFocus(false) body:SetFontObject("GameFontHighlight")
 body:SetTextInsets(9,9,8,8) skin.text(body,"text") font(body)
 pad:SetScrollChild(body)
 pad:EnableMouse(true)
 pad:SetScript("OnMouseDown",function() body:SetFocus() end)
 body:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
 -- Explicit content height keeps long notes scrollable on the legacy client.
 local measure=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 font(measure) measure:SetJustifyH("LEFT") measure:Hide()
 local function sizeBody()
  measure:SetWidth(math.max(20,body:GetWidth()-18))
  measure:SetText(literal(body:GetText() or "").."\n")
  body:SetHeight(math.max(pad:GetHeight(),measure:GetStringHeight()+24))
 end
 body:SetScript("OnCursorChanged",function(self,_,y,_,h)
  if not self:HasFocus() then return end
  local top=pad:GetVerticalScroll()
  local pos=-y
  if pos<top then pad:SetVerticalScroll(math.max(0,pos-6))
  elseif pos+h+8>top+pad:GetHeight() then pad:SetVerticalScroll(pos+h+8-pad:GetHeight()) end
 end)
 local empty=label(ex+6,213,"No matching notes.","text")
 local status=label(ex,166,"","muted")
 local archiveButton=button(ex,0,90,"Archive")
 local deleteButton=button(ex+96,0,106,"Delete")
 local restoreButton=button(ex,0,90,"Restore")
 local purgeButton=button(ex+96,0,138,"Delete forever")
 local newButton=button(nx,0,178,"+ New note")
 local current,filter,mode,page,tagOffset,loading=nil,nil,"notes",1,0,false
 local noteRows,tagRows,collapsed={}, {}, {}
 local pageSize,tagSize=1,1
 local render,selectNote,chooseView
 local confirmId
 local function list() return book.find(search:GetText() or "",filter,mode) end
 local function clearFocus()
  for _,e in ipairs({search,title,tags,body}) do e:ClearFocus() end
 end
 local function editView(showPreview)
  if not current then return end
  if showPreview then pad:Hide() drawPreview(current.body) previewButton:SetText("Edit")
  else preview:Hide() pad:Show() previewButton:SetText("Preview") end
 end
 local function loadNote(item)
  loading=true current=item confirmId=nil
  if item then db.selected=item.id end
  preview:Hide()
  for _,widget in ipairs({titleLabel,title,tagLabel,tags,previewButton}) do widget:SetShown(item~=nil) end
  pad:SetShown(item~=nil) empty:SetShown(not item)
  archiveButton:SetShown(item~=nil and mode~="trash")
  deleteButton:SetShown(item~=nil and mode~="trash")
  restoreButton:SetShown(item~=nil and mode=="trash")
  purgeButton:SetShown(item~=nil and mode=="trash")
  purgeButton:SetText("Delete forever")
  title:SetText(item and item.title or "")
  local names={}
  if item then for _,tag in ipairs(item.tags) do names[#names+1]="#"..tag end end
  tags:SetText(table.concat(names,", "))
  body:SetText(item and item.body or "")
  for _,e in ipairs({title,tags,body}) do e:SetCursorPosition(0) end
  pad:SetVerticalScroll(0) sizeBody()
  status:SetText("")
  previewButton:SetText("Preview")
  if item and prefs.noteDefaultPreview then editView(true) end
  loading=false
 end
 local all=button(tx,80,140,"All notes",function() chooseView("notes",nil) end)
 local untagged=button(tx,109,140,"Untagged",function() chooseView("notes","") end)
 local archive=button(tx,138,140,"Archive",function() chooseView("archive") end)
 local trash=button(tx,167,140,"Trash",function() chooseView("trash") end)
 label(tx,202,"TAGS","accent")
 local tagPrev=button(tx,0,65,"Prev",function() tagOffset=math.max(0,tagOffset-tagSize) render() end)
 local tagNext=button(tx+75,0,65,"Next",function() tagOffset=tagOffset+tagSize render() end)
 local prev=button(nx,0,56,"Prev",function() page=page-1 render() end)
 local nextPage=button(nx+122,0,56,"Next",function() page=page+1 render() end)
 local pageLabel=label(nx+65,0,"")
 local function flatten()
  local result={}
  local function walk(branch,depth)
   local keys={}
   for k in pairs(branch) do keys[#keys+1]=k end
   table.sort(keys)
   for _,k in ipairs(keys) do
    local node=branch[k]
    result[#result+1]={node=node,depth=depth}
    local closed=collapsed[node.path]
    if closed==nil then closed=not prefs.noteExpandTags end
    if not closed then walk(node.children,depth+1) end
   end
  end
  walk(book.tree(),0)
  return result
 end
 local function addTagRow(i)
  local arrow=button(tx,0,22,"",function()
   local row=tagRows[i]
   if row.entry then
    local path=row.entry.node.path
    local closed=collapsed[path]
    if closed==nil then closed=not prefs.noteExpandTags end
    collapsed[path]=not closed render()
   end
  end)
  local b=CreateFrame("Button",nil,f)
  b:SetSize(116,24)
  local mark=skin.control(b,116,24,true)
  local text=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  text:SetPoint("LEFT",5,0) text:SetWidth(108) text:SetMaxLines(1) text:SetJustifyH("LEFT")
  skin.text(text,"text") font(text) b:SetFontString(text)
  b:SetScript("OnClick",function() local row=tagRows[i] if row.entry then chooseView("notes",row.entry.node.path) end end)
  b:EnableMouseWheel(true)
  b:SetScript("OnMouseWheel",function(_,delta) tagOffset=tagOffset-delta render() end)
  tagRows[i]={arrow=arrow,button=b,mark=mark,text=text}
 end
 local function addNoteRow(i)
  local b=CreateFrame("Button",nil,f)
  b:SetSize(178,40)
  b.mark=skin.control(b,178,40,true)
  local text=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
  text:SetPoint("TOPLEFT",8,-5) text:SetWidth(162) text:SetMaxLines(1) text:SetJustifyH("LEFT")
  skin.text(text,"text") font(text)
  local snippet=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  snippet:SetPoint("TOPLEFT",8,-23) snippet:SetWidth(162) snippet:SetMaxLines(1) snippet:SetJustifyH("LEFT")
  skin.text(snippet,"muted") font(snippet,-2)
  b.caption,b.snippet=text,snippet
  b:SetScript("OnClick",function(self) clearFocus() if self.note then selectNote(self.note.id) end end)
  b:EnableMouseWheel(true)
  b:SetScript("OnMouseWheel",function(_,delta) page=page-delta render() end)
  noteRows[i]=b
 end
 render=function(items)
  items=items or list()
  local pages=math.max(1,math.ceil(#items/pageSize))
  page=math.max(1,math.min(pages,page))
  pageLabel:SetText(page.."/"..pages)
  archiveButton:SetText(mode=="archive" and "Unarchive" or "Archive")
  all:SetText(mode=="notes" and filter==nil and "> All notes" or "All notes")
  untagged:SetText(mode=="notes" and filter=="" and "> Untagged" or "Untagged")
  archive:SetText(mode=="archive" and "> Archive" or "Archive")
  trash:SetText(mode=="trash" and "> Trash" or "Trash")
  for i,b in ipairs(noteRows) do
   local item=i<=pageSize and items[(page-1)*pageSize+i] or nil
   b.note=item b:SetShown(item~=nil)
   if item then
    b.caption:SetText(literal(titleOf(item)))
    b.snippet:SetText(literal(clean(item.body:gsub("[\r\n]+"," "),"(Empty)")))
    b.snippet:SetShown(prefs.noteSnippets)
    b.mark(item==current)
   end
  end
  local tree=flatten()
  tagOffset=math.max(0,math.min(tagOffset,math.max(0,#tree-tagSize)))
  for i,row in ipairs(tagRows) do
   local entry=i<=tagSize and tree[tagOffset+i] or nil
   row.entry=entry row.button:SetShown(entry~=nil) row.arrow:SetShown(entry~=nil and next(entry.node.children)~=nil)
   if entry then
    local node=entry.node
    local closed=collapsed[node.path] if closed==nil then closed=not prefs.noteExpandTags end
    row.arrow:SetText(closed and "+" or "-")
    row.text:SetText(literal(string.rep(" ",math.min(entry.depth,5)*2).."#"..node.name.." ("..node.count..")"))
    row.mark(mode=="notes" and filter==node.path)
   end
  end
 end
 selectNote=function(id)
  local items=list()
  local n=1
  for i,item in ipairs(items) do if item.id==id then n=i break end end
  page=math.ceil(n/pageSize)
  loadNote(items[n]) render(items)
 end
 chooseView=function(view,tag)
  clearFocus() mode,filter,page=view,tag,1
  search:SetText("") selectNote(db.selected)
 end
 local function changed(e,key)
  e:SetScript("OnTextChanged",function(self,user)
   if loading or not user or not current then return end
   if key=="tags" then book.setTags(current,self:GetText())
   else current[key]=self:GetText() end
   if key=="body" then sizeBody() end
   confirmId=nil purgeButton:SetText("Delete forever")
   render()
  end)
 end
 changed(title,"title") changed(tags,"tags") changed(body,"body")
 search:SetScript("OnTextChanged",function(_,user) if user then selectNote(db.selected) end end)
 previewButton:SetScript("OnClick",function() clearFocus() editView(not preview:IsShown()) end)
 newButton:SetScript("OnClick",function()
  clearFocus()
  local tag=mode=="notes" and filter or nil
  mode,filter="notes",tag search:SetText("")
  selectNote(book.add(tag~="" and tag or nil).id) editView(false) title:SetFocus()
 end)
 archiveButton:SetScript("OnClick",function()
  if not current then return end
  clearFocus() current.archived=not current.archived selectNote(nil)
 end)
 deleteButton:SetScript("OnClick",function()
  if not current then return end
  clearFocus() book.delete(current) selectNote(nil)
 end)
 restoreButton:SetScript("OnClick",function()
  if not current then return end
  clearFocus() book.restore(current) selectNote(nil)
 end)
 purgeButton:SetScript("OnClick",function()
  if not current or mode~="trash" then return end
  if confirmId~=current.id then
   confirmId=current.id purgeButton:SetText("Confirm delete") status:SetText("Permanent deletion")
  else book.purge(current) selectNote(nil) end
 end)
 f:SetScript("OnHide",function() clearFocus() confirmId=nil purgeButton:SetText("Delete forever") status:SetText("") f:StopMovingOrSizing() end)
 local function layout(w,h)
  width,height=w,h
  local ew=math.max(150,w-ex-40)
  local eh=math.max(90,h-249)
  title:SetWidth(ew) tags:SetWidth(ew)
  tagLabel:SetWidth(ew) tagLabel:SetMaxLines(1)
  place(close,w-44,10)
  pad:SetSize(ew,eh) body:SetWidth(ew) sizeBody()
  resizePreview(ew,eh)
  if preview:IsShown() and current then drawPreview(current.body,true) end
  place(status,ex+100,173) status:SetWidth(math.max(40,ew-100))
  place(newButton,nx,h-40) place(prev,nx,h-72) place(nextPage,nx+122,h-72) place(pageLabel,nx+65,h-66)
  place(tagPrev,tx,h-40) place(tagNext,tx+75,h-40)
  place(archiveButton,ex,h-40) place(deleteButton,ex+96,h-40)
  place(restoreButton,ex,h-40) place(purgeButton,ex+96,h-40)
  pageSize=math.max(1,math.floor((h-186)/44))
  tagSize=math.max(1,math.floor((h-274)/27))
  for i=#noteRows+1,pageSize do addNoteRow(i) end
  for i,b in ipairs(noteRows) do place(b,nx,112+(i-1)*44) end
  for i=#tagRows+1,tagSize do addTagRow(i) end
  for i,row in ipairs(tagRows) do place(row.arrow,tx,225+(i-1)*27) place(row.button,tx+24,225+(i-1)*27) end
  render()
 end
 local grip=CreateFrame("Button",nil,f)
 grip:SetSize(22,22) grip:SetPoint("BOTTOMRIGHT",-4,4)
 grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
 grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
 grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
 grip:SetScript("OnMouseDown",function(_,key) if key=="LeftButton" then f:StartSizing("BOTTOMRIGHT") end end)
 grip:SetScript("OnMouseUp",function() f:StopMovingOrSizing() end)
 f:SetScript("OnSizeChanged",function(_,w,h) prefs.notesWidth,prefs.notesHeight=w,h layout(w,h) end)
 G.refreshNoteFonts=function()
  for region,extra in pairs(typefaces) do G.noteFont(region,extra) end
  sizeBody()
  if preview:IsShown() and current then drawPreview(current.body,true) end
 end
 G.refreshNoteSettings=function() collapsed={} render() end
 f.glitterNotebook={title=title,tags=tags,body=body,search=search,new=newButton,delete=deleteButton,
  restore=restoreButton,purge=purgeButton,archive=archiveButton,trash=trash,all=all,untagged=untagged,
  archiveView=archive,preview=previewButton,tagRows=tagRows,noteRows=noteRows}
 G.resetNoteWindow=function()
  prefs.notesWidth,prefs.notesHeight=nil,nil
  f:ClearAllPoints() f:SetPoint("CENTER")
  local w,h=math.min(maxW,math.max(minW,860)),math.min(maxH,math.max(minH,520))
  f:SetSize(w,h) layout(w,h)
  prefs.notesWidth,prefs.notesHeight=nil,nil
 end
 layout(width,height)
 selectNote(db.selected)
 GlitterCore:TrackControllerFrame(f,false,nil,function() f:Hide() end)
 return f
end

function G.closeNotes()
 if window and window:IsShown() then window:Hide() end
end

function G.openNotes()
 -- Also covers slash commands, not only the Bar shortcut. Keep the existing
 -- editor instance (selection, draft, tag filter and scroll position).
 GlitterCore:Close()
 if not window then window=build()
 else window:Show() end
end

function G.toggleNotes()
 if window and window:IsShown() then G.closeNotes()
 else G.openNotes() end
end
end)

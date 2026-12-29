local _, Suite = ...
Suite:RegisterFile("Notepad", function(...)
local GlitterCore = Suite.core
local _,G=...
local function init()
 Suite.character.modules.Notepad=Suite.character.modules.Notepad or {}
 local d=Suite.character.modules.Notepad
 for k,v in pairs({font=1,fontSize=12,theme=1,noteDefaultPreview=false,noteSnippets=true,noteExpandTags=true}) do if d[k]==nil then d[k]=v end end
 G.skin.apply(d.theme)
 G.noteBook(Suite.account.notes)
 local panel=GlitterCore:CreatePage("GlitterNotepadOptions",660,608)
 local page=CreateFrame("Frame",nil,panel)
 page:SetSize(434,608)
 page:SetPoint("TOPLEFT",24,0)
 local function label(parent,x,y,value)
  return GlitterCore:Label(parent,value,x,y)
 end
 local function button(parent,x,y,w,title,fn)
  return GlitterCore:Button(parent,title,x,y,w,fn)
 end
 GlitterCore:Label(page,"Glitter Notepad",0,16,nil,nil,30)
 button(page,0,52,434,"Open notepad",G.openNotes)
 GlitterCore:Label(page,"NOTEBOOK PREFERENCES",0,105)
 local function toggle(y,title,key)
  GlitterCore:Checkbox(page,title,0,y,function() return d[key] end,function(v)
   d[key]=v
   if G.refreshNoteSettings then G.refreshNoteSettings() end
  end)
 end
 toggle(143,"Open selected notes in Markdown preview","noteDefaultPreview")
 toggle(184,"Show note snippets in the list","noteSnippets")
 toggle(225,"Expand nested tags by default","noteExpandTags")
 button(page,0,277,434,"Reset notepad window size and position",function()
  d.notesWidth,d.notesHeight=nil,nil
  if G.resetNoteWindow then G.resetNoteWindow() end
 end)
 local hint=label(page,0,328,"Type #quests/rogue or #people>merlin in a note.\nUse the Tags field for additional tags.\nDelete moves a note to Trash; restore it there.")
 hint:SetWidth(550)
 hint:SetJustifyH("LEFT")
 local function options() GlitterCore:Toggle("GlitterNotepad") end
 SLASH_GLITTERNOTEPAD1="/gnote" SLASH_GLITTERNOTEPAD2="/glitternotepad" SLASH_GLITTERNOTEPAD3="/gbnotes"
 SlashCmdList.GLITTERNOTEPAD=G.toggleNotes
 SLASH_GLITTERNOTEPADOPTIONS1="/gnoteoptions" SlashCmdList.GLITTERNOTEPADOPTIONS=options
 GlitterCore:RegisterModule({id="GlitterNotepad",name="Glitter Notepad",short="Notepad",version=GlitterCore:AddonVersion("GlitterNotepad","1.1.0"),page=panel,db=d,barOpen=G.toggleNotes,closeNotebook=G.closeNotes})
end
G.initialize=init

end)

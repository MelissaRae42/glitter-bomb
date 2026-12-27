local _, G = ...
-- Background, primary text and accent colors.
G.themes = {
 {"Pink Soul", {.045,.015,.06}, {1,.83,.94}, {1,.36,.73}},
 {"Fel Fire", {.025,.08,.04}, {.81,1,.83}, {.46,1,.22}},
 {"Void Bloom", {.095,.04,.18}, {.94,.84,1}, {.78,.53,1}},
 {"Frost", {.02,.085,.16}, {.87,.96,1}, {.33,.87,1}},
 {"Cosmic Orange", {.14,.045,.025}, {1,.9,.78}, {1,.53,.16}},
 {"Moonlight", {.06,.065,.085}, {.92,.94,1}, {.77,.81,.9}},
}
local slots={"Head","Neck","Shoulders","Shirt","Chest","Waist","Legs","Feet",
 "Wrists","Hands","Ring 1","Ring 2","Trinket 1","Trinket 2","Back","Main hand","Off hand","Ranged","Tabard"}
function G.durability()
 local total,cap,worst=0,0,1
 local rows={}
 for slot,name in ipairs(slots) do
  local n,m=GetInventoryItemDurability(slot)
  if n and m and m>0 then
   total,cap=total+n,cap+m
   worst=math.min(worst,n/m)
   rows[#rows+1]=("%s    %d / %d  (%d%%)"):format(name,n,m,math.floor(100*n/m))
  end
 end
 if cap==0 then return "N/A",{"No equipped gear with durability."} end
 local color=worst<=.2 and "ff6363" or worst<=.5 and "ffbf50" or "75efa9"
 table.insert(rows,1,("Overall %d / %d    •    Lowest %d%%"):format(total,cap,math.floor(100*worst)))
 return "|cff"..color..math.floor(100*total/cap).."%|r",rows
end

G.fonts={
 {"Friz Quadrata","Fonts\\FRIZQT__.TTF"},
 {"Arial Narrow","Fonts\\ARIALN.TTF"},
 {"Morpheus","Fonts\\MORPHEUS.TTF"},
 {"Skurri","Fonts\\skurri.ttf"},
}

local function formatClock(hour,minute,military)
 if not hour or not minute then return "--:--" end
 if military then return ("%02d:%02d"):format(hour,minute) end
 return ("%d:%02d %s"):format((hour+11)%12+1,minute,hour<12 and "AM" or "PM")
end
function G.clock(d)
 local now=date("*t")
 local localTime=formatClock(now.hour,now.min,d.clock24)
 local h,m=GetGameTime()
 local realmTime=formatClock(h,m,d.clock24)
 return d.realmClock and realmTime or localTime,
  {"Local   "..localTime,"Realm   "..realmTime,date("%A, %B %d")}
end

local function rounded(value)
 if type(value)~="number" or value<0 then return "--" end
 return tostring(math.floor(value+.5))
end
function G.latency(mode)
 local _,_,home,world=GetNetStats()
 local h,w=rounded(home),rounded(world)
 local lines={"Home   "..h.." ms","World   "..w.." ms"}
 if mode=="Home" then return "H "..h.." ms",{lines[1]} end
 if mode=="World" then return "W "..w.." ms",{lines[2]} end
 return "H "..h.."  W "..w.." ms",lines
end
function G.frameRate()
 local fps=GetFramerate()
 local detail=type(fps)=="number" and fps>0 and ("Frame time   %.1f ms"):format(1000/fps) or "Frame time unavailable"
 return rounded(fps).." FPS",{detail}
end

function G.money()
 local copper=GetMoney()
 local g,s,c=math.floor(copper/10000),math.floor(copper/100)%100,copper%100
 local amount=("|cffffd35c%dg|r |cffd9e2eb%ds|r |cffffa26c%dc|r"):format(g,s,c)
 return amount,{"Gold   "..g,"Silver   "..s,"Copper   "..c}
end

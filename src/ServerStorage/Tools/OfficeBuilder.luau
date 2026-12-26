-- Path:     ServerStorage.Tools.OfficeBuilder (ModuleScript)
-- Purpose:  Editor tool that rebuilds the whole Office from numbers. Never runs in the game.
-- Use:      in the Studio command bar:  require(game.ServerStorage.Tools.OfficeBuilder:Clone())()
-- Then run LandmarksBuilder, which adds the impossible rooms.
-- WARNING:  it deletes and replaces everything in Workspace.Map.Office except Interactables and Markers.
-- Coordinates: x runs west to east, 0 to 160. z runs north to south, 0 to 112. The floor is at y = 0.
return function()
local office=workspace.Map.Office
local SS=game:GetService("ServerStorage")
for _,n in {"Static","Modules","Lights","Doors"} do office[n]:ClearAllChildren() end
SS.MapModules:ClearAllChildren()
local C3=Color3.fromRGB
local WALL,TRIM,CARPET=C3(196,188,150),C3(120,112,88),C3(112,108,96)
local BEIGE,WOOD,DARK,METAL=C3(168,160,136),C3(140,112,80),C3(40,40,42),C3(120,122,120)
local M=Enum.Material
local H=11 -- ceiling height
local small={CastShadow=false}
local function V(x,y,z) return Vector3.new(x,y,z) end
local function container(class,n,p) local f=Instance.new(class) f.Name=n f.Parent=p return f end
local function part(p,n,size,cf,color,mat,o) local b=Instance.new("Part") b.Name=n b.Anchored=true b.Size=size b.CFrame=if typeof(cf)=="Vector3" then CFrame.new(cf) else cf b.Color=color b.Material=mat or M.SmoothPlastic b.TopSurface=Enum.SurfaceType.Smooth b.BottomSurface=Enum.SurfaceType.Smooth if o then for k,v in o do b[k]=v end end b.Parent=p return b end
local shell=container("Folder","Shell",office.Static)
local furn=container("Folder","Furniture",office.Static) furn:AddTag("ReachThrough")
local counts={}
local function nm(a) counts[a]=(counts[a] or 0)+1 return string.format("%s_%02d",a,counts[a]) end

local function door(name,cf,locked,parent)
	local m=Instance.new("Model") m.Name=name m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
	local col=if locked then C3(96,50,44) else C3(120,96,66)
	local bl=part(m,"Blocker",V(6,8,.5),cf,col,M.Wood,{Transparency=1,CastShadow=false})
	part(m,"Leaf",V(6,8,.3),cf,col,M.Wood,{CanCollide=false,CanQuery=false,CanTouch=false})
	local pm=Instance.new("PathfindingModifier") pm.Label="Door" pm.PassThrough=not locked pm.Parent=bl
	m.PrimaryPart=bl m:SetAttribute("IsOpen",false) m:SetAttribute("IsLocked",locked) m:SetAttribute("SwingDirection",1)
	m:AddTag("Door") m.Parent=parent or office.Doors
end

-- axis "x": the wall runs along x at a fixed z. axis "z": along z at a fixed x.
-- openings: { position, "open" | "door" | "locked", doorName }. Openings are 6 wide and 8 tall.
local function wall(p,axis,fixed,a,b,openings,glass)
	local alongX=axis=="x"
	local function seg(s,e,y0,y1,isGlass)
		if e-s<.05 then return end
		local mid,len=(s+e)/2,e-s
		local pos=if alongX then V(mid,(y0+y1)/2,fixed) else V(fixed,(y0+y1)/2,mid)
		local function size(t,h) return if alongX then V(len,h,t) else V(t,h,len) end
		if isGlass then part(p,nm("Glass"),size(.2,y1-y0),pos,C3(170,190,180),M.Glass,{Transparency=.7,CastShadow=false}) return end
		part(p,nm("Wall"),size(1,y1-y0),pos,WALL,M.Plaster)
		if y0==0 then part(p,nm("Skirting"),size(1.15,.5),V(pos.X,.25,pos.Z),TRIM,M.Wood,{CastShadow=false,CanCollide=false}) end
	end
	local function solid(s,e) if glass then seg(s,e,0,2.5) seg(s,e,2.5,8,true) seg(s,e,8,H) else seg(s,e,0,H) end end
	local cur=a
	for _,o in openings do
		solid(cur,o[1]-3) seg(o[1]-3,o[1]+3,8,H) cur=o[1]+3
		if o[2]~="open" then
			local cf=if alongX then CFrame.new(o[1],4,fixed) else CFrame.new(fixed,4,o[1])*CFrame.Angles(0,math.rad(90),0)
			door(o[3],cf,o[2]=="locked",if p:GetAttribute("ModuleId") then p else nil)
		end
	end
	solid(cur,b)
end

local function lightBank(name,x,z,on,flick,parent,shadow)
	local m=Instance.new("Model") m.Name=name
	local pn=part(m,"Panel",V(6,.15,2.5),V(x,H-.08,z),C3(255,248,214),M.Neon,{CastShadow=false,CanCollide=false})
	local l=Instance.new("SurfaceLight") l.Name="Light" l.Face=Enum.NormalId.Bottom l.Angle=150 l.Range=24 l.Brightness=1.6 l.Color=C3(255,240,190) l.Shadows=shadow==true l.Parent=pn
	m.PrimaryPart=pn m:SetAttribute("IsPowered",on) m:SetAttribute("IsFlickering",flick==true) m:AddTag("LightBank") m.Parent=parent or office.Lights
end

local function slab(p,x0,z0,x1,z1,col,mat)
	local s=V(x1-x0,1,z1-z0)
	part(p,nm("Floor"),s,V((x0+x1)/2,-.5,(z0+z1)/2),col or CARPET,mat or M.Carpet)
	part(p,nm("Ceiling"),s,V((x0+x1)/2,H+.5,(z0+z1)/2),C3(205,200,178),M.Plaster)
end

local rooms={ -- name, x0,z0,x1,z1, colour, material, lights {x, z, powered, flickering, shadows}
	{"Stairwell",0,0,24,32,C3(120,120,115),M.Concrete,{{12,16,true}}},
	{"StartDesks",24,0,72,32,false,false,{{36,16,true},{60,16,true,false,true}}},
	{"MeetingA",72,0,96,32,false,false,{{84,16,true}}},
	{"MeetingB",96,0,120,32,false,false,{{108,16,false}}},
	{"ManagerOffice",120,0,160,32,C3(92,74,62),false,{{140,16,true,true}}},
	{"NorthCorridor",0,32,160,44,false,false,{{12,38,true},{36,38,true},{60,38,true,true},{84,38,true},{108,38,true},{132,38,true,true},{152,38,true}}},
	{"WestCorridor",0,44,12,76,false,false,{{6,60,true}}},
	{"CubicleHall",12,44,100,76,false,false,{{24,52,true},{24,68,true},{44,52,true},{44,68,false},{64,52,true,true},{64,68,true},{86,52,true},{86,68,true}}},
	{"HiddenMeetingRoom",100,44,124,76,false,false,{{112,60,true}}},
	{"CopyRoom",124,44,148,76,C3(150,148,138),M.Slate,{{136,60,true}}},
	{"EastCorridor",148,44,160,76,false,false,{{154,60,false}}},
	{"SouthCorridorWest",0,76,48,88,false,false,{{12,82,true},{36,82,true}}},
	{"SouthCorridorEast",112,76,160,88,false,false,{{124,82,false},{148,82,false}}},
	{"BreakRoom",0,88,40,112,C3(170,168,155),M.CeramicTiles,{{12,100,true},{30,100,true}}},
	{"BreakerRoom",120,88,160,112,C3(105,105,102),M.Concrete,{{140,100,true,true}}},
}
for _,r in rooms do
	local m=container("Model",r[1],shell)
	slab(m,r[2],r[3],r[4],r[5],r[6],r[7])
	for i,l in r[8] do lightBank(string.format("%s_Light_%02d",r[1],i),l[1],l[2],l[3],l[4],nil,l[5]) end
end

local w=container("Model","Walls",shell)
wall(w,"x",0,0,160,{}) wall(w,"x",112,0,40,{}) wall(w,"x",112,120,160,{}) wall(w,"z",0,0,112,{}) wall(w,"z",160,0,112,{})
wall(w,"x",32,0,24,{}) wall(w,"x",32,24,72,{{40,"open"},{60,"open"}})
wall(w,"x",32,72,96,{{84,"door","MeetingA_Door_01"}},true) wall(w,"x",32,96,120,{{108,"door","MeetingB_Door_01"}},true)
wall(w,"x",32,120,160,{{140,"door","ManagerOffice_Door_01"}})
wall(w,"x",44,12,100,{{30,"open"},{82,"open"}}) wall(w,"x",44,100,108,{}) wall(w,"x",44,116,124,{}) wall(w,"x",44,124,148,{{136,"door","CopyRoom_Door_01"}})
wall(w,"x",76,12,100,{{30,"open"}}) wall(w,"x",76,100,148,{})
wall(w,"x",88,0,48,{{12,"door","BreakRoom_Door_01"},{32,"door","BreakRoom_Door_02"}}) wall(w,"x",88,112,160,{{140,"door","BreakerRoom_Door_01"}})
wall(w,"z",24,0,32,{{20,"locked","Stairwell_ExitDoor"}}) wall(w,"z",72,0,32,{}) wall(w,"z",96,0,32,{{24,"door","MeetingB_Door_02"}}) wall(w,"z",120,0,32,{{24,"door","ManagerOffice_Door_02"}})
wall(w,"z",12,44,76,{{60,"open"}}) wall(w,"z",100,44,76,{}) wall(w,"z",124,44,76,{}) wall(w,"z",148,44,76,{{60,"door","CopyRoom_Door_02"}})
wall(w,"z",40,88,112,{}) wall(w,"z",120,88,112,{})

-- Swappable pieces. Same ModuleId = same place. The spare variant waits in ServerStorage.MapModules.
local function module(id,variant,parent)
	local m=container("Model",id.."_"..variant,parent)
	m:SetAttribute("ModuleId",id) m:SetAttribute("Variant",variant)
	return m
end
local ms=module("SouthCorridorMiddle","Short",office.Modules)
slab(ms,48,76,112,88) wall(ms,"x",88,48,112,{})
lightBank("SouthCorridorMiddle_Light_01",64,82,true,false,ms) lightBank("SouthCorridorMiddle_Light_02",92,82,true,true,ms)
local ml=module("SouthCorridorMiddle","Long",SS.MapModules)
slab(ml,48,76,60,136) slab(ml,60,124,100,136) slab(ml,100,76,112,136)
wall(ml,"z",60,76,124,{}) wall(ml,"x",124,60,100,{}) wall(ml,"z",100,76,124,{}) wall(ml,"z",48,88,136,{}) wall(ml,"x",136,48,112,{}) wall(ml,"z",112,88,136,{})
for i,l in {{54,82},{54,106},{54,130},{80,130},{106,130},{106,106},{106,82}} do lightBank(string.format("SouthCorridorMiddle_Light_%02d",i),l[1],l[2],true,i==4,ml) end
wall(module("HiddenRoomWall","Sealed",office.Modules),"x",44,108,116,{})
wall(module("HiddenRoomWall","Door",SS.MapModules),"x",44,108,116,{{112,"door","HiddenMeetingRoom_Door_01"}})

-- Furniture, one Model per item
local function item(n,cf,parts) local m=container("Model",nm(n),furn) for _,q in parts do part(m,q[1],q[2],cf*CFrame.new(q[3]),q[4],q[5],q[6]) end end
local flip=CFrame.Angles(0,math.pi,0)
local function yaw(d) return CFrame.Angles(0,math.rad(d),0) end
local function at(x,z) return CFrame.new(x,0,z) end
local function chair(cf) item("Chair",cf,{{"Seat",V(2,.3,2),V(0,1.9,0),DARK,M.Fabric},{"Back",V(2,2.4,.3),V(0,3.2,.95),DARK,M.Fabric},{"Post",V(.35,1.7,.35),V(0,1,0),METAL,M.Metal,small},{"Base",V(1.8,.2,1.8),V(0,.1,0),METAL,M.Metal,small}}) end
local function desk(cf,hasScreen) -- 3.6 studs clear underneath, so a crouching player fits
	item("Desk",cf,{{"Top",V(7,.25,3.6),V(0,3.73,0),WOOD,M.Wood},{"SideL",V(.2,3.6,3.6),V(-3.4,1.8,0),BEIGE},{"SideR",V(.2,3.6,3.6),V(3.4,1.8,0),BEIGE}})
	if hasScreen then item("Monitor",cf,{{"Body",V(1.9,1.6,1.5),V(.6,4.75,-.7),BEIGE,nil,small},{"Screen",V(1.5,1.2,.05),V(.6,4.8,.07),DARK,M.Glass,small},{"Keyboard",V(1.7,.12,.6),V(.6,3.92,.9),BEIGE,nil,small}}) end
end
local function cubicle(cf,hasScreen,hasChair)
	item("Partition",cf,{{"Back",V(9,5.6,.3),V(0,2.8,-4),BEIGE,M.Fabric},{"Side",V(.3,5.6,7),V(-4.6,2.8,-.6),BEIGE,M.Fabric}})
	desk(cf*CFrame.new(0,0,-2),hasScreen)
	if hasChair then chair(cf*CFrame.new(.4,0,1.6)*yaw(if hasScreen then 12 else -40)) end
end
for i,x in {23,33,43,58,68,79,89} do cubicle(at(x,64),i%3~=0,i%4~=0) cubicle(at(x,56)*flip,i%2==0,i%3~=1) end
for i,x in {33,45,57} do desk(at(x,8),i~=2) chair(at(x,11.5)) end
local function meeting(x,z) item("MeetingTable",at(x,z),{{"Top",V(6,.3,14),V(0,3.6,0),WOOD,M.Wood},{"Leg",V(2,3.4,9),V(0,1.7,0),DARK}}) end
for _,x in {84,108} do
	meeting(x,14)
	for _,z in {9,14,19} do chair(at(x+4.5,z)*yaw(90)) chair(at(x-4.5,z)*yaw(-90)) end
	item("Whiteboard",at(x,.6),{{"Board",V(9,4.5,.2),V(0,5.5,0),C3(225,225,215)}})
end
meeting(112,62) chair(at(112,72))
desk(at(140,8)*flip,true) chair(at(140,4.5)*flip)
local function shelf(cf) item("Shelf",cf,{{"Body",V(6,7,1.4),V(0,3.5,0),METAL,M.Metal},{"FilesTop",V(5.4,1.4,.3),V(0,4.2,.7),C3(120,90,70),nil,small},{"FilesLow",V(5.4,1.4,.3),V(0,2,.7),C3(90,100,90),nil,small}}) end
shelf(at(128,1.3)) shelf(at(152,1.3)) shelf(at(132,74.7)*flip) shelf(at(141,74.7)*flip) shelf(at(158.7,96)*yaw(-90))
item("Copier",at(127,56)*yaw(90),{{"Body",V(4,3.6,3),V(0,1.8,0),BEIGE},{"Lid",V(4,.5,3),V(0,3.9,0),C3(90,90,86)},{"Lamp",V(.3,.1,.2),V(1.4,4.2,1.2),C3(90,255,120),M.Neon,small}})
item("Counter",at(20,109.7),{{"Base",V(16,3.4,3),V(0,1.7,0),BEIGE},{"Top",V(16.4,.3,3.3),V(0,3.55,0),C3(70,66,60),M.Granite}})
item("Fridge",at(32,109.6),{{"Body",V(3.4,7,3),V(0,3.5,0),C3(205,205,195)}})
item("BreakTable",at(20,99),{{"Top",V(6,.3,6),V(0,3.6,0),C3(200,196,180)},{"Post",V(.6,3.4,.6),V(0,1.7,0),METAL,M.Metal}}) chair(at(20,104)) chair(at(20,94)*flip)
local steps={} for i=1,10 do steps[i]={"Step",V(9,i*.9,1.6),V(0,i*.45,8-i*1.6),C3(130,130,126),M.Concrete} end
item("Stairs",at(6,12),steps)
end

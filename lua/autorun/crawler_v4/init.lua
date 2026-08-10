-- Data Crawler v4.1 — 高精度 + v3 buffer模式(srcds兼容)
local S = CurTime()
local BHOP = false
local BUF = {} -- flush buffer
local BUF_SIZE = 0

local function flush()
	if BUF_SIZE == 0 then return end
	local data = table.concat(BUF)
	file.Append("crawler/speed.csv", data)
	BUF = {}; BUF_SIZE = 0
end
timer.Create("C4Flush", 1, 0, flush)
hook.Add("ShutDown","C4FlushF",flush)

local function append(line)
	BUF_SIZE = BUF_SIZE + 1
	BUF[#BUF+1] = line
	if BUF_SIZE >= 50 then flush() end
end

-- headers (deferred via timer.Simple)
local started = false
local function init()
	if started then return end
	file.CreateDir("crawler")
	started = true
	append(string.format("# %s map=%s mode=%s\n# time,speed2d,speed3d,vx,vy,vz,ground,alive,jump,duck,forward,back,left,right,move,water\n",os.date("%H:%M:%S"),game.GetMap(),GAMEMODE and GAMEMODE.Name or "?"))
	MsgC(Color(100,255,100),"[Data Crawler v4.1] buffer模式\n")
end
timer.Simple(0, function() init() end)
hook.Add("Think","C4Init",function() if not started and CurTime()>2 then init() end end)

-- speed per tick
local lastSW = 0
local function swrite(ply,cmd)
	init()
	local t = CurTime()-S; if t-lastSW < 0.01 then return end; lastSW=t
	local v = ply:GetVelocity(); local b = cmd and cmd:GetButtons() or 0
	append(string.format("%.3f,%d,%.1f,%.1f,%.1f,%.1f,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d\n",
		t, math.floor(v:Length2D()), v:Length(), v.x,v.y,v.z,
		ply:IsOnGround() and 1 or 0, ply:Alive() and 1 or 0,
		bit.band(b,IN_JUMP)~=0 and 1 or 0, bit.band(b,IN_DUCK)~=0 and 1 or 0,
		bit.band(b,IN_FORWARD)~=0 and 1 or 0, bit.band(b,IN_BACK)~=0 and 1 or 0,
		bit.band(b,IN_MOVELEFT)~=0 and 1 or 0, bit.band(b,IN_MOVERIGHT)~=0 and 1 or 0,
		ply:GetMoveType(), ply:WaterLevel()))
end

-- physics changes
local ps = {}
local PKEYS = {"RunSpeed","WalkSpeed","JumpPower","Gravity","StepSize","MaxSpeed","CrouchedWalkSpeed","DuckSpeed","UnDuckSpeed"}
local function pwrite(ply)
	init()
	local sid = ply:SteamID64(); local prev = ps[sid] or {}; local cur = {}
	for _,k in ipairs(PKEYS) do local g = ply["Get"..k]; if g then local v = g(ply); cur[k]=v
		if prev[k] and math.abs((prev[k] or 0)-(v or 0))>0.001 then
			file.Append("crawler/physics.csv", string.format("%.3f,%s,%s,%.2f,%.2f\n", CurTime()-S, ply:Nick(), k, prev[k], v))
	end end end
	ps[sid] = cur
end

-- hooks
hook.Add("SetupMove","C4MV",function(ply,mv,cmd) if BHOP then swrite(ply,cmd) end end)
timer.Create("C4Idle",1,0,function() if BHOP then return end; for _,p in ipairs(player.GetAll()) do swrite(p,nil); pwrite(p) end end)

-- bhop detect
local lbc=0
hook.Add("Think","C4BD",function()
	if CurTime()-lbc<0.5 then return end; lbc=CurTime()
	local a=false; for _,p in ipairs(player.GetAll()) do if p:GetVelocity():Length2D()>300 then a=true; break end end
	if a~=BHOP then BHOP=a; flush(); file.Append("crawler/speed.csv","# BHOP "..(BHOP and "ON" or "OFF").." "..string.format("%.2f\n",CurTime()-S)) end
end)

-- cvar realtime (via buffer)
local cvarBuf = {}
local function cvarAppend(line)
	cvarBuf[#cvarBuf+1] = line
	if #cvarBuf >= 20 then
		file.Append("crawler/cvars.txt", table.concat(cvarBuf))
		cvarBuf = {}
	end
end
local CV = {"sv_airaccelerate","sv_accelerate","sv_friction","sv_maxvelocity","sv_maxspeed","sv_gravity","sv_stepsize","sv_stopspeed","sv_bounce","sv_cheats","sv_alltalk","sbox_godmode","sbox_noclip","sbox_weapons","sbox_playershurtplayers"}
for _,n in ipairs(CV) do cvars.AddChangeCallback(n,function(c,o,nv) cvarAppend(string.format("%.3f,%s,%s,%s\n",CurTime()-S,c,tostring(o),tostring(nv))) end,"cv4") end
timer.Create("C4CvarFlush",2,0,function() if #cvarBuf>0 then file.Append("crawler/cvars.txt",table.concat(cvarBuf)); cvarBuf={} end end)

-- events (via buffer)
local evtBuf = {}
local function evtAppend(line)
	evtBuf[#evtBuf+1] = line
	if #evtBuf >= 20 then
		file.Append("crawler/events.txt", table.concat(evtBuf))
		evtBuf = {}
	end
end
local function E(c,...) local a={}; for _,v in ipairs({...}) do a[#a+1]=tostring(v) end; evtAppend(string.format("%.3f,%s,%s\n",CurTime()-S,c,table.concat(a,","))) end
timer.Create("C4EvtFlush",2,0,function() if #evtBuf>0 then file.Append("crawler/events.txt",table.concat(evtBuf)); evtBuf={} end end)
hook.Add("PlayerSpawn","C4S",function(p) E("SPAWN",p:Nick(),p:SteamID()) end)
hook.Add("PlayerDeath","C4D",function(p,i,a) E("DEATH",p:Nick(),IsValid(a) and a:Nick() or "world") end)
hook.Add("PlayerInitialSpawn","C4J",function(p) E("JOIN",p:Nick(),p:SteamID()) end)
hook.Add("PlayerDisconnected","C4L",function(p) E("LEAVE",p:Nick()); ps[p:SteamID64()]=nil end)
hook.Add("PlayerHurt","C4H",function(p,a,hp) if hp>0 then E("DAMAGE",p:Nick(),hp) end end)
hook.Add("PlayerSay","C4C",function(p,t,tm) E("CHAT",p:Nick(),tm and "[TEAM]" or "",t) end)
hook.Add("OnPlayerChat","C4X",function(p,t) if t and t:sub(1,1)=="!" then E("CMD",p:Nick(),t) end end)
if ulx and ulx.fancyLogAdmin then local o=ulx.fancyLogAdmin; ulx.fancyLogAdmin=function(cp,sl,msg,...) E("ULX",IsValid(cp) and cp:Nick() or "?",msg); if sl then return o(cp,sl,msg,...) end end end

local le=0; timer.Create("C4EC",10,0,function() local c=#ents.GetAll(); if le>0 and c~=le then E("ENTITIES",le.."→"..c) end; le=c end)
hook.Add("ShutDown","C4Sum",function() file.Append("crawler/summary.txt",string.format("%s | map=%s mode=%s dur=%.0fs ents=%d\n",os.date("%H:%M:%S"),game.GetMap(),GAMEMODE and GAMEMODE.Name or "?",CurTime()-S,le)) end)

local lm,lg=game.GetMap(),GAMEMODE and GAMEMODE.Name or "?"
hook.Add("Think","C4Rst",function() local cm=game.GetMap(); local gm=GAMEMODE and GAMEMODE.Name or "?"
	if cm~=lm or gm~=lg then flush(); S=CurTime(); ps={}; le=0; BHOP=false; lm,lg=cm,gm
		E("SESSION",cm,gm) end end)
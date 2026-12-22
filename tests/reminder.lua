local frames, time, count, sound, alertText = {}, 0, 0, 0, ""
local combat, running, coords, pos, near, known, lootable = false,0,true,100,true,true,false
local units, skins, loot = {}, {}, {}
local A,B,C="Creature-A","Creature-B","Creature-C"
local names={[A]="Wolf",[B]="Boar",[C]="Vulture"}
local function nop() end
local methods={}
function methods:GetFrameLevel() return 1 end
local widgets, category = {}, nil
Settings = {
    RegisterCanvasLayoutCategory=function(panel,name)
        assert(name=="Skin Me Maybe")
        return {panel=panel, GetID=function() return 42 end}
    end,
    RegisterAddOnCategory=function(c) category=c end,
    OpenToCategory=function(id) assert(id==42); category.panel:Show() end,
}
function methods:SetShown(v) if self.frameName~="SkinMeMaybeLauncher" then return end if v then self:Show() else self:Hide() end end
function methods:SetEnabled(v) self.enabled=v end
function methods:IsVisible() return self.shown end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetValue(v)
    self.value=v
    if self.OnValueChanged then self:OnValueChanged(v) end
end
function methods:SetScript(key,value) self[key]=value end
local framesSeen={}
local companionPose,mascotTexture,mascotRow
local plate
function methods:GetFont() return "font",12 end
function methods:SetFont(font,size,flags) self.fontFlags=flags end
function methods:SetShadowColor(r,g,b,a) self.shadowAlpha=a end
function methods:CreateTexture()
    return setmetatable({SetTexture=function(self,v)
        if v:find(".tga",1,true) then mascotTexture=self;self.path=v end
    end,SetColorTexture=function(self,r,g,b,a)
        if a==.72 then plate=self end
    end,SetShown=function(self,v) self.visible=v end,SetTexCoord=function(self,x,r,y,b)
        if r-x==.125 and b-y==.25 then mascotRow=y;companionPose=1+8*x end
        if r-x==.25 and b-y==.5 then framesSeen[#framesSeen+1]=1+4*x+8*y end
    end},{__index=function() return nop end})
end
function methods:CreateFontString() if self.frameName=="SkinMeMaybeOptions" then return {SetText=nop,SetPoint=nop} end return self end
function methods:SetText(t) self.text=t; if self.kind~="Button" then alertText=t end end
function methods:EnableMouse(enabled) self.mouse=enabled end
function methods:RegisterForClicks(click) self.click=click end
function methods:SetSize(w,h) self.width=w;self.height=h end
function methods:SetHitRectInsets(l,r,t,b) self.hitLeft=l;self.hitWidth=self.width-l-r;self.hitHeight=self.height-t-b end
function methods:Hide()
    if self.shown and rawget(self,"OnHide") then self:OnHide() end
    self.shown=false
end
function methods:SetFrameStrata(v) self.strata=v end
function methods:StartMoving() self.movingNow=true end
function methods:StopMovingOrSizing() self.movingNow=false end
function methods:Show()
    assert(not combat,self.frameName); self.shown=true
    if self.frameName=="SkinMeMaybeOptions" then self:OnShow() elseif self==frames[2] then count=count+1 end
end
function CreateFrame(kind,name,parent)
    local o=setmetatable({kind=kind,parent=parent,frameName=name or "",shown=false},{__index=function(_,k)
        if k=="Low" or k=="High" or k=="Text" then return nil end
        return methods[k] or nop
    end})
    if name then widgets[name]=o end
    frames[#frames+1]=o
    return o
end
SlashCmdList={}
function PlaySoundFile() PlaySound() end
function PlaySound() assert(not combat); sound=sound+1 end
function GetTime() return time end
function UnitAffectingCombat() return combat end
function InCombatLockdown() return combat end
function UnitIsDeadOrGhost() return false end
function UnitIsDead(u) return units[u]~=nil end
function UnitGUID(u) return units[u] end
function UnitName(u) return names[units[u]] end
function UnitTokenFromGUID(id) for k,v in pairs(units) do if v==id then return k end end end
function UnitPosition(u) if coords then return pos,10,0,1 end end
function GetUnitSpeed() return running end
function CheckInteractDistance() assert(not combat); return near end
function CanLootUnit() return lootable,lootable end
function GetNumLootItems() return #loot>0 and 1 or 0 end
function GetLootSourceInfo() return table.unpack(loot) end
C_SpellBook={IsSpellKnown=function(id) return known and id==8613 end}
UNIT_SKINNABLE_LEATHER="Skinnable"
C_TooltipInfo={GetUnit=function(u)
    local id=units[u]
    local status=skins[id]
    if status=="hidden" then error("restricted tooltip") end
    local c=status=="red" and {r=1,g=.1,b=.1} or {r=1,g=.5,b=0}
    return {guid=id,lines={{leftText=names[id]}, {leftText=status and "Skinnable" or "Corpse",leftColor=c}}}
end}
local f=assert(loadfile("SkinMeMaybe.lua"))
f("SkinMeMaybe")
local ev,ui=frames[1],frames[2]
local function fire(event,...) ev:OnEvent(event,...) end
local function wait(n)
    for i=1,math.floor(n*20+.5) do
        time=time+.05; ev:OnUpdate(.05)
        if ui.shown then ui:OnUpdate(.05) end
    end
end
local function start() combat=true; fire("PLAYER_REGEN_DISABLED") end
local function stop() combat=false; fire("PLAYER_REGEN_ENABLED") end
local function take(...)
    loot={}
    for _,id in ipairs({...}) do loot[#loot+1]=id;loot[#loot+1]=1 end
    fire("LOOT_READY");fire("LOOT_OPENED");fire("LOOT_CLOSED");wait(.4)
end
local function leave(distance) units={}; near=false; pos=pos+(distance or 11); wait(1) end
local function spell(e) fire("UNIT_SPELLCAST_"..e,"player","cast",8613) end
local function cmd(s) SlashCmdList.SKINMEMAYBE(s) end
fire("ADDON_LOADED","SkinMeMaybe")
local cases=0
local function test(name,fn)
    count,sound,combat,running,coords,pos,near,known,lootable=0,0,false,0,true,100,true,true,false
    SkinMeMaybeDB.mode="auto";SkinMeMaybeDB.yards=10;SkinMeMaybeDB.sound=true
    units,skins,loot={mouseover=A},{[A]=true,[B]=true,[C]=true},{}
    fire("PLAYER_ENTERING_WORLD");fn();cases=cases+1;print("PASS",name)
end
test("distance and one shot",function()
    take(A);wait(4);assert(count==0);leave(9);assert(count==0);leave(1)
    assert(count==1 and sound==1 and alertText=="Wolf");wait(8);assert(count==1 and not ui.shown)
end)
test("walk during combat then wait",function()
    start();take(A);leave();wait(22);assert(count==0 and sound==0);stop();wait(.5);assert(count==0);wait(.5);assert(count==1)
end)
test("return before combat ends",function()
    take(A);start();leave();pos=100;stop();wait(2);assert(count==0);leave();assert(count==1)
end)
test("new combat immediately hides banner",function() take(A);leave();assert(ui.shown);start();assert(not ui.shown) end)
test("skinned already",function() take(A);spell("START");units={};spell("SUCCEEDED");take(A);leave();assert(count==0) end)
test("interrupted",function() take(A);spell("START");spell("INTERRUPTED");leave();assert(count==1) end)
test("multi loot",function() units.nameplate1=B;take(A,B);leave();assert(count==1 and alertText:find("2 skinnable")) end)
test("skin one of two",function()
    units.nameplate1=B;take(A,B)
    fire("UNIT_SPELLCAST_SENT","player","Wolf","cast",8613);spell("START");units.mouseover=B
    spell("SUCCEEDED");leave();assert(count==1 and alertText=="Boar")
end)
test("non skinnable",function() skins[A]=false;take(A);leave();assert(count==0) end)
test("low skill",function() skins[A]="red";take(A);leave();assert(count==0) end)
test("no readable tooltip",function() skins[A]="hidden";take(A);leave();assert(count==0) end)
test("delayed tooltip after loot",function() skins[A]=false;take(A);skins[A]=true;wait(.3);leave();assert(count==1) end)
test("another player skins visible corpse",function() take(A);skins[A]=false;wait(1.3);leave();assert(count==0) end)
test("own remaining loot allows a reminder",function() lootable=true;take(A);leave();assert(count==1) end)
test("instance movement",function() coords=false;take(A);wait(1);assert(count==0);near=false;running=7;wait(2);assert(count==1) end)
test("instance return in combat",function() coords=false;take(A);start();running=7;wait(5);running=0;stop();wait(2);assert(count==0) end)
test("combat-restricted tooltip",function() start();skins[A]="hidden";take(A);wait(25);skins[A]=true;pos=120;near=false;stop();wait(1);assert(count==1) end)
test("re-enter combat in grace period",function() start();take(A);leave();stop();wait(.3);start();wait(3);assert(count==0);stop();wait(1);assert(count==1) end)
test("corpse lost during zoning",function() take(A);fire("PLAYER_ENTERING_WORLD");leave();assert(count==0) end)
test("nearby empty corpse",function() wait(.5);leave();assert(count==1) end)
test("distant corpse",function() near=false;wait(.5);leave();assert(count==0) end)
test("non-skinner",function() known=false;fire("SPELLS_CHANGED");take(A);leave();assert(count==0) end)
test("settings and test",function() cmd("sound");cmd("15");take(A);leave(12);assert(count==0);leave(4);assert(count==1 and sound==0);cmd("test");assert(count==2);start();cmd("test");assert(count==2) end)
test("clear",function() take(A);cmd("clear");leave();assert(count==0) end)
test("expiry",function() take(A);start();leave();wait(125);stop();wait(1);assert(count==0) end)
local ignore=frames[3]
test("compact ignore button and click-through banner",function()
    SkinMeMaybeDB.display.style=1;cmd("test")
    assert(ignore.kind=="Button" and ignore.parent==ui and ignore.text=="Ignore")
    assert(ignore.mouse and not ui.mouse and ignore.click=="LeftButtonDown")
    assert(ignore.width==60 and ignore.height==24 and ignore.hitWidth==72 and ignore.hitHeight==36)
end)
test("instant dismissal with no repeat",function()
    take(A);leave();assert(ui.shown);ignore:OnClick("LeftButton");assert(not ui.shown)
    units.mouseover=A;near=true;take(A);leave();wait(6);assert(count==1 and sound==1)
end)
test("ignore a group and preserve a separate pending alert",function()
    units.nameplate1=B;take(A,B);leave(6)
    units.mouseover=C;near=true;take(C);leave(5)
    assert(ui.shown and alertText=="2 skinnable corpses");ignore:OnClick("LeftButton")
    assert(not ui.shown);leave(6);wait(2);assert(count==2 and ui.shown and alertText=="Vulture")
end)
test("ignore preview keeps pending corpse",function()
    take(A);cmd("test");ignore:OnClick("LeftButton");assert(not ui.shown)
    leave();assert(ui.shown and count==2 and alertText=="Wolf")
end)
local function widget(key) return assert(widgets["SkinMeMaybe"..key]) end
local function click(key)
    local button=widget(key)
    assert(button.enabled~=false)
    button:OnClick()
end
test("native settings registration and shortcuts",function()
    assert(category.panel==widget("Options"))
    for _,c in ipairs({"","settings","options"}) do
        cmd(c); assert(category.panel.shown); category.panel:Hide()
    end
    cmd("status"); assert(not category.panel.shown)
end)
test("mode switching checks profession and clears pending",function()
    cmd(""); take(A); click("Off"); leave(); assert(count==0)
    assert(not widget("Off").enabled and SkinMeMaybeDB.mode=="off")
    known=false; click("Auto"); near=true; units.mouseover=A; take(A); leave(); assert(count==0)
    click("On"); near=true; units.mouseover=A; take(A); leave(); assert(count==1)
end)
test("distance slider, arrows and chat stay in sync",function()
    cmd(""); local s=widget("Distance"); s:SetValue(17.8); assert(s.value==18)
    click("Plus"); assert(SkinMeMaybeDB.yards==19)
    click("Minus"); assert(s.value==18)
    cmd("40"); assert(s.value==40 and not widget("Plus").enabled)
    cmd("5"); assert(s.value==5 and not widget("Minus").enabled)
    cmd("14"); take(A); leave(13); assert(count==0); leave(1); assert(count==1)
end)
test("sound checkbox and preview",function()
    cmd(""); local s=widget("Sound"); assert(s.checked)
    s:SetChecked(false); click("Sound"); click("Preview"); assert(count==1 and sound==0)
    cmd("sound"); assert(s.checked); click("Preview"); assert(count==2 and sound==1)
end)
test("clear pending from settings",function()
    cmd(""); take(A); click("Clear"); leave(); assert(count==0)
end)
test("restore defaults",function()
    cmd(""); cmd("sound"); cmd("30"); click("Off"); click("Defaults")
    assert(widget("Sound").checked and widget("Distance").value==10)
    assert(SkinMeMaybeDB.mode=="auto" and not widget("Auto").enabled)
end)
test("combat blocks settings and preview",function()
    category.panel:Hide(); start(); cmd(""); click("Preview")
    assert(not category.panel.shown and count==0 and sound==0); stop()
end)
test("beta 2 resets old preferences once",function()
    SkinMeMaybeDB={mode="on",sound=false,yards=29}
    fire("ADDON_LOADED","SkinMeMaybe"); cmd("")
    local d=SkinMeMaybeDB
    assert(d.mode=="auto" and d.yards==10 and d.sound and not d.minimap)
    assert(d.display.style==4 and d.display.motion~=false and d.display.tone==9)
    assert(d.display.pool[1]==false)
    for i=2,8 do assert(d.display.pool[i]~=false) end
end)
test("beta 2 saves subsequent edits",function()
    local d=SkinMeMaybeDB
    d.mode,d.sound,d.yards,d.display.style,d.display.tone="on",false,29,2,6
    fire("ADDON_LOADED","SkinMeMaybe");cmd("")
    assert(SkinMeMaybeDB.display.style==2 and SkinMeMaybeDB.display.tone==6)
    assert(widget("Distance").value==29 and not widget("On").enabled and not widget("Sound").checked)
end)
test("invalid saved settings recover",function()
    SkinMeMaybeDB={preferencesVersion=2,mode="oops",sound=1,yards=88}
    fire("ADDON_LOADED","SkinMeMaybe"); cmd("")
    assert(widget("Distance").value==40 and not widget("Auto").enabled and widget("Sound").checked)
end)
local played={}
function PlaySoundFile(path,channel) PlaySound(); played[#played+1]={path,channel} end
test("custom sounds and off",function()
    cmd("");click("Customize");click("Tone9")
    click("Channel")
    for i=2,8 do click("Tone"..i);click("Listen");assert(played[i-1][2]=="Master") end
    click("Tone10");click("Test");assert(ui.shown and #played==7 and sound==7)
end)
test("random pool never repeats and retains one choice",function()
    click("Defaults")
    for i=2,6 do click("Tone"..i) end
    for i=1,20 do
        click("Listen")
        if i>1 then assert(played[#played][1]~=played[#played-1][1]) end
    end
    click("Tone7");click("Tone8");click("Listen")
    assert(played[#played][1]:find("Pop.mp3"))
    click("Tone9");assert(SkinMeMaybeDB.display.tone==1)
end)
test("styles, size and position",function()
    click("Defaults")
    for i=2,4 do click("Style"..i);assert(ui.shown and SkinMeMaybeDB.display.style==i) end
    wait(.2)
    click("Motion");assert(SkinMeMaybeDB.display.motion==false)
    wait(.2)
    click("sizeUp");click("opacityDown");click("Move");assert(ui.mouse)
    UIParent={GetCenter=function() return 500,300 end}
    ui.GetCenter=function() return 500,400 end
    assert(ui.strata=="FULLSCREEN_DIALOG" and ui.hitLeft==-88 and ui.hitWidth==444)
    ui:OnMouseDown("RightButton");assert(not rawget(ui,"movingNow"))
    ui:OnMouseDown("LeftButton");assert(ui.movingNow)
    ui:OnMouseUp("LeftButton");assert(not ui.movingNow and ui.hitLeft==0)
    local p=SkinMeMaybeDB.display
    assert(not ui.mouse and p.x==50 and p.y==140 and p.opacity==90)
    click("Center");assert(p.x==0 and p.y==155)
end)
test("move command and combat cancellation",function()
    cmd("move");assert(ui.shown and ui.mouse)
    ui:OnMouseDown("LeftButton");start()
    assert(not ui.shown and not ui.mouse and not ui.movingNow)
    cmd("move");assert(not ui.shown);stop()
end)
test("move preview holds pending alerts until release",function()
    take(A);cmd("move");leave();assert(count==1 and ui.mouse)
    ui:OnMouseDown("LeftButton");ui:OnMouseUp("LeftButton");wait(.5)
    assert(count==2 and ui.shown and not ui.mouse)
end)
test("cooldown leaves visuals active",function()
    click("Defaults")
    for i=1,20 do click("delayUp") end
    take(A);leave();wait(6);near=true;units.mouseover=B;take(B);leave()
    assert(count==2 and sound==1)
    click("Defaults")
end)

test("Misa dismiss follows the wider label and caps at 204",function()
    cmd("");click("Defaults")
    local widths, x={120,68}
    ui.GetStringWidth=function() return table.remove(widths,1) end
    ignore.SetPoint=function(_,a,b,c,d) if a=="LEFT" then x=d end end
    click("Test");assert(x==171)
    widths={82,177};click("Test");assert(x==228)
    widths={81,350};click("Test");assert(x==255)
    ui.GetStringWidth=nil;ignore.SetPoint=nil;click("Defaults");click("Test")
end)
test("Misa pose sequence, still mode and Classic restore",function()
    cmd("");click("Defaults");click("Style1");framesSeen={};click("Style4")
    assert(ignore.width==24)
    wait(1.5)
    assert(table.concat(framesSeen,","):gsub("%.0","")=="1,2,3,4,5,4")
    click("Motion");framesSeen={};wait(3);assert(#framesSeen==0)
    click("Style1");assert(ignore.width==60);click("Defaults")
end)
test("Misa celebrates only the displayed skin",function()
    cmd("");click("Defaults");click("Test");wait(6)
    take(A);leave();units.mouseover=B;spell("START");spell("SUCCEEDED")
    assert(alertText=="Wolf")
    units.mouseover=A;spell("START");spell("SUCCEEDED")
    assert(alertText=="Nice work, nya!");wait(.1);assert(framesSeen[#framesSeen]==6);wait(1.3);assert(not ui.shown)
    click("Defaults")
end)
local dots,rot,rad={},false,100
Minimap={GetFrameLevel=function() return 1 end,GetCenter=function() return 100,100 end,GetEffectiveScale=function() return 2 end,GetWidth=function() return 200 end,GetHeight=function() return 200 end,GetZoom=function() return 4 end}
function Minimap:CreateTexture()
    local t=setmetatable({SetPoint=function(self,_,map,anchor,x,y) self.x,self.y=x,y end,
        Show=function(self) self.visible=true end,Hide=function(self) self.visible=false end},{__index=function() return nop end})
    dots[#dots+1]=t
    return t
end
C_Minimap={GetViewRadius=function() return rad end}
function GetCVar() return rot and "1" or "0" end
function GetPlayerFacing() return math.pi/2 end
local function pin(on)
    cmd("");widget("Minimap"):SetChecked(on);click("Minimap")
end
test("pin defaults off and no fake marker for previews",function()
    cmd("");click("Defaults");assert(not widget("Minimap").checked)
    take(A);leave();assert(#dots==0)
    pin(true);click("Preview");assert(#dots==0)
end)
test("pin tracks zoom, facing and dismissal",function()
    take(A);leave();local t=dots[1]
    assert(t.visible and t.x==0 and t.y==-11)
    rad=50;wait(.3);assert(t.y==-22)
    rot=true;wait(.3);assert(t.x==-22 and math.abs(t.y)<.01)
    rot=false;rad=100;ignore:OnClick();assert(not t.visible)
end)
test("pin survives fade, hides in combat and clears on skin",function()
    take(A);leave();wait(6);assert(dots[1].visible)
    start();assert(not dots[1].visible);stop();wait(.3);assert(dots[1].visible)
    units.mouseover=A;spell("START");spell("SUCCEEDED");assert(not dots[1].visible)
end)
test("pin missing coordinates and expiry",function()
    coords=false;take(A);leave();assert(not dots[1].visible)
    coords=true;units.mouseover=B;near=true;take(B);leave();wait(2);assert(dots[1].visible)
    wait(31);assert(not dots[1].visible)
end)
test("pin fallback zoom, clamp, clear and toggle",function()
    rad=nil;take(A);leave(150);assert(dots[1].y==-93)
    click("Clear");assert(not dots[1].visible)
    units.mouseover=B;near=true;take(B);leave();wait(2);assert(dots[1].visible)
    pin(false);assert(not dots[1].visible);rad=100
end)

test("group pins clear separately and reset on zone change",function()
    pin(true);units.nameplate1=B;take(A,B);leave()
    assert(dots[1].visible and dots[3].visible)
    units.mouseover=A;spell("START");spell("SUCCEEDED")
    assert(dots[1].visible and not dots[3].visible)
    fire("PLAYER_LEAVING_WORLD");assert(not dots[1].visible)
    click("Defaults");assert(not SkinMeMaybeDB.minimap)
end)

test("minimap button opens settings and hides independently",function()
    local b=widget("Launcher")
    assert(b.shown and b.parent==Minimap)
    category.panel:Hide();click("Launcher");assert(category.panel.shown)
    pin(true)
    local toggle=widget("ShowLauncher")
    assert(toggle.checked)
    toggle:SetChecked(false);click("ShowLauncher")
    assert(not b.shown and SkinMeMaybeDB.minimap)
    fire("ADDON_LOADED","SkinMeMaybe")
    assert(not b.shown)
    category.panel:Hide();cmd("");assert(category.panel.shown)
    toggle:SetChecked(true);click("ShowLauncher");assert(b.shown)
    category.panel:Hide();start();click("Launcher");assert(not category.panel.shown);stop()
end)
test("minimap drag saves position and defaults restore it",function()
    GameTooltip={Hide=nop}
    function GetCursorPosition() return 400,200 end
    local b=widget("Launcher")
    b:OnDragStart();b:OnUpdate();b:OnDragStop()
    assert(SkinMeMaybeDB.rimX==1 and SkinMeMaybeDB.rimY==0)
    assert(not rawget(b,"OnUpdate"))
    cmd("");click("Defaults")
    assert(b.shown and not SkinMeMaybeDB.rimX and not SkinMeMaybeDB.minimap)
end)


local alt=false
function IsAltKeyDown() return alt end
local function toggle(k,v)
    widget(k):SetChecked(v);click(k)
end
test("Alt-drag a live reminder, hold past fade and release Alt first",function()
    cmd("");click("Defaults");take(A);leave()
    assert(ui.shown and not ui.mouse)
    ui:OnMouseDown("LeftButton");assert(not ui.movingNow)
    alt=true;wait(.15);assert(ui.mouse and ui.hitLeft==-88)
    ui:OnMouseDown("LeftButton");alt=false;wait(6)
    assert(ui.movingNow and ui.shown and ui.mouse)
    ui:OnMouseUp("LeftButton")
    local p=SkinMeMaybeDB.display
    assert(not ui.mouse and ui.shown and p.x==0 and p.y==100)
    wait(2.5);assert(not ui.shown)
end)
test("locked preview, shortcut and live reminder",function()
    cmd("");click("Defaults");toggle("locked",true)
    assert(not widget("Move").enabled and not widget("Center").enabled)
    cmd("move");assert(not ui.shown)
    alt=true;take(A);leave();assert(ui.shown and not ui.mouse)
    ui:OnMouseDown("LeftButton");assert(not ui.movingNow)
    fire("ADDON_LOADED","SkinMeMaybe");assert(SkinMeMaybeDB.display.locked)
    toggle("locked",false);assert(ui.mouse)
    alt=false;wait(.15);assert(not ui.mouse)
end)
test("combat interrupts Alt-drag without saving",function()
    cmd("");click("Defaults");alt=true;cmd("test")
    ui:OnMouseDown("LeftButton");assert(ui.movingNow);start()
    assert(not ui.shown and not ui.mouse and not ui.movingNow)
    assert(SkinMeMaybeDB.display.y==155)
    stop();alt=false
end)
test("contrast controls preview silently and respect styles",function()
    cmd("");click("Defaults")
    assert(widget("shadow").checked and widget("outline").checked and not widget("backdrop").checked)
    toggle("backdrop",true);assert(plate.visible and ui.shown and sound==0)
    toggle("outline",false);toggle("shadow",false)
    assert(ui.fontFlags=="" and ui.shadowAlpha==0)
    click("Style1");assert(not plate.visible and not widget("backdrop").enabled)
    click("Style2");assert(plate.visible and widget("backdrop").enabled)
    click("Style3");assert(not plate.visible)
    click("Defaults")
end)

function methods:GetText() return self.text end
test("personality cycle and alternative mascots",function()
    cmd("");click("Defaults");click("More")
    local p=SkinMeMaybeDB.display
    assert(p.personality==2 and p.buddy==1)
    click("Personality");assert(not p.motion)
    click("Personality");assert(p.personality==3)
    for i=2,4 do click("Buddy");assert(p.buddy==i); wait(4) end
    click("Buddy");assert(p.buddy==5);click("Buddy");click("Return");wait(6)
    take(A);leave();wait(3);frames[3]:OnClick();assert(ui.shown);wait(1);assert(not ui.shown)
end)
test("persistent resumes silently after combat, survives missing token",function()
    click("Defaults");toggle("persistent",true);take(A);leave();wait(11);assert(ui.shown)
    start();wait(2);assert(not ui.shown);stop();wait(1);assert(ui.shown and sound==1)
    units.mouseover=A;skins[A]="hidden";wait(2);assert(ui.shown)
    skins[A]=false;wait(1.3);assert(not ui.shown)
end)
test("distance and cutoff with unavailable coordinates",function()
    click("Defaults");toggle("distance",true);click("rangeUp")
    take(A);leave();assert(alertText:find("~11 yd"))
    coords=false;wait(.3);assert(alertText=="Wolf");coords=true;leave(50);assert(not ui.shown)
end)
test("persistent grouped alert clears only matched skins",function()
    click("Defaults");toggle("persistent",true);units.nameplate1=B;take(A,B);leave()
    units.mouseover=B;spell("START");spell("SUCCEEDED");wait(1);assert(alertText=="Wolf")
    units.mouseover=A;spell("START");spell("SUCCEEDED");wait(2);assert(not ui.shown)
end)
test("sharing opt in restores personal options",function()
    click("Defaults");local old=SkinMeMaybeDB.display
    toggle("useShared",true);click("durationUp");assert(old.duration==5 and SkinMeMaybeSharedDB.display.duration==6)
    toggle("useShared",false);click("durationDown");assert(old.duration==4 and SkinMeMaybeSharedDB.display.duration==6)
    toggle("useShared",true);click("durationUp");assert(SkinMeMaybeSharedDB.display.duration==7)
    toggle("useShared",false)
end)
test("custom message sanitization and independent font and contrast",function()
    click("Defaults");click("More");widget("Words"):SetText("Hi|;Boo");click("Save")
    assert(not widget("plateDown").enabled);toggle("backdrop",true);click("fontUp");click("plateDown")
    local p=SkinMeMaybeDB.display
    assert(p.words=="Hi;Boo" and p.font==105 and p.size==100 and p.plate==68 and p.opacity==100)
    click("Return");click("Defaults")
end)
test("duration and alert gap",function()
    click("Defaults");click("durationDown");click("durationDown")
    SkinMeMaybeDB.display.cooldown=8
    take(A);leave();wait(2.5);assert(not ui.shown)
    units.mouseover=B;near=true;take(B);leave();assert(count==1);wait(5);assert(count==2)
    click("Defaults")
end)
test("persistent survives preview and clears on dismissal",function()
    click("Defaults");toggle("persistent",true);take(A);leave();cmd("test");wait(6)
    assert(ui.shown and alertText=="Wolf");frames[3]:OnClick();wait(2);assert(not ui.shown)
    click("Defaults")
end)
test("welcome appears once and links to beta options",function()
    local box=widget("Welcome")
    assert(SkinMeMaybeTips140.characterSeen)
    click("WelcomeList")
    assert(not box.shown and widget("LabPage").shown and widget("Options").shown)
    click("LabBack");click("ChecklistOpen")
    toggle("Check1",true);click("ChecklistBack");assert(not widget("Checklist").shown)
    click("ChecklistOpen");assert(widget("Check1").checked)
    click("ListReset");assert(not widget("Check1").checked and SkinMeMaybeTips140.characterSeen)
    click("ChecklistBack");fire("PLAYER_ENTERING_WORLD");assert(not box.shown and widget("Welcome")==box)
end)
test("welcome waits for combat and defaults preserve checks",function()
    SkinMeMaybeTips140.characterSeen=nil
    start();fire("PLAYER_ENTERING_WORLD");assert(not SkinMeMaybeTips140.characterSeen)
    stop();assert(widget("Welcome").shown);click("WelcomeSettings")
    click("ChecklistOpen");toggle("Check14",true);click("ChecklistBack");click("Defaults")
    fire("ADDON_LOADED","SkinMeMaybe");fire("PLAYER_ENTERING_WORLD");click("ChecklistOpen")
    assert(not widget("Welcome").shown and widget("Check14").checked)
    click("ChecklistBack")
end)
test("duration disabled while persistent and direction arrow absent",function()
    cmd("");click("Defaults");click("More")
    assert(not widgets.SkinMeMaybearrow)
    toggle("persistent",true);assert(not widget("durationUp").enabled)
    toggle("persistent",false);assert(widget("durationUp").enabled)
    click("Return")
end)
test("expressive waits ten seconds to sleep",function()
    cmd("");click("Defaults");click("More");click("Personality");click("Personality")
    toggle("persistent",true);click("Return");wait(6);take(A);leave();wait(8.7)
    assert(ui.shown and companionPose~=6);wait(1);assert(companionPose==6)
    click("Defaults")
end)
local model,failModel,loads=nil,false,0
function methods:SetUnit(token)
    assert(token=="player" and not combat)
    model=self;loads=loads+1
    if failModel then return false end
    return true
end
function methods:SetPortraitZoom(v) self.zoom=v end
function methods:SetFacing(v) self.face=v end
function methods:SetAnimation(v) self.anim=v end
function methods:FreezeAnimation(v) self.anim=-1 end
test("character uses current player and refreshes gear and form",function()
    cmd("");click("Defaults");click("Lab");click("Player")
    assert(model.shown and model.mouse==false and model.zoom==0 and model.anim==84)
    click("View");click("turnUp");click("modelSizeUp");click("Bubble")
    assert(model.zoom==1 and model.width==136 and model.face==math.rad(15) and not SkinMeMaybeDB.display.bubble)
    local n=loads
    fire("PLAYER_EQUIPMENT_CHANGED");wait(.3);fire("UPDATE_SHAPESHIFT_FORM");wait(.3)
    assert(loads==n+2)
    click("Player");assert(not model.shown and SkinMeMaybeDB.display.buddy==1)
    click("LabBack");click("Defaults")
end)
test("character gestures and combat hide",function()
    click("Lab");click("Player");click("React");assert(model.anim==67)
    wait(2.4);assert(model.anim==84);click("React");assert(model.anim==-1)
    start();assert(not model.shown);stop();click("LabBack");click("Defaults")
end)
test("model failure keeps alert functional",function()
    failModel=true;click("Lab");click("Player");assert(ui.shown and not model.shown)
    failModel=false;click("PlayerTest");assert(model.shown)
    click("LabBack");click("Defaults")
end)
local normalLoot=CanLootUnit
test("unavailable status retries before reminding",function()
    CanLootUnit=function() return nil,false end
    take(A);leave();assert(count==0 and sound==0)
    CanLootUnit=normalLoot;wait(1);assert(count==1 and sound==1)
end)
test("other player's remaining loot blocks even without permission",function()
    CanLootUnit=function() return true,false end
    wait(.6);leave();assert(count==0)
    CanLootUnit=normalLoot;wait(1);assert(count==1)
end)
test("unavailable API and error leave the corpse pending until expiry",function()
    CanLootUnit=nil;take(A);leave();assert(count==0)
    CanLootUnit=function() error("restricted") end
    wait(122);CanLootUnit=normalLoot;wait(1);assert(count==0)
end)
test("contradictory loot permission defers the reminder",function()
    CanLootUnit=function() return false,true end
    take(A);leave();assert(count==0);CanLootUnit=normalLoot
end)
test("each corpse checks loot independently",function()
    CanLootUnit=function(id) if id==B then return nil end return false,false end
    units.nameplate1=B;take(A,B);leave();assert(count==1 and alertText=="Wolf")
    CanLootUnit=normalLoot;wait(3);assert(count==2 and alertText=="Boar")
end)
test("old filter is retired and does not block another player's corpse",function()
    SkinMeMaybeDB.display.filter=2;fire("ADDON_LOADED","SkinMeMaybe")
    assert(SkinMeMaybeDB.display.filter==nil and not widgets.SkinMeMaybeFilter2)
    wait(.6);leave();assert(count==1)
end)
test("expressive preview sleeps, live alert uses normal duration",function()
    click("Lab");click("Player");click("React");wait(10.3)
    assert(ui.shown and model.anim==100);wait(2);assert(not ui.shown)
    click("LabBack");take(A);leave();wait(5);assert(not ui.shown)
    click("Defaults")
end)
test("character celebrates a matching skin and reacts to dismissal",function()
    click("Lab");click("Player");click("React");frames[3]:OnClick();click("LabBack")
    take(A);leave();units.mouseover=A;spell("START");spell("SUCCEEDED");wait(.2)
    assert(model.anim==68);wait(2);units.mouseover=B;near=true;take(B);leave()
    frames[3]:OnClick();wait(.2);assert(model.anim==77);wait(1);assert(not ui.shown)
    click("Defaults")
end)
test("own unlooted skinnable corpse before opening loot",function()
    lootable=true;wait(.7);leave();assert(count==1 and sound==1)
end)
test("lootable non-skinnable corpse stays quiet",function()
    lootable=true;skins[A]=false;wait(.7);leave();assert(count==0)
end)
test("mixed loot rights in a pack",function()
    CanLootUnit=function(id) if id==A then return true,true else return true,false end end
    units.nameplate1=B;take(A,B);leave();assert(count==1 and alertText=="Wolf")
    CanLootUnit=normalLoot;wait(3);assert(count==2 and alertText=="Boar")
end)
test("Fox survives preview, appearance controls, reload and eight live alerts",function()
    cmd("");click("Defaults");click("More");click("Buddy");click("Return")
    click("Lab");click("PlayerTest");assert(model.shown)
    click("View");click("Bubble");click("React")
    assert(SkinMeMaybeDB.display.buddy==2)
    click("LabBack");assert(not ui.shown)
    fire("ADDON_LOADED","SkinMeMaybe")
    for i=1,8 do
        local id="Creature-Fox"..i
        skins[id]=true;names[id]="Wolf";units.mouseover=id;near=true
        take(id);leave()
        assert(ui.shown and not model.shown and mascotTexture.visible)
        assert(mascotTexture.path:find("Friends.tga",1,true) and mascotRow==.25)
        wait(6)
    end
    click("Defaults")
end)
test("explicit selection restores each prior companion",function()
    click("Defaults")
    for i=1,4 do
        if i>1 then click("More");click("Buddy");click("Return") end
        click("Lab");click("PlayerTest");click("Player")
        assert(SkinMeMaybeDB.display.buddy==5)
        click("Player");click("LabBack")
        assert(SkinMeMaybeDB.display.buddy==i and not model.shown)
    end
    click("Defaults")
end)
test("temporary player model failure retries on visible banner without Misa",function()
    click("Lab");click("Player");click("LabBack");wait(6)
    failModel=true;take(A);leave();assert(ui.shown and not model.shown and not mascotTexture.visible)
    failModel=false;wait(.7);assert(model.shown and not mascotTexture.visible)
    click("Defaults")
end)
test("permanent failure stays text only and retries are bounded",function()
    local n=loads;failModel=true;click("Lab");click("Player");wait(3)
    assert(ui.shown and not mascotTexture.visible and not model.shown and loads==n+4)
    assert(SkinMeMaybeDB.display.buddy==5)
    failModel=false;click("LabBack");click("Defaults")
end)
test("pending player retry cannot replace a chosen fox",function()
    click("More");click("Buddy");click("Return");click("Lab")
    failModel=true;click("PlayerTest");local n=loads
    click("LabBack");failModel=false;take(A);leave()
    assert(loads==n and not model.shown and mascotTexture.visible and mascotRow==.25)
    click("Defaults")
end)
test("preview keeps text style when it ends",function()
    click("Customize");click("Style2");click("Back");click("Lab")
    click("PlayerTest");wait(6);assert(SkinMeMaybeDB.display.style==2)
    click("LabBack");take(A);leave();assert(not model.shown and not mascotTexture.visible)
    click("Defaults")
end)
test("standalone menu without Settings API",function()
    Settings=nil; UISpecialFrames={}
    local base=#frames
    f("SkinMeMaybe"); frames[base+1]:OnEvent("ADDON_LOADED","SkinMeMaybe")
    cmd(""); assert(widget("Options").shown and UISpecialFrames[1]=="SkinMeMaybeOptions")
    click("Off"); assert(SkinMeMaybeDB.mode=="off")
    frames[#frames]:OnClick(); assert(not widget("Options").shown)
end)
print(cases.." checks passed")

assert(SLASH_SKINMEMAYBE1 == "/mskin" and SLASH_SKINMEMAYBE2 == "/skinmemaybe")



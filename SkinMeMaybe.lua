-- Skin Me Maybe for WoW Forever
-- No targeting, input simulation, CVars, or changes to the normal tooltip.
local addonName = ...
local events = CreateFrame("Frame")
local db, active, fighting
local spells = { [8613]=true, [8617]=true, [8618]=true, [10768]=true }
local pending, ignored = {}, {}
local tokens = { "mouseover", "softinteract", "target" }
local casting, lootUntil, quietUntil, scanAfter = nil, 0, 0, 0
local nextAlert, elapsed = 0, 0

-- Some unit data is unavailable in combat. Never use secret values as keys.
local function visible(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end

local function read(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return visible(a), visible(b), visible(c), visible(d) end
end

local function inCombat()
    return fighting or InCombatLockdown() or UnitAffectingCombat("player")
end

local function hasSkinning()
    for id in pairs(spells) do
        if read(C_SpellBook and C_SpellBook.IsSpellKnown, id)
            or read(IsPlayerSpell, id) or read(IsSpellKnown, id) then
            return true
        end
    end
    return false
end

local function message(text)
    print("|cffffa4ccSkin Me Maybe|r  " .. text)
end

-- Only the Ignore button catches clicks. The rest of the banner is transparent to input.
local banner = CreateFrame("Frame", nil, UIParent)
banner:SetSize(356, 66)
banner:SetPoint("CENTER", UIParent, "CENTER", 0, 155)
banner:SetFrameStrata("HIGH")
banner:EnableMouse(false)
banner:Hide()
local backdrops={}
local function rect(x, y, w, h, ...)
    local t = banner:CreateTexture(nil, "BACKGROUND")
    backdrops[#backdrops+1]=t
    t:SetPoint("TOPLEFT", x, y)
    t:SetSize(w, h)
    t:SetColorTexture(...)
end
rect(0, 0, 356, 66, 0.065, 0.037, 0.070, 0.91)
rect(0, 0, 3, 66, 1, 0.54, 0.70, 1)
rect(13, -11, 44, 44, 0.90, 0.68, 0.38, 1)
local icon = banner:CreateTexture(nil, "ARTWORK")
icon:SetPoint("TOPLEFT", 14, -12)
icon:SetSize(42, 42)
icon:SetTexture("Interface\\Icons\\INV_Misc_Pelt_Wolf_01")
icon:SetTexCoord(.07, .93, .07, .93)
local function label(font, y, r, g, b)
    local f = banner:CreateFontString(nil, "OVERLAY", font)
    f:SetPoint("LEFT", banner, "LEFT", 70, y)
    f:SetWidth(204)
    f:SetJustifyH("LEFT")
    f:SetWordWrap(false)
    f:SetTextColor(r, g, b)
    return f
end
local heading = label("GameFontNormalLarge", 10, 1, .83, .46)
local detail = label("GameFontHighlight", -11, 1, .91, .94)

-- A small visible control with a few extra pixels of padding for quick clicks.
local ignore = CreateFrame("Button", nil, banner)
ignore:SetSize(60, 24)
ignore:SetPoint("RIGHT", banner, "RIGHT", -12, 0)
ignore:SetHitRectInsets(-6, -6, -6, -6)
ignore:EnableMouse(true)
ignore:RegisterForClicks("LeftButtonDown")
local border = ignore:CreateTexture(nil, "BACKGROUND")
border:SetAllPoints(ignore)
border:SetColorTexture(1, .54, .70, .85)
local fill = ignore:CreateTexture(nil, "BORDER")
fill:SetPoint("TOPLEFT", 1, -1)
fill:SetPoint("BOTTOMRIGHT", -1, 1)
fill:SetColorTexture(.28, .10, .19, 1)
local hover = ignore:CreateTexture(nil, "HIGHLIGHT")
hover:SetAllPoints(ignore)
hover:SetColorTexture(1, .56, .74, .22)
local caption = ignore:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
caption:SetPoint("CENTER")
caption:SetText("Ignore")
local media = "Interface\\AddOns\\"..addonName.."\\Media\\"
local names = {"Classic WoW","Neko Bell","Magical Sparkle","Coin Drop","Soft Chime","Water Drop","Arcane Ping","Kitty Pop"}
local files = {false,"Bell","Sparkle","Coin","Chime","Drop","Ping","Pop"}
local channels = {"SFX","Master","Dialog"}
local styles = {"Classic","Text","Icon","Mascot"}
local last, ready, moving = nil, 0, false
local function limit(n,a,b,d)
    return math.max(a,math.min(b,math.floor(tonumber(n) or d)))
end
local ext={live={},counts={0,0,0},buddies={"Misa","Fox","Dragon","Wolf","My Character"}}
function ext.stats()
    return string.format("%d alerts   %d skins   %d dismissed",ext.counts[1],ext.counts[2],ext.counts[3])
end
function ext.copy(t)
    local result={}
    for k,v in pairs(t) do
        if k~="useShared" then result[k]=type(v)=="table" and ext.copy(v) or v end
    end
    return result
end
function ext.profile(on)
    SkinMeMaybeDB.useShared=on
    if on and type(SkinMeMaybeSharedDB)~="table" then SkinMeMaybeSharedDB=ext.copy(SkinMeMaybeDB) end
    db=on and SkinMeMaybeSharedDB or SkinMeMaybeDB
end
local function setup(reset)
    local p = not reset and db.display
    if type(p) ~= "table" then p={} end
    db.display=p
    p.locked=p.locked==true
    p.backdrop=p.backdrop==true
    p.outline=p.outline~=false
    p.shadow=p.shadow~=false
    p.style=limit(p.style,1,4,4)
    p.size=limit(p.size,60,160,100)
    p.opacity=limit(p.opacity,20,100,100)
    p.tone=limit(p.tone,1,9,9)
    p.channel=limit(p.channel,1,3,1)
    p.delay=limit(p.delay,0,30,0)
    p.pool=type(p.pool)=="table" and p.pool or {[1]=false}
    p.personality=limit(p.personality,1,3,p.motion==false and 1 or 2)
    p.motion=p.personality~=1
    p.buddy=limit(p.buddy,1,5,1)
    p.lastBuddy=limit(p.lastBuddy,1,4,1)
    p.modelSize=limit(p.modelSize,72,160,128)
    p.turn=limit(p.turn,-180,180,0)
    p.filter=nil -- Retire the beta 1 preference.
    p.portrait=p.portrait==true
    p.bubble=p.bubble~=false
    p.duration=limit(p.duration,3,30,5)
    p.range=limit(p.range,0,500,0)
    p.cooldown=math.max(0,math.min(60,tonumber(p.cooldown) or 2.5))
    p.font=limit(p.font,75,135,100)
    p.plate=limit(p.plate,0,100,72)
    p.words=type(p.words)=="string" and p.words or ""
    p.x,p.y=tonumber(p.x) or 0,tonumber(p.y) or 155
    last,ready=nil,0
end
local function play(test)
    if not db.sound or inCombat() or (not test and GetTime()<ready) then return end
    local p=db.display
    local i=p.tone
    if i==9 then
        local list={}
        for k=1,#names do
            if p.pool[k]~=false and k~=last then list[#list+1]=k end
        end
        i=#list>0 and list[math.random(#list)] or last
        if not i or p.pool[i]==false then return end
    end
    last=i
    if not test then ready=GetTime()+p.delay end
    local channel=channels[p.channel]
    if i==1 then PlaySound((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081,channel)
    else PlaySoundFile(media..files[i]..".mp3",channel) end
end
local mascot=banner:CreateTexture(nil,"ARTWORK")
mascot:SetTexture(media.."Misa.tga")
mascot:SetSize(128,128)
mascot:SetPoint("RIGHT",banner,"LEFT",40,0)
local function outlined(region, enabled)
    local font, size = region:GetFont()
    if font then region:SetFont(font, size, enabled and "OUTLINE" or "") end
end
local lines={"Skin me, maybe?","Psst! Free leather!","One more hide?","Forgot something, nya?"}
function ext.line()
    local options={}
    for s in db.display.words:gmatch("[^;]+") do
        s=s:gsub("[|%c]",""):match("^%s*(.-)%s*$")
        if s~="" then options[#options+1]=s end
    end
    if #options==0 then options=lines end
    return options[math.random(#options)]
end
ext.base={}
for _,f in ipairs({heading,detail}) do
    local file,size=f:GetFont()
    if file then ext.base[f]={file,size} end
end
ext.movement=banner:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
ext.movement:SetPoint("TOP",banner,"CENTER",0,-37)
ext.movement:SetShadowOffset(1,-1)
function ext.hint()
    return db.display.locked and "Position locked. Unlock in Display & sounds." or "Hold Alt and left-drag to move."
end
banner:SetMovable(true)
banner:SetClampedToScreen(true)
local dragging=false
local hideAt, appeared, animate = 0, 0, false
local capturing=false
local function altHeld()
    return IsAltKeyDown and IsAltKeyDown() or false
end
-- Rendering a preview must never modify the profile used for real reminders.
function ext.visual()
    return ext.previewDisplay or db.display
end
local function inset()
    local p=ext.visual()
    return p.buddy==5 and math.max(88,p.modelSize-32) or 88
end
local function capture(on)
    if capturing==on then return end
    capturing=on
    banner:SetHitRectInsets(on and ext.visual().style==4 and -inset() or 0,0,0,0)
    banner:EnableMouse(on)
end
local function syncMouse()
    capture(dragging or (not ext.visual().locked and (moving or altHeld())))
end
local function place()
    local p=db.display
    banner:SetScale(p.size/100)
    banner:ClearAllPoints()
    banner:SetPoint("CENTER",UIParent,"CENTER",p.x*100/p.size,p.y*100/p.size)
end
local function cancelMove()
    if moving or dragging then
        if dragging then banner:StopMovingOrSizing() end
        dragging=false
        moving=false
    end
    capture(false)
end
banner:SetScript("OnHide",function()
    ext.usingPlayer=false
    ext.reloadAt,ext.previewDisplay=nil,nil
    if ext.model then ext.model:Hide() end
    cancelMove()
end)
banner:SetScript("OnMouseDown",function(self,button)
    if button=="LeftButton" and not db.display.locked and (moving or altHeld()) and not dragging and not inCombat() then
        dragging=true
        self:StartMoving()
    end
end)
banner:SetScript("OnMouseUp",function(self,button)
    if button~="LeftButton" or not dragging then return end
    dragging=false
    self:StopMovingOrSizing()
    local x,y=self:GetCenter()
    local cx,cy=UIParent:GetCenter()
    local p=db.display
    p.x,p.y=x*p.size/100-cx,y*p.size/100-cy
    place()
    if moving then
        self:Hide()
    else
        hideAt=math.max(hideAt,GetTime()+2)
        syncMouse()
    end
end)
banner:EnableMouse(false) -- Mouse handlers can enable input when registered.
local contrast=banner:CreateTexture(nil,"BACKGROUND")
contrast:SetColorTexture(0,0,0,.72)
if contrast.SetIgnoreParentAlpha then contrast:SetIgnoreParentAlpha(true) end
ext.tail={}
for i=1,10 do
    local stripe=banner:CreateTexture(nil,"BACKGROUND")
    stripe:SetSize(1,2*i)
    stripe:SetPoint("RIGHT",contrast,"LEFT",i-10,6)
    ext.tail[i]=stripe
end
local function positionDismiss()
    local p=ext.visual()
    local cat=p.style==4
    local bubble=cat and p.buddy==5 and p.bubble
    local background=bubble or (p.backdrop and (cat or p.style==2))
    for _,stripe in ipairs(ext.tail) do
        stripe:SetShown(bubble)
        if bubble then stripe:SetColorTexture(0,0,0,p.plate/100) end
    end
    if background then contrast:SetColorTexture(0,0,0,p.plate/100) end
    contrast:SetShown(background)
    if not cat and not background then return end
    -- Labels start 44 units from the left and are clipped at 204.
    local width = math.min(204, math.max(heading:GetStringWidth() or 0, detail:GetStringWidth() or 0))
    if background then
        contrast:ClearAllPoints()
        contrast:SetPoint("LEFT",banner,"LEFT",cat and 35 or 9,0)
        contrast:SetSize(width+(cat and 43 or 18),math.max(54,p.font*.51))
    end
    if not cat then return end
    ignore:ClearAllPoints()
    ignore:SetPoint("LEFT",banner,"LEFT",44+width+7,0)
end

local function layout()
    local s=ext.visual().style
    local cat=s==4
    banner:SetSize(s==3 and 52 or 356,cat and (ext.visual().buddy==5 and math.max(128,ext.visual().modelSize) or 128) or 66)
    -- Misa extends 88 UI units past the banner's left edge.
    syncMouse()
    banner:SetClampRectInsets(cat and -inset() or 0,0,cat and 22 or 0,cat and -10 or 0)
    place()
    for _,t in ipairs(backdrops) do t:SetShown(s==1) end
    mascot:SetShown(cat and ext.visual().buddy~=5)
    detail:SetTextColor(1,cat and 1 or .91,cat and 1 or .94)
    border:SetShown(not cat)
    fill:SetShown(not cat)
    hover:SetShown(not cat)
    outlined(caption,cat)
    icon:SetShown(s==1 or s==3)
    icon:ClearAllPoints()
    icon:SetPoint("LEFT",s==3 and 5 or 14,0)
    heading:SetShown(s~=3)
    detail:SetShown(s~=3)
    for _,f in ipairs({heading,detail}) do
        f:ClearAllPoints()
        f:SetPoint("LEFT",s==2 and 18 or cat and 44 or 70,f==heading and ext.visual().font*.10 or -ext.visual().font*.11)
        local floating=cat or s==2
        local base=ext.base[f]
        if base then f:SetFont(base[1],base[2]*ext.visual().font/100,"") end
        outlined(f,floating and ext.visual().outline)
        local shadow=not floating or ext.visual().shadow
        f:SetShadowColor(0,0,0,shadow and 1 or 0)
        local offset=floating and 2 or 1
        f:SetShadowOffset(offset,-offset)
    end
    ignore:ClearAllPoints()
    ignore:SetPoint("RIGHT",s==3 and 0 or -12,s==3 and 19 or 0)
    ignore:SetSize(cat and 24 or s==3 and 18 or 60,s==3 and 18 or 24)
    if cat then caption:SetTextColor(1,.82,.86) else caption:SetTextColor(1,1,1) end
    caption:SetText(cat and "x" or s==3 and "x" or moving and "Done" or "Ignore")
    heading:SetText(moving and "Drag to move" or (cat or ext.visual().words:find("%S")) and ext.line() or "Skin Me Maybe?")
end
local happy
-- Six hand-picked poses in a 4 by 2 texture. Only change UVs on transitions.
local currentPose
-- The player model is a child of the reminder. Never change the actual player.
function ext.configure(m)
    local p=ext.visual()
    if not ext.usingPlayer or inCombat() then return end
    read(m.SetPortraitZoom,m,p.portrait and 1 or 0)
    read(m.SetFacing,m,math.rad(p.turn))
    ext.sequence=nil
end
function ext.modelUnavailable()
    ext.usingPlayer=false
    if ext.model then ext.model:Hide() end
    -- Leave the text and dismiss button active without substituting a mascot.
    if ext.failures<3 then
        ext.failures=ext.failures+1
        ext.reloadAt=GetTime()+.2*ext.failures
    end
end
function ext.loadPlayer()
    ext.usingPlayer=false
    local p=ext.visual()
    local m=ext.model
    if m then m:Hide() end
    if p.style~=4 or p.buddy~=5 or inCombat() then return end
    if not m then
        local ok,frame=pcall(CreateFrame,"PlayerModel",nil,banner)
        if not ok or not frame or not frame.SetUnit then return ext.modelUnavailable() end
        m=frame
        ext.model=m
        m:EnableMouse(false)
        m:SetPoint("RIGHT",banner,"LEFT",32,0)
        pcall(m.SetScript,m,"OnModelLoaded",function(self)
            if ext.usingPlayer then ext.reframe=true end
        end)
    end
    m:SetSize(p.modelSize,p.modelSize)
    ext.usingPlayer=true
    ext.reframe=false
    m:Show()
    local ok,loaded=pcall(m.SetUnit,m,"player")
    if not ok or loaded==false then return ext.modelUnavailable() end
    ext.failures=0
    ext.configure(m)
    mascot:Hide()
end
function ext.perform(t,celebrate)
    local m=ext.model
    local p=ext.visual()
    if ext.reframe then ext.reframe=false; ext.configure(m) end
    local seq=0
    if animate then
        if celebrate then seq=68
        elseif ext.pout then seq=77
        elseif p.personality==3 and t>=10 then seq=100
        elseif p.personality==3 and t>=9.3 then seq=99
        elseif p.personality==3 and t<1.6 then seq=67
        elseif p.personality==3 and t<2.1 then seq=0
        elseif t<(p.personality==3 and 3.8 or 1.7) then seq=84 end
    end
    if ext.sequence==seq then return end
    ext.sequence=seq
    if not animate and m.FreezeAnimation and pcall(m.FreezeAnimation,m,0,0,0) then return end
    if m.SetAnimation and not pcall(m.SetAnimation,m,seq) then read(m.SetAnimation,m,0) end
end

local function pose(t)
    if ext.usingPlayer then ext.perform(t,happy); return end
    local p=ext.visual()
    if p.personality==3 and animate and t<10 and t>ext.idle+.32 then
        ext.idle=t+1.1+math.random()*1.6
        ext.trick=math.random(2)==1 and 1 or 3
    end
    if p.buddy==5 then return end
    if p.buddy~=1 or p.personality==3 then
        local n=2
        if animate then
            local phase=t%2.6
            if happy then n=4
            elseif ext.pout then n=5
            elseif p.personality==3 and t>=10 then n=6
            elseif p.personality==3 and t>=ext.idle and t<ext.idle+.32 then n=ext.trick
            elseif phase<.45 then n=1
            elseif phase>1.3 and phase<1.48 then n=3 end
        end
        local index=8*(p.buddy-1)+n-1
        if currentPose~=100+index then
            currentPose=100+index
            local x,y=(n-1)/8,(p.buddy-1)/4
            mascot:SetTexCoord(x,x+.125,y,y+.25)
        end
        return
    end
    local frame = 4
    if animate then
        local phase = t % 2.4
        if happy then frame = 6
        elseif phase < .10 then frame = 1
        elseif phase < .18 then frame = 2
        elseif phase < .26 then frame = 3
        elseif phase >= 1.12 and phase < 1.25 then frame = 5
        elseif phase >= 2.31 then frame = 2
        elseif phase >= 2.22 then frame = 3 end
    end
    if currentPose == frame then return end
    currentPose = frame
    local x,y = (frame-1)%4/4, math.floor((frame-1)/4)/2
    mascot:SetTexCoord(x,x+.25,y,y+.5)
end
banner:SetScript("OnUpdate",function(self)
    if inCombat() then self:Hide(); return end
    syncMouse()
    local over=not dragging and not moving and read(self.IsMouseOver,self)
    if ext.preview or over or ext.hintShown then
        local on=not moving and not dragging and (ext.preview or over) or false
        if on~=ext.hintShown then
            ext.movement:SetShown(on)
            if on then ext.movement:SetText(ext.hint()) end
            ext.hintShown=on
        end
    end
    if dragging then self:SetAlpha(ext.visual().opacity/100); return end
    if ext.reloadAt and GetTime()>=ext.reloadAt then
        ext.reloadAt=nil
        if ext.visual().buddy==5 and ext.visual().style==4 then
            ext.loadPlayer()
            currentPose=nil
            pose(GetTime()-appeared)
        end
    end
    local remaining=hideAt-GetTime()
    if animate or (ext.usingPlayer and ext.reframe) then pose(GetTime()-appeared) end
    if ext.visual().backdrop or ext.visual().buddy==5 then contrast:SetAlpha(math.max(0,math.min(1,remaining*2))) end
    if remaining<=0 then self:Hide()
    else self:SetAlpha(ext.visual().opacity/100*math.min(1,remaining*2)) end
end)
local displayed
local function show(text,preview,drag,silent,previewDisplay)
    if inCombat() then return false end
    displayed=nil
    ext.previewDisplay=preview and previewDisplay or nil
    ext.preview,ext.pout=preview,false
    ext.hintShown=preview and not drag or false
    ext.movement:SetShown(ext.hintShown)
    if ext.hintShown then ext.movement:SetText(ext.hint()) end
    ignore:Show()
    contrast:SetAlpha(1)
    local p=ext.visual()
    currentPose=nil
    if p.buddy~=5 then
        mascot:SetTexture(media..((p.buddy~=1 or p.personality==3) and "Friends.tga" or "Misa.tga"))
    end
    if p.personality==3 then
        ext.idle=.6+math.random()*.5
        ext.trick=math.random(2)==1 and 1 or 3
    end
    cancelMove()
    moving=drag or false
    banner:SetFrameStrata(preview and "FULLSCREEN_DIALOG" or "HIGH")
    happy=false
    layout()
    appeared=GetTime()
    animate=ext.visual().style==4 and ext.visual().motion~=false and not moving
    ext.reloadAt,ext.failures=nil,0
    if ext.model then ext.model:Hide() end
    detail:SetText(text)
    positionDismiss()
    hideAt=GetTime()+(moving and 60 or preview and (p.style==4 and p.buddy==5 and p.personality==3 and 12 or 5) or p.persistent and math.huge or p.duration)
    banner:SetAlpha(ext.visual().opacity/100)
    banner:Show()
    ext.loadPlayer()
    pose(0)
    if not moving and not silent then play(preview) end
    return true
end

local clearPins
local function reset()
    ext.live={}
    clearPins()
    pending, ignored = {}, {}
    casting, lootUntil, quietUntil, nextAlert, scanAfter = nil, 0, 0, 0, 0
    banner:Hide()
end

local syncPanel, openPanel
local function refresh()
    if not db then return end
    active = db.mode == "on" or (db.mode ~= "off" and hasSkinning())
    if not active then reset() end
    if syncPanel then syncPanel() end
end

local function idOf(unit)
    local id = read(UnitGUID, unit)
    if type(id) == "string" and id:match("^Creature%-") then return id end
end

local function position()
    local x, y, _, map = read(UnitPosition, "player")
    if type(x) == "number" and type(y) == "number" and map and (x ~= 0 or y ~= 0) then
        return x, y, map
    end
end

-- Local minimap overlay. Each alert retains its own set of source GUIDs.
local spots, pool = {}, {}
local visiblePins=0
local function hidePins(first)
    for i=first or 1,visiblePins do
        pool[i][1]:Hide()
        pool[i][2]:Hide()
    end
    visiblePins=(first or 1)-1
end
clearPins=function()
    spots, displayed = {}, nil
    hidePins()
end
local function drawPin(index,x,y)
    local pair=pool[index]
    if not pair then
        pair={}
        for layer=1,2 do
            local t=Minimap:CreateTexture(nil,"OVERLAY",nil,layer+4)
            local size=layer==1 and 8 or 5
            t:SetSize(size,size)
            t:SetRotation(math.pi/4)
            if layer==1 then t:SetColorTexture(.09,.03,.06,1)
            else t:SetColorTexture(1,.32,.65,1) end
            pair[layer]=t
        end
        pool[index]=pair
    end
    for _,t in ipairs(pair) do
        t:ClearAllPoints()
        t:SetPoint("CENTER",Minimap,"CENTER",x,y)
        t:Show()
    end
end
local outside={466.667,400,333.333,266.667,200,133.333}
local inside={300,240,180,120,80,50}
local function radius()
    local r=read(C_Minimap and C_Minimap.GetViewRadius)
    if type(r)=="number" and r>0 then return r end
    local z=read(Minimap.GetZoom,Minimap)
    if type(z)~="number" then return end
    local diameters=read(IsIndoors) and inside or outside
    if diameters[z+1] then return diameters[z+1]/2 end
end
local function updatePins(now)
    if not next(spots) then hidePins(); return end
    for id,r in pairs(spots) do
        if now>=r.untilTime then spots[id]=nil end
    end
    if not Minimap or inCombat() then hidePins(); return end
    local north,west,map=position()
    local r=radius()
    local width=read(Minimap.GetWidth,Minimap)
    local height=read(Minimap.GetHeight,Minimap)
    local rotating=read(C_CVar and C_CVar.GetCVar or GetCVar,"rotateMinimap")=="1"
    local angle=0
    if rotating then angle=read(GetPlayerFacing) end
    if not north or not r or not width or not height or not angle then hidePins(); return end
    local c,s=math.cos(angle),math.sin(angle)
    local used=0
    for id,spot in pairs(spots) do
        if map~=spot.map then spots[id]=nil
        else
            -- UnitPosition increases north and west. Screen axes are east and north.
            local east,up=west-spot.y,spot.x-north
            local x=(east*c+up*s)/r
            local y=(up*c-east*s)/r
            local d=math.sqrt(x*x+y*y)
            local limit=math.max(0,1-14/math.min(width,height))
            if d>limit then x,y=x*limit/d,y*limit/d end
            used=used+1
            drawPin(used,x*width/2,y*height/2)
        end
    end
    hidePins(used+1)
end
local function markAlert(ids,now)
    displayed=nil
    if not db.minimap then return end
    displayed=ids
    for _,id in ipairs(ids) do
        local r=pending[id]
        if r and r.x then spots[id]={x=r.x,y=r.y,map=r.map,untilTime=now+30} end
    end
    updatePins(now)
end

ignore:SetScript("OnClick",function()
    if not ext.preview and next(ext.live) then
        ext.counts[3]=ext.counts[3]+1
        for id in pairs(ext.live) do spots[id]=nil end
        ext.live={}
        if ext.refreshStats then ext.refreshStats() end
        if animate and db.display.personality==3 then
            updatePins(GetTime())
            ext.pout,hideAt=true,GetTime()+.9
            ignore:Hide()
            heading:SetText("Hmph!")
            detail:SetText("Maybe next time...")
            positionDismiss()
            return
        end
    end
    if displayed then
        for _,id in ipairs(displayed) do spots[id]=nil end
        displayed=nil
        updatePins(GetTime())
    end
    banner:Hide()
end)

-- Each loot source gets a separate watch. No reminder until the client's
-- own leather line has actually been seen on this individual corpse.
local function watch(id, now)
    if ext.live[id] or ignored[id] then return end
    if not pending[id] then
        local x, y, map = position()
        pending[id] = { x=x, y=y, map=map, path=0, expires=now+12, seen=now }
    end
    return pending[id]
end

local function finish(id, now)
    if not id then return end
    pending[id] = nil
    ignored[id] = now + 180
end

local function inspect(unit, id, now)
    if ext.live[id] or ignored[id] or not read(UnitIsDead,unit) then return end
    local record = pending[id]
    if not record then
        -- Empty corpses and group loot may not yield an item source.
        -- Do not start a watch on a distant target or mouseover.
        if inCombat() or not read(CheckInteractDistance, unit, 3) then return end
    elseif record.checkAt and record.checkAt > now then
        return
    end
    if record then record.checkAt = now + (record.ready and .45 or .09) end
    local tip = read(C_TooltipInfo.GetUnit, unit)
    if not tip or not visible(tip.lines) or (visible(tip.guid) and tip.guid ~= id) then return end
    local readable = false
    for _, line in ipairs(tip.lines) do
        local text = visible(line.leftText)
        if type(text) == "string" then
            readable = true
            text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            if text == (UNIT_SKINNABLE_LEATHER or "Skinnable") then
                local c = visible(line.leftColor)
                if c and visible(c.r) and visible(c.g) and visible(c.b)
                    and c.r > .8 and c.g < .32 and c.b < .32 then
                    pending[id] = nil
                    return
                end
                record = record or watch(id, now)
                if not record.ready then
                    record.ready, record.expires = true, now + 120
                    record.name = read(UnitName, unit) or "Skinnable corpse"
                end
                record.missing = nil
                return
            end
        end
    end
    -- Allow for a brief tooltip refresh. A lost unit token by itself is
    -- normal when walking away and is never taken to mean "skinned".
    if record and record.ready and readable and not inCombat() then
        record.missing = record.missing or now
        if now - record.missing > .35 then pending[id] = nil end
    end
end

local function collectLoot(now)
    lootUntil = now + 60
    for slot = 1, GetNumLootItems() do
        local sources = { pcall(GetLootSourceInfo, slot) }
        if sources[1] then
            for i = 2, #sources, 2 do
                local id = visible(sources[i])
                if type(id) == "string" and id:match("^Creature%-") then
                    local record = watch(id, now)
                    if record then
                        record.seen = now
                        -- Combat can temporarily hide both the token and tooltip.
                        record.expires = math.max(record.expires, now + (inCombat() and 120 or 12))
                    end
                end
            end
        end
    end
end

-- Read the interaction target at cast start. The mouse can move to another
-- corpse while the cast bar is still running.
local function skinTarget(name)
    for _, unit in ipairs(tokens) do
        local id = idOf(unit)
        if id and read(UnitIsDead, unit) and (not name or name == "" or read(UnitName,unit) == name) then
            return id
        end
    end
    local only
    for id, record in pairs(pending) do
        if record.ready and (not name or name == "" or record.name == name) then
            if only then return nil end
            only = id
        end
    end
    -- Once a watch has fired it no longer lives in pending. Only use
    -- an unambiguous named cast as fallback when no unit is available.
    if name and name~="" then
        for id,r in pairs(ext.live) do
            if r.name==name then
                if only then return nil end
                only=id
            end
        end
    end
    return only
end

local function isSkin(id)
    if not id then return false end
    if spells[id] then return true end
    local fn = C_Spell and C_Spell.GetSpellName
    local name = read(fn, id)
    return name and name == read(fn, 8613)
end

local function scan(now)
    for _, unit in ipairs(tokens) do
        local id = idOf(unit)
        if id then inspect(unit, id, now) end
    end
    for id, r in pairs(pending) do
        if not r.checkAt or r.checkAt <= now then
            local unit = read(UnitTokenFromGUID, id)
            if unit and idOf(unit) == id then inspect(unit, id, now) end
        end
    end
end

local function stillClose(id)
    if inCombat() then return false end
    local token = read(UnitTokenFromGUID, id)
    return token and idOf(token) == id and read(CheckInteractDistance, token, 3)
end

-- A GUID that simply falls out of view is still a valid reminder.
function ext.gone(id,r,now)
    if now<(r.verifyAt or 0) then return false end
    r.verifyAt=now+.45
    local u=read(UnitTokenFromGUID,id)
    if not u or idOf(u)~=id or not read(UnitIsDead,u) then r.absent=nil; return false end
    local tip=read(C_TooltipInfo.GetUnit,u)
    if not tip or visible(tip.guid)~=id or not visible(tip.lines) then r.absent=nil; return false end
    local n=0
    for _,line in ipairs(tip.lines) do
        local value=visible(line.leftText)
        if type(value)~="string" then r.absent=nil; return false end
        n=n+1
        if value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")==(UNIT_SKINNABLE_LEATHER or "Skinnable") then
            r.absent=nil
            return false
        end
    end
    if n<2 then r.absent=nil; return false end
    r.absent=r.absent or now
    return now-r.absent>=.4
end

function ext.tick(now)
    if not next(ext.live) or dragging or inCombat() then return end
    local p=db.display
    local visibleNow=banner:IsVisible()
    if ext.preview and visibleNow then return end
    if not p.persistent and (not visibleNow or now>=hideAt or ext.preview) then
        ext.live={}
        return
    end
    if casting or now<quietUntil or UnitIsDeadOrGhost("player") then return end
    local x,y,map=position()
    local count,nearest,first=0
    for id,r in pairs(ext.live) do
        local d
        if x and r.x and r.map==map then d=math.sqrt((x-r.x)^2+(y-r.y)^2) end
        if (map and r.map and r.map~=map) or (d and p.range>0 and d>math.max(p.range,db.yards+1))
            or (p.persistent and ext.gone(id,r,now)) then
            spots[id],ext.live[id]=nil,nil
            updatePins(now)
        else
            count=count+1
            first=id
            if d and (not nearest or d<nearest) then nearest=d end
        end
    end
    if count==0 then banner:Hide(); return end
    local label=count==1 and ext.live[first].name or count..(p.distance and " corpses" or " skinnable corpses")
    if nearest and p.distance then label="~"..math.floor(nearest+.5).." yd  "..label end
    if not visibleNow then
        if not show(label,false,false,true) then return end
        ext.text=nil
    end
    if label~=ext.text then
        detail:SetText(label)
        positionDismiss()
        ext.text=label
    end
end

-- For a confirmed skinnable corpse, accept accessible loot or an empty corpse.
-- Keep unknown results pending until we get a clear answer or the watch expires.
local function lootAllowsReminder(id,r,now)
    if r.retryLoot and now<r.retryLoot then return false end
    local hasLoot,canLoot=read(CanLootUnit,id)
    if (hasLoot==true and canLoot==true) or (hasLoot==false and canLoot==false) then return true end
    r.retryLoot=now+.5
    return false
end

local function tick(_, dt)
    if not active then return end
    elapsed = elapsed + dt
    if elapsed < .10 then return end
    dt, elapsed = math.min(.4, elapsed), 0
    local now = GetTime()
    if casting and now > casting.untilTime then casting = nil end
    if now >= scanAfter then
        scan(now)
        scanAfter = now + (next(pending) and .10 or .30)
    end
    for id, expiry in pairs(ignored) do
        if now >= expiry then ignored[id] = nil end
    end
    if next(spots) then updatePins(now) end
    ext.tick(now)
    if not next(pending) then return end
    local blocked = (banner:IsVisible() and ext.preview) or dragging or moving or inCombat() or casting or now < lootUntil or now < quietUntil
        or now < nextAlert or UnitIsDeadOrGhost("player")
    local x, y, map = position()
    local step = (read(GetUnitSpeed,"player") or 0) * dt
    local due, example = {}, nil
    for id, r in pairs(pending) do
        if now > r.expires or (map and r.map and r.map ~= map) then
            pending[id] = nil
        else
            local d2
            if x and r.x then
                d2 = (x - r.x)^2 + (y - r.y)^2
            elseif not r.x then
                -- UnitPosition is unavailable in many instances. Path length
                -- is only an estimate and cannot account for doubling back.
                r.path = r.path + step
                d2 = r.path^2
            end
            if not blocked and r.ready and not r.missing and d2 and d2 >= db.yards^2
                and now - r.seen >= .5 and lootAllowsReminder(id,r,now) then
                if r.x and db.display.range>0 and d2>math.max(db.display.range,db.yards+1)^2 then
                    finish(id,now)
                elseif not r.x and stillClose(id) then
                    r.path = 0
                else
                    due[#due+1] = id
                    example = r.name
                end
            end
        end
    end
    if #due == 0 then return end
    if #due > 1 then example = #due .. " skinnable corpses" end
    if show(example) then
        markAlert(due,now)
        if not db.display.persistent then ext.live={} end
        for _,id in ipairs(due) do ext.live[id]=pending[id] end
        ext.counts[1]=ext.counts[1]+1
        ext.text=nil
        ext.tick(now)
        if ext.refreshStats then ext.refreshStats() end
        nextAlert = now + db.display.cooldown
        for _, id in ipairs(due) do finish(id, now) end
    end
end

local function movePreview()
    if db.display.locked then
        message("Uncheck Lock position in Display & sounds to move the reminder.")
        return
    end
    if not show("Release to save",true,true) then message("Move the reminder after combat.") end
end

local function preview()
    if not show("Young Wolf  (test)", true) then message("Test paused during combat.") end
end

local function clearReminders()
    ext.live={}
    clearPins()
    for id in pairs(pending) do finish(id, GetTime()) end
    banner:Hide()
    message("Current reminders cleared.")
end

local function distance(value)
    return math.max(5, math.min(40, math.floor((tonumber(value) or 10) + .5)))
end

-- One set of controls for the native AddOns page and the standalone fallback.
local launcher
local function openSettings()
    if inCombat() then message("Open settings after combat.") else openPanel() end
end

local function positionLauncher()
    local x,y=tonumber(db.rimX) or -.8,tonumber(db.rimY) or -.6
    launcher:ClearAllPoints()
    launcher:SetPoint("CENTER",Minimap,"CENTER",x*Minimap:GetWidth()/2,y*Minimap:GetHeight()/2)
end

local function dragLauncher()
    local x,y=GetCursorPosition()
    local cx,cy=Minimap:GetCenter()
    if not cx or not cy then return end
    local scale=Minimap:GetEffectiveScale()
    local dx,dy=x/scale-cx,y/scale-cy
    local length=math.sqrt(dx*dx+dy*dy)
    if length<1 then return end
    db.rimX,db.rimY=dx/length,dy/length
    positionLauncher()
end

local function syncLauncher()
    if not Minimap then return end
    if inCombat() then ext.deferLauncher=true; return end
    if not launcher then
        local b=CreateFrame("Button","SkinMeMaybeLauncher",Minimap)
        launcher=b
        b:SetSize(31,31)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(Minimap:GetFrameLevel()+10)
        b:RegisterForClicks("LeftButtonUp")
        b:RegisterForDrag("LeftButton")
        local art=b:CreateTexture(nil,"ARTWORK")
        art:SetSize(21,21)
        art:SetPoint("CENTER")
        art:SetTexture("Interface\\Icons\\INV_Misc_Pelt_Wolf_01")
        local ring=b:CreateTexture(nil,"OVERLAY")
        ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
        ring:SetSize(53,53)
        ring:SetPoint("TOPLEFT",-1,1)
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
        b:SetScript("OnClick",openSettings)
        b:SetScript("OnDragStart",function(self)
            GameTooltip:Hide()
            self:SetScript("OnUpdate",dragLauncher)
        end)
        local function stop(self) self:SetScript("OnUpdate",nil) end
        b:SetScript("OnDragStop",stop)
        b:SetScript("OnHide",stop)
        b:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:SetText("Skin Me Maybe")
            GameTooltip:AddLine("Click for settings. Drag to reposition.",1,1,1)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    positionLauncher()
    launcher:SetShown(db.showLauncher)
end


local function registerSettings()
    if openPanel then return end
    local panel = CreateFrame("Frame", "SkinMeMaybeOptions", UIParent)
    panel:Hide()
    panel.name = "Skin Me Maybe"
    local function text(font, x, y, value)
        local t = panel:CreateFontString(nil, "OVERLAY", font)
        t:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
        t:SetText(value)
        return t
    end
    local tips={
        size="Scale the entire reminder, including your mascot.",
        opacity="Set reminder opacity. Text background has its own control.",
        font="Change text size without resizing the mascot.",
        plate="Background opacity. Enable Text background in Display & sounds first.",
        duration="Seconds before the alert fades. Keep visible overrides this timer.",
        cooldown="Minimum time between visual alerts. Other eligible corpses wait.",
        delay="Minimum time between sounds. Visual reminders can still appear.",
        range="Maximum distance from the loot spot. Going farther dismisses the notice. Off removes the limit. Requires coordinates.",
        persistent="Keep the notice until you skin, dismiss, exceed maximum distance or the corpse is no longer skinnable.",
        distance="Show approximate yards to the nearest recorded loot spot when coordinates are available.",
        useShared="Use the account profile. Turn off to restore this character's preferences.",
        locked="Prevent movement. When unlocked, hold Alt and left-drag the reminder.",
        backdrop="Add a dark plate behind text in Text or Mascot style.",
        outline="Draw a black edge around each letter.",
        shadow="Add a dark shadow for contrast on bright terrain.",
        turn="Turn your character left or right in the reminder.",
        modelSize="Resize just the 3D character.",
        Bubble="Show a speech bubble behind your reminder text. The separate text background can also be enabled.",
        Buddy="Cycle through Misa, Fox, Dragon, Wolf and My Character. This selects Mascot style.",
        Personality="Basic stays still. Animated points and celebrates. Expressive adds idle poses, pouting and sleep after 10 seconds.",
        Channel="Choose which game volume control affects reminder sounds.",
        Minimap="Mark estimated loot spots for 30 seconds.",
        ShowLauncher="Hide or show the minimap button. Use /mskin to reopen settings.",
        Sound="Toggle audio for new reminders.",
        Distance="Walk this far away from a loot spot to trigger the reminder.",
        Move="Drag the preview to save its position. Hold Alt and left-drag a live reminder.",
        Save="Separate short messages with semicolons. Save a blank field to restore built-in messages.",
        Defaults="Restore default settings for the current profile. Your Things to try progress stays saved.",
        Auto="Enable reminders when Skinning is detected.",On="Track even if Skinning cannot be detected.",Off="Stop tracking and clear reminders."
    }
    tips.React=tips.Personality
    tips.Motion=tips.Personality
    tips.Plus,tips.Minus=tips.Distance,tips.Distance
    local function helpTip(b,key)
        local value=tips[key:gsub("Down$",""):gsub("Up$","")]
        if not value then return end
        b:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(value,1,1,1,1,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end

    local function button(name, title, x, y, w, click)
        local b = CreateFrame("Button", "SkinMeMaybe"..name, panel, "UIPanelButtonTemplate")
        b:SetSize(w, 26)
        b:SetPoint("TOPLEFT", x, -y)
        b:SetText(title)
        helpTip(b,name)
        b:SetScript("OnClick", click)
        return b
    end
    text("GameFontNormalLarge", 22, 22, panel.name)

    text("GameFontNormal", 22, 85, "Reminders")
    local status = text("GameFontHighlight", 264, 85, "")
    local modes = {}
    for i, title in ipairs({"Auto", "On", "Off"}) do
        local mode = title:lower()
        modes[mode] = button(title, title, 22 + (i-1)*110, 108, 104, function()
            db.mode = mode
            refresh()
        end)
    end
    local help = text("GameFontHighlightSmall", 22, 143, "")
    local hints = {
        auto = "Only track corpses when you know Skinning.",
        on = "Track even if WoW cannot detect your profession.",
        off = "Tracking is off. Pending reminders have been cleared.",
    }

    text("GameFontNormal", 22, 184, "Reminder distance")
    local yards = text("GameFontHighlight", 264, 184, "")
    local slider = CreateFrame("Slider", "SkinMeMaybeDistance", panel, "OptionsSliderTemplate")
    slider:SetSize(244, 18)
    slider:SetPoint("TOPLEFT", 62, -216)
    slider:SetMinMaxValues(5, 40)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    for _, suffix in ipairs({"Low", "High", "Text"}) do
        local label = slider[suffix] or _G["SkinMeMaybeDistance"..suffix]
        if label then label:SetText("") end
    end
    local function setDistance(value)
        db.yards = distance(value)
        syncPanel()
    end
    local minus = button("Minus", "-", 22, 212, 30, function() setDistance(db.yards-1) end)
    local plus = button("Plus", "+", 316, 212, 30, function() setDistance(db.yards+1) end)
    text("GameFontHighlightSmall", 22, 248, "Walk 5 to 40 yards away. Alerts wait until combat ends.")
    local sound = CreateFrame("CheckButton", "SkinMeMaybeSound", panel, "UICheckButtonTemplate")
    sound:SetSize(28, 28)
    sound:SetPoint("TOPLEFT", 18, -274)
    sound:SetHitRectInsets(0, -180, 0, 0)
    text("GameFontHighlight", 49, 281, "Play a reminder chime")
    helpTip(sound,"Sound")
    sound:SetScript("OnClick", function(self) db.sound = not not self:GetChecked(); syncPanel() end)
    local pin=CreateFrame("CheckButton","SkinMeMaybeMinimap",panel,"UICheckButtonTemplate")
    pin:SetSize(28,28)
    pin:SetPoint("TOPLEFT",18,-303)
    pin:SetHitRectInsets(0,-298,0,0)
    text("GameFontHighlight",49,310,"Mark loot spots on minimap (30 sec)")
    helpTip(pin,"Minimap")
    pin:SetScript("OnClick",function(self)
        db.minimap=not not self:GetChecked()
        if not db.minimap then clearPins() end
    end)
    local showButton=CreateFrame("CheckButton","SkinMeMaybeShowLauncher",panel,"UICheckButtonTemplate")
    showButton:SetSize(28,28)
    showButton:SetPoint("TOPLEFT",18,-332)
    showButton:SetHitRectInsets(0,-260,0,0)
    text("GameFontHighlight",49,339,"Show minimap settings button")
    helpTip(showButton,"ShowLauncher")
    showButton:SetScript("OnClick",function(self)
        db.showLauncher=not not self:GetChecked()
        syncLauncher()
    end)
    button("Preview", "Preview", 22, 366, 99, preview)
    button("Clear", "Clear reminders", 126, 366, 128, clearReminders)
    button("Defaults", "Defaults", 259, 366, 87, function()
        db.showLauncher,db.rimX,db.rimY=true,nil,nil
        syncLauncher()
        db.minimap=false
        ext.live={}
        clearPins()
        setup(true)
        banner:Hide()
        db.mode, db.yards, db.sound = "auto", 10, true
        refresh()
    end)

    local main=panel
    local page=CreateFrame("Frame",nil,main)
    page:SetAllPoints(main)
    page:EnableMouse(true)

    page:SetFrameLevel(main:GetFrameLevel()+10)
    local shade=page:CreateTexture(nil,"BACKGROUND")
    shade:SetAllPoints(page)
    shade:SetColorTexture(.058,.04,.07,1)
    page:Hide()
    local update
    button("Customize","Display & sounds",22,45,165,function() page:Show(); update() end)
    panel=page
    text("GameFontNormalLarge",22,18,"Display & audio")
    button("Back","Back",278,12,70,function() page:Hide() end)
    local function cyclePersonality()
        local p=db.display
        p.personality=(p.personality+1)%3+1
        p.motion=p.personality~=1
        update()
        if db.display.style==4 then preview() end
    end
    local motion=button("Motion","",177,12,99,cyclePersonality)
    local rows={}
    local function choice(name,title,x,y,w,fn)
        local b=button(name,title,x,y,w,fn)
        rows[#rows+1]={b,title}
        return b
    end
    for i,title in ipairs(styles) do
        choice("Style"..i,title,20+(i-1)*83,48,81,function()
            db.display.style=i
            update()
            preview()
        end)
    end
    local moveButton=button("Move","Drag to move",20,80,120,movePreview)
    local resetButton=button("Center","Reset position",142,80,116,function()
        db.display.x,db.display.y=0,155
        preview()
    end)
    button("Test","Preview",260,80,90,preview)
    local labels,steppers={},{}
    local function step(key,title,x,y,a,b,delta,unit)
        labels[key]={text("GameFontHighlightSmall",x+26,y+6,""),title,unit}
        for _,sign in ipairs({-1,1}) do
            local control=button(key..(sign<0 and "Down" or "Up"),sign<0 and "-" or "+",x+(sign<0 and 0 or 137),y,24,function()
                local p=db.display
                p[key]=limit(p[key]+sign*delta+(key=="cooldown" and sign<0 and .5 or 0),a,b,a)
                update()
                if key=="size" or key=="opacity" or key=="font" or key=="plate" or key=="modelSize" or key=="turn" then show("Preview",true,false,true) end
            end)
            steppers[control]=key
        end
    end
    step("size","Size",20,114,60,160,10,"%")
    step("opacity","Opacity",189,114,20,100,10,"%")
    text("GameFontNormal",22,240,"Notification sound")
    local channel=button("Channel","",189,234,161,function()
        db.display.channel=db.display.channel%3+1
        update()
    end)
    local options={}
    for i=1,10 do
        local title=names[i] or (i==9 and "Random" or "Off")
        options[i]=button("Tone"..i,title,20+((i-1)%2)*169,266+math.floor((i-1)/2)*29,161,function()
            local p=db.display
            if db.sound and p.tone==9 and i<=8 then
                p.pool[i]=p.pool[i]==false
                local any=false
                for k=1,8 do if p.pool[k]~=false then any=true end end
                if not any then p.pool[i]=true end
            else
                db.sound=i~=10
                if i~=10 then p.tone=(i==9 and p.tone==9) and 1 or i end
            end
            syncPanel()
            update()
        end)
    end
    local hint=text("GameFontHighlightSmall",22,417,"")
    step("delay","Sound gap",20,444,0,30,1,"s")
    button("Listen","Play sound",189,444,161,function() play(true) end)
    local switches={}
    local function option(key,title,x,y)
        local b=CreateFrame("CheckButton","SkinMeMaybe"..key,page,"UICheckButtonTemplate")
        b:SetSize(26,26)
        b:SetPoint("TOPLEFT",x,-y)
        helpTip(b,key)
        b:SetHitRectInsets(0,-135,0,0)
        text("GameFontHighlight",x+28,y+6,title)
        b:SetScript("OnClick",function(self)
            db.display[key]=not not self:GetChecked()
            if key=="locked" then
                if moving or dragging then banner:Hide()
                elseif banner:IsVisible() then syncMouse(); ext.movement:SetText(ext.hint()) end
            elseif not inCombat() then
                show("Young Wolf  (test)",true,false,true)
            end
            update()
        end)
        switches[key]=b
    end
    option("locked","Lock position",18,148)
    option("backdrop","Text background",187,148)
    option("outline","Text outline",18,176)
    option("shadow","Text shadow",187,176)
    local moveHint=text("GameFontHighlightSmall",22,207,"")
    update=function()
        local p=db.display
        for key,b in pairs(switches) do
            b:SetChecked(p[key])
            b:SetEnabled(key=="locked" or p.style==2 or p.style==4)
        end
        moveButton:SetEnabled(not p.locked)
        resetButton:SetEnabled(not p.locked)
        moveHint:SetText(p.locked and "Unlock to move or reset the reminder." or "Hold Alt and drag a visible reminder to move it.")
        motion:SetText(({"Basic","Animated","Expressive"})[p.personality])
        motion:SetEnabled(p.style==4)
        for i,r in ipairs(rows) do r[1]:SetEnabled(i~=p.style) end
        for k,r in pairs(labels) do r[1]:SetText(r[2].." "..(k=="range" and p[k]==0 and "off" or p[k]..r[3])) end
        channel:SetText("Channel: "..channels[p.channel])
        local random=db.sound and p.tone==9
        for i,b in ipairs(options) do
            local selected=db.sound and (i==p.tone or (random and i<=8 and p.pool[i]~=false)) or (not db.sound and i==10)
            local title=names[i] or (i==9 and "Random" or "Off")
            b:SetText(selected and "|cffffa4cc[ "..title.." ]|r" or title)
        end
        hint:SetText(random and "Pick sounds to include. Click Random again to exit." or "Select Random to mix sounds. Off keeps visual alerts.")
    end
    panel=main
    local more=CreateFrame("Frame",nil,main)
    more:SetAllPoints(main)
    more:EnableMouse(true)
    more:SetFrameLevel(main:GetFrameLevel()+10)
    local bg=more:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(more)
    bg:SetColorTexture(.058,.04,.07,1)
    more:Hide()
    local edit,stats
    button("More","More options",193,45,155,function()
        more:Show()
        edit:SetText(db.display.words)
        update()
    end)
    panel=more
    text("GameFontNormalLarge",22,18,"More options")
    button("Return","Back",278,12,70,function() more:Hide() end)
    local buddy=button("Buddy","",20,50,161,function()
        local p=db.display
        if p.buddy==4 then p.lastBuddy=4 end
        p.buddy=p.buddy%5+1
        p.style=4
        update()
        preview()
    end)
    local personality=button("Personality","",189,50,161,function()
        db.display.style=4
        cyclePersonality()
    end)
    step("font","Font",20,84,75,135,5,"%")
    step("plate","Backdrop",189,84,0,100,4,"%")
    step("duration","Duration",20,116,3,30,1,"s")
    step("cooldown","Alert gap",189,116,0,60,1,"s")
    step("range","Max distance",20,148,0,500,50,"y")
    local flags={}
    local function flag(key,title,x,y)
        local b=CreateFrame("CheckButton","SkinMeMaybe"..key,more,"UICheckButtonTemplate")
        b:SetSize(26,26)
        b:SetPoint("TOPLEFT",x,-y)
        helpTip(b,key)
        b:SetHitRectInsets(0,-135,0,0)
        text("GameFontHighlight",x+28,y+6,title)
        flags[key]=b
        b:SetScript("OnClick",function(self)
            local on=not not self:GetChecked()
            if key=="useShared" then
                reset()
                ext.profile(on)
                setup(false)
                edit:SetText(db.display.words)
                syncLauncher()
                refresh()
            else
                db.display[key]=on
                if key=="persistent" and next(ext.live) and not ext.preview then
                    hideAt=on and math.huge or GetTime()+db.display.duration
                end
            end
            update()
        end)
    end
    flag("persistent","Keep visible",189,148)
    flag("distance","Show distance",20,180)
    text("GameFontHighlightSmall",22,212,"Max distance hides alerts beyond the selected range.")
    text("GameFontNormal",22,240,"Custom lines (separate with ;)")
    edit=CreateFrame("EditBox","SkinMeMaybeWords",more,"InputBoxTemplate")
    edit:SetSize(245,26)
    edit:SetPoint("TOPLEFT",28,-261)
    edit:SetMaxLetters(200)
    edit:SetAutoFocus(false)
    local function save()
        db.display.words=edit:GetText():gsub("[|%c]","")
        edit:ClearFocus()
        preview()
    end
    edit:SetScript("OnEnterPressed",save)
    edit:SetScript("OnEscapePressed",function() edit:SetText(db.display.words); edit:ClearFocus() end)
    button("Save","Save",281,261,69,save)
    text("GameFontHighlightSmall",22,292,"Keep lines short. Save an empty box to restore defaults.")
    flag("useShared","Use shared settings",20,319)
    text("GameFontHighlightSmall",22,350,"Uncheck to return to this character's own settings.")
    text("GameFontNormal",22,382,"This session")
    stats=text("GameFontHighlight",22,408,"")
    button("ResetStats","Reset counts",20,444,161,function()
        ext.counts={0,0,0}
        update()
    end)
    button("Try","Preview",189,444,161,preview)
    ext.refreshStats=function() if more:IsVisible() then stats:SetText(ext.stats()) end end
    panel=main
    local lab=CreateFrame("Frame","SkinMeMaybeLabPage",main)
    lab:SetAllPoints(main)
    lab:SetFrameLevel(main:GetFrameLevel()+10)
    lab:EnableMouse(true)
    local dark=lab:CreateTexture(nil,"BACKGROUND")
    dark:SetAllPoints(lab)
    dark:SetColorTexture(.058,.04,.07,1)
    lab:Hide()
    lab:SetScript("OnHide",function()
        if ext.previewDisplay then banner:Hide() end
    end)
    button("Lab","Beta options",193,408,155,function() lab:Show(); update() end)
    panel=lab
    text("GameFontNormalLarge",22,18,"My Character")
    button("LabBack","Back",278,12,70,function() lab:Hide() end)
    local function previewCharacter()
        local sample=ext.copy(db.display)
        sample.style,sample.buddy=4,5
        update()
        show("Young Wolf  (test)",true,false,true,sample)
    end
    local selectPlayer=button("Player","My Character",20,53,161,function()
        local p=db.display
        if p.style==4 and p.buddy==5 then
            p.buddy=p.lastBuddy or 1
            update()
            show("Young Wolf  (test)",true,false,true)
        else
            if p.buddy~=5 then p.lastBuddy=p.buddy end
            p.style,p.buddy=4,5
            update()
            show("Young Wolf  (test)",true,false,true)
        end
    end)
    local view=button("View","",189,53,161,function()
        db.display.portrait=not db.display.portrait
        previewCharacter()
    end)
    step("modelSize","Size",20,87,72,160,8,"px")
    step("turn","Rotate",189,87,-180,180,15," deg")
    local bubble=button("Bubble","",20,121,161,function()
        db.display.bubble=not db.display.bubble
        previewCharacter()
    end)
    local reaction=button("React","",189,121,161,function()
        local p=db.display
        p.personality=p.personality%3+1
        p.motion=p.personality~=1
        previewCharacter()
    end)
    text("GameFontHighlightSmall",22,160,"Preview is temporary. Use My Character saves your choice.")
    text("GameFontHighlightSmall",22,180,"Expressive waves, points and sleeps after 10 seconds.")
    text("GameFontNormalLarge",22,217,"Loot check")
    text("GameFontHighlightSmall",22,254,"Get a reminder if you can loot the corpse or it is empty.")
    text("GameFontHighlightSmall",22,276,"Loot reserved for someone else stays quiet. If status is")
    text("GameFontHighlightSmall",22,294,"unknown, you may miss a reminder.")
    text("GameFontNormal",22,333,"Try it with a friend")
    text("GameFontHighlightSmall",22,356,"Compare your loot, a friend's loot and an empty corpse.")
    text("GameFontHighlightSmall",22,375,"Check if you can skin each one when the alert appears.")
    button("PlayerTest","Preview character",20,429,161,previewCharacter)
    button("LabDone","Done",189,429,161,function() lab:Hide() end)
    local function syncLab(p)
        local on=p.style==4 and p.buddy==5
        selectPlayer:SetText(on and "Restore mascot" or "Use My Character")
        view:SetText(p.portrait and "Portrait" or "Full body")
        bubble:SetText(p.bubble and "Bubble on" or "Bubble off")
        reaction:SetText(({"Basic","Animated","Expressive"})[p.personality])
        for b,key in pairs(steppers) do
            if key=="modelSize" or key=="turn" then b:SetEnabled(on) end
        end
    end
    panel=main

    local original=update
    update=function()
        original()
        local p=db.display
        local disabled={duration=p.persistent,plate=not (p.backdrop or (p.style==4 and p.buddy==5 and p.bubble)) or (p.style~=2 and p.style~=4),font=p.style==3,delay=not db.sound}
        for b,key in pairs(steppers) do b:SetEnabled(not disabled[key]) end
        for key,row in pairs(labels) do row[1]:SetAlpha(disabled[key] and .45 or 1) end
        channel:SetEnabled(db.sound)
        syncLab(p)
        buddy:SetText(ext.buddies[p.buddy])
        personality:SetText(({"Basic","Animated","Expressive"})[p.personality])
        for k,b in pairs(flags) do b:SetChecked(k=="useShared" and SkinMeMaybeDB.useShared or p[k] or false) end
        stats:SetText(ext.stats())
    end
    panel=main

    local checklist=CreateFrame("Frame","SkinMeMaybeChecklist",main)
    checklist:SetAllPoints(main)
    checklist:SetFrameLevel(main:GetFrameLevel()+10)
    checklist:EnableMouse(true)
    local shade=checklist:CreateTexture(nil,"BACKGROUND")
    shade:SetAllPoints(checklist)
    shade:SetColorTexture(.058,.04,.07,1)
    checklist:Hide()
    local items={
        "Preview Basic, Animated and Expressive.",
        "Try Misa, Fox, Dragon and Wolf.",
        "Keep visible for 10s to see sleep, then dismiss.",
        "Save a custom line, then clear it.",
        "Try font size and backdrop on bright terrain.",
        "Alt-drag, lock, then try dragging again.",
        "Try Random, Off and the sound gap.",
        "Loot two mobs and walk away after combat.",
        "Walk away and watch the distance change.",
        "Check the minimap mark and max range.",
        "Try duration, alert gap and Keep visible.",
        "Skin one of two, then check /mskin stats.",
        "Share settings on an alt, then opt out.",
        "Reload and check settings and this list."
    }
    local boxes={}
    local progress
    local function redraw()
        local count=0
        for i,b in ipairs(boxes) do
            local done=SkinMeMaybeTips140[i]==true
            b:SetChecked(done)
            if done then count=count+1 end
        end
        progress:SetText(count.." / "..#items.." tried")
    end
    local function openList()
        page:Hide()
        more:Hide()
        redraw()
        checklist:Show()
    end
    text("GameFontHighlightSmall",22,451,"Hold Alt and left-drag a visible reminder to move it.")
    button("ChecklistOpen","Things to try",22,408,162,openList)
    panel=checklist
    text("GameFontNormalLarge",22,18,"Things to try")
    button("ChecklistBack","Back",278,12,70,function() checklist:Hide() end)
    text("GameFontHighlightSmall",22,46,"Optional suggestions. Progress is saved on this account.")
    for i,label in ipairs(items) do
        local y=66+(i-1)*25
        local box=CreateFrame("CheckButton","SkinMeMaybeCheck"..i,checklist,"UICheckButtonTemplate")
        box:SetSize(24,24)
        box:SetPoint("TOPLEFT",18,-y)
        box:SetHitRectInsets(0,-303,0,0)
        text("GameFontHighlightSmall",45,y+6,label)
        box:SetScript("OnClick",function(self)
            SkinMeMaybeTips140[i]=not not self:GetChecked()
            redraw()
        end)
        boxes[i]=box
    end
    progress=text("GameFontNormal",22,447,"")
    button("ListPreview","Preview",161,439,90,preview)
    button("ListReset","Reset list",255,439,94,function()
        for i=1,#items do SkinMeMaybeTips140[i]=nil end
        redraw()
    end)
    panel=main
    function ext.welcome()
        if SkinMeMaybeTips140.characterSeen or inCombat() or UnitIsDeadOrGhost("player") then return end
        local box=CreateFrame("Frame","SkinMeMaybeWelcome",UIParent)
        box:Hide()
        box:SetSize(406,171)
        box:SetPoint("CENTER")
        box:SetFrameStrata("DIALOG")
        box:EnableMouse(true)
        local bg=box:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(box)
        bg:SetColorTexture(.065,.037,.07,.98)
        panel=box
        text("GameFontNormalLarge",20,18,"Skin Me Maybe  |  1.5 Beta")
        text("GameFontHighlight",20,50,"Try your own WoW character as the reminder!")
        text("GameFontHighlightSmall",20,76,"Hold Alt and left-drag a reminder to move it.")
        text("GameFontHighlightSmall",20,95,"Open /mskin > Beta options for models and the loot check.")
        button("WelcomeSettings","Settings",18,125,110,function() box:Hide(); openSettings() end)
        button("WelcomeList","Beta options",133,125,137,function()
            box:Hide()
            if not inCombat() then openSettings(); lab:Show(); update() end
        end)
        button("WelcomeClose","Close",275,125,110,function() box:Hide() end)
        panel=main
        ext.welcomeBox=box
        box:Show()
        SkinMeMaybeTips140.characterSeen=true
    end
    panel:SetScript("OnHide",function() page:Hide(); more:Hide(); checklist:Hide(); lab:Hide() end)


    local syncing = false
    syncPanel = function()
        if not db or not panel:IsVisible() then return end
        syncing = true
        for mode, b in pairs(modes) do
            local title = mode:sub(1,1):upper()..mode:sub(2)
            b:SetText(mode == db.mode and ("|cffffa4cc[ "..title.." ]|r") or title)
            b:SetEnabled(mode ~= db.mode)
        end
        status:SetText(active and "|cff80eb9dActive|r" or "|cffffaf93Inactive|r")
        help:SetText(hints[db.mode])
        yards:SetText(db.yards.." yards")
        slider:SetValue(db.yards)
        minus:SetEnabled(db.yards > 5)
        plus:SetEnabled(db.yards < 40)
        sound:SetChecked(db.sound)
        pin:SetChecked(db.minimap)
        showButton:SetChecked(db.showLauncher)
        update()
        syncing = false
    end
    helpTip(slider,"Distance")
    slider:SetScript("OnValueChanged", function(_, value)
        if not syncing then setDistance(value) end
    end)
    panel:SetScript("OnShow", syncPanel)
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory and Settings.OpenToCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        openPanel = function() Settings.OpenToCategory(category:GetID()) end
    else
        panel:SetSize(390, 500)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:EnableMouse(true)
        local bg = panel:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints(panel)
        bg:SetColorTexture(.065, .037, .07, .97)
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        close:SetScript("OnClick", function() panel:Hide() end)
        if UISpecialFrames then table.insert(UISpecialFrames, "SkinMeMaybeOptions") end
        openPanel = function() panel:Show() end
    end
end

local function handle(_, event, ...)
    local now = GetTime()
    if event == "ADDON_LOADED" then
        if (...) ~= addonName then return end
        db = type(SkinMeMaybeDB) == "table" and SkinMeMaybeDB or {}
        -- One-time beta 2 reset. Later logins retain the tester's new choices.
        if db.preferencesVersion ~= 2 then db={preferencesVersion=2} end
        if type(SkinMeMaybeTips140)~="table" then
            SkinMeMaybeTips140=type(SkinMeMaybeBeta140)=="table" and SkinMeMaybeBeta140 or {}
            SkinMeMaybeBeta140=nil
        end
        SkinMeMaybeDB = db
        ext.profile(db.useShared==true)
        db.showLauncher=db.showLauncher~=false
        db.minimap=db.minimap==true
        setup(false)
        db.yards = distance(db.yards)
        if db.mode ~= "on" and db.mode ~= "off" then db.mode = "auto" end
        if type(db.sound) ~= "boolean" then db.sound = true end
        refresh()
        syncLauncher()
        registerSettings()
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="UPDATE_SHAPESHIFT_FORM" or event=="UNIT_MODEL_CHANGED" then
        if event=="UNIT_MODEL_CHANGED" and visible(...)~="player" then return end
        if banner:IsVisible() and ext.visual().style==4 and ext.visual().buddy==5 and not inCombat() then
            ext.failures,ext.reloadAt=0,now+.15
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        syncLauncher()
        reset()
        fighting = UnitAffectingCombat("player")
        ext.welcome()
        refresh()
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        ext.welcome()
    elseif event == "PLAYER_DEAD" or event == "PLAYER_LEAVING_WORLD" then
        reset()
    elseif event == "SPELLS_CHANGED" or event == "SKILL_LINES_CHANGED" then
        refresh()
    elseif event == "PLAYER_REGEN_DISABLED" then
        fighting = true
        if ext.welcomeBox then ext.welcomeBox:Hide() end
        hidePins()
        banner:Hide()
    elseif event == "PLAYER_REGEN_ENABLED" then
        fighting = false
        if ext.deferLauncher then ext.deferLauncher=nil; syncLauncher() end
        ext.welcome()
        quietUntil, scanAfter = now + .65, 0
        for _, r in pairs(pending) do r.checkAt = nil end
    elseif not active then
        return
    elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
        collectLoot(now)
        scanAfter = 0
    elseif event == "LOOT_CLOSED" then
        lootUntil, quietUntil, scanAfter = 0, now + .45, 0
        scan(now)
    elseif event == "UPDATE_MOUSEOVER_UNIT" or event == "PLAYER_TARGET_CHANGED" then
        scanAfter = 0
        local unit = event == "UPDATE_MOUSEOVER_UNIT" and "mouseover" or "target"
        local id = idOf(unit)
        if id then inspect(unit, id, now) end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        local unit = visible(...)
        local id = unit and idOf(unit)
        if id and pending[id] then inspect(unit, id, now) end
    else
        local unit, a, b, c = ...
        if visible(unit) ~= "player" then return end
        local sent = event == "UNIT_SPELLCAST_SENT"
        local spell = visible(b)
        if sent then spell = visible(c) end
        if not isSkin(spell) then return end
        if sent or event == "UNIT_SPELLCAST_START" then
            local name = sent and visible(a) or nil
            local id = (not sent and casting and casting.id) or skinTarget(name)
            casting = { id=id, untilTime=now+8 }
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local id=(casting and casting.id) or skinTarget()
            ext.counts[2]=ext.counts[2]+1
            if ext.refreshStats then ext.refreshStats() end
            local matched=id and ext.live[id]
            if matched then ext.live[id]=nil end
            if matched and not next(ext.live) and not ext.preview and not animate then banner:Hide() end
            if matched and not next(ext.live) and animate and not ext.preview and banner:IsVisible() and now<hideAt and not inCombat() then
                happy,appeared,hideAt=true,now,now+1.1
                heading:SetText(db.display.buddy==1 and "Nice work, nya!" or "Nice work!")
                positionDismiss()
            end
            if id and spots[id] then spots[id]=nil; updatePins(now) end
            finish(id, now)
            casting, quietUntil = nil, now + .5
        else
            -- Failed or interrupted skins should still produce reminders.
            casting = nil
        end
    end
end

events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
events:RegisterUnitEvent("UNIT_MODEL_CHANGED","player")
events:SetScript("OnEvent", handle)
events:SetScript("OnUpdate", tick)
for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
    "SPELLS_CHANGED", "SKILL_LINES_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
    "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "UPDATE_MOUSEOVER_UNIT",
    "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED",
}) do events:RegisterEvent(event) end
for _, suffix in ipairs({ "SENT", "START", "SUCCEEDED", "FAILED", "INTERRUPTED" }) do
    events:RegisterUnitEvent("UNIT_SPELLCAST_" .. suffix, "player")
end

SLASH_SKINMEMAYBE1 = "/mskin"
SLASH_SKINMEMAYBE2 = "/skinmemaybe"
SlashCmdList.SKINMEMAYBE = function(input)
    local command = input:lower():match("^%s*(.-)%s*$")
    if command == "" or command == "settings" or command == "options" then
        openSettings()
        return
    elseif command == "move" then
        movePreview()
        return
    elseif command == "test" then
        preview()
        return
    elseif command == "on" or command == "off" or command == "auto" then
        db.mode = command
        refresh()
    elseif command == "sound" then
        db.sound = not db.sound
    elseif command=="stats" then message(ext.stats()); return
    elseif command == "clear" then
        clearReminders()
        return
    elseif command:match("^%d+$") and tonumber(command) >= 5 and tonumber(command) <= 40 then
        db.yards = tonumber(command)
    elseif command ~= "status" then
        message("/mskin opens settings. Commands: status, stats, test, move, sound, 5-40 (yards), auto, on, off, clear")
    end
    syncPanel()
    message((active and "Active" or "Inactive") .. " (" .. db.mode .. ")  |  " ..
        db.yards .. " yards  |  Sound " .. (db.sound and "on" or "off"))
end

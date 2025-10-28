pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
tpx = 12*8+4
tpy = 9*8+4
tfc = "up"
ts  = 0
plats = {
  {13.125,12.875,4.125,5.875},
  {2.125,1.875,6.125,7.875},
  {10.125,10.875,9.125,10.875}
  }
npsg = {3,4,7}
puffdisp = {-3,3}
-- Coordinates to consider the train stopped at a platform
atplt = {{12,13,3,5},
         {3,4,8,10},
         {9,13,8.5,10}}

function rndb(l,u)
  return rnd(u-l)+l
end

function _init()
  srand(4)
  sidingst = "closed"
  loco = train:new({x=tpx,
                    y=tpy,
                    speed=0,
                    facing="up",
                    bsspr=1})
  c1 = train:new({x=tpx,
                  y=tpy+8,
                  speed=0,
                  facing="up",
                  bsspr=3})
  c2 = train:new({x=tpx,
                  y=tpy+16,
                  speed=0,
                  facing="up",
                  bsspr=3})
  psngrs = {}
  for iplt=1,#npsg do
    pltdm = plats[iplt]
    if npsg[iplt] > 0 then
      for ipsn=1,npsg[iplt] do
        add(psngrs,
            movespr:new({
              x = rndb(pltdm[1]*8,(pltdm[2]+1)*8),
              y = rndb(pltdm[3]*8,(pltdm[4]+1)*8)
              }))
        psngrs[#psngrs].plat=iplt
        psngrs[#psngrs].ontrain=false
      end
    end    
  end
  
  traincontroller:setsp(0)

  steampart = {}
  puffpart = {}
  timetopuff = 1000
  timefrompuff = 0
  statstop = false -- are we stopped at a platform?
  platn = null -- which platform at we at?
end

function _draw()
  cls()
  camera(0,0)
  map(0,0,0,0,16,16)
  
  loco:draw()
  c1:draw()
  c2:draw()
  for i=1,#psngrs do
    psngrs[i]:draw()
  end
  if steampart then
    for i=1,#steampart do
      --printh("drawing steam "..i.." at "..steampart[i].x..", "..steampart[i].y)
      steampart[i]:draw()
    end
  end
  if puffpart then
    for i=1,#puffpart do
      puffpart[i]:draw()
    end
  end

  print(traincontroller.setpointn, 1, 1, 7)
end

pfuncs = {
  ["up"] = function(prnt,chld) chld.y = prnt.y + 8 end,
  ["down"] = function(prnt,chld) chld.y = prnt.y - 8 end,
  ["left"] = function(prnt,chld) chld.x = prnt.x + 8 end,
  ["right"] = function(prnt,chld) chld.x = prnt.x - 8 end
}
rpfuncs = {
  ["up"] = function(prnt,chld) chld.y = prnt.y - 8 end,
  ["down"] = function(prnt,chld) chld.y = prnt.y + 8 end,
  ["left"] = function(prnt,chld) chld.x = prnt.x - 8 end,
  ["right"] = function(prnt,chld) chld.x = prnt.x + 8 end
}

function stoppassengers()
  for i=1,#psngrs do
    psngrs[i].moving = false
  end
end

function _update()
  ttpx = tpx
  ttpy = tpy
  
  traincontroller:update()
  loco.speed = traincontroller.curspeed

  if loco.speed > 0 then
    statstop = false
    dst = loco:update()
    if loco.facing == c1.facing then
      pfuncs[loco.facing](loco, c1)
    else
      dst = c1:update(dst)
    end
    if c1.facing == c2.facing then
      pfuncs[c1.facing](c1, c2)
    else
      dst = c2:update(dst)
    end
  elseif loco.speed < 0 then
    statstop = false
    dst = c2:update()
    if c2.facing == c1.facing then
      rpfuncs[c2.facing](c2, c1)
    else
      dst = c1:update(dst)
    end
    if c1.facing == loco.facing then
      rpfuncs[c1.facing](c1, loco)
    else
      dst = loco:update(dst)
    end
  else
    sfx(-1,3)
    if not statstop then
      -- Are we at a platform?
      for iplt=1,#atplt do
        apt = atplt[iplt]
        if loco.x >= apt[1]*8 and loco.x <= apt[2]*8 and
           loco.y >= apt[3]*8 and loco.y <= apt[4]*8 then
          statstop = true
          platn = iplt
          break
        end
      end
      if statstop then
        -- get passengers on
        for i=1,#psngrs do
          if not psngrs[i].ontrain and psngrs[i].plat == platn then
            car = rnd{1,2}
            if car == 1 then
              psngrs[i].targetx = c1.x
              psngrs[i].targety = c1.y
            else
              psngrs[i].targetx = c2.x
              psngrs[i].targety = c2.y
            end
          end
        end
      end
    end
    if statstop then
      for i=1,#psngrs do
        if psngrs[i].plat == platn and not psngrs[i].ontrain then
          if abs(psngrs[i].x - psngrs[i].targetx) < 1 and
             abs(psngrs[i].y - psngrs[i].targety) < 1 then
            psngrs[i].ontrain = true
            psngrs[i].visible = false
          else
            psngrs[i].moving = true
          end
        end
      end
    end
  end
  
  for i=1,#psngrs do
    psngrs[i]:update()
  end
  
  if steampart then
    for i=1,#steampart do
      steampart[i]:update()
      --printh("stm "..i.." is "..tostr(steampart[i].dead))
    end
    for i=#steampart,1,-1 do
      if steampart[i].dead do
        deli(steampart,i)
      end
    end
  end
  if puffpart then
    for i=1,#puffpart do
      puffpart[i]:update()
    end
    for i=#puffpart,1,-1 do
      if puffpart[i].dead do
        deli(puffpart,i)
      end
    end
  end

  if btnp(⬇️) then
    if loco.speed == 0 then
      stoppassengers()
    end
    traincontroller:decsp()
    --loco.speed = max(loco.speed-0.25,-4)		  
  end
  if btnp(⬆️) then
    if loco.speed == 0 then
      stoppassengers()
      timefrompuff = 1000
      ssr = stmrset[loco.facing]
      add(steampart,steam:new({
        x=loco.x+ssr["ox"], y=loco.y+ssr["oy"],
        rot=ssr["rot"], flipx=ssr["flipx"], flipy=ssr["flipy"]
      }))
      steampart[#steampart]:init()
      ssl = stmlset[loco.facing]
      add(steampart,steam:new({
        x=loco.x+ssl["ox"], y=loco.y+ssl["oy"],
        rot=ssl["rot"], flipx=ssl["flipx"], flipy=ssl["flipy"]
      }))
      steampart[#steampart]:init()
    end
    traincontroller:incsp()
	--loco.speed = min(loco.speed+0.25,4)
  end
  if btnp(⬅️) then
    switchsiding()
  end
  if btnp(➡️) then
    traincontroller:brake()
    sfx(1,3)
  end
  
  c1.speed = loco.speed
  c2.speed = loco.speed

  if loco.speed != 0 then
    if abs(loco.speed) < 0.33 then
      timetopuff = 5 / abs(loco.speed)
    elseif abs(loco.speed) < 0.75 then
      timetopuff = 8 / abs(loco.speed)
    elseif abs(loco.speed) < 1 then
      timetopuff = 10 / abs(loco.speed)
    else
      timetopuff = 15 / abs(loco.speed)
    end   
    timefrompuff += 1
    if timefrompuff >= timetopuff then
      timefrompuff = 0
      fp = funnelpos[loco.facing]
      if traincontroller.brakeforce == 0 then
        add(puffpart,puff:new({x=loco.x+fp["ox"], y=loco.y+fp["oy"]}))
        puffpart[#puffpart]:init()
      end
    end
  end
end

stmrset = {
  ["up"] = {ox=3, oy=-3, rot=0, flipx=false, flipy=false},
  ["down"] = {ox=-11, oy=-3, rot=2, flipx=false, flipy=false},
  ["left"] = {ox=-3, oy=-11, rot=3, flipx=false, flipy=false},
  ["right"] = {ox=-5, oy=3, rot=1, flipx=false, flipy=false}
}
stmlset = {
  ["up"] = {ox=-11, oy=-3, rot=0, flipx=true, flipy=false},
  ["down"] = {ox=3, oy=-3, rot=2, flipx=true, flipy=false},
  ["left"] = {ox=-3, oy=3, rot=3, flipx=false, flipy=true},
  ["right"] = {ox=-5, oy=-11, rot=1, flipx=false, flipy=true}
}
funnelpos = {
  ["up"] = {ox=0, oy=-3},
  ["down"] = {ox=0, oy=3},
  ["left"] = {ox=-3, oy=0},
  ["right"] = {ox=3, oy=0}
}

-- is map location a track tile?
function istrack(mx, my)
  local i = mget(flr(mx), flr(my))
  return (i > 16 and i < 27) 
end

-- Among cardinal directions where is there track?
-- Up, Right, Down, Left
function adjtrack(mx, my)
  --printh("adjtrack "..mx..", "..my)
  return {istrack(mx, my-1),
          istrack(mx+1, my),
          istrack(mx, my+1),
          istrack(mx-1, my)}
end

-->8
-- a sprite that behaves as a train

train = {speed = 0,
         facing = "up",
         x = 0, -- position in pixels
         y = 0,
         bsspr = 1, -- Index of first sprite
         ox = 4, -- offset to centre of sprite
         oy = 4}

-- Train pixel coords to map coords
function train:tomapcoords(px,py,facing)
  local crd = {(px-self.ox)/8, 
               (py-self.oy)/8}
  if facing == "down" then
    crd[2] += 1
  elseif facing == "right" then
    crd[1] += 1
  end
  return crd
end

function train:ontrack(px,py,facing,rev)
  rev = rev or false
  if rev then
    if facing == "up" then
        facing = "down"
    elseif facing == "down" then
        facing = "up"
    elseif facing == "left" then
        facing = "right"
    elseif facing == "right" then
        facing = "left"
    end
  end
  local crd = self:tomapcoords(px,py,facing)
  --printh("ontrack check "..crd[1]..", "..crd[2].." for facing "..facing..", rev="..tostr(rev))
  return istrack(crd[1],crd[2])
end

function train:nxttrack(px,py,facing,rev)
  local crd = {(px-self.ox)/8, 
               (py-self.oy)/8}
  return adjtrack(crd[1],crd[2])
end

function train:move(dist)
  local deltax = 0
  local deltay = 0
  local stpx = 0
  local stpy = 0
  if (dist == 0) return
  
  --printh("move "..dist)
  local rev = sgn(dist) < 0

  if self.facing == "up" then
    deltay = -dist
    stpy = -sgn(dist)
  elseif self.facing == "down" then
    deltay = dist
    stpy = sgn(dist)
  elseif self.facing == "left" then
    deltax = -dist
    stpx = -sgn(dist)
  else
    deltax = dist
    stpx = sgn(dist)
  end
  
  --printh("deltax="..deltax..", deltay="..deltay..", stpx="..stpx..", stpy="..stpy)

  local travel = 0
  local tmpx = self.x
  local tmpy = self.y
  local mvx
  local mvy
  while travel < abs(dist) do
    mvx = (abs(deltax) < abs(stpx)) and deltax or stpx
    mvy = (abs(deltay) < abs(stpy)) and deltay or stpy
    tmpx += mvx
    tmpy += mvy
    
    --printh("try move to "..tmpx..", "..tmpy.." on track="..tostring(self:ontrack(tmpx, tmpy, self.facing)))
    if self:ontrack(tmpx, tmpy, self.facing, rev) then
      self.x = tmpx
      self.y = tmpy
      deltax -= mvx
      deltay -= mvy
      travel += abs(mvx) + abs(mvy)
      if (mvx == 0 and mvy == 0) travel = abs(dist)
    else
      -- Move to centre of tile
      tmpx = (tmpx \ 8) * 8 + self.ox
      tmpy = (tmpy \ 8) * 8 + self.oy
      --printh("snap to "..tmpx..", "..tmpy)
      travel += abs(self.x - tmpx) + abs(self.y - tmpy)
      self.x = tmpx
      self.y = tmpy

      local adj = self:nxttrack(self.x,self.y,self.facing)
      --printh("adj track "..tostr(adj[1])..", "..tostr(adj[2])..", "..tostr(adj[3])..", "..tostr(adj[4]))
      --printh("facing "..self.facing..", rev="..tostr(rev)..", dist="..dist..", travel="..travel)
      if self.facing == "up" or self.facing == "down" then
        if adj[2] then
          if rev then
            self.facing = "left"
            self:move(dist+travel)
          else
            self.facing = "right"
            self:move(dist-travel)
          end
        elseif adj[4] then
          if rev then
            --printh("Reversing to left "..dist+travel.." at "..self.x..", "..self.y)
            self.facing = "right"
            self:move(dist+travel)
          else
            self.facing = "left"
            self:move(dist-travel)
          end
        end
      else
        if adj[1] then
          if rev then
            self.facing = "down"
            self:move(dist + travel)
          else
            self.facing = "up"
            self:move(dist - travel)
          end  
        elseif adj[3] then
          if rev then
            self.facing = "up"
            self:move(dist + travel)
          else
            self.facing = "down"
            self:move(dist - travel)
          end
        end
      end
      break
      --travel = abs(dist)
    end
  end
  return sgn(dist)*travel
end
    
function train:update(mv)
  mv = mv or self.speed
  if (mv == 0) return mv
  return self:move(mv)
end

function train:draw()
  local flipx = false
  local flipy = false
  local sprid = self.bsspr
  if self.facing == "down" then
    flipy = true
  elseif self.facing == "left" then
    flipx = false
    sprid += 1
  elseif self.facing == "right" then
    flipx = true
    sprid += 1  
  end
  spr(sprid, self.x-self.ox, self.y-self.oy, 1, 1, flipx, flipy)
end

function train:new(o)
  o = o or {}
  setmetatable(o, self)
  self.__index = self
  return o
end

traincontroller = {setpointn=0,
                   setpointthrust = 0,
                   setpointpower = 0,
                   setpointmaxspeed = 0,
                   setpointswitch = 0.5, -- speed in pixels per update at which to start using power limited acc
                   m=100,
                   cda=0.1,
                   curspeed = 0,
                   brakeforce = 0,
                   stopped = true,
                   handbrake = true,
                   hbdelay = 15,
                   timer = 0}

function traincontroller:update()
  if self.handbrake then
    self.stopped = true
    if self.setpointthrust != 0 then
      self.timer += 1
    end
    if self.timer > self.hbdelay then
      self.handbrake = false
      self.timer = 0
      self.stopped = false
    end
  else
    if self.setpointthrust > 0 then
      if self.curspeed > self.setpointmaxspeed then
        self.curspeed = self.setpointmaxspeed
      else
        if abs(self.curspeed) < abs(self.setpointswitch) then
          self.curspeed = min(self.curspeed + self.setpointthrust/self.m, self.setpointmaxspeed)
        else
          drag = self.cda * self.curspeed * self.curspeed
          thrust = self.setpointpower / self.curspeed - drag
          self.curspeed = min(self.curspeed + thrust/self.m, self.setpointmaxspeed)
        end
      end
    elseif self.setpointthrust < 0 then
      if self.curspeed < -self.setpointmaxspeed then
        self.curspeed = -self.setpointmaxspeed
      else
        if abs(self.curspeed) < abs(self.setpointswitch) then
          self.curspeed = max(self.curspeed + self.setpointthrust/self.m, -self.setpointmaxspeed)
        else
          drag = self.cda * self.curspeed * self.curspeed
          thrust = -(self.setpointpower / abs(self.curspeed) - drag)
          self.curspeed = max(self.curspeed + thrust/self.m, -self.setpointmaxspeed)
        end
      end
    elseif not self.stopped then
      if abs(self.curspeed) < 0.01 then
        self.curspeed = 0
        self.stopped = true  
        self.handbrake = true
        self.timer = 0
      else
        drag = self.cda * self.curspeed * self.curspeed + self.brakeforce
        printh("drag="..drag)
        if self.curspeed > 0 then
          self.curspeed = max(self.curspeed - drag/self.m, 0)
        else
          self.curspeed = min(self.curspeed + drag/self.m, 0)
        end
      end
    end
  end
end

spthr = {[-2] = -0.2,
         [-1] = -0.1,
         [0] = 0,
         [1] = 0.15,
         [2] = 0.3,
         [3] = 0.5}
sppwr = {[-2] = 2,
         [-1] = 0.2,
         [0] = 0,
         [1] = 0.2,
         [2] = 0.7,
         [3] = 1.2}
spspd = {[-2] = 1,
         [-1] = 0.5,
         [0] = 0,
         [1] = 1,
         [2] = 1.5,
         [3] = 1.5}

function traincontroller:setsp(n)
  if n >= -2 and n <= 3 then
    self.setpointn = n
    self.setpointthrust = spthr[n]
    self.setpointpower = sppwr[n]
    self.setpointmaxspeed = spspd[n]
    self.brakeforce = 0
  end
end 

function traincontroller:incsp()
  if self.setpointn < 3 then
    self:setsp(self.setpointn + 1)
  end
end

function traincontroller:decsp()
  if self.setpointn > -2 then
    self:setsp(self.setpointn - 1)
  end
end

function traincontroller:brake()
  self:setsp(0)
  self.brakeforce = 0.75
end

-->8
--switch siding
function switchsiding()
  if (loco.y > 64 and loco.x >= 64 and loco.x < 72) or
     (loco.y > 96 and loco.x >= 64 and loco.x < 96) or
     (loco.x > 96 and loco.y < 72 and loco.y > 40) then
    return
  end
  if sidingst == "closed" then
    mset(9,12,26)
    mset(10,12,28)
    mset(9,11,17)
    mset(12,8,24)
    mset(11,8,18)
    mset(12,9,27)
    sidingst = "open"
  else
    mset(9,12,25)
    mset(10,12,18)
    mset(9,11,27)
    mset(12,8,23)
    mset(11,8,28)
    mset(12,9,17)
    sidingst = "closed"
  end
end

-->8
-- Bouncing sprite

-- Animation coroutine
function anifactory(csprite, values, frames)
  local iv = 1
  local frm = 0
  local n = #values

  function fnc()
    for iv=1,n do
      for frm=1,frames[iv] do
        -- cannot yield a value in p8, so pass back to the generating object
        csprite.anival = values[iv]
        yield()
      end 
    end
  end

  return(fnc)
end

-- A bouncing sprite object
bouncespr = {x=0, 
             y=0,
             ox=4,
             oy=8,
             bsspr=5,
             jmprange={1,4},
             ttb = null,
             ani = null,
             anival = 0,
             bouncing = false,
             jmpy = {1,0,-1,-2,-1},
             jmpfrm = {2,1,1,2,1},
             visible=true
            }

function bouncespr:update()
  if not self.ttb then
    self.ttb = rnd(self.jmprange[2] - self.jmprange[1]) + self.jmprange[1]
  end
  if self.bouncing then
    if self.ani then
      local st = costatus(self.ani)
      if st == "dead" then
        self.anival = 0
        self.bouncing = false
        self.ani = null
        self.ttb = rnd(self.jmprange[2] - self.jmprange[1]) + self.jmprange[1]
      else
        coresume(self.ani)
      end
    else
      self.bouncing = false
    end
  else
    self.ttb -= 1/30
    if self.ttb < 0 then
      self.bouncing = true
      anif = anifactory(self, self.jmpy, self.jmpfrm)
      self.ani = cocreate(anif)
    end
  end
end

function bouncespr:draw()
  if self.visible then
    spr(self.bsspr, self.x-self.ox, self.y + self.anival-self.oy)
  end
end

function bouncespr:new(o)
  o = o or {}
  setmetatable(o, self)
  self.__index = self
  return o
end

movespr = bouncespr:new({
  targetx=0,
  targety=0,
  speed=0.5,
  moving=false
})

function movespr:update()
  if self.moving then
    local dx = self.targetx - self.x
    local dy = self.targety - self.y
    local dist = sqrt(dx*dx + dy*dy)
    if dist < self.speed then
      self.x = self.targetx
      self.y = self.targety
      self.moving = false
    else
      self.x += self.speed * dx / dist
      self.y += self.speed * dy / dist
    end
  end
  bouncespr.update(self)
end

-->8
-- steam particle
holdslots = {124,125,126,127} -- Sprite sheet spaces for drawing rotated sprites
defaultsprs = {}
defaultframes = {}
for i=80,87 do
  add(defaultsprs,i)
  add(defaultframes,6)
end

function copyspr(srcid, dstid, rot)
  -- rot is 0, 1, 2, 3 for 0, 90, 180, 270 degrees clockwise
  local sx
  local sy
  local dx
  local dy
  for i=0,7 do
    for j=0,7 do
      sx = (srcid%16)*8 + i
      sy = (srcid\16)*8 + j
      if rot == 0 then
        dx = i
        dy = j
      elseif rot == 1 then
        dx = 7-j
        dy = i
      elseif rot == 2 then
        dx = 7-i
        dy = 7-j
      elseif rot == 3 then
        dx = j
        dy = 7-i
      end
      local c = sset((dstid%16)*8 + dx, (dstid\16)*8 + dy, sget(sx, sy))
    end
  end
end

steam = {x=0,
         y=0,
         ox=0,
         oy=0,
         bsspr=80,
         rot=0, -- rotation 0,1,2,3 for 0,90,180,270 degrees clockwise
         flipx=false,
         flipy=false,
         visible=true,
         ani=null,
         anival=null,
         sprs=defaultsprs,
         frames=defaultframes,
         hspr=null,
         dead=false
         }
         
function steam:new(o)
  o = o or {}
  setmetatable(o,self)
  self.__index = self
  return o
end

function steam:init()
  local anif = anifactory(self, self.sprs, self.frames)
  self.ani = cocreate(anif)
  self.hspr = deli(holdslots, #holdslots)
  sfx(2)
end

function steam:update()
  if self.ani then
    local st = costatus(self.ani)
    if st == "dead" then
      self.ani = null
      self.anival = null
      add(holdslots, self.hspr)
      self.hspr = null
      self.dead = true
    else
      holdval =self.anival
      coresume(self.ani)
      if holdval != self.anival then
        -- New sprite to copy
        copyspr(self.anival, self.hspr, self.rot)
      end
    end
  else
    self.dead = true
  end
end

function steam:draw()
  if self.visible and self.anival then
    spr(self.hspr,self.x-self.ox,self.y-self.oy,1,1,self.flipx,self.flipy)
  end
end

puffr =   {0,1,2,3,4,8,6}
puffrfr = {2,2,4,6,15,15,30}
windx = 0.25
windy = -0.125

puff = {x=0,
        y=0,
        visible=true,
        ani=null,
        anival=null,
        dead=false
      }

function puff:new(o)
  o = o or {}
  setmetatable(o,self)
  self.__index = self
  return o
end

function puff:init()
  local anif = anifactory(self, puffr, puffrfr)
  self.ani = cocreate(anif)
  sfx(0)
end

function puff:update()
  if self.ani then
    local st = costatus(self.ani)
    if st == "dead" then
      self.ani = null
      self.anival = null
      self.dead = true
    else
      self.x += windx
      self.y += windy
      coresume(self.ani)
    end
  else
    self.dead = true
  end
end

function puff:draw()
  if self.visible and self.anival then
    if self.anival < 5 then
      circfill(self.x,self.y,self.anival,7)
    elseif self.anival ==  6 then
      for i=1,#puffdisp do
        for j=1,#puffdisp do
          circfill(self.x+puffdisp[i],self.y+puffdisp[j],1,7)
        end
      end
    else
      fillp(▒)
      circfill(self.x,self.y,2,7)
      fillp()
    end
  end
end
__gfx__
0000000008f11f9000000000000000000000000000055000ffffffff333333333333333333333333333333330000000000000000000000000000000000000000
0000000008c11c8098ccc1110494555005225225000ff000ffffffff333333733333337333333333333333330000000000000000000000000000000000000000
007007000cccccc0fcccc1110244552005555555000ff000fff0ffff333337173333371733333333333333330777777000000000000000000000000000000000
000770000cc79cc011c79111024455200555555500222200f000ffff33337117333371a733333333333333337444444700000000000000000000000000000000
000770000cc99cc011c991110444555004444444002222000070000f3777111737771a1737777773377777737444444700000000000000000000000000000000
0070070001111110fcccc111024455200944444400022000ff0000007bb111737991a17371111887799111177444444700000000000000000000000000000000
000000000111111088ccc111024455200422422400011000ff00f0077bb117337991173371111887799111170777777000000000000000000000000000000000
000000000111111000000000044455500000000000011000ff0fff0f377773333777733337777773377777730700007000000000000000000000000000000000
33333333335335333333333333333333333333333353353333533533335335333563353335335333353353333353353333333333000000000000000000000000
33333333335665333333333333333333333333333356653333566533535665335336553333333333566533333356653333333333000000000000000000000000
33333333335335335555555533333555555333333353335555333533635335336335353355555555333555553353353355555555000000000000000000000000
33333333335665336363636333335336363533333335366363635333635665336556653363636363635363633356653363636363000000000000000000000000
33333333335335336363636333353636363353333333536363353333535335335353353363636363656363633353353363636363000000000000000000000000
33333333335665335555555533536355553635333333355555533333335665333356653355555555555555553356653355555555000000000000000000000000
33333333335335333333333333533533335335333333333333333333335335333353353333333333333333333353353333333333000000000000000000000000
33333333335665333333333333566533335665333333333333333333335665333356653333333333333333333356653333333333000000000000000000000000
11111111311111113333333311111113171111113111111133333333333333331117113300000000000000000000000000000000000000000000000000000000
17111111311111111311133111111133111111713311711133331311333133331111111300000000000000000000000000000000000000000000000000000000
11111711331171111111111117111113111111113311111133311111111111331111113300000000000000000000000000000000000000000000000000000000
11111111331111111117111111111133117111113111117131111111111111131171171300000000000000000000000000000000000000000000000000000000
11111111311111111111111711171133111111113171111131117111117111131111111300000000000000000000000000000000000000000000000000000000
11711111311111171111111111111133111111113311111133111111111111331111113300000000000000000000000000000000000000000000000000000000
11111171331111117111111111111133133111333333331133111111111111331113333300000000000000000000000000000000000000000000000000000000
11111111311711111111111117111113333333333333333331111171111171133333333300000000000000000000000000000000000000000000000000000000
3333333333333333adddddddddddddda343434343333333300000000000000000000000000000000000000000000000000000000000000000000000000000000
3333333333333333adddddddddddddda34343b344441144300000000000000000000000000000000000000000000000000000000000000000000000000000000
33333d333dd33333adddddddddddddda3b3b4b3b4111114300000000000000000000000000000000000000000000000000000000000000000000000000000000
3333333333333333adddddddddddddda3b4b433b4411114300000000000000000000000000000000000000000000000000000000000000000000000000000000
3d33dd333333dd33adddddddddddddda4343b3433411111300000000000000000000000000000000000000000000000000000000000000000000000000000000
33d3333333333333adddddddddddddda43b3b3433344111400000000000000000000000000000000000000000000000000000000000000000000000000000000
333333333dd33333addddddddddddddab3b333b33333334400000000000000000000000000000000000000000000000000000000000000000000000000000000
3333333333333333addddddddddddddab33333b33333333300000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000dd88dddaa000d00d0000000000000000ddd11dda8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000ddeedddaa00e7e0d0000000000000000dddffdda8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000d8888ddaa007770d0000000000000000dd2222da8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000d8888ddaa07070700000000000000000dd2222da8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000d4444ddaa077777d0000000000000000dd9999da8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000dd44dddaa007070d0000000000000000ddd99dda8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000dd44dddaa000700d0000000000000000ddd99dda8888888890000000000000000000000000000000000000000000000000000000
000000000000000000000000dddddddaa07000dd0000000000000000ddddddda8888888890000000000000000000000000000000000000000000000000000000
70000000700000007000000070000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
70000000700000007000000070000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000700000007000000070000000700070000000070000000770000000000000000000000000000000000000000000000000000000000000000000000000
00000000700000007000000070000000700007007000070000000700000007700000000000000000000000000000000000000000000000000000000000000000
00000000000000007000000070000000700007007000070000007700000077700000000000000000000000000000000000000000000000000000000000000000
00000000000000000700000007000000070070000700700007007000000070000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000770000007700000077000000770000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
dddddddddddd65753333657533333333333333330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d333b3d3444365753333657533333333333333330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d333b3d3444365553333655555555533555555550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d33333d3355365553333655557755553577557750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
d33333dcc55365753333657555555755555555550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
555553dcc55365753333657566665575666666660000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555355555365553333655533336555333333330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555355555565553333655533336555333333330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
44444344444465750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
44444344444365750000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
44444344444365550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
34533333333655550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
66666666666557550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555555575530000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
77557755775555330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
55555555555553330000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__gff__
0000000000000000000000000000000000000000000000000000000101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
1031101010101010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3131301010101010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3130101010101010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
3010101312121212121212121410101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1010101110262222222710101132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6463101126202020202310101132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062331121202020202027101132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062331121202020202428091110101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
10623311212020202313121c1710101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062101121202020231132331110101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062131621202020281132331110101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062113425242428071b32331110101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1062113434341312121912121610101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6061113534341110101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7071151212121610101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1010101010101010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
900200000f621146411c661236612e661356513465134651356513665137651286511565114651146511465115651156511565113661116510c6410a611046110000100001000010000100001000010000100001
080600033c7523d7523b7520070200702007020070200702007020070200702000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
980500000e6520e6523765239652396523a6523a6523a652396523866237662376623766237672376723767237672366623666236652356323463234622346223461234612346123461233612296121d61210612

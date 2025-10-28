pico-8 cartridge // http://www.pico-8.com
version 43
__lua__
--go go loco oh no!
--for oz
tpx = 12*8+4
tpy = 0*8+4
tfc = "left"
puffdisp = {-3,3}

-- uniform random number between lower and upper bound
function rndb(l,u)
  return rnd(u-l)+l
end

-- remove the first instance of a value from a table
function removeval(tbl, val) 
  for i,v in pairs(tbl) do
    if v == val then
      del(tbl,i)
      break
    end
  end
end

-- Check collision using a collision box of form
-- inx, miny, maxx, maxy
function checkcollision(x,y,cb)
  return (x >= cb[1] and x < cb[3] and
          y >= cb[2] and y < cb[4])
end

function _init()
  srand(4)
  sidingst = "closed"
  loco = train:new({x=tpx,
                    y=tpy,
                    speed=0,
                    facing=tfc,
                    bsspr=1})
  c1 = train:new({x=tpx+8,
                  y=tpy,
                  speed=0,
                  facing=tfc,
                  bsspr=3})
  c2 = train:new({x=tpx+16,
                  y=tpy,
                  speed=0,
                  facing=tfc,
                  bsspr=3})
  
  platforms = {}
  for iplt=1,#plats do
    add(platforms,
        platform:new(plats[iplt]))
  end
                  
  psngrs = {}
  for iplt=1,#platforms do
    platforms[iplt]:init()
  end
  
  traincontroller:setsp(0)

  steampart = {}
  puffpart = {}
  timetopuff = 1000
  timefrompuff = 0
  statstop = false -- are we stopped at a platform?
  platn = null -- which platform at we at?

  uipanel.x = 8*8
  uipanel.y = 14*8 - 2
  brakesymbol.x = uipanel.x
  brakesymbol.y = uipanel.y+2
  powerdial.x = uipanel.x+12
  powerdial.y = uipanel.y+2
  journeyind.x = uipanel.x+12+16+2
  journeyind.y = uipanel.y+2
  journeyind.val = 0
  journeyind.total = #psngrs

  state = "title"
  --state = "end"
end

function _draw()
  drawfuncs[state]()
end

function draw_title()
  cls()
  camera(0,0)
  spr(128,16,16,96/8,64/8)
  print("⬆️ to accelerate", 
        24, 86,7)
  print("⬇️ to reverse",
        24, 96,7)
  print("❎ to brake",
        24, 106,7)
  print("🅾️ to switch tracks",
        24, 116,7)
end

function draw_gameplay()
  cls()
  camera(0,0)
  map(0,0,0,0,16,16)
  
  loco:draw()
  c1:draw()
  c2:draw()

  for i=1,#platforms do
    platforms[i]:draw()
  end
  for i=1,#psngrs do
    psngrs[i]:draw()
  end
  if steampart then
    for i=1,#steampart do
      steampart[i]:draw()
    end
  end
  if puffpart then
    for i=1,#puffpart do
      puffpart[i]:draw()
    end
  end

  uipanel:draw()
  powerdial:draw()
  brakesymbol:draw()
  journeyind:draw()
end

function draw_end()
  cls()
  print("wELL dONE", 30, 56, 7)
  print("hAPPY bIRTHDAY oZ!", 30, 64, 7)
end

drawfuncs = {
  ["title"] = draw_title,
  ["gameplay"] = draw_gameplay,
  ["end"] = draw_end
}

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

-- Alignment check functions
alnchkfuncs = {
  ["up"] = function(prnt,child) return abs(prnt.x - child.x) < 1 end,
  ["down"] = function(prnt,child) return abs(prnt.x - child.x) < 1 end,
  ["left"] = function(prnt,child) return abs(prnt.y - child.y) < 1 end,
  ["right"] = function(prnt,child) return abs(prnt.y - child.y) < 1 end
}

function isfollowing(prnt,child)
  return (alnchkfuncs[prnt.facing](prnt,child) and (prnt.facing == child.facing))
end

function stoppassengers()
  for i=1,#psngrs do
    if not psngrs[i].finalwalk then
      psngrs[i].moving = false
    end
  end
end

function _update()
  updatefuncs[state]()
end

function update_gameplay()
  
  if journeyind.val > 0 and journeyind.val == journeyind.total then
    state = "end"
  end

  traincontroller:update()
  loco.speed = traincontroller.curspeed

  if loco.speed > 0 then
    statstop = false
    dst = loco:update()
    if isfollowing(loco, c1) then
      pfuncs[loco.facing](loco, c1)
    else
      dst = c1:update(dst)
    end
    if isfollowing(c1, c2) then
      pfuncs[c1.facing](c1, c2)
    else
      dst = c2:update(dst)
    end
  elseif loco.speed < 0 then
    statstop = false
    dst = c2:update()
    if isfollowing(c2, c1) then
      rpfuncs[c2.facing](c2, c1)
    else
      dst = c1:update(dst)
    end
    if isfollowing(c1, loco) then
      rpfuncs[c1.facing](c1, loco)
    else
      dst = loco:update(dst)
    end
  else
    sfx(-1,3)
    if not statstop then
      -- Are we at a platform?
      for iplt=1,#platforms do
        local adjbb = {1,2,3,4}
        for j=1,#platforms[iplt].adjbb do
          adjbb[j] = platforms[iplt].adjbb[j]*8
          if j > 2 then
            adjbb[j] += 8
          end
        end
        if checkcollision(loco.x, loco.y, adjbb) then
          statstop = true
          local platid = platforms[iplt].id
          local platcol = platforms[iplt].col
          for ipsg=1,#psngrs do
            if psngrs[ipsg].plat == platid and not 
              psngrs[ipsg].ontrain and not 
              psngrs[ipsg].finalwalk and not
              psngrs[ipsg].journeycomplete then
                local car = rnd({1,2})
                if car == 1 then
                  psngrs[ipsg].targetx = c1.x
                  psngrs[ipsg].targety = c1.y
                else
                  psngrs[ipsg].targetx = c2.x
                  psngrs[ipsg].targety = c2.y
                end
                psngrs[ipsg].moving = true
            end
            if psngrs[ipsg].col == platcol and
              psngrs[ipsg].ontrain then
                psngrs[ipsg].visible = false
                psngrs[ipsg].moving = true
                psngrs[ipsg].wait=flr(rndb(5,30))
                psngrs[ipsg].targetx = platforms[iplt].exit[1]
                psngrs[ipsg].targety = platforms[iplt].exit[2]
                local car = rnd({1,2})
                if car == 1 then
                  psngrs[ipsg].x = c1.x
                  psngrs[ipsg].y = c1.y
                else
                  psngrs[ipsg].x = c2.x
                  psngrs[ipsg].y = c2.y
                end
            end
          end
        end
      end
    end
  end
  
  for ipsg=1,#psngrs do
    if psngrs[ipsg].moving and not psngrs[ipsg].ontrain and not psngrs[ipsg].journeycomplete then
      if abs(psngrs[ipsg].x - psngrs[ipsg].targetx) < 1 and
        abs(psngrs[ipsg].y - psngrs[ipsg].targety) < 1 then
          for iplt=1,#platforms do
            if platforms[iplt].col == psngrs[ipsg].col then
              local bb = {1,2,3,4}
              for j=1,#platforms[iplt].bb do
                bb[j] = platforms[iplt].bb[j]*8
                if j > 2 then
                  bb[j] += 8
                end
              end
              if checkcollision(psngrs[ipsg].x, psngrs[ipsg].y, bb) then
                psngrs[ipsg].journeycomplete=true
                psngrs[ipsg].moving=false
                psngrs[ipsg].visible=false
                journeyind.val += 1
              end
            end
          end
          if not psngrs[ipsg].journeycomplete then
            psngrs[ipsg].ontrain = true
            psngrs[ipsg].visible = false
            psngrs[ipsg].moving = false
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
    sfx(-1,3)
    if loco.speed == 0 then
      stoppassengers()
    end
    traincontroller:decsp()
    --loco.speed = max(loco.speed-0.25,-4)		  
  end
  if btnp(⬆️) then
    sfx(-1,3)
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
  if btnp(🅾️) then
    switchsiding()
  end
  if btnp(❎) then
    traincontroller:brake()
    sfx(1,3)
  end
  
  powerdial.val = traincontroller.setpointn
  brakesymbol.val = (traincontroller.brakeforce > 0 or traincontroller.handbrake) and "on" or "off"

  c1.speed = loco.speed
  c2.speed = loco.speed

  if loco.speed != 0 and traincontroller.setpointn != 0 then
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

function update_title()
  if btnp() != 0 then
    state = "gameplay"
  end
end

function update_end()
end

updatefuncs = {
  ["title"] = update_title,
  ["gameplay"] = update_gameplay,
  ["end"] = update_end
}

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
  return (i > 16 and i < 28) 
end

-- Among cardinal directions where is there track?
-- Up, Right, Down, Left
function adjtrack(mx, my)
  return {istrack(mx, my-1),
          istrack(mx+1, my),
          istrack(mx, my+1),
          istrack(mx-1, my)}
end

-->8
-- basic sprite behaviour

-- Basic sprite class
sprite = {x=0, -- position in pixels
          y=0,
          ox=0, -- offset to centre of sprite
          oy=0,
          bsspr=1, -- index of first sprite
          visible=true -- false to not draw
          }

function sprite:update()
  return
end

function sprite:draw()
  if self.visible then
    spr(self.bsspr, self.x - self.ox, self.y - self.oy)
  end
end

function sprite:new(o)
  o = o or {}
  setmetatable(o, self)
  self.__index = self
  return o
end

-- rotated sprite subclass, where first sprite faces up, second left
-- sprite offset, flipx, flipy
rotdrawrules = {
  ["up"] = {0, false, false},
  ["down"] = {0, false, true},
  ["left"] = {1, false, false},
  ["right"] = {1, true, false}
}

-- reverse facings
rface = {
  ["up"] = "down",
  ["down"] = "up",
  ["left"] = "right",
  ["right"] = "left"
}

rotsprite = sprite:new({
  facing = "up"
})

function rotsprite:draw()
  if self.visible then
    local drules = rotdrawrules[self.facing]
    spr(self.bsspr + drules[1], self.x - self.ox, self.y - self.oy, 1, 1, drules[2], drules[3])
  end
end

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

anisprite = sprite:new({
  ani, -- animation coroutine
  anival, -- current animation value
  aniactive = false-- animation is running
})

function anisprite:update()
  if self.aniactive then
    if self.ani then
      local st = costatus(self.ani)
      if st == "dead" then
        self.anival = 0
        self.aniactive = false
        self.ani = null
      else
        coresume(self.ani)
      end
    else
      self.aniactive = false
    end
  end
end

-->8
-- train and controller
-- a sprite that behaves as a train

train = rotsprite:new()
train.speed = 0
train.ox = 4
train.oy = 4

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
    facing = rface[facing]
  end
  local crd = self:tomapcoords(px,py,facing)
  return istrack(crd[1],crd[2])
end

function train:nxttrack(px,py,facing,rev)
  local crd = {(px-self.ox)/8, 
               (py-self.oy)/8}
  return adjtrack(crd[1],crd[2])
end

-- Delta functions - convert distance to change in coords
dxfunc = {
  ["up"] = function(dist) return 0 end,
  ["down"] = function(dist) return 0 end,
  ["left"] = function(dist) return -dist end,
  ["right"] = function(dist) return dist end
}
dyfunc = {
  ["up"] = function(dist) return -dist end,
  ["down"] = function(dist) return dist end,
  ["left"] = function(dist) return 0 end,
  ["right"] = function(dist) return 0 end
}

function train:setpos(newx, newy)
  self.x = newx
  self.y = newy
end

function snaptomap(coord)
  return (coord \ 8) * 8
end

function train:move(dist)
  if (dist == 0) return
  
  local rev = sgn(dist) < 0

  local deltax = dxfunc[self.facing](dist)
  local deltay = dyfunc[self.facing](dist)
  -- Step sizes - how far to move before checking if still on track
  local stpx = (deltax == 0) and 0 or sgn(deltax)
  local stpy = (deltay == 0) and 0 or sgn(deltay)
  
  local travel = 0
  local tmpx = self.x
  local tmpy = self.y
  local mvx
  local mvy
  while travel < abs(dist) do
    -- Next move is abs minimum of remaining coordinate delta and step size
    mvx = (abs(deltax) < abs(stpx)) and deltax or stpx
    mvy = (abs(deltay) < abs(stpy)) and deltay or stpy
    -- Create virtual new position and check if still on track
    tmpx += mvx
    tmpy += mvy
    
    if self:ontrack(tmpx, tmpy, self.facing, rev) then
      -- Virtual position on track, complete move
      self:setpos(tmpx, tmpy)
      -- Take last move from deltas
      deltax -= mvx
      deltay -= mvy
      travel += abs(mvx) + abs(mvy)
      -- Ensure that if we went nowhere, we exit the loop
      if (mvx == 0 and mvy == 0) travel = abs(dist)
    else
      -- Move back to the centre of the tile we are on
      tmpx = snaptomap(self.x) + self.ox
      tmpy = snaptomap(self.y) + self.oy
      travel += abs(self.x - tmpx) + abs(self.y - tmpy)
      self:setpos(tmpx, tmpy)
      
      -- From here, look for the next bit of track
      local adj = self:nxttrack(self.x,self.y,self.facing)
       if self.facing == "up" or self.facing == "down" then
        if adj[4] then
          if rev then
            self.facing = "right"
            self:move(dist+travel)
          else
            self.facing = "left"
            self:move(dist-travel)
          end
        elseif adj[2] then
          if rev then
            self.facing = "left"
            self:move(dist+travel)
          else
            self.facing = "right"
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
-- platforms
-- logic to handle platform labelling and passenger behaviour
plats = {
  {id=1,
   col=8,
   bb={13,4,13,6},
   adjbb={12,3,12,4},
   exit={14*8,7*8},
   npsg=3},
  {id=2,
   col=12,
   bb={2,6,2,8},
   adjbb={3,8,3,9},
   exit={2*8,9*8},
   npsg=4},
  {id=3,
   col=11,
   bb={10,9,10,11},
   adjbb={9,8,9,9},
   exit={11*8,10.5*8},
   npsg=5},
  {id=4,
   col=9,
   bb={13,9,13,11},
   adjbb={12,8,12,9},
   exit={14*8,12*8},
   npsg=4
  }
}

platclrs = {}
platclrsset = {}
for i=1,#plats do
  if not platclrsset[plats[i].col] then
    platclrsset[plats[i].col] = true
    add(platclrs,plats[i].col)
  end
end

-- Class based on platform 1
platform = plats[1]

function platform:new(o)
  o = o or {}
  setmetatable(o,self)
  self.__index = self
  return o
end

function platform:init()
  local availclrs={}
  for ic=1,#platclrs do
    if platclrs[ic] != self.col do
      add(availclrs,platclrs[ic])
    end
  end
  
  local pltdm = self.bb
  for ipsn=1,self.npsg do
    local platid = self.id
    newp = passenger:new({
      x=rndb(pltdm[1]*8+1,(pltdm[3]+1)*8-1),
      y=rndb(pltdm[2]*8+6,(pltdm[4]+1)*8-2),
      col=availclrs[ceil(rnd(#availclrs))],
      plat=platid,
      ontrain=false,
      atdestination=false
    })
    
    add(psngrs, newp)
  end
end

function platform:draw()
  pal(4,self.col)
  spr(11,self.bb[1]*8+(self.bb[3]*8+8-self.bb[1]*8)/2-4,self.bb[2]*8-8)
  pal()
end

-->8
--switch siding
-- Siding collision boxes
-- minx, miny, maxx, maxy
-- Do not switch if loco is within any of these boxes
sidingcbs = {
  {64, 64, 72, 128},
  {64, 96, 96, 128},
  {96, 40, 128, 72}
}

function switchsiding()
  for i=1,#sidingcbs do
    if checkcollision(loco.x, loco.y, sidingcbs[i]) then
      return
    end
  end

  if sidingst == "closed" then
    mset(9,12,26)
    mset(10,12,29)
    mset(9,11,17)
    mset(12,8,24)
    mset(11,8,18)
    mset(12,9,28)
    sidingst = "open"
  else
    mset(9,12,25)
    mset(10,12,18)
    mset(9,11,28)
    mset(12,8,23)
    mset(11,8,29)
    mset(12,9,17)
    sidingst = "closed"
  end
  setsignals(sidingst)
end

signalspr = {
  ["closed"] = {7, 9, 7},
  ["open"] = {8, 10, 8}
}
signalpos = {
  {8,11},
  {11,7},
  {9,2}
}

function setsignals(sidingstate)
  local sprs = signalspr[sidingstate]
  mset(signalpos[1][1], signalpos[1][2], sprs[1])
  mset(signalpos[2][1], signalpos[2][2], sprs[2])
  --mset(signalpos[3][1], signalpos[3][2], sprs[3])
end

-->8
-- Bouncing sprite

-- A bouncing sprite object
bouncespr = sprite:new({
  ox=4,
  oy=8,
  bsspr=5,
  jmprange={1,4}, -- seconds between bounces, uniform random
  ttb = null, -- time to bounce
  ani = null, -- bounce animation coroutine
  anival = 0, -- current animation value
  bouncing = false, -- is it currently bouncing?
  jmpy = {1,0,-1,-2,-1}, -- y offsets for bounce animation
  jmpfrm = {2,1,1,2,1} -- frames for each y offset
})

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
      --self.moving = false
    else
      self.x += self.speed * dx / dist
      self.y += self.speed * dy / dist
    end
  end
  bouncespr.update(self)
end

passenger = movespr:new({
  col=2,
  plat=0,
  ontrain=false,
  wait=0,
  journeycomplete=false,
  finalwalk=false
})

function passenger:update()
  if self.wait > 0  then
    self.wait -= 1
    if self.wait <= 0 and loco.speed == 0 and traincontroller.setpointn == 0 then
      self.visible = true
      self.ontrain = false
      self.finalwalk = true
    end
  else
    movespr.update(self)
  end
end

function passenger:draw()
  --printh("Drawing passenger in "..tostr(self.col))
  pal(2, self.col)
  movespr.draw(self)
  pal()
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

-->8
-- ui elements

uipanel = {x=0,
           y=0,
           w=8+16+26+2,
           h=8+4+1,
           visible=true}

function uipanel:draw()
  if self.visible then
    circfill(self.x, self.y+self.h/2, self.h/2,6)
    circfill(self.x+self.w, self.y+self.h/2, self.h/2,6)
    palt(15)
    circ(self.x, self.y+self.h/2, self.h/2,0)
    circ(self.x+self.w, self.y+self.h/2, self.h/2,0)
    rectfill(self.x,self.y,self.x+self.w-1,self.y+self.h-1,6)
    line(self.x,self.y,self.x+self.w-1,self.y,0)
    line(self.x,self.y+self.h-1,self.x+self.w-1,self.y+self.h-1,0)
    palt()
  end
end

powerdial = {x=0,
             y=0,
             visible=true,
             val=0}

function powerdial:draw()
  if self.visible then
    spr(117, self.x, self.y, 2, 1)
    local ang = 0.75 + self.val/3 * 0.22
    line(self.x + 8, self.y + 8, self.x + 8 + cos(ang) * 8, self.y + 8 - sin(ang)*8, 2)
  end
end

brakesymbol = {x=0,
               y=0,
               visible=true,
               val="on",
               basespr=101}

function brakesymbol:draw()
  if self.visible then
    local ispr = self.basespr + ((self.val == "on") and 1 or 0)
    spr(ispr, self.x, self.y)
  end
end

journeyind = {x=0,
              y=0,
              visible=true,
              val=0,
              total=20,
              basespr=5}

function journeyind:draw()
  if self.visible then
    spr(self.basespr,self.x-2,self.y)
    if (self.val < 10) then
      print(tostr(self.val), self.x+6+4, self.y+2, 0)
    else
      print(tostr(self.val), self.x+6, self.y+2, 0)
    end
    print("/"..tostr(self.total), self.x+6+8, self.y+2, 0)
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
3333333333533533333333333333333333333333335335333353353333533533356335333533533335335333333333333353353333333333333338f600000000
33333333335665333333333333333333333333333356653333566533535665335336553333333333566533334444444433566533333333333330584400000000
33333333335335335555555533333555555333333353335555333533635335336335353355555555333555555555555533533533555555555550586f00000000
3333333333566533636363633333533636353333333536636363533363566533655665336363636363536363646464643356653363636363636368ff00000000
3333333333533533636363633335363636335333333353636335333353533533535335336363636365636363646464643353353363636363636368f600000000
3333333333566533555555553353635555363533333335555553333333566533335665335555555555555555555555553356653355555555555058ff00000000
33333333335335333333333333533533335335333333333333333333335335333353353333333333333333334444444433533533333333333330584400000000
33333333335665333333333333566533335665333333333333333333335665333356653333333333333333336666666633566533333333333333386f00000000
11111111311111113333333311111113171111113111111133333333333333331117113333111133331133333333333300000000000000000000000000000000
17111111311111111311133111111133111111713311711133331311333133331111111333111333331133333333333300000000000000000000000000000000
111117113311711111111111171111131111111133111111333111111111113311111133331133333311ff333331133300000000000000000000000000000000
1111111133111111111711111111113311711111311111713111111111111113117117133311333333111ff13311111300000000000000000000000000000000
11111111311111111111111711171133111111113171111131117111117111131111111331133333331111111113331100000000000000000000000000000000
11711111311111171111111111111133111111113311111133111111111111331111113331133333331111331133331100000000000000000000000000000000
11111171331111117111111111111133133111333333331133111111111111331113333333113333331133333333333300000000000000000000000000000000
11111111311711111111111117111113333333333333333331111171111171133333333333311333333333333333333300000000000000000000000000000000
3333333333333333adddddddddddddda343434343333333300000000000000000000000066666666666666660000000000000000000000000000000000000000
3333333333333333adddddddddddddda34343b344441144300000000000000000000000066655666666556660000000000000000000000000000000000000000
33333d333dd33333adddddddddddddda3b3b4b3b4111114300000000000000000000000066535566665355660000000000000000000000000000000000000000
3333333333333333adddddddddddddda3b4b433b4411114300000000000000000000000066333566663335660000000000000000000000000000000000000000
3d33dd333333dd33adddddddddddddda4343b3433411111300000000000000000000000066333566661335660000000000000000000000000000000000000000
33d3333333333333adddddddddddddda43b3b3433344111400000000000000000000000063333356631133560000000000000000000000000000000000000000
333333333dd33333addddddddddddddab3b333b33333334400000000000000000000000063333356633133560000000000000000000000000000000000000000
3333333333333333addddddddddddddab33333b33333333300000000000000000000000063333336633113360000000000000000000000000000000000000000
64444466dd6dd6dd00000000dd88dddaa000d00d0000000000000000ddd11dda8888888890000000900000000000000000000000000000000000000000000000
6444446666d66d6600000000ddeedddaa00e7e0d0000000000000000dddffdda8888888890000000000000000000000000000000000000000000000000000000
a00004dddd6dd6dd00000000d8888ddaa007770d0000000000000000dd2222da8888888890000000000000000000000000000000000000000000000000000000
a5a0046666d66d6600000000d8888ddaa07070700000000000000000dd2222da8888888890000000000000000000000000000000000000000000000000000000
a55a046666d66d6600000000d4444ddaa077777d0000000000000000dd9999da8888888890000000000000000000000000000000000000000000000000000000
a555a4dddd6dd6dd00000000dd44dddaa007070d0000000000000000ddd99dda8888888890000000000000000000000000000000000000000000000000000000
a444446666d66d6600000000dd44dddaa000700d0000000000000000ddd99dda8888888890000000000000000000000000000000000000000000000000000000
6444446666d66d6600000000dddddddaa07000dd0000000000000000ddddddda8888888890000000000000000000000000000000000000000000000000000000
70000000700000007000000070000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
70000000700000007000000070000000700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000700000007000000070000000700070000000070000000770000000000000000000000000000000000000000000000000000000000000000000000000
00000000700000007000000070000000700007007000070000000700000007700000000000000000000000000000000000000000000000000000000000000000
00000000000000007000000070000000700007007000070000007700000077700000000000000000000000000000000000000000000000000000000000000000
00000000000000000700000007000000070070000700700007007000000070000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000770000007700000077000000770000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
dddddddddddd657533336575333333333333333300777700007777003333333333333b3300000000000000000000000000000000000000000000000000000000
d333b3d33333657533336575333333333333333307bbbb7007888870335ab555555bbbb300000000000000000000000000000000000000000000000000000000
d333b3d35cc3655533336555555555335555555575555557755555573bbaab5ba5bbbbb300000000000000000000000000000000000000000000000000000000
d33333d455c3655533336555577555535775577575bbbb57785858873bbbbbbbbab44b5500000000000000000000000000000000000000000000000000000000
d33333445553657533336575555557555555555575bdbb57785d58873bbbb49bbb544b5500000000000000000000000000000000000000000000000000000000
55555344f55365753333657566665575666666667bbddbb7788dd88735554455b55bba5300000000000000000000000000000000000000000000000000000000
5555534fff53655533336555333365553333333307bddb70078dd87035bb44ba555bab5300000000000000000000000000000000000000000000000000000000
f1f1f3eee1f36555333365553333655533333333007d7700007d770035bbabbbab44bb5300000000000000000000000000000000000000000000000000000000
fffff3eeeef6657544455553444555533335333300000777777000003bbab5bbab594b5300000000000000000000000000000000000000000000000000000000
f551f3e1e1f6657544455553444555533345533300077b5555b7700039bbabb9bb554bb300000000000000000000000000000000000000000000000000000000
f5fff3eeeef36555444555534445555334455533007bbb5555bbb700339bbb59bb5bbbbb00000000000000000000000000000000000000000000000000000000
3663333333365555444f555344455553444555530799bbb55bbb997035555555555bbbb300000000000000000000000000000000000000000000000000000000
666666666665575544fff55644455556444555530799bbb55bbb997035bab5bbab5baa5300000000000000000000000000000000000000000000000000000000
55555555555575534ff6ff56444555564445555375599bb55bb9988735bbb5bbb55bbb5300000000000000000000000000000000000000000000000000000000
7755775577555533fffffff34445555344455553755599b55b998887334bb5bbb55bbb3300000000000000000000000000000000000000000000000000000000
5555555555555333f66f66f34445555344455553755555b55b88888733344334b333433300000000000000000000000000000000000000000000000000000000
ccccccccccccccccccccccccccccccccccccccccccc777777777cccccccc11111111111111111111111111111111111100000000000000000000000000000000
cccccccccccccccccccccccccccccccccccccccccc7777777777cccccccc1111111111cccccccccccccccccccccccccc00000000000000000000000000000000
ccccccccccccccccccccccccccccccccccccccccc77777777777777777777777111111cccccccccccccccccccccccccc00000000000000000000000000000000
ccccccccccccccccccccccccccccccccccccccccc77777777777777777777777cccc1ccccccccccccccccccccccccccc00000000000000000000000000000000
ccccccccccccccccccccccccccccccccccccccccc77777777779999997777777cccccccccccccccccccccccccccccccc00000000000000000000000000000000
11ccccccccccccccccccccccccccccccccccccccc99999999999999999999aa7cccccccc777777777777cccccccccccc00000000000000000000000000000000
11ccccccc777777777777777777777ccccccccccc99999999999aaaa99999aaaaaaaaccc777777aaaaaaaaa7cccccccc00000000000000000000000000000000
1cccccc999977777777777777777ccccccccccccc99c777777aa000cccccccaaaaaaaccc7777999999aaaaa7aaaa1ccc00000000000000000000000000000000
cccccc99999999999997777ccccccccccccccccccccc7777777aaaaaaaaaaaaacccccccc77cc999999aaaaacaaaaaaaa00000000000000000000000000000000
cccccc99aa999999999aaaaacccccccccccccccccccc7777777aaaaaaaaaaaaaaaaaaaaa77ccaaaaaaaaaaaccccccaaa00000000000000000000000000000000
ccccccccaaaaaaaaaaaaaaaaccccccccccccccccc555aa77777aaaaaaaaaaaaaaaaaaaaaaaccaaaaaaaaaaaccccccccc00000000000000000000000000000000
cccccccccccccccccccccccccaaaaaaaaaaaccc5555555aaaaaaaaaaaaaaaaaaaaaaaaaaaaccaaaaaacccccccccccccc00000000000000000000000000000000
cccccccccccccccccccccaaaaaaaaaaaaaaaaaa5555555aaaaaaaaaaaaaaaaaaaaaaaaaaaacccccccccccccccccccccc00000000000000000000000000000000
cccccccccccccccccccccaaaaaaaaaaaaaaaaaaa55555aaaaaaaaaa779aaaaaaaaaaaaaaaaaaaaaaaaaacccccccccccc00000000000000000000000000000000
cccccccccccccccccccccaaaaaaaaaaaaaa5555555555aaaaaaaaa77999a1111111111111111aaaaaaaaaaaccccccccc00000000000000000000000000000000
cccccccccaaaaaaaaaaaaaaaaaaaaaaaa555555555555aaaaaaaaa79999111111111111111111aaaaaaaaaaccccccccc00000000000000000000000000000000
cccccccccaaaaccccccccaaaaaaaaaa55555555555555cccccaaaa999991111111111111111111999aaaaaaccccccccc00000000000000000000000000000000
cccccccccaaaacccccccccccccccc0555555555555555ccccccccc99999ccccccccccccccccc11199999999ccccccccc00000000000000000000000000000000
cccccccccaaaccccccccccccccccc0555666555555555cccccccccc111111aaacccccccaaaaa1111999999999999999900000000000000000000000000000000
aaaaaaacccccccccccccccccccccc55566555555555555ccccccccccccccc1111cccccca000a1111195555555555559900000000000000000000000000000000
aaaaaccccccccccccccccccccccc5556655555555555555ccccccccccccccccc1111ccca000a1111115555555555555500000000000000000000000000000000
aaaaaccccccccccccccccccaaaaa5566655565555555555ccccccccccccc11111111111a000a1110114444444555555500000000000000000000000000000000
cccccccccccccccccccaaaaaaaa556665555655555555555ccccccccccc1111111cccc1a000a1100114444444444444400000000000000000000000000000000
ccccccccccccccccaaaaaaaaaaa556655555655555555555ccccccccc111111ccccccc11aaaa1100114455477447747700000000000000000000000000000000
cccccccccccaaaaaaaaaaaaaaa55566555556555555555555ccccccc111111ccccccccc1cccc1100114555455445545500000000000000000000000000000000
cccccccccaaaaa33333333333355666555556555555555555ccccc1111111ccccccccccc1ccc1100114505455445545500000000000000000000000000000000
cc33333333333333333333333355665555556555555555555cccc1111111cccccccccccc1ccc1100114505455445544400000000000000000000000000000000
3333333333333333333333333355565555556555555555555cccc111111ccccccccccccc1ccc1100114505455444444400000000000000000000000000000000
3333333333333333333333333355565555556555555555555ccc111111cccccccccccccc1ccc1100114555444444444400000000000000000000000000000000
3333333333333333333333333355565555556555555555555cc1111111cccccccccccccc1ccc1100114555444444555400000000000000000000000000000000
3333333333333333333333333355555555555555555555555cc1111111cccccccccccccc1ccc1100114555444445544400000000000000000000000000000000
3bb333333333333333bb3333335555555555555555555555501111111ccccccccccccccc1ccc1100114555445554440000000000000000000000000000000000
3333333333333333333b3333335555555555555555555555501111111ccccccccccccccc1ccc1100114555455444500000000000000000000000000000000000
333333333333333333333333335555555555555555556555001111111ccccccccccccccc1ccc1100114555444400550500000000000000000000000000000000
333333b3333333333333333333555555555555555556655500111111cccccccccccccccc1ccc1100114544400000555500000000000000000000000000000000
333333333bbbb3333333333333355555555555555556555001111111cccccccccccccccc1ccc1011114445500000555300000000000000000000000000000000
3333333333333333333333333335555555555555556655500111111ccccccccccccccccc1ccc1111140005550055553300000000000000000000000000000000
3333333333333333333333333333555555555555566655500111111ccccccccccccccccc11111110000005553555333300000000000000000000000000000000
3333333333333333333333333333555555555555666555001111111ccccccccccccccc1111111000600000555553333300000000000000000000000000000000
33333333333333333333333333333555555555566655500011111111cccccccccccc111111116000666000555333333300000000000000000000000000000000
33333333333333333333333333333355555556666555500111111111ccccccccc111111111555600006005553333333300000000000000000000000000000000
3333333333333333bb33333333333355555555555555000111111111cccccc111111111115555666006555333333333300000000000000000000000000000000
333333333333333bbbb3333333385888555555555550001111111111111111111111115559550066635553333333333300000000000000000000000000000000
33333333333333333333333333555888855555555000001111111111111111111556605599550033555333333333333300000000000000000000000000000000
33333333333333333333333335555588888555550000111111111111111155535556099999553035533333333333bb3300000000000000000000000000000000
33333333333333333333333335555500888888800001111111111111555566655599999995653355333333333333b3b300000000000000000000000000000000
33333333333333333333333335555500000888888888888888811355555006559999999555555533333333333333333300000000000000000000000000000000
33bbb3333333333333333333355555000000088888888888888085555550065999999355555553333333333bb333333300000000000000000000000000000000
33222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222223300000000000000000000000000000000
33222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222223300000000000000000000000000000000
32222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222300000000000000000000000000000000
32229999922222222222222222222222222992222222222222222222222222222222992222222222222222222229922300000000000000000000000000000000
32299999922222222222222222222222222992222222222222222222222222222222992222222222222222222229922300000000000000000000000000000000
32299222222999922222999992299992222992229999222999922999922222999922992222222999992229999229922300000000000000000000000000000000
32299299929999992229999992999999222992299999929999929999992229999992999992222999999299999929922300000000000000000000000000000000
32299299929922992229922992992299222992299229929922229922992229922992999999222992299299229929922300000000000000000000000000000000
32299229929922992229999992992299222992299229929922229922992229922992992299222992299299229922222300000000000000000000000000000000
32299999929999992222999992999999222992299999929999929999992229999992992299222992299299999929922300000000000000000000000000000000
32229999922999922222222992299992222299229999222999922999922222999922992299222992299229999229922300000000000000000000000000000000
32222222222222222229999992222222222222222222222222222222222222222222222222222222222222222222222300000000000000000000000000000000
32222222222222222229999922222222222222222222222222222222222222222222222222222222222222222222222300000000000000000000000000000000
33222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222223300000000000000000000000000000000
33222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222223300000000000000000000000000000000
33333333333333333355333333333336666333333666666633555333333333333333333333333333333333333333333300000000000000000000000000000000
__gff__
0000000000000000000000000000000000000000000000000000000101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__map__
1030102910101031301013121212121e00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
30131b1b1b1b1430313111103010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
311139393a391131301011103130311000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
301110102910151212121a121410103000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
301512142a2b2222222710311132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6463101126202020202330301132686800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7462331121202020202027101132676800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7362331121202020202428091167687800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
73623311212020202313121d1777787800000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7362101121202020231132411132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7362131621202020281132401132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7362113425242428071c32411132101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7262113434341312121912121610101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
6061113534341110101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
7071151212121610101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
1010101010101010101010101010101000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
900200000f621146411c661236612e661356513465134651356513665137651286511565114651146511465115651156511565113661116510c6410a611046110000100001000010000100001000010000100001
080600033c7523d7523b7520070200702007020070200702007020070200702000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
980500000e6520e6523765239652396523a6523a6523a652396523866237662376623766237672376723767237672366623666236652356323463234622346223461234612346123461233612296121d61210612
011500002105021050210502105021050210502105021050210502105021050210502105021050210502105021050210502105021050210502105021050210502105021050210502105021050210502105000000
011000001800018000180001800018000180001800018000180001800018000180001800018000180001800018000180501805018050180501805018050180501805018050180501805018050180501805000000
__music__
00 03444344


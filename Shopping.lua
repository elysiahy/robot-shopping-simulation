import 'sim-2'
import 'simIK-2'
function sysCall_init()
 base=sim.self:getObject('..')
 tip=sim.self:getObject('../tip')
 target=sim.self:getObject('../target')
 ik=simIK.IK()
 local group=ik:createGroup({method='dampedLeastSquares',damping=0.01,maxIterations=30})
 group:addElementFromScene(base,tip,target,simIK.constraint.pose,{precision={0.0005,0.005*math.pi/180}})
end
function cb(data)
 data.auxData.target.worldPose=data.pose
 ik:solve()
end
local s=require('sim-1')
function grip(n) s.setIntProperty(s.handle_scene,'signal.RG2_open',n) end
function move(x,y,z)
 local w=sim.self:getObject('/waypoint1').worldPose
 s.setObjectPosition(s.getObject('/waypoint1'),{x,y,z});w=sim.self:getObject('/waypoint1').worldPose
 local m=sim.MoveToPose({pose=tip.worldPose,targetPose=w,maxVel=sim.Vector{0.32,0.32,0.32,3},maxAccel=sim.Vector{0.5,0.5,0.5,1.24},maxJerk=sim.Vector{1,1,1,1},callback=cb,auxData={target=target}})
 m:run();sim.self:wait(0.25)
end
-- One overhead image; pixels are indexed from the lower left.
local order={'red','green','blue'}
local history=''
local function record(msg)
 local row=string.format('%.2f %s',s.getSimulationTime(),msg)
 print(row);history=history..row..'\n'
 s.setStringProperty(s.handle_scene,'signal.shopping',history)
end
local function scan()
 local cam=s.getObject('/RGB');s.handleVisionSensor(cam)
 local img,res=s.getVisionSensorImg(cam)
 img=s.unpackUInt8Table(img,0,0);local bins={red={0,0,0},green={0,0,0},blue={0,0,0}}
 for i=0,res[1]*res[2]-1 do
  local r,g,b=img[3*i+1],img[3*i+2],img[3*i+3]
  local k=nil
  if r>100 and r>2*math.max(g,b) then k='red'
  elseif g>100 and g>2*math.max(r,b) then k='green'
  elseif b>100 and b>2*math.max(r,g) then k='blue' end
  if k then local a=bins[k];a[1]=a[1]+1;a[2]=a[2]+i%res[1];a[3]=a[3]+math.floor(i/res[1]) end
 end
 local c=s.getObjectPosition(cam)
 for _,k in ipairs(order) do
  local a=bins[k];if a[1]<500 or a[1]>2100 then record(k..' invalid area');return end
  local u,v=a[2]/a[1],a[3]/a[1]
  a.x=c[1]+(u+0.5-160)*0.36/320;a.y=c[2]+(v+0.5-160)*0.36/320
  record(string.format('%s pixels=%d uv=%.1f,%.1f xy=%.5f,%.5f',k,a[1],u,v,a.x,a.y))
 end
 return bins
end
local function position(k,stage,h)
 local p=s.getObjectPosition(h)
 record(string.format('%s %s %.5f %.5f %.5f',k,stage,p[1],p[2],p[3]));return p
end
local function run()
 grip(1);sim.self:wait(.4)
 local bins=scan();if not bins then return end
 local sensor=s.getObject('/UR10/RG2/attachProxSensor')
 local connector=s.getObject('/UR10/RG2/attachPoint')
 local items={s.getObject('/cuboid'),s.getObject('/itemB'),s.getObject('/itemC')}
 local basket=s.getObjectPosition(s.getObject('/basket'))
 local function inside(p)
  return math.abs(p[1]-basket[1])<.080 and math.abs(p[2]-basket[2])<.120 and math.abs(p[3]-basket[3]-.026)<.008
 end
 for i,k in ipairs(order) do
  local a=bins[k];local x,y=a.x+.182,a.y
  move(x+.06,y,.89);move(x+.06,y,.793);move(x,y,.793)
  local cube=nil
  for _,h in ipairs(items) do
   local p=s.getObjectPosition(h)
   if s.checkProximitySensor(sensor,h)==1 and math.abs(p[1]-a.x)<.012 and math.abs(p[2]-a.y)<.012 then cube=h end
  end
  if not cube then position(k,'MISS',sensor);return end
  position(k,'detected',cube)
  s.setObjectParent(cube,connector,true);grip(0);sim.self:wait(.85)
  move(x,y,.96)
  if position(k,'lift',cube)[3]<.90 then return end
  local by=basket[2]+(2-i)*.083
  move(basket[1]+.182,by,.96);move(basket[1]+.182,by,.835)
  position(k,'release',cube)
  s.setObjectParent(cube,-1,true);grip(1);sim.self:wait(1.35)
  if not inside(position(k,'landed',cube)) then return end
  move(basket[1]+.182,by,.98)
 end
 for _,h in ipairs(items) do if not inside(s.getObjectPosition(h)) then return end end
 record('PASS 3/3')
end
function sysCall_thread()
 run();record('END');s.pauseSimulation()
end
function sysCall_cleanup() ik:remove() end

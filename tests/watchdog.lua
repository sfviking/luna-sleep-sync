-- Run from the repo root with Lua 5.4. Never access live applications or files.
local now, total, usb, idle = 10000, 0, 0, 600
local pid, thread, running = 42, 17, true
local quits, launches, alerts, lastRestart = 0, 0, 0, nil
local callback
local app = {
  pid = function() return pid end,
  kill = function() quits = quits + 1 end,
}
os.time = function() return now end
io.open = function() return nil end
hs = {
  settings = {
    get = function() return lastRestart end,
    set = function(_, value) lastRestart = value end,
  },
  application = {
    applicationsForBundleID = function(bundle)
      assert(bundle == "com.astro-hq.LunaDisplayMac")
      return running and {app} or {}
    end,
    launchOrFocusByBundleID = function() launches = launches + 1; return true end,
  },
  host = {idleTime = function() return idle end},
  timer = {doEvery = function(_, tick) return {tick = tick, stop = function() end} end},
  task = {new = function(_, done, args)
    assert(args[1] == tostring(pid))
    callback = done
    return {start = function() return true end}
  end},
  notify = {new = function() return {send = function() alerts = alerts + 1 end} end},
}

local function finish(fail)
  local done = callback
  callback = nil
  done(fail and 1 or 0, ("%d %d %d\n"):format(thread, total, usb))
end
local function loadWatch()
  local watch = dofile("luna-watchdog.lua")
  finish()
  return watch
end
local watch = loadWatch()
local function minutes(n, cpuSeconds, usbSeconds)
  for _ = 1, n do
    now, total, usb = now + 60, total + cpuSeconds, usb + usbSeconds
    watch.timer.tick()
    if callback then finish() end
  end
end

minutes(6, 100, 1) -- Healthy listener during heavy encoding
minutes(6, 42, 41) -- Below process threshold
minutes(4, 58, 55)
pid = 43
minutes(4, 58, 55)
thread = 18
minutes(4, 58, 55)
now = now + 600 -- Sleep or missed checks
minutes(4, 58, 55)
watch.timer.tick()
finish(true)
minutes(5, 58, 55)
assert(quits == 0)
idle = 10
minutes(3, 58, 55)
assert(quits == 0)
idle = 600
minutes(1, 58, 55)
assert(quits == 1 and launches == 0)
watch.wait.tick()
assert(launches == 0)
running = false
watch.wait.tick()
assert(launches == 1 and alerts == 1)
minutes(6, 58, 55)
assert(launches == 1) -- Do not open a deliberately closed app
running = true
watch = loadWatch()
minutes(52, 58, 55)
assert(quits == 1) -- Cooldown survives config reload
minutes(2, 58, 55)
assert(quits == 2)
for _ = 1, 15 do watch.wait.tick() end
assert(launches == 1 and alerts == 2 and not watch.wait) -- Quit timed out
print("Watchdog tests passed")

-- Optional host-only watchdog. Keep a global reference to the returned table.
local bundle = "com.astro-hq.LunaDisplayMac"
local cooldownKey = "lunaSleepSync.lastRestart"
local home = os.getenv("HOME")
local watch = {}
local previous, hotSince

local function report(message)
  local file = io.open(home .. "/Library/Logs/luna-watchdog.log", "a")
  if file then
    file:write(os.date("%Y-%m-%d %H:%M:%S "), message, "\n")
    file:close()
  end
  hs.notify.new({title = "Luna watchdog", informativeText = message}):send()
end

local function luna()
  local apps = hs.application.applicationsForBundleID(bundle)
  if #apps == 1 then return apps[1] end
end

local function restart(app, now, cpu, usb)
  hs.settings.set(cooldownKey, now)
  previous, hotSince = nil, nil
  app:kill() -- Hammerspoon requests a graceful quit. Never force quit.
  local attempts = 0
  watch.wait = hs.timer.doEvery(1, function()
    attempts = attempts + 1
    local apps = hs.application.applicationsForBundleID(bundle)
    if #apps > 0 and attempts < 15 then return end
    watch.wait:stop()
    watch.wait = nil
    if #apps > 0 then
      report("Luna is still running. Skipped relaunch.")
    elseif hs.application.launchOrFocusByBundleID(bundle) then
      report(("Requested relaunch after sustained high CPU (Luna %.0f%%, USB listener %.0f%%).")
        :format(cpu, usb))
    else
      report("Could not relaunch Luna. Please open Luna Display.")
    end
  end)
end

local function observe(pid, output)
  local app = luna()
  local thread, total, listener = output:match("^(%d+) ([%d.]+) ([%d.]+)%s*$")
  total, listener = tonumber(total), tonumber(listener)
  if not app or app:pid() ~= pid or not total or not listener then
    previous, hotSince = nil, nil
    return
  end

  local now = os.time()
  local last = previous
  previous = {pid = pid, thread = thread, time = now, total = total, listener = listener}
  if not last or last.pid ~= pid or last.thread ~= thread
      or now - last.time < 45 or now - last.time > 90 then
    hotSince = nil
    return
  end

  local seconds = now - last.time
  local cpu = 100 * (total - last.total) / seconds
  local usb = 100 * (listener - last.listener) / seconds
  if cpu <= 75 or usb < 50 then
    hotSince = nil
    return
  end
  hotSince = hotSince or last.time
  if now - hotSince >= 300 and hs.host.idleTime() >= 300
      and now - (hs.settings.get(cooldownKey) or 0) >= 3600 then
    restart(app, now, cpu, usb)
  end
end

local function check()
  if watch.task or watch.wait then return end
  local app = luna()
  if not app then
    previous, hotSince = nil, nil
    return
  end
  local pid = app:pid()
  watch.task = hs.task.new(home .. "/.hammerspoon/luna-cpu", function(code, output)
    watch.task = nil
    observe(pid, code == 0 and output or "")
  end, {tostring(pid)})
  if not watch.task or not watch.task:start() then
    watch.task, previous, hotSince = nil, nil, nil
  end
end

watch.timer = hs.timer.doEvery(60, check)
check()
return watch

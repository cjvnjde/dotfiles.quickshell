-- Load in OBS via Tools > Scripts. Publishes status only, not recording controls.
local obs = obslua
local runtime = os.getenv("XDG_RUNTIME_DIR")
local path = runtime and runtime ~= "" and (runtime .. "/quickshell-obs-recording") or nil
local state, last, elapsed = nil, nil, 0

function script_description()
    return "Shows OBS recording time and pause state in the Quickshell bar. No WebSocket required."
end

local function publish()
    if not obs.obs_frontend_recording_active() then
        if state then os.remove(path) end
        state, last, elapsed = nil, nil, 0
        return
    end

    local now = obs.os_gettime_ns() / 1e9
    if state == "recording" then elapsed = elapsed + now - last end
    state = obs.obs_frontend_recording_paused() and "paused" or "recording"
    last = now

    -- Replace atomically and include a heartbeat so a crash cannot leave a stale badge.
    local tmp = path .. ".tmp"
    local file = io.open(tmp, "w")
    if not file then return end
    local written = file:write(string.format("%s %d %d\n", state, math.floor(elapsed), os.time()))
    local closed = file:close()
    if not (written and closed and os.rename(tmp, path)) then os.remove(tmp) end
end

local function on_event(event)
    if event == obs.OBS_FRONTEND_EVENT_RECORDING_STOPPED then
        os.remove(path)
        state, last, elapsed = nil, nil, 0
    elseif event == obs.OBS_FRONTEND_EVENT_RECORDING_STARTED
        or event == obs.OBS_FRONTEND_EVENT_RECORDING_PAUSED
        or event == obs.OBS_FRONTEND_EVENT_RECORDING_UNPAUSED then
        publish()
    end
end

function script_load()
    if not path then return end
    os.remove(path)
    obs.obs_frontend_add_event_callback(on_event)
    obs.timer_add(publish, 500)
    publish()
end

function script_unload()
    if not path then return end
    obs.timer_remove(publish)
    obs.obs_frontend_remove_event_callback(on_event)
    os.remove(path)
end

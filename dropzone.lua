-- DDK HUB loader — keyless (any key accepted, no prompts, no key file)
-- Download key is handled inside; the hub's 2-minute key watcher is patched out at load.
-- First run caches the patched hub to DDK_HUB/core_cache.luau, so later runs work even with an expired download key.
local BASE = "https://ddkhub.cc"
local LOGO = "rbxassetid://80473923473880"
local WORKING_KEY = "FREE-02a84968878103bb3f9f45e772a7f063"
local CORE_CACHE = "DDK_HUB/core_cache.luau"
local PROFILE_CACHE = "DDK_HUB/profile_cache.luau"

local genv = (typeof(getgenv) == "function") and getgenv() or _G

local function readText(path)
  if type(isfile) ~= "function" or type(readfile) ~= "function" then return nil end
  local ok, value = pcall(function()
    if isfile(path) then return readfile(path) end
    return nil
  end)
  if ok and type(value) == "string" and value ~= "" then return value end
  return nil
end

local function writeText(path, value)
  if type(writefile) ~= "function" then return end
  pcall(function()
    if type(isfolder) == "function" and type(makefolder) == "function" then
      local dir = path:match("^([^/]+)/")
      if dir and not isfolder(dir) then makefolder(dir) end
    end
    writefile(path, value)
  end)
end

local function forgetOldKeyFile()
  -- Any key.txt makes the hub run its own expiry watcher; remove it if we can.
  if type(delfile) == "function" then
    pcall(function()
      if type(isfile) == "function" and isfile("DDK_HUB/key.txt") then
        delfile("DDK_HUB/key.txt")
      end
    end)
  end
end

local function get(path, attempts)
  for i = 1, (attempts or 1) do
    local url = BASE .. "/" .. path
      .. (path:find("?", 1, true) and "&" or "?")
      .. "v=" .. tostring(math.floor(tick() * 1000)) .. "-" .. i
      .. "&key=" .. WORKING_KEY
    local ok, body = pcall(function()
      return game:HttpGet(url, true)
    end)
    if ok and type(body) == "string" and #body > 0 then
      if body:sub(1, 3) == "\239\187\191" then body = body:sub(4) end
      return body
    end
    if i < (attempts or 1) then task.wait(i * 0.5) end
  end
  return nil
end

local function patchCore(source)
  -- Disable the hub's key-file expiry watcher: it only activates when this global is truthy.
  local patched, n = source:gsub("local hasKeyFile = keepsFiles%(%)", "local hasKeyFile = false")
  if n == 0 then
    -- Fallback: neutralise the watcher body if the exact line ever changes.
    patched = source:gsub("if hasKeyFile then%s*\n%s*task%.spawn%(%s*function%(%s*%)%s*\n%s*local warned, missing, unknown = false, 0, 0", "if false then\n\t\ttask.spawn(function() do return end\n\t\tlocal warned, missing, unknown = false, 0, 0")
  end
  return patched
end

local function startHub(card)
  card:Step("Looking up this game", 0.55)
  local gameId = tostring(game.GameId)
  local bundle = gameId == "10769850944" and "dropzone.luau" or "core.luau"

  local profile = get("profiles/" .. gameId .. ".luau", 1)
  if profile and #profile > 0 and not profile:find("^%s*<") and profile ~= "not found" then
    writeText(PROFILE_CACHE, profile)
    genv.DDK_REMOTE_PROFILES = { { name = "remote:" .. gameId, source = profile } }
    print(("[DDK] profile for game %s loaded"):format(gameId))
  else
    genv.DDK_REMOTE_PROFILES = nil
    print(("[DDK] no profile for game %s, universal only"):format(gameId))
  end

  card:Step("Downloading the hub", 0.75)
  local core = get(bundle, 2)
  if not core or #core < 500 or core:find("^%s*<") or core == "not found" then
    local cached = readText(CORE_CACHE)
    if cached and #cached > 500 then
      core = cached
      print("[DDK] server refused, using cached hub")
    else
      card:Fail("No hub source available yet. Run once while online.")
      return false
    end
  else
    core = patchCore(core)
    writeText(CORE_CACHE, core)
  end

  local fn, compileErr = loadstring(core, "DDK_HUB")
  if not fn then
    warn("[DDK] the hub did not compile: " .. tostring(compileErr))
    card:Fail("The hub could not start on this executor.")
    return false
  end
  card:Step("Ready", 1)
  task.wait(0.25)
  card:Close()
  local ran, runErr = pcall(fn)
  if not ran then
    warn("[DDK] the hub errored: " .. tostring(runErr))
    return false
  end
  print(("[DDK] running %s | game %s"):format(bundle, gameId))
  return true
end

local ACCENT = Color3.fromRGB(10, 99, 255)
local ACCENT2 = Color3.fromRGB(88, 196, 255)
local BG = Color3.fromRGB(10, 13, 20)
local LINE = Color3.fromRGB(40, 49, 70)
local TEXT = Color3.fromRGB(238, 242, 250)
local DIM = Color3.fromRGB(150, 160, 182)
local BAD = Color3.fromRGB(240, 110, 120)
local TweenService = game:GetService("TweenService")

local function animate(obj, duration, props)
  local transition = TweenService:Create(obj,
    TweenInfo.new(duration, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
  transition:Play()
  return transition
end

local function make(class, props, into)
  local i = Instance.new(class)
  for k, v in pairs(props) do i[k] = v end
  if into then i.Parent = into end
  return i
end

local function corner(r, into)
  make("UICorner", { CornerRadius = UDim.new(0, r) }, into)
end

local function gradient(into)
  make("UIGradient", { Color = ColorSequence.new(ACCENT, ACCENT2) }, into)
end

local function label(props, into)
  props.BackgroundTransparency = 1
  props.Font = props.Font or Enum.Font.GothamMedium
  props.TextColor3 = props.TextColor3 or TEXT
  props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
  return make("TextLabel", props, into)
end

local function loadingCard()
  local parent
  if typeof(gethui) == "function" then
    parent = gethui()
  else
    parent = game:GetService("CoreGui")
  end

  local gui = make("ScreenGui", {
    Name = "DDK_SPLASH",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 1000,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
  }, parent)

  local card = make("CanvasGroup", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = BG,
    BorderSizePixel = 0,
    GroupTransparency = 1,
    Position = UDim2.fromScale(0.5, 0.45),
    Size = UDim2.fromOffset(440, 236),
  }, gui)
  corner(12, card)
  local scale = make("UIScale", { Scale = 0.92 }, card)
  make("UIStroke", { Color = LINE }, card)
  local top = make("Frame", {
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    Size = UDim2.new(1, 0, 0, 2),
  }, card)
  gradient(top)

  make("ImageLabel", {
    AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1,
    Image = LOGO,
    Position = UDim2.fromScale(0.5, 0.36),
    ScaleType = Enum.ScaleType.Fit,
    Size = UDim2.fromOffset(200, 92),
  }, card)

  local doing = label({
    Position = UDim2.new(0, 32, 1, -66),
    Size = UDim2.new(1, -64, 0, 18),
    Text = "Starting",
    TextSize = 13,
    TextColor3 = DIM,
    TextTruncate = Enum.TextTruncate.AtEnd,
  }, card)
  local track = make("Frame", {
    BackgroundColor3 = LINE,
    BorderSizePixel = 0,
    Position = UDim2.new(0, 32, 1, -38),
    Size = UDim2.new(1, -64, 0, 6),
  }, card)
  corner(3, track)
  local fill = make("Frame", {
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    Size = UDim2.fromScale(0, 1),
  }, track)
  corner(3, fill)
  gradient(fill)
  animate(card, 0.28, { GroupTransparency = 0 })
  animate(scale, 0.28, { Scale = 1 })

  local handle, closed = {}, false
  function handle:Step(text, part, seconds)
    if closed then return end
    doing.Text = text
    animate(fill, seconds or 0.35, { Size = UDim2.fromScale(part, 1) })
  end
  function handle:Close()
    if closed then return end
    closed = true
    animate(card, 0.22, { GroupTransparency = 1 })
    animate(scale, 0.22, { Scale = 0.96 })
    task.wait(0.23)
    gui:Destroy()
  end
  function handle:Fail(text)
    if closed then return end
    doing.Text = text
    doing.TextColor3 = BAD
    task.wait(5)
    self:Close()
  end
  return handle
end

forgetOldKeyFile()
local card = loadingCard()
card:Step("Starting", 0.4, 1.4)
task.wait(1.2)
startHub(card)
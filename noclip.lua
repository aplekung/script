local Library = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/L3nyFromV3rm/Leny-UI/refs/heads/main/Library.lua", true))()

Library.new({
    sizeX = 700,
    sizeY = 600,
    title = "| / APLE X HUB \ |",
    tabWidth = 200, -- (72 for icons only)
    PrimaryBackgroundColor = Library.Theme.PrimaryBackgroundColor,
    SecondaryBackgroundColor = Library.Theme.SecondaryBackgroundColor,
    TertiaryBackgroundColor = Library.Theme.TertiaryBackgroundColor,
    TabBackgroundColor = Library.Theme.TabBackgroundColor,
    PrimaryTextColor = Library.Theme.PrimaryTextColor,
    SecondaryTextColor = Library.Theme.SecondaryTextColor,
    PrimaryColor = Library.Theme.PrimaryColor,
    ScrollingBarImageColor = Library.Theme.ScrollingBarImageColor,
    Line = Library.Theme.Line,
})

Library:notify({
    title = "Notification",
    text = "Script Loaded!",
    maxSizeX = 300,
    scaleX = 0.165,
    sizeY = 100,
})

local Players = game:GetService("Players")
local Camera = game.Workspace.CurrentCamera
local RunService = game:GetService("RunService")

-- ESP Variables
local ESP_Boxes = {}
local ESP_Lines = {}
local ESP_Texts = {}
local ESP_BoxEnabled = false
local ESP_LineEnabled = false
local ESP_DistanceEnabled = false
local LineThickness = 1 -- ค่าเริ่มต้นของเส้น

-- สร้าง ESP
local function createESP(player)
    if player == game.Players.LocalPlayer then return end
    if ESP_Boxes[player] or ESP_Lines[player] or ESP_Texts[player] then return end

    local box = Drawing.new("Square")
    box.Thickness = 1
    box.Color = Color3.new(1, 0, 0) -- สีแดง
    box.Filled = false
    box.Visible = false
    ESP_Boxes[player] = box

    local line = Drawing.new("Line")
    line.Thickness = LineThickness
    line.Color = Color3.new(0, 1, 0) -- สีเขียว
    line.Visible = false
    ESP_Lines[player] = line

    local text = Drawing.new("Text")
    text.Size = 10
    text.Color = Color3.new(1, 1, 1) -- สีขาว
    text.Center = true
    text.Outline = true
    text.Visible = false
    ESP_Texts[player] = text

    RunService.RenderStepped:Connect(function()
        if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
            box.Visible = false
            line.Visible = false
            text.Visible = false
            return
        end

        local rootPart = player.Character:FindFirstChild("HumanoidRootPart")
        local head = player.Character:FindFirstChild("Head")

        if rootPart and head then
            local headPos, onScreen = Camera:WorldToViewportPoint(head.Position)
            local rootPos = Camera:WorldToViewportPoint(rootPart.Position)

            if onScreen then
                -- คำนวณระยะห่าง
                local distance = (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - rootPart.Position).Magnitude
                local scale = math.clamp(2000 / distance, 20, 200) -- ปรับขนาดตามระยะ (ค่าต่ำสุด 20, สูงสุด 200)

                local size = Vector2.new(scale * 0.5, scale) -- กล่องขยายตามระยะ
                box.Size = size
                box.Position = Vector2.new(rootPos.X - size.X / 2, rootPos.Y - size.Y / 2)
                box.Visible = ESP_BoxEnabled

                local screenBottom = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                line.From = Vector2.new(headPos.X, headPos.Y)
                line.To = screenBottom
                line.Thickness = LineThickness
                line.Visible = ESP_LineEnabled

                -- แสดงระยะห่าง
                local distance = (game.Players.LocalPlayer.Character.HumanoidRootPart.Position - rootPart.Position).Magnitude
                text.Position = Vector2.new(rootPos.X, rootPos.Y - 100)
                text.Text = string.format("Distance: %.1f", distance)
                text.Visible = ESP_DistanceEnabled
            else
                box.Visible = false
                line.Visible = false
                text.Visible = false
            end
        else
            box.Visible = false
            line.Visible = false
            text.Visible = false
        end
    end)
end

-- เปิด/ปิด ESP Box
local function toggleESPBox(state)
    ESP_BoxEnabled = state
    for _, box in pairs(ESP_Boxes) do
        box.Visible = state
    end
end

-- เปิด/ปิด ESP Line
local function toggleESPLine(state)
    ESP_LineEnabled = state
    for _, line in pairs(ESP_Lines) do
        line.Visible = state
    end
end

-- เปิด/ปิด Distance ESP
local function toggleESPDistance(state)
    ESP_DistanceEnabled = state
    for _, text in pairs(ESP_Texts) do
        text.Visible = state
    end
end

-- ปรับขนาดเส้น ESP Line
local function updateLineThickness(value)
    LineThickness = value
    for _, line in pairs(ESP_Lines) do
        line.Thickness = value
    end
end

-- ติดตั้ง ESP ให้กับผู้เล่นทุกคน
for _, player in ipairs(Players:GetPlayers()) do
    createESP(player)
end

-- ตรวจจับผู้เล่นใหม่เข้ามาในเกม
Players.PlayerAdded:Connect(function(player)
    createESP(player)
end)

-- ✅ แท็บ ESP
local ESPTab = Library:createTab({
    text = "ESP",
    icon = "124718082122263",
})

local ESPPage = ESPTab:createSubTab({
    text = "ESP Settings",
    sectionStyle = "Double",
})

local ESPSection = ESPPage:createSection({
    text = "ESP Options",
    position = "Left",
})

ESPSection:createToggle({
    text = "Enable ESP Box",
    state = false,
    callback = function(state)
        toggleESPBox(state)
    end
})

ESPSection:createToggle({
    text = "Enable ESP Line",
    state = false,
    callback = function(state)
        toggleESPLine(state)
    end
})

ESPSection:createToggle({
    text = "Enable ESP Distance",
    state = false,
    callback = function(state)
        toggleESPDistance(state)
    end
})

ESPSection:createSlider({
    text = "ESP Line Thickness",
    min = 1,
    max = 5,
    step = 1,
    default = 1,
    callback = function(value)
        updateLineThickness(value)
    end
})

-- ✅ แท็บ Player
local PlayerTab = Library:createTab({
    text = "Player",
    icon = "124718082122263",
})

local PlayerPage = PlayerTab:createSubTab({
    text = "Player Options",
    sectionStyle = "Double",
})

local PlayerSection = PlayerPage:createSection({
    text = "Player Settings",
    position = "Left",
})

PlayerSection:createSlider({
    text = "WalkSpeed",
    min = 10,
    max = 200,
    step = 1,
    default = 10,
    callback = function(value)
        game.Players.LocalPlayer.Character.Humanoid.WalkSpeed = value
    end
})

PlayerSection:createSlider({
    text = "JumpPower",
    min = 50,
    max = 200,
    step = 1,
    default = 50,
    callback = function(value)
        game.Players.LocalPlayer.Character.Humanoid.JumpPower = value
    end
})

PlayerSection:createToggle({
    text = "NoClip",
    state = false,
    callback = function(state)
        game:GetService("RunService").Stepped:Connect(function()
            if state then
                for _, v in pairs(game.Players.LocalPlayer.Character:GetChildren()) do
                    if v:IsA("BasePart") then
                        v.CanCollide = false
                    end
                end
            end
        end)
    end
})

Library:createManager({
    folderName = "brah",
    icon = "124718082122263",
})

local TH = getgenv().TeungHeui
assert(TH and TH.MainGui, "home.lua requires gui.lua")

local Players = TH.Players
local Player = TH.Player
local Themes = TH.Themes
local MarketplaceService = TH.MarketplaceService or game:GetService("MarketplaceService")
local RunService = TH.RunService
local Version = TH.Version or "unknown"
local HomePage = TH.CreatePage("Home")
local theme = Themes[TH.currentTheme]

local columns = Instance.new("Frame")
columns.Name = "HomeColumns"
columns.Size = UDim2.new(1, -8, 0, 196)
columns.Position = UDim2.new(0, 4, 0, 4)
columns.BackgroundTransparency = 1
columns.Parent = HomePage

local function makePane(name, xScale, widthScale)
    local pane = Instance.new("Frame")
    pane.Name = name
    pane.Size = UDim2.new(widthScale, -8, 1, 0)
    pane.Position = UDim2.new(xScale, xScale == 0 and 0 or 4, 0, 0)
    pane.BackgroundColor3 = theme.elementBackground
    pane.BackgroundTransparency = 0.18
    pane.BorderSizePixel = 0
    pane.Parent = columns
    TH.addCorner(pane, 8)
    TH.addStroke(pane, theme.elementStroke, 1, 0.35)
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 8)
    padding.PaddingRight = UDim.new(0, 8)
    padding.PaddingTop = UDim.new(0, 7)
    padding.PaddingBottom = UDim.new(0, 6)
    padding.Parent = pane
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = pane
    return pane
end
local left = makePane("PlayerPane", 0, 0.5)
local right = makePane("RuntimePane", 0.5, 0.5)

local function addHeader(parent, text, order)
    local obj = Instance.new("TextLabel")
    obj.Size = UDim2.new(1, 0, 0, 17)
    obj.BackgroundTransparency = 1
    obj.Text = text
    obj.TextColor3 = theme.accent
    obj.Font = Enum.Font.GothamBold
    obj.TextSize = 10
    obj.TextXAlignment = Enum.TextXAlignment.Left
    obj.LayoutOrder = order
    obj.Parent = parent
    return obj
end
local function addInfo(parent, labelText, valueText, order)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 20)
    row.BackgroundTransparency = 1
    row.LayoutOrder = order
    row.Parent = parent
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.43, -2, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = theme.subText
    label.Font = Enum.Font.Gotham
    label.TextSize = 8
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row
    local value = Instance.new("TextLabel")
    value.Size = UDim2.new(0.57, 0, 1, 0)
    value.Position = UDim2.new(0.43, 2, 0, 0)
    value.BackgroundTransparency = 1
    value.Text = tostring(valueText or "—")
    value.TextColor3 = theme.text
    value.Font = Enum.Font.GothamMedium
    value.TextSize = 8
    value.TextXAlignment = Enum.TextXAlignment.Right
    value.TextTruncate = Enum.TextTruncate.AtEnd
    value.Parent = row
    return value
end

addHeader(left, "PLAYER / GAME", 1)
local playerName = addInfo(left, "Username", Player.Name, 2)
local displayName = addInfo(left, "Display", Player.DisplayName, 3)
local userId = addInfo(left, "UserId", Player.UserId, 4)
local playerCount = addInfo(left, "Players", #Players:GetPlayers(), 5)
local placeId = addInfo(left, "PlaceId", game.PlaceId, 6)
local gameName = addInfo(left, "Game", "Loading game info…", 7)
local playerStatus = addInfo(left, "Status", "Checking…", 8)

addHeader(right, "SCRIPT / RUNTIME", 1)
local scriptName = addInfo(right, "Script", "TeungHeui", 2)
local scriptVersion = addInfo(right, "Version", Version, 3)
local initStatus = addInfo(right, "Initialization", "Loading modules…", 4)
local compatibility = addInfo(right, "Compatibility", game.PlaceId == 11158043705 and "Supported" or "Unsupported", 5)
local platform = addInfo(right, "Platform", RunService:IsStudio() and "Studio" or "Live client", 6)
local job = addInfo(right, "Server", tostring(game.JobId):sub(1, 12), 7)
local fps = addInfo(right, "Runtime", "Active", 8)
TH.Home = TH.Home or {}
function TH.Home.SetInitializationStatus(value)
    if initStatus and initStatus.Parent then initStatus.Text = tostring(value) end
end

local function updatePlayerStatus()
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not character then playerStatus.Text = "No character"
    elseif humanoid and humanoid.Health <= 0 then playerStatus.Text = "Down / dead"
    elseif humanoid then playerStatus.Text = "Alive"
    else playerStatus.Text = "Character loading" end
end
updatePlayerStatus()
Player.CharacterAdded:Connect(function(character)
    updatePlayerStatus()
    local humanoid = character:WaitForChild("Humanoid", 8)
    if humanoid then humanoid.HealthChanged:Connect(updatePlayerStatus) end
end)
Player.CharacterRemoving:Connect(function() playerStatus.Text = "Respawning" end)
local humanoidNow = Player.Character and Player.Character:FindFirstChildOfClass("Humanoid")
if humanoidNow then humanoidNow.HealthChanged:Connect(updatePlayerStatus) end

local function updatePlayerCount() playerCount.Text = tostring(#Players:GetPlayers()) end
Players.PlayerAdded:Connect(updatePlayerCount)
Players.PlayerRemoving:Connect(updatePlayerCount)

task.spawn(function()
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId, Enum.InfoType.Asset)
    end)
    if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
        gameName.Text = info.Name
    elseif type(game.Name) == "string" and game.Name ~= "" then
        gameName.Text = game.Name .. " (fallback)"
    else
        gameName.Text = "Game info unavailable"
    end
end)

local fpsFrames, fpsElapsed = 0, 0
local fpsConnection
fpsConnection = RunService.Heartbeat:Connect(function(dt)
    fpsFrames += 1
    fpsElapsed += dt
    if fpsElapsed >= 2 then
        fps.Text = string.format("~%d FPS", math.floor(fpsFrames / fpsElapsed + 0.5))
        fpsFrames, fpsElapsed = 0, 0
    end
    if not HomePage.Parent then
        if fpsConnection then fpsConnection:Disconnect() end
    end
end)

table.insert(TH.themeRefreshers, function(t)
    for _, pane in ipairs({left, right}) do
        pane.BackgroundColor3 = t.elementBackground
        local stroke = pane:FindFirstChildOfClass("UIStroke")
        if stroke then stroke.Color = t.elementStroke end
        for _, row in ipairs(pane:GetChildren()) do
            if row:IsA("Frame") then
                for _, child in ipairs(row:GetChildren()) do
                    if child:IsA("TextLabel") then
                        child.TextColor3 = child.TextXAlignment == Enum.TextXAlignment.Left and t.subText or t.text
                    end
                end
            elseif row:IsA("TextLabel") then row.TextColor3 = t.accent end
        end
    end
end)
TH.SetActivePage("Home")

local TH = getgenv().TeungHeui
assert(TH and TH.MainGui, "TeungHeui GUI chưa được khởi tạo")

local Players = TH.Players
local Player = TH.Player
local Themes = TH.Themes
local MarketplaceService = game:GetService("MarketplaceService")
local t = Themes[TH.currentTheme]

local HomePage = TH.CreatePage("Home")
HomePage.ScrollBarThickness = 0
HomePage.ScrollingEnabled = false
HomePage.CanvasSize = UDim2.new(0, 0, 0, 0)

-- Replace the default vertical page list with two independent dashboard panes.
for _, child in ipairs(HomePage:GetChildren()) do
    if child:IsA("UIListLayout") or child:IsA("UIPadding") then child:Destroy() end
end

local function corner(obj, radius)
    if TH.addCorner then TH.addCorner(obj, radius) end
end
local function stroke(obj, color, thickness, transparency)
    if TH.addStroke then return TH.addStroke(obj, color, thickness, transparency) end
end
local function makePane(name, pos, size)
    local pane = Instance.new("Frame")
    pane.Name = name
    pane.Position = pos
    pane.Size = size
    pane.BackgroundColor3 = t.elementBackground
    pane.BackgroundTransparency = 0.12
    pane.BorderSizePixel = 0
    pane.ZIndex = 5
    pane.Parent = HomePage
    corner(pane, 9)
    local st = stroke(pane, t.elementStroke, 1, 0.35)
    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 9)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 9)
    pad.PaddingRight = UDim.new(0, 9)
    pad.Parent = pane
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = pane
    return pane, st
end
local left, leftStroke = makePane("HomeOverview", UDim2.new(0, 0, 0, 0), UDim2.new(0.49, -4, 1, 0))
local right, rightStroke = makePane("SystemOverview", UDim2.new(0.51, 4, 0, 0), UDim2.new(0.49, -4, 1, 0))

local function heading(parent, title)
    local h = Instance.new("TextLabel")
    h.Size = UDim2.new(1, 0, 0, 18)
    h.BackgroundTransparency = 1
    h.Text = title
    h.TextColor3 = t.accent
    h.Font = Enum.Font.GothamBold
    h.TextSize = 11
    h.TextXAlignment = Enum.TextXAlignment.Left
    h.ZIndex = 6
    h.Parent = parent
    return h
end
local function infoRow(parent, labelText, valueText)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 25)
    row.BackgroundColor3 = t.backgroundGrad
    row.BackgroundTransparency = 0.18
    row.BorderSizePixel = 0
    row.ZIndex = 6
    row.Parent = parent
    corner(row, 6)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(0.55, -8, 1, 0)
    label.Position = UDim2.new(0, 8, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = labelText
    label.TextColor3 = t.subText
    label.Font = Enum.Font.Gotham
    label.TextSize = 9
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.ZIndex = 7
    label.Parent = row
    local value = Instance.new("TextLabel")
    value.Size = UDim2.new(0.45, -8, 1, 0)
    value.Position = UDim2.new(0.55, 0, 0, 0)
    value.BackgroundTransparency = 1
    value.Text = valueText or "—"
    value.TextColor3 = t.accentLight
    value.Font = Enum.Font.GothamSemibold
    value.TextSize = 9
    value.TextXAlignment = Enum.TextXAlignment.Right
    value.TextTruncate = Enum.TextTruncate.AtEnd
    value.ZIndex = 7
    value.Parent = row
    return value
end

heading(left, "◆  HOME")
local profile = Instance.new("Frame")
profile.Size = UDim2.new(1, 0, 0, 62)
profile.BackgroundColor3 = t.backgroundGrad
profile.BackgroundTransparency = 0.08
profile.BorderSizePixel = 0
profile.ZIndex = 6
profile.Parent = left
corner(profile, 8)
stroke(profile, t.accent, 1, 0.45)
local avatar = Instance.new("ImageLabel")
avatar.Size = UDim2.new(0, 46, 0, 46)
avatar.Position = UDim2.new(0, 8, 0.5, 0)
avatar.AnchorPoint = Vector2.new(0, 0.5)
avatar.BackgroundTransparency = 1
avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. Player.UserId .. "&w=150&h=150"
avatar.ZIndex = 7
avatar.Parent = profile
corner(avatar, 999)
local display = Instance.new("TextLabel")
display.Position = UDim2.new(0, 62, 0, 12)
display.Size = UDim2.new(1, -70, 0, 18)
display.BackgroundTransparency = 1
display.Text = Player.DisplayName
display.TextColor3 = t.accentLight
display.Font = Enum.Font.GothamBold
display.TextSize = 12
display.TextXAlignment = Enum.TextXAlignment.Left
display.ZIndex = 7
display.Parent = profile
local username = Instance.new("TextLabel")
username.Position = UDim2.new(0, 62, 0, 32)
username.Size = UDim2.new(1, -70, 0, 15)
username.BackgroundTransparency = 1
username.Text = "@" .. Player.Name
username.TextColor3 = t.subText
username.Font = Enum.Font.Gotham
username.TextSize = 10
username.TextXAlignment = Enum.TextXAlignment.Left
username.ZIndex = 7
username.Parent = profile

heading(left, "◆  THÔNG TIN NGƯỜI DÙNG")
infoRow(left, "User ID", tostring(Player.UserId))
infoRow(left, "Trạng thái", "● Trực tuyến")
infoRow(left, "Phiên bản", TH.Version or "—")

heading(right, "◆  THÔNG TIN HỆ THỐNG")
local gameValue = infoRow(right, "Trò chơi", "Đang tải...")
infoRow(right, "Place ID", tostring(game.PlaceId))
infoRow(right, "Người chơi", tostring(#Players:GetPlayers()))
local clockValue = infoRow(right, "Thời gian", os.date("%H:%M:%S"))
infoRow(right, "Admin", "TeungHeui")

task.spawn(function()
    local ok, info = pcall(function()
        return MarketplaceService:GetProductInfo(game.PlaceId, Enum.InfoType.Asset)
    end)
    if gameValue and gameValue.Parent then
        if ok and info and info.Name then gameValue.Text = info.Name
        else gameValue.Text = game.Name ~= "" and game.Name or "Unknown" end
    end
end)
task.spawn(function()
    while clockValue and clockValue.Parent do
        clockValue.Text = os.date("%H:%M:%S")
        task.wait(1)
    end
end)

table.insert(TH.themeRefreshers, function(theme)
    left.BackgroundColor3 = theme.elementBackground
    right.BackgroundColor3 = theme.elementBackground
    if leftStroke then leftStroke.Color = theme.elementStroke end
    if rightStroke then rightStroke.Color = theme.elementStroke end
    display.TextColor3 = theme.accentLight
    username.TextColor3 = theme.subText
end)

TH.SetActivePage("Home")

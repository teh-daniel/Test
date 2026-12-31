-- TeungHeui unified settings persistence (executor file APIs are optional).
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local TH = genv.TeungHeui
assert(TH and TH.MainGui, "setting.lua requires gui.lua")
if TH.Settings and TH.Settings.Initialized then return TH.Settings end

local HttpService = game:GetService("HttpService")
local FILE_NAME = "TeungHeui_Settings_v6.json"
local CATEGORIES = {"Features", "Combo", "AimGUI", "GUI", "Transparency", "Loveboard"}
local Settings = {
    Initialized = true,
    MasterEnabled = true,
    AutoSave = true,
    Categories = {},
    Registry = {},
    Saved = {},
    Loading = false,
}
for _, name in ipairs(CATEGORIES) do Settings.Categories[name] = true end
TH.Settings = Settings

local function canRead() return type(readfile) == "function" end
local function canWrite() return type(writefile) == "function" end
local function fileExists()
    if type(isfile) == "function" then
        local ok, result = pcall(isfile, FILE_NAME)
        return ok and result == true
    end
    return canRead()
end
local function encode(data) return HttpService:JSONEncode(data) end
local function decode(raw)
    local ok, value = pcall(function() return HttpService:JSONDecode(raw) end)
    if ok and type(value) == "table" then return value end
    return nil
end

function Settings.IsCategoryEnabled(category)
    return Settings.MasterEnabled and Settings.Categories[category] == true
end
function Settings.Register(category, key, getter, setter)
    assert(Settings.Categories[category] ~= nil, "Unknown settings category: " .. tostring(category))
    assert(type(key) == "string" and type(getter) == "function", "Invalid setting registration")
    local id = category .. "." .. key
    Settings.Registry[id] = {category = category, getter = getter, setter = setter}
    if Settings.IsCategoryEnabled(category) and type(setter) == "function" then
        local stored = Settings.Saved[category]
        if type(stored) == "table" and stored[key] ~= nil then
            Settings.Loading = true
            local ok, err = pcall(setter, stored[key])
            Settings.Loading = false
            if not ok then warn("[TeungHeui] Restore " .. id .. " failed: " .. tostring(err)) end
        end
    end
end
function Settings.Set(category, key, value)
    local entry = Settings.Registry[category .. "." .. key]
    if not entry then return false end
    if type(entry.setter) == "function" then
        local ok, err = pcall(entry.setter, value)
        if not ok then warn("[TeungHeui] Set " .. category .. "." .. key .. " failed: " .. tostring(err)); return false end
    end
    return true
end
function Settings.SaveNow()
    if not Settings.MasterEnabled then return false, "Master Save Setting is disabled" end
    if not canWrite() then return false, "Executor writefile API unavailable" end
    local data = {version = 1, master = true, autoSave = Settings.AutoSave, categoryEnabled = {}, categories = {}, savedAt = os.time()}
    for _, category in ipairs(CATEGORIES) do
        data.categoryEnabled[category] = Settings.Categories[category] == true
        if Settings.Categories[category] then
            local values = {}
            -- Registry keys are encoded in their ids to avoid relying on mutable external tables.
            for id, entry in pairs(Settings.Registry) do
                if entry.category == category then
                    local key = id:sub(#category + 2)
                    local ok, value = pcall(entry.getter)
                    if ok and value ~= nil then values[key] = value end
                end
            end
            data.categories[category] = values
        end
    end
    local ok, err = pcall(function() writefile(FILE_NAME, encode(data)) end)
    if not ok then return false, tostring(err) end
    return true
end
function Settings.Load()
    if not Settings.MasterEnabled or not canRead() or not fileExists() then return false end
    local ok, raw = pcall(readfile, FILE_NAME)
    if not ok or type(raw) ~= "string" then return false end
    local data = decode(raw)
    if not data or type(data.categories) ~= "table" then return false end
    Settings.Saved = data.categories
    if type(data.autoSave) == "boolean" then Settings.AutoSave = data.autoSave end
    if type(data.categoryEnabled) == "table" then
        for _, category in ipairs(CATEGORIES) do
            if type(data.categoryEnabled[category]) == "boolean" then
                Settings.Categories[category] = data.categoryEnabled[category]
            end
        end
    end
    for id, entry in pairs(Settings.Registry) do
        local key = id:sub(#entry.category + 2)
        local values = data.categories[entry.category]
        if Settings.IsCategoryEnabled(entry.category) and type(values) == "table" and values[key] ~= nil and type(entry.setter) == "function" then
            Settings.Loading = true
            local restored, err = pcall(entry.setter, values[key])
            Settings.Loading = false
            if not restored then warn("[TeungHeui] Restore " .. id .. " failed: " .. tostring(err)) end
        end
    end
    return true
end
function Settings.Reset()
    Settings.Saved = {}
    Settings.AutoSave = true
    for _, category in ipairs(CATEGORIES) do Settings.Categories[category] = true end
    if type(delfile) == "function" and fileExists() then
        pcall(delfile, FILE_NAME)
    elseif canWrite() then
        local defaults = {version = 1, master = true, autoSave = true, categoryEnabled = {}, categories = {}, savedAt = os.time()}
        for _, category in ipairs(CATEGORIES) do defaults.categoryEnabled[category] = true end
        local ok, err = pcall(function() writefile(FILE_NAME, encode(defaults)) end)
        if not ok then warn("[TeungHeui] Reset settings failed: " .. tostring(err)) end
    end
end
function Settings.MarkChanged()
    if Settings.AutoSave and Settings.MasterEnabled and not Settings.Loading then
        if Settings._savePending then return end
        Settings._savePending = true
        task.delay(1, function()
            Settings._savePending = false
            if Settings.AutoSave and Settings.MasterEnabled then
                local ok, err = Settings.SaveNow()
                if not ok then warn("[TeungHeui] Auto-save failed: " .. tostring(err)) end
            end
        end)
    end
end

-- Load the snapshot before feature modules register. Register() applies matching values later.
Settings.Load()

local page = TH.CreatePage("Settings")
local theme = TH.Themes[TH.currentTheme]
local function label(parent, text, y, height)
    local obj = Instance.new("TextLabel")
    obj.Size = UDim2.new(1, -8, 0, height or 18)
    obj.Position = UDim2.new(0, 4, 0, y)
    obj.BackgroundTransparency = 1
    obj.Text = text
    obj.TextColor3 = theme.accent
    obj.Font = Enum.Font.GothamBold
    obj.TextSize = 10
    obj.TextXAlignment = Enum.TextXAlignment.Left
    obj.LayoutOrder = y == 0 and 1 or math.floor(y / 27) + 1
    obj.Parent = parent
    return obj
end
local function makeToggle(parent, text, value, callback, y)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, -8, 0, 25)
    row.Position = UDim2.new(0, 4, 0, y)
    row.BackgroundColor3 = theme.elementBackground
    row.BackgroundTransparency = 0.2
    row.BorderSizePixel = 0
    row.LayoutOrder = math.floor((y + 6) / 27) + 1
    row.Parent = parent
    TH.addCorner(row, 5)
    TH.addStroke(row, theme.elementStroke, 1, 0.45)
    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, -52, 1, 0)
    txt.Position = UDim2.new(0, 8, 0, 0)
    txt.BackgroundTransparency = 1
    txt.Text = text
    txt.TextColor3 = theme.text
    txt.Font = Enum.Font.Gotham
    txt.TextSize = 9
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 34, 0, 17)
    btn.Position = UDim2.new(1, -42, 0.5, -8)
    btn.Text = value and "ON" or "OFF"
    btn.TextSize = 8
    btn.Font = Enum.Font.GothamBold
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.BackgroundColor3 = value and theme.accent or theme.elementStroke
    btn.BorderSizePixel = 0
    btn.Parent = row
    TH.addCorner(btn, 8)
    local current = value
    btn.MouseButton1Click:Connect(function()
        current = not current
        btn.Text = current and "ON" or "OFF"
        btn.BackgroundColor3 = current and theme.accent or theme.elementStroke
        callback(current)
    end)
    return btn, row
end

label(page, "PERSISTENCE", 0, 18)
local _, masterRow = makeToggle(page, "Master Save Setting", Settings.MasterEnabled, function(v)
    Settings.MasterEnabled = v
    Settings.MarkChanged()
end, 21)
local expand = Instance.new("TextButton")
expand.Size = UDim2.new(0, 22, 0, 18)
expand.Position = UDim2.new(1, -70, 0.5, -9)
expand.Text = "v"
expand.TextSize = 10
expand.Font = Enum.Font.GothamBold
expand.TextColor3 = theme.accent
expand.BackgroundColor3 = theme.elementBackground
expand.BorderSizePixel = 0
expand.Parent = masterRow
TH.addCorner(expand, 5)
local categoryFrame = Instance.new("Frame")
categoryFrame.Size = UDim2.new(1, -8, 0, 0)
categoryFrame.Position = UDim2.new(0, 4, 0, 51)
categoryFrame.BackgroundTransparency = 1
categoryFrame.ClipsDescendants = true
categoryFrame.LayoutOrder = 4
categoryFrame.Parent = page
local categoryLayout = Instance.new("UIListLayout")
categoryLayout.Padding = UDim.new(0, 3)
categoryLayout.Parent = categoryFrame
local expanded = false
local function updateCategoryFrame()
    categoryFrame.Size = UDim2.new(1, -8, 0, expanded and (#CATEGORIES * 28) or 0)
    expand.Text = expanded and "^" or "v"
end
expand.MouseButton1Click:Connect(function() expanded = not expanded; updateCategoryFrame() end)
for index, category in ipairs(CATEGORIES) do
    makeToggle(categoryFrame, category, Settings.Categories[category], function(v)
        Settings.Categories[category] = v
        Settings.MarkChanged()
    end, (index - 1) * 28)
end
local actionsY = 56 + #CATEGORIES * 28
makeToggle(page, "Auto Save", Settings.AutoSave, function(v)
    Settings.AutoSave = v
    Settings.MarkChanged()
end, actionsY)
local function actionButton(text, x, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -7, 0, 26)
    btn.Position = UDim2.new(x, x == 0 and 4 or 3, 0, actionsY + 31)
    btn.BackgroundColor3 = theme.elementBackground
    btn.TextColor3 = theme.accent
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 9
    btn.BorderSizePixel = 0
    btn.LayoutOrder = 10
    btn.Parent = page
    TH.addCorner(btn, 5)
    TH.addStroke(btn, theme.elementStroke, 1, 0.4)
    btn.MouseButton1Click:Connect(callback)
end
local SettingsStatus = label(page, "Ready", actionsY + 60, 16)
SettingsStatus.TextColor3 = theme.subText
Settings.StatusLabel = SettingsStatus
actionButton("Save Now", 0, function()
    local ok, err = Settings.SaveNow()
    SettingsStatus.Text = ok and "Settings saved" or ("Save failed: " .. tostring(err))
    SettingsStatus.TextColor3 = ok and theme.accent or Color3.fromRGB(255, 100, 100)
end)
actionButton("Reset Settings", 0.5, function()
    Settings.Reset()
    SettingsStatus.Text = "Saved settings cleared"
    SettingsStatus.TextColor3 = theme.subText
end)

-- Persist geometry using JSON-safe scalar components.
local mainFrame = TH.MainFrame
if mainFrame then
    Settings.Register("GUI", "position", function()
        local p = mainFrame.Position
        return {xs = p.X.Scale, xo = p.X.Offset, ys = p.Y.Scale, yo = p.Y.Offset}
    end, function(v)
        if type(v) == "table" and mainFrame.Parent then
            mainFrame.Position = UDim2.new(tonumber(v.xs) or 0.5, tonumber(v.xo) or -280, tonumber(v.ys) or 0.5, tonumber(v.yo) or -155)
            if TH.Shadow then TH.Shadow.Position = mainFrame.Position + UDim2.new(0, 4, 0, 6) end
            if TH.Glow then TH.Glow.Position = mainFrame.Position - UDim2.new(0, 6, 0, 6) end
        end
    end)
    Settings.Register("GUI", "size", function()
        local z = mainFrame.Size
        return {xs = z.X.Scale, xo = z.X.Offset, ys = z.Y.Scale, yo = z.Y.Offset}
    end, function(v)
        if type(v) == "table" and mainFrame.Parent then
            mainFrame.Size = UDim2.new(tonumber(v.xs) or 0, tonumber(v.xo) or 560, tonumber(v.ys) or 0, tonumber(v.yo) or 310)
            if TH.Shadow then TH.Shadow.Size = mainFrame.Size end
            if TH.Glow then TH.Glow.Size = mainFrame.Size + UDim2.new(0, 12, 0, 12) end
        end
    end)
    Settings.Register("Transparency", "main", function() return mainFrame.BackgroundTransparency end, function(v)
        if type(v) == "number" then mainFrame.BackgroundTransparency = math.clamp(v, 0, 1) end
    end)
end
TH.CreateMenuButton("Settings", "Settings")
return Settings

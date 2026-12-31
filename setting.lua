-- TeungHeui settings: one Auto Save switch + optional per-category selection.
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
local TH = genv.TeungHeui
assert(TH and TH.MainGui, "setting.lua requires gui.lua")
if TH.Settings and TH.Settings.Initialized then return TH.Settings end

local HttpService = game:GetService("HttpService")
local FILE_NAME = "TeungHeui_Settings_v6.json"
local CATEGORIES = {"Features", "Combo", "AimGUI", "GUI", "Transparency", "Loveboard"}
local Settings = {
    Initialized = true,
    AutoSave = true,
    Categories = {},
    Registry = {},
    Saved = {},
    Loading = false,
    _savePending = false,
}
for _, category in ipairs(CATEGORIES) do Settings.Categories[category] = true end
TH.Settings = Settings

local function canRead() return type(readfile) == "function" end
local function canWrite() return type(writefile) == "function" end
local function exists()
    if type(isfile) == "function" then
        local ok, result = pcall(isfile, FILE_NAME)
        return ok and result == true
    end
    return canRead()
end
local function readSnapshot()
    if not canRead() or not exists() then return nil end
    local ok, raw = pcall(readfile, FILE_NAME)
    if not ok or type(raw) ~= "string" then return nil end
    local decoded, data = pcall(function() return HttpService:JSONDecode(raw) end)
    if decoded and type(data) == "table" then return data end
    warn("[TeungHeui] Saved settings file is invalid JSON; defaults will be used.")
    return nil
end
local function writeData(data)
    if not canWrite() then return false, "Executor writefile() is unavailable" end
    local ok, err = pcall(function() writefile(FILE_NAME, HttpService:JSONEncode(data)) end)
    if not ok then return false, tostring(err) end
    return true
end
local function clearSnapshot()
    if type(delfile) == "function" and exists() then
        local ok, err = pcall(delfile, FILE_NAME)
        if ok then return end
        warn("[TeungHeui] Could not remove saved settings: " .. tostring(err))
    end
    if canWrite() then
        -- Store only a disabled marker, never feature values, so the next run cannot restore stale data.
        local ok, err = writeData({version = 2, autoSave = false, categories = {}, categoryEnabled = {}})
        if not ok then warn("[TeungHeui] Could not disable saved settings: " .. tostring(err)) end
    end
end

function Settings.IsCategoryEnabled(category)
    return Settings.AutoSave and Settings.Categories[category] == true
end
function Settings.Register(category, key, getter, setter)
    assert(Settings.Categories[category] ~= nil, "Unknown settings category: " .. tostring(category))
    assert(type(key) == "string" and type(getter) == "function", "Invalid setting registration")
    local id = category .. "." .. key
    Settings.Registry[id] = {category = category, getter = getter, setter = setter}
    local values = Settings.Saved[category]
    if Settings.IsCategoryEnabled(category) and type(values) == "table" and values[key] ~= nil and type(setter) == "function" then
        Settings.Loading = true
        local ok, err = pcall(setter, values[key])
        Settings.Loading = false
        if not ok then warn("[TeungHeui] Restore " .. id .. " failed: " .. tostring(err)) end
    end
end
function Settings.Set(category, key, value)
    local entry = Settings.Registry[category .. "." .. key]
    if not entry then return false end
    if type(entry.setter) == "function" then
        local ok, err = pcall(entry.setter, value)
        if not ok then warn("[TeungHeui] Set " .. category .. "." .. key .. " failed: " .. tostring(err)); return false end
    end
    Settings.MarkChanged()
    return true
end
local currentFingerprint
function Settings.SaveNow()
    if not Settings.AutoSave then return false, "Auto Save is disabled" end
    local data = {version = 2, autoSave = true, categoryEnabled = {}, categories = {}, savedAt = os.time()}
    for _, category in ipairs(CATEGORIES) do
        local enabled = Settings.Categories[category] == true
        data.categoryEnabled[category] = enabled
        if enabled then
            local values = {}
            for id, entry in pairs(Settings.Registry) do
                if entry.category == category then
                    local key = id:sub(#category + 2)
                    local ok, value = pcall(entry.getter)
                    if ok and value ~= nil then
                        local serializable, encoded = pcall(function() return HttpService:JSONEncode(value) end)
                        if serializable then values[key] = value else warn("[TeungHeui] Skipped unserializable setting " .. id) end
                    elseif not ok then warn("[TeungHeui] Read setting " .. id .. " failed: " .. tostring(value)) end
                end
            end
            data.categories[category] = values
        end
    end
    local ok, err = writeData(data)
    if ok then Settings._lastFingerprint = currentFingerprint() end
    return ok, err
end
function Settings.Load()
    local data = readSnapshot()
    if type(data) ~= "table" or data.autoSave ~= true or type(data.categories) ~= "table" then return false end
    if type(data.categoryEnabled) == "table" then
        for _, category in ipairs(CATEGORIES) do
            if type(data.categoryEnabled[category]) == "boolean" then
                Settings.Categories[category] = data.categoryEnabled[category]
            end
        end
    end
    Settings.AutoSave = true
    Settings.Saved = data.categories
    return true
end
function Settings.SetAutoSave(enabled)
    Settings.AutoSave = enabled == true
    if not Settings.AutoSave then
        for _, category in ipairs(CATEGORIES) do Settings.Categories[category] = false end
        Settings.Saved = {}
        clearSnapshot()
    else
        for _, category in ipairs(CATEGORIES) do Settings.Categories[category] = true end
        Settings.MarkChanged()
    end
end
function Settings.SetCategory(category, enabled)
    if Settings.Categories[category] == nil then return false end
    Settings.Categories[category] = enabled == true
    if Settings.AutoSave then Settings.MarkChanged() end
    return true
end
function Settings.MarkChanged()
    if not Settings.AutoSave or Settings.Loading or Settings._savePending then return end
    Settings._savePending = true
    task.delay(0.65, function()
        Settings._savePending = false
        if Settings.AutoSave then
            local ok, err = Settings.SaveNow()
            if not ok then warn("[TeungHeui] Auto-save failed: " .. tostring(err)) end
        end
    end)
end

-- Poll registered values as a fallback for older controls that do not call MarkChanged().
-- This is throttled and only writes when the serialized values actually differ.
currentFingerprint = function()
    local snapshot = {categoryEnabled = {}, categories = {}}
    for _, category in ipairs(CATEGORIES) do
        local enabled = Settings.Categories[category] == true
        snapshot.categoryEnabled[category] = enabled
        if enabled then
            local values = {}
            for id, entry in pairs(Settings.Registry) do
                if entry.category == category then
                    local key = id:sub(#category + 2)
                    local ok, value = pcall(entry.getter)
                    if ok and value ~= nil then
                        local serializable, encoded = pcall(function() return HttpService:JSONEncode(value) end)
                        if serializable then values[key] = encoded end
                    end
                end
            end
            snapshot.categories[category] = values
        end
    end
    local ok, encoded = pcall(function() return HttpService:JSONEncode(snapshot) end)
    return ok and encoded or nil
end

task.spawn(function()
    task.wait(5)
    Settings._lastFingerprint = currentFingerprint()
    while TH.MainGui and TH.MainGui.Parent do
        task.wait(1.25)
        if Settings.AutoSave and not Settings.Loading then
            local fingerprint = currentFingerprint()
            if fingerprint and Settings._lastFingerprint and fingerprint ~= Settings._lastFingerprint then
                local ok, err = Settings.SaveNow()
                if not ok then warn("[TeungHeui] Change scan save failed: " .. tostring(err)) end
            end
            Settings._lastFingerprint = fingerprint or Settings._lastFingerprint
        end
    end
end)

-- Read the existing snapshot before feature modules register their setters.
Settings.Load()

local page = TH.CreatePage("Settings")
local theme = TH.Themes[TH.currentTheme]
local function createToggle(parent, title, initial, callback, order)
    local row = Instance.new("Frame")
    row.Name = title:gsub("%W", "") .. "Row"
    row.Size = UDim2.new(1, 0, 0, 24)
    row.BackgroundColor3 = theme.elementBackground
    row.BackgroundTransparency = 0.18
    row.BorderSizePixel = 0
    row.LayoutOrder = order or 1
    row.Parent = parent
    TH.addCorner(row, 5)
    TH.addStroke(row, theme.elementStroke, 1, 0.5)
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -54, 1, 0)
    label.Position = UDim2.new(0, 8, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = title
    label.TextColor3 = theme.text
    label.Font = Enum.Font.Gotham
    label.TextSize = 9
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = row
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0, 36, 0, 17)
    button.Position = UDim2.new(1, -43, 0.5, -8)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 8
    button.TextColor3 = Color3.new(1, 1, 1)
    button.BorderSizePixel = 0
    button.Parent = row
    TH.addCorner(button, 8)
    local value = initial == true
    local function refresh()
        button.Text = value and "ON" or "OFF"
        button.BackgroundColor3 = value and theme.accent or theme.elementStroke
    end
    button.MouseButton1Click:Connect(function()
        value = not value
        refresh()
        callback(value)
    end)
    refresh()
    return {Set = function(v) value = v == true; refresh() end, Row = row}
end

local heading = Instance.new("TextLabel")
heading.Size = UDim2.new(1, 0, 0, 17)
heading.BackgroundTransparency = 1
heading.Text = "SETTINGS / AUTO SAVE"
heading.TextColor3 = theme.accent
heading.Font = Enum.Font.GothamBold
heading.TextSize = 10
heading.TextXAlignment = Enum.TextXAlignment.Left
heading.LayoutOrder = 1
heading.Parent = page
local categoryToggles = {}
local masterToggle
masterToggle = createToggle(page, "Tự động lưu cài đặt", Settings.AutoSave, function(value)
    Settings.SetAutoSave(value)
    masterToggle.Set(value)
    for category, toggle in pairs(categoryToggles) do toggle.Set(Settings.Categories[category]) end
end, 2)
local expand = Instance.new("TextButton")
expand.Size = UDim2.new(0, 20, 0, 18)
expand.Position = UDim2.new(1, -27, 0, 18)
expand.Text = "v"
expand.Font = Enum.Font.GothamBold
expand.TextSize = 10
expand.TextColor3 = theme.accent
expand.BackgroundColor3 = theme.elementBackground
expand.BorderSizePixel = 0
expand.LayoutOrder = 3
expand.Parent = page
TH.addCorner(expand, 4)
local categoryPanel = Instance.new("Frame")
categoryPanel.Size = UDim2.new(1, 0, 0, 0)
categoryPanel.BackgroundTransparency = 1
categoryPanel.ClipsDescendants = true
categoryPanel.LayoutOrder = 4
categoryPanel.Parent = page
local categoryLayout = Instance.new("UIListLayout")
categoryLayout.Padding = UDim.new(0, 3)
categoryLayout.SortOrder = Enum.SortOrder.LayoutOrder
categoryLayout.Parent = categoryPanel
for index, category in ipairs(CATEGORIES) do
    categoryToggles[category] = createToggle(categoryPanel, category, Settings.Categories[category], function(value)
        if not Settings.AutoSave then categoryToggles[category].Set(false); return end
        Settings.SetCategory(category, value)
    end, index)
end
local expanded = false
local function updateExpanded()
    expanded = not expanded
    categoryPanel.Size = UDim2.new(1, 0, 0, expanded and (#CATEGORIES * 27) or 0)
    expand.Text = expanded and "^" or "v"
end
expand.MouseButton1Click:Connect(updateExpanded)

-- Keep the arrow beside the single master toggle without adding extra actions/buttons.
expand.Parent = masterToggle.Row
expand.Position = UDim2.new(1, -67, 0.5, -9)
masterToggle.Row:FindFirstChildWhichIsA("TextLabel").Size = UDim2.new(1, -80, 1, 0)

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 16)
status.BackgroundTransparency = 1
status.Text = canWrite() and "Tự lưu khi có thay đổi" or "Executor không hỗ trợ writefile()"
status.TextColor3 = theme.subText
status.Font = Enum.Font.Gotham
status.TextSize = 8
status.TextXAlignment = Enum.TextXAlignment.Left
status.LayoutOrder = 5
status.Parent = page
Settings.StatusLabel = status

local mainFrame = TH.MainFrame
if mainFrame then
    Settings.Register("GUI", "position", function()
        local p = mainFrame.Position
        return {xs=p.X.Scale, xo=p.X.Offset, ys=p.Y.Scale, yo=p.Y.Offset}
    end, function(v)
        if type(v) == "table" and mainFrame.Parent then
            mainFrame.Position = UDim2.new(tonumber(v.xs) or 0.5, tonumber(v.xo) or -280, tonumber(v.ys) or 0.5, tonumber(v.yo) or -155)
            if TH.Shadow then TH.Shadow.Position = mainFrame.Position + UDim2.new(0, 4, 0, 6) end
            if TH.Glow then TH.Glow.Position = mainFrame.Position - UDim2.new(0, 6, 0, 6) end
        end
    end)
    Settings.Register("GUI", "size", function()
        local z = mainFrame.Size
        return {xs=z.X.Scale, xo=z.X.Offset, ys=z.Y.Scale, yo=z.Y.Offset}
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

-- by1437
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui          = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

pcall(function()
    if getgenv and getgenv().__InvisDesyncUnload then
        getgenv().__InvisDesyncUnload()
    end
end)

local Config = {
    Enabled        = false,
    Key            = Enum.KeyCode.RightControl, -- Enum.KeyCode.Unknown可关闭键位
    SemiTransparent = true,  
    ShowButton     = true,   
}

local Alive = true
local Connections = {}

local Theme = {
    Element = Color3.fromRGB(20, 25, 34),
    Accent  = Color3.fromRGB(0, 214, 143),
    Text    = Color3.fromRGB(236, 244, 248),
    Stroke  = Color3.fromRGB(38, 48, 62),
}

local function Connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(Connections, c)
    return c
end

local function Corner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = parent
    return c
end

local function Stroke(parent, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thickness or 1
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function New(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do
        o[k] = v
    end
    o.Parent = parent
    return o
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "InvisDesyncUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 999

local uiParentOk = pcall(function()
    if gethui then
        ScreenGui.Parent = gethui()
    else
        ScreenGui.Parent = CoreGui
    end
end)
if not uiParentOk or not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local function GetChar()
    local c = LocalPlayer.Character
    if not c then return nil end
    local hum = c:FindFirstChildOfClass("Humanoid")
    local hrp = c:FindFirstChild("HumanoidRootPart")
    if hum and hrp and hum.Health > 0 then
        return c, hum, hrp
    end
    return nil
end

local function BindMatch(input, key)
    if key == nil or key == Enum.KeyCode.Unknown then return false end
    if key.EnumType == Enum.KeyCode then
        return input.KeyCode == key
    end
    return input.UserInputType == key
end

local InvisRestoreVisual
local SetInvis

do
    local parts, applied, lastChar, busy = {}, false, nil, false

    InvisRestoreVisual = function()
        for part, tr in pairs(parts) do
            if part.Parent then
                part.Transparency = tr
            end
        end
        parts, applied = {}, false
    end

    local function applyVisual(c)
        for _, d in ipairs(c:GetDescendants()) do
            if d:IsA("BasePart") and d.Transparency < 0.5 and parts[d] == nil then
                parts[d] = d.Transparency
                d.Transparency = 0.5
            end
        end
        applied = true
    end

    SetInvis = function(v)
        Config.Enabled = v and true or false
        if not Config.Enabled then
            pcall(InvisRestoreVisual)
        end
    end

    Connect(RunService.Heartbeat, function()
        if not Alive then return end

        local c, hum, hrp = GetChar()
        if c ~= lastChar then
            pcall(InvisRestoreVisual)
            parts, applied, lastChar = {}, false, c
        end

        if c and Config.Enabled and Config.SemiTransparent then
            if not applied then
                applyVisual(c)
            end
        elseif applied then
            InvisRestoreVisual()
        end

        if not (c and Config.Enabled) or busy then return end
        busy = true

        local ok = pcall(function()
            local originalCFrame = hrp.CFrame
            local originalOffset = hum.CameraOffset

            local newCFrame = originalCFrame * CFrame.new(0, -200000, 0)
            local camOffset = newCFrame:ToObjectSpace(CFrame.new(originalCFrame.Position)).Position

            hrp.CFrame = newCFrame
            hum.CameraOffset = camOffset

            RunService.RenderStepped:Wait()

            if hrp.Parent then
                hrp.CFrame = originalCFrame
                hum.CameraOffset = originalOffset
            end
        end)

        busy = false
        if not ok then
            SetInvis(false)
        end
    end)

    Connect(LocalPlayer.CharacterAdded, function()
        if Config.Enabled then
            SetInvis(false)
        end
    end)

    -- 可拖动屏幕按钮
    local btn = New("TextButton", {
        Name = "InvisButton",
        Size = UDim2.fromOffset(130, 40),
        Position = UDim2.new(0.5, -65, 0.1, 0),
        BackgroundColor3 = Theme.Element,
        AutoButtonColor = false,
        Font = Enum.Font.GothamBold,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 13,
        ZIndex = 15,
    }, ScreenGui)
    Corner(btn, 8)
    Stroke(btn, Theme.Accent, 1.5, 0.2)

    local dragging, moved, dragStart, startPos = false, false, nil, nil

    Connect(btn.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then
            dragging, moved = true, false
            dragStart, startPos = input.Position, btn.Position
        end
    end)

    Connect(UserInputService.InputChanged, function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            local d = input.Position - dragStart
            if d.Magnitude > 4 then
                moved = true
            end
            if moved then
                btn.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y
                )
            end
        end
    end)

    Connect(UserInputService.InputEnded, function(input)
        if dragging and (
            input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        ) then
            dragging = false
            if not moved then
                SetInvis(not Config.Enabled)
            end
        end
    end)

    local lastState
    Connect(RunService.RenderStepped, function()
        btn.Visible = Config.ShowButton and Alive
        local on = Config.Enabled
        if on ~= lastState then
            lastState = on
            btn.Text = "Invisible: " .. (on and "ON" or "OFF")
        end
        btn.BackgroundColor3 = on and Theme.Accent or Theme.Element
    end)
end

Connect(UserInputService.InputBegan, function(input)
    if not Alive then return end
    if UserInputService:GetFocusedTextBox() then return end
    if BindMatch(input, Config.Key) then
        SetInvis(not Config.Enabled)
    end
end)

local function Unload()
    Alive = false
    SetInvis(false)

    for _, c in ipairs(Connections) do
        pcall(function()
            c:Disconnect()
        end)
    end

    pcall(function()
        ScreenGui:Destroy()
    end)

    if getgenv then
        getgenv().__InvisDesyncUnload = nil
    end
end

if getgenv then
    getgenv().__InvisDesyncUnload = Unload
end

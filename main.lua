-- KAT Silent Aim (clean rewrite, no camera interference)
if not game:IsLoaded() then game.Loaded:Wait(); end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera

-- Defaults (all OFF)
getgenv().kat_sa_enabled = false
getgenv().kat_sa_part = "HumanoidRootPart"
getgenv().kat_sa_fov = 300
getgenv().kat_sa_fov_toggle = false

local parts = {"Head", "Torso", "UpperTorso", "HumanoidRootPart"}
local function nextPart()
    local cur = getgenv().kat_sa_part
    local idx = 1
    for i, v in ipairs(parts) do if v == cur then idx = i break end end
    idx = idx % #parts + 1
    getgenv().kat_sa_part = parts[idx]
end

local function getPart(char)
    local p = char:FindFirstChild(getgenv().kat_sa_part)
    if p and p:IsA("BasePart") then return p end
    for _, name in ipairs({"UpperTorso", "Torso", "HumanoidRootPart"}) do
        local x = char:FindFirstChild(name)
        if x and x:IsA("BasePart") then return x end
    end
    return char.PrimaryPart
end

-- Target cache
local cachedTarget = nil
local lastCheck = 0
local function getTarget()
    local now = os.clock()
    if now - lastCheck < 0.1 then return cachedTarget end
    lastCheck = now
    local mouse = UserInputService:GetMouseLocation()
    local best, bestDist = nil, getgenv().kat_sa_fov
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= plr and player.Character then
            local hum = player.Character:FindFirstChildOfClass("Humanoid")
            local part = getPart(player.Character)
            if hum and hum.Health > 0 and part then
                local pos, onScreen = cam:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                    if dist < bestDist then
                        best = part
                        bestDist = dist
                    end
                end
            end
        end
    end
    cachedTarget = best
    return best
end

-- Drawing (FOV + optional tracer)
local hasDrawing = pcall(function() local x = Drawing.new("Circle"); x:Remove() end)
local fovCircle, tracer
if hasDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1.5
    fovCircle.Color = Color3.fromRGB(0, 255, 0)
    fovCircle.Filled = false
    fovCircle.Visible = false

    tracer = Drawing.new("Line")
    tracer.Thickness = 1.5
    tracer.Color = Color3.fromRGB(255, 255, 0)
    tracer.Transparency = 0.6
    tracer.Visible = false
end

-- Lightweight render loop (throttled)
local renderAcc = 0
RunService.RenderStepped:Connect(function(dt)
    renderAcc = renderAcc + dt
    if renderAcc < 0.03 then return end -- ~30fps max for drawing
    renderAcc = 0

    local mouse = UserInputService:GetMouseLocation()
    if fovCircle then
        fovCircle.Visible = getgenv().kat_sa_fov_toggle
        fovCircle.Position = mouse
        fovCircle.Radius = getgenv().kat_sa_fov
    end
    if tracer then
        local t = getgenv().kat_sa_enabled and getTarget() or nil
        if t then
            local pos, onScreen = cam:WorldToViewportPoint(t.Position)
            if onScreen then
                tracer.From = mouse
                tracer.To = Vector2.new(pos.X, pos.Y)
                tracer.Visible = true
            else
                tracer.Visible = false
            end
        else
            tracer.Visible = false
        end
    end
end)

-- Lightweight GUI (no CanvasGroup, no per-frame redraws)
local gui = Instance.new("ScreenGui")
gui.Name = "KAT_SA_GUI"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or CoreGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 220, 0, 210)
frame.Position = UDim2.new(0, 20, 0.5, -105)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "KAT Silent Aim"
title.TextColor3 = Color3.new(1,1,1)
title.TextScaled = true
title.Parent = frame

local function makeBtn(y, text, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.9, 0, 0, 36)
    b.Position = UDim2.new(0.05, 0, 0, y)
    b.BackgroundColor3 = color or Color3.fromRGB(50,50,50)
    b.Text = text
    b.TextColor3 = Color3.new(1,1,1)
    b.TextScaled = true
    b.Parent = frame
    return b
end

local aimBtn = makeBtn(35, "Silent Aim: OFF", Color3.fromRGB(180,50,50))
aimBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_enabled = not getgenv().kat_sa_enabled
    aimBtn.Text = "Silent Aim: " .. (getgenv().kat_sa_enabled and "ON" or "OFF")
    aimBtn.BackgroundColor3 = getgenv().kat_sa_enabled and Color3.fromRGB(50,180,50) or Color3.fromRGB(180,50,50)
end)

local partBtn = makeBtn(75, "Part: HumanoidRootPart")
partBtn.MouseButton1Click:Connect(function()
    nextPart()
    partBtn.Text = "Part: " .. getgenv().kat_sa_part
end)

local fovBtn = makeBtn(115, "FOV: OFF", Color3.fromRGB(180,50,50))
fovBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_fov_toggle = not getgenv().kat_sa_fov_toggle
    fovBtn.Text = "FOV: " .. (getgenv().kat_sa_fov_toggle and "ON" or "OFF")
    fovBtn.BackgroundColor3 = getgenv().kat_sa_fov_toggle and Color3.fromRGB(50,180,50) or Color3.fromRGB(180,50,50)
end)

local sizeBox = Instance.new("TextBox")
sizeBox.Size = UDim2.new(0.9, 0, 0, 36)
sizeBox.Position = UDim2.new(0.05, 0, 0, 155)
sizeBox.BackgroundColor3 = Color3.fromRGB(50,50,50)
sizeBox.Text = "FOV: " .. tostring(getgenv().kat_sa_fov)
sizeBox.TextColor3 = Color3.new(1,1,1)
sizeBox.TextScaled = true
sizeBox.Parent = frame
sizeBox.FocusLost:Connect(function()
    local n = tonumber(sizeBox.Text:match("%d+"))
    if n and n >= 20 then
        getgenv().kat_sa_fov = n
        sizeBox.Text = "FOV: " .. n
    else
        sizeBox.Text = "FOV: " .. tostring(getgenv().kat_sa_fov)
    end
end)

-- KAT weapon hook: damage remote / raycast only when swinging/attacking.
-- We hook workspace:Raycast only if invoked from a Tool/weapon context and NEVER from camera.
if hookmetamethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        if not getgenv().kat_sa_enabled then return oldNamecall(self, ...) end
        local method = getnamecallmethod()
        if method == "Raycast" and self == workspace then
            local args = {...}
            local origin, dir = args[1], args[2]
            -- Only redirect if holding a tool and origin is near character, NOT camera
            local char = plr.Character
            local tool = char and char:FindFirstChildOfClass("Tool")
            if tool and typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
                local head = char:FindFirstChild("Head")
                local isNearChar = head and (origin - head.Position).Magnitude < 6
                local camCF = cam.CFrame
                local isCamRay = (origin - camCF.Position).Magnitude < 2 and dir.Unit:Dot(camCF.LookVector) > 0.95
                if isNearChar and not isCamRay then
                    local t = getTarget()
                    if t then
                        args[2] = (t.Position - origin).Unit * dir.Magnitude
                        return oldNamecall(self, unpack(args))
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end))
end

print("KAT Silent Aim loaded (clean version)")

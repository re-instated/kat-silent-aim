-- KAT Silent Aim - fixed clicking/trigger, safe cf.RayCast + ctea hooks
if not game:IsLoaded() then game.Loaded:Wait(); end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera

getgenv().kat_sa_enabled = getgenv().kat_sa_enabled or false
getgenv().kat_sa_part = getgenv().kat_sa_part or "HumanoidRootPart"
getgenv().kat_sa_fov = getgenv().kat_sa_fov or 300
getgenv().kat_sa_fov_toggle = getgenv().kat_sa_fov_toggle or false
getgenv().kat_sa_wallcheck = (getgenv().kat_sa_wallcheck == nil) and true or getgenv().kat_sa_wallcheck

local parts = {"Head", "Torso", "UpperTorso", "HumanoidRootPart"}
local function nextPart()
    local cur = getgenv().kat_sa_part
    local idx = 1
    for i, v in ipairs(parts) do
        if v == cur then idx = i; break end
    end
    idx = idx % #parts + 1
    getgenv().kat_sa_part = parts[idx]
end

local function getPart(char)
    if not char then return nil end
    local wanted = getgenv().kat_sa_part
    local p = char:FindFirstChild(wanted)
    if p and p:IsA("BasePart") then return p end
    if wanted == "Head" then
        return char:FindFirstChild("Head") or char.PrimaryPart
    elseif wanted == "Torso" then
        return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("HumanoidRootPart")
    elseif wanted == "UpperTorso" then
        return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
    else
        return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char.PrimaryPart
    end
end

local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.IgnoreWater = true

local function isWallBlocked(targetPart, targetChar)
    if not getgenv().kat_sa_wallcheck then return false end
    local char = plr.Character
    if not char or not targetPart then return false end
    local originPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
    if not originPart then return false end
    wallParams.FilterDescendantsInstances = {char, targetChar, workspace:FindFirstChild("WorldIgnore")}
    local dir = targetPart.Position - originPart.Position
    if dir.Magnitude < 1 then return false end
    local result = workspace:Raycast(originPart.Position, dir, wallParams)
    if result and not result.Instance:IsDescendantOf(targetChar) then
        return true
    end
    return false
end

local cachedTarget = nil
local lastCheck = 0

local function getTarget(forceRefresh)
    local now = os.clock()
    if not forceRefresh and (now - lastCheck < 0.08) then
        return cachedTarget
    end
    lastCheck = now

    local mouse = UserInputService:GetMouseLocation()
    local best, bestDist = nil, getgenv().kat_sa_fov

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= plr and player.Character then
            local char = player.Character
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 and not char:FindFirstChildOfClass("ForceField") then
                local part = getPart(char)
                if part then
                    local pos, onScreen = cam:WorldToViewportPoint(part.Position)
                    if onScreen then
                        local dist = (Vector2.new(pos.X, pos.Y) - mouse).Magnitude
                        if dist < bestDist then
                            if not isWallBlocked(part, char) then
                                best = part
                                bestDist = dist
                            end
                        end
                    end
                end
            end
        end
    end

    cachedTarget = best
    return best
end

-- Drawing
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

local renderAcc = 0
RunService.RenderStepped:Connect(function(dt)
    renderAcc = renderAcc + dt
    if renderAcc < 0.03 then return end
    renderAcc = 0

    local mouse = UserInputService:GetMouseLocation()
    if fovCircle then
        fovCircle.Visible = getgenv().kat_sa_fov_toggle
        fovCircle.Position = mouse
        fovCircle.Radius = getgenv().kat_sa_fov
    end

    if tracer then
        local t = nil
        if getgenv().kat_sa_enabled or getgenv().kat_sa_fov_toggle then
            t = getTarget()
        end
        if t then
            local pos, onScreen = cam:WorldToViewportPoint(t.Position)
            if onScreen then
                tracer.From = mouse
                tracer.To = Vector2.new(pos.X, pos.Y)
                tracer.Visible = getgenv().kat_sa_fov_toggle
            else
                tracer.Visible = false
            end
        else
            tracer.Visible = false
        end
    end
end)

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "KAT_SA_GUI"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or CoreGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 230, 0, 250)
frame.Position = UDim2.new(0, 20, 0.5, -125)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "KAT Silent Aim"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Parent = frame

local function makeBtn(y, text, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.9, 0, 0, 36)
    b.Position = UDim2.new(0.05, 0, 0, y)
    b.BackgroundColor3 = color or Color3.fromRGB(50, 50, 50)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextScaled = true
    b.Parent = frame
    return b
end

local aimBtn = makeBtn(30, "Silent Aim: OFF", Color3.fromRGB(180, 50, 50))
aimBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_enabled = not getgenv().kat_sa_enabled
    aimBtn.Text = "Silent Aim: " .. (getgenv().kat_sa_enabled and "ON" or "OFF")
    aimBtn.BackgroundColor3 = getgenv().kat_sa_enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
end)

local partBtn = makeBtn(70, "Part: " .. getgenv().kat_sa_part)
partBtn.MouseButton1Click:Connect(function()
    nextPart()
    partBtn.Text = "Part: " .. getgenv().kat_sa_part
    cachedTarget = nil
    lastCheck = 0
end)

local fovBtn = makeBtn(110, "FOV: OFF", Color3.fromRGB(180, 50, 50))
fovBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_fov_toggle = not getgenv().kat_sa_fov_toggle
    fovBtn.Text = "FOV: " .. (getgenv().kat_sa_fov_toggle and "ON" or "OFF")
    fovBtn.BackgroundColor3 = getgenv().kat_sa_fov_toggle and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
end)

local wallBtn = makeBtn(150, "Wall Check: " .. (getgenv().kat_sa_wallcheck and "ON" or "OFF"),
    getgenv().kat_sa_wallcheck and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50))
wallBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_wallcheck = not getgenv().kat_sa_wallcheck
    wallBtn.Text = "Wall Check: " .. (getgenv().kat_sa_wallcheck and "ON" or "OFF")
    wallBtn.BackgroundColor3 = getgenv().kat_sa_wallcheck and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
    cachedTarget = nil
    lastCheck = 0
end)

local sizeBox = Instance.new("TextBox")
sizeBox.Size = UDim2.new(0.9, 0, 0, 36)
sizeBox.Position = UDim2.new(0.05, 0, 0, 190)
sizeBox.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
sizeBox.Text = "FOV: " .. tostring(getgenv().kat_sa_fov)
sizeBox.TextColor3 = Color3.new(1, 1, 1)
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

-- ============================================
-- SAFE HOOKS: NO __namecall AT ALL
-- ============================================
local hookedRayCast = false

local ok, guiObj = pcall(function() return plr.PlayerGui.GameUI end)
if ok and guiObj then
    local cm = guiObj:FindFirstChild("ClientMaster")
    if cm then
        local cfScript = cm:FindFirstChild("CommonFunctions")
        if cfScript then
            local s, cf = pcall(require, cfScript)
            if s and type(cf) == "table" then
                -- List keys once so we know what's actually in CommonFunctions
                print("[KAT_SA] CommonFunctions keys:")
                for k, v in pairs(cf) do
                    print("  ", k, typeof(v))
                end

                if type(cf.RayCast) == "function" then
                    local oldRayCast = cf.RayCast
                    local printed = false
                    cf.RayCast = function(...)
                        if not printed then
                            printed = true
                            local args = {...}
                            print("=== cf.RayCast called === nargs:", #args)
                            for i, v in ipairs(args) do
                                print("  arg", i, typeof(v), tostring(v))
                            end
                            local ok2, res = pcall(oldRayCast, ...)
                            print("  returned:", ok2, typeof(res), tostring(res))
                            return res
                        end

                        if getgenv().kat_sa_enabled then
                            local char = plr.Character
                            if char and char:FindFirstChildOfClass("Tool") then
                                local t = getTarget(false)
                                if t then
                                    -- if first arg is a Ray
                                   local firstArg = ...
                                   if typeof(firstArg) == "Ray" then
                                   local ray = firstArg
                                   return oldRayCast(Ray.new(ray.Origin, t.Position - ray.Origin), select(2, ...))
                                    end
                                    -- otherwise assume (origin, direction, ...)
                                    local origin, direction = ...
                                    if typeof(origin) == "Vector3" and typeof(direction) == "Vector3" then
                                        return oldRayCast(origin, (t.Position - origin).Unit * direction.Magnitude, select(3, ...))
                                    end
                                end
                            end
                        end

                        return oldRayCast(...)
                    end
                    hookedRayCast = true
                else
                    print("[KAT_SA] cf.RayCast is nil — not hookable, need diagnostic")
                end
            else
                print("[KAT_SA] require CommonFunctions failed:", cf)
            end
        else
            print("[KAT_SA] CommonFunctions script not found in ClientMaster")
        end
    end
end

-- Do NOT touch ctea.OnInvoke (caused the read error and broke script execution)

print("KAT Silent Aim loaded - hookedRayCast:", hookedRayCast, "Wall Check:", getgenv().kat_sa_wallcheck)

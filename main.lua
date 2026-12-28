if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local VIM = game:GetService("VirtualInputManager")
local GuiService = game:GetService("GuiService")

local plr = Players.LocalPlayer
local cam = workspace.CurrentCamera

getgenv().kat_sa_enabled = getgenv().kat_sa_enabled or false
getgenv().kat_sa_part = getgenv().kat_sa_part or "HumanoidRootPart"
getgenv().kat_sa_fov = getgenv().kat_sa_fov or 300
getgenv().kat_sa_fov_toggle = getgenv().kat_sa_fov_toggle or false
getgenv().kat_sa_wallcheck = (getgenv().kat_sa_wallcheck == nil) and true or getgenv().kat_sa_wallcheck
getgenv().kat_sa_trigger = getgenv().kat_sa_trigger or false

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

local function isWallBlocked(targetPart, targetChar, origin)
    if not getgenv().kat_sa_wallcheck then return false end
    local char = plr.Character
    if not char or not targetPart or not targetChar then return false end
    local originPos = origin
    if typeof(originPos) ~= "Vector3" then
        local h = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
        originPos = h and h.Position or cam.CFrame.Position
    end
    wallParams.FilterDescendantsInstances = {
        char,
        targetChar,
        cam,
        workspace:FindFirstChild("WorldIgnore"),
        workspace:FindFirstChild("AppAgeSignalsService")
    }
    local dir = targetPart.Position - originPos
    if dir.Magnitude < 1 then return false end
    local res = workspace:Raycast(originPos, dir, wallParams)
    if res and not res.Instance:IsDescendantOf(targetChar) then
        local fallback = targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso")
        if fallback and fallback ~= targetPart then
            local dir2 = fallback.Position - originPos
            local res2 = workspace:Raycast(originPos, dir2, wallParams)
            if res2 and not res2.Instance:IsDescendantOf(targetChar) then return true end
            return false
        end
        return true
    end
    return false
end

local cachedTarget = nil
local lastCheck = 0

local function getTarget(forceRefresh, origin)
    local now = os.clock()
    if not forceRefresh and (now - lastCheck < 0.02) then return cachedTarget end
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
                            if not isWallBlocked(part, char, origin) then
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

local hasDrawing = pcall(function() local x = Drawing.new("Circle"); x:Remove() end)
local fovCircle, tracerLine
if hasDrawing then
    fovCircle = Drawing.new("Circle")
    fovCircle.Thickness = 1.5
    fovCircle.Color = Color3.fromRGB(0, 255, 0)
    fovCircle.Filled = false
    fovCircle.Transparency = 1
    fovCircle.NumSides = 256
    fovCircle.Visible = false

    tracerLine = Drawing.new("Line")
    tracerLine.Thickness = 2
    tracerLine.Color = Color3.fromRGB(255, 255, 0)
    tracerLine.Transparency = 0.5
    tracerLine.Visible = false
end

-- ui
local gui = Instance.new("ScreenGui")
gui.Name = "KAT_SA_GUI"
gui.ResetOnSpawn = false
gui.Parent = (gethui and gethui()) or CoreGui

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 230, 0, 286)
frame.Position = UDim2.new(0, 20, 0.5, -143)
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

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, 0, 0, 22)
status.Position = UDim2.new(0, 0, 0, 26)
status.BackgroundTransparency = 1
status.Text = "Target: none"
status.TextColor3 = Color3.fromRGB(200, 200, 200)
status.TextScaled = true
status.Parent = frame

local function makeBtn(y, text, color)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0.9, 0, 0, 34)
    b.Position = UDim2.new(0.05, 0, 0, y)
    b.BackgroundColor3 = color or Color3.fromRGB(50, 50, 50)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.TextScaled = true
    b.Parent = frame
    return b
end

local aimBtn = makeBtn(52, "Silent Aim: OFF", Color3.fromRGB(180, 50, 50))
aimBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_enabled = not getgenv().kat_sa_enabled
    aimBtn.Text = "Silent Aim: " .. (getgenv().kat_sa_enabled and "ON" or "OFF")
    aimBtn.BackgroundColor3 = getgenv().kat_sa_enabled and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
end)

local partBtn = makeBtn(88, "Part: " .. getgenv().kat_sa_part)
partBtn.MouseButton1Click:Connect(function()
    nextPart()
    partBtn.Text = "Part: " .. getgenv().kat_sa_part
    cachedTarget = nil
    lastCheck = 0
end)

local fovBtn = makeBtn(124, "FOV: OFF", Color3.fromRGB(180, 50, 50))
fovBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_fov_toggle = not getgenv().kat_sa_fov_toggle
    fovBtn.Text = "FOV: " .. (getgenv().kat_sa_fov_toggle and "ON" or "OFF")
    fovBtn.BackgroundColor3 = getgenv().kat_sa_fov_toggle and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
end)

local wallBtn = makeBtn(160, "Wall Check: " .. (getgenv().kat_sa_wallcheck and "ON" or "OFF"),
    getgenv().kat_sa_wallcheck and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50))
wallBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_wallcheck = not getgenv().kat_sa_wallcheck
    wallBtn.Text = "Wall Check: " .. (getgenv().kat_sa_wallcheck and "ON" or "OFF")
    wallBtn.BackgroundColor3 = getgenv().kat_sa_wallcheck and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
    cachedTarget = nil
    lastCheck = 0
end)

local trigBtn = makeBtn(196, "Triggerbot: OFF", Color3.fromRGB(180, 50, 50))
trigBtn.MouseButton1Click:Connect(function()
    getgenv().kat_sa_trigger = not getgenv().kat_sa_trigger
    trigBtn.Text = "Triggerbot: " .. (getgenv().kat_sa_trigger and "ON" or "OFF")
    trigBtn.BackgroundColor3 = getgenv().kat_sa_trigger and Color3.fromRGB(50, 180, 50) or Color3.fromRGB(180, 50, 50)
end)

local sizeBox = Instance.new("TextBox")
sizeBox.Size = UDim2.new(0.9, 0, 0, 34)
sizeBox.Position = UDim2.new(0.05, 0, 0, 232)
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

local verLabel = Instance.new("TextLabel")
verLabel.Size = UDim2.new(1, 0, 0, 14)
verLabel.Position = UDim2.new(0, 0, 0, 268)
verLabel.BackgroundTransparency = 1
verLabel.Text = "v2"
verLabel.TextColor3 = Color3.fromRGB(130, 130, 130)
verLabel.TextScaled = false
verLabel.TextSize = 12
verLabel.Parent = frame

local function getActiveWeaponName()
    local aas = workspace:FindFirstChild("AppAgeSignalsService")
    if not aas then return "Gun" end
    for _, child in ipairs(aas:GetChildren()) do
        if child:FindFirstChild("ClientEvent") then
            return child.Name
        end
    end
    return "Gun"
end

-- check if mouse is over interactive GUI (buttons/textboxes)
local function isMouseOverGui()
    if UserInputService:GetFocusedTextBox() then
        return true
    end
    local mouse = UserInputService:GetMouseLocation()
    -- check own frame
    local absPos = frame.AbsolutePosition
    local absSize = frame.AbsoluteSize
    if mouse.X >= absPos.X and mouse.X <= absPos.X + absSize.X and mouse.Y >= absPos.Y and mouse.Y <= absPos.Y + absSize.Y then
        return true
    end
    -- check any GuiButton/TextBox under mouse
    local ok, objs = pcall(function()
        return GuiService:GetGuiObjectsAtPosition(mouse.X, mouse.Y)
    end)
    if ok and objs then
        for _, obj in ipairs(objs) do
            if obj:IsA("GuiButton") or obj:IsA("TextBox") then
                return true
            end
        end
    end
    return false
end

-- triggerbot loop
local fireAcc = 0
RunService.RenderStepped:Connect(function(dt)
    fireAcc = fireAcc + dt
    if fireAcc < 0.08 then return end
    fireAcc = 0

    local t = getTarget(true)
    if t then
        status.Text = "Target: " .. (t.Parent and t.Parent.Name or "?") .. " (" .. t.Name .. ")"
    else
        status.Text = "Target: none"
    end

    if getgenv().kat_sa_trigger and t then
        if isMouseOverGui() then
            status.Text = status.Text .. " | GUI"
            return
        end

        local char = plr.Character
        if char and char:FindFirstChildOfClass("Humanoid") and char.Humanoid.Health > 0 then
            local mouse = UserInputService:GetMouseLocation()
            local mx, my = math.floor(mouse.X), math.floor(mouse.Y)
            local weapon = getActiveWeaponName()
            local holdTime = (weapon:lower():find("knife") and 0.12) or 0.06

            pcall(function()
                VIM:SendMouseButtonEvent(mx, my, 0, true, game, 1)
                task.wait(holdTime)
                VIM:SendMouseButtonEvent(mx, my, 0, false, game, 1)
            end)

            local tool = char:FindFirstChildOfClass("Tool")
            if tool then pcall(function() tool:Activate() end) end

            status.Text = status.Text .. " | FIRED (" .. weapon .. ")"
        end
    end
end)

local renderAcc = 0
RunService.RenderStepped:Connect(function(dt)
    renderAcc = renderAcc + dt
    if renderAcc < 0.02 then return end
    renderAcc = 0

    local mouse = UserInputService:GetMouseLocation()
    if fovCircle then
        fovCircle.Visible = getgenv().kat_sa_fov_toggle
        fovCircle.Position = mouse
        fovCircle.Radius = getgenv().kat_sa_fov
    end

    if tracerLine then
        local t = getTarget(true)
        if t then
            local pos, onScreen = cam:WorldToViewportPoint(t.Position)
            if onScreen then
                tracerLine.From = mouse
                tracerLine.To = Vector2.new(pos.X, pos.Y)
                tracerLine.Visible = true
                tracerLine.Color = (t.Name == getgenv().kat_sa_part) and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 255, 0)
                if fovCircle then fovCircle.Color = Color3.fromRGB(0, 255, 0) end
            else
                tracerLine.Visible = false
                if fovCircle then fovCircle.Color = Color3.fromRGB(255, 0, 0) end
            end
        else
            tracerLine.Visible = false
            if fovCircle then fovCircle.Color = Color3.fromRGB(255, 0, 0) end
        end
    end
end)

local hookedRayCast = false
local ok, guiObj = pcall(function() return plr.PlayerGui.GameUI end)
if ok and guiObj then
    local cm = guiObj:FindFirstChild("ClientMaster")
    if cm then
        local cfScript = cm:FindFirstChild("CommonFunctions")
        if cfScript then
            local s, cf = pcall(require, cfScript)
            if s and type(cf) == "table" then
                if type(cf.RayCast) == "function" then
                    local oldRayCast = cf.RayCast
                    cf.RayCast = function(origin, targetPos, maxDist, params)
                        if getgenv().kat_sa_enabled then
                            local char = plr.Character
                            local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
                            if head and typeof(origin) == "Vector3" and typeof(targetPos) == "Vector3" then
                                local nearSelf = (origin - head.Position).Magnitude < 10
                                local dir = targetPos - origin
                                local camCF = cam.CFrame
                                local isCamRay = (origin - camCF.Position).Magnitude < 2 and dir.Magnitude > 0 and dir.Unit:Dot(camCF.LookVector) > 0.95

                                if nearSelf and not isCamRay then
                                    local t = getTarget(true, origin)
                                    if t then
                                        local aimPos = t.Position
                                        if getgenv().kat_sa_part == "HumanoidRootPart" or getgenv().kat_sa_part == "Torso" then
                                            aimPos = aimPos - Vector3.new(0, 0.4, 0)
                                        end
                                        return oldRayCast(origin, aimPos, maxDist, params)
                                    end
                                end
                            end
                        end
                        return oldRayCast(origin, targetPos, maxDist, params)
                    end
                    hookedRayCast = true
                end
            end
        end
    end
end

print("[KAT_SA] v2 loaded - hookedRayCast:", hookedRayCast)

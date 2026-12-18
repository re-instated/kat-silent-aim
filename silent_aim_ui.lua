local cloneref = cloneref or function(i) return i; end;
local executor = identifyexecutor and identifyexecutor() or "Your executor";
local _ = cloneref(game:GetService("CoreGui"));
local hui = _:FindFirstChild("RobloxGui") or _;
if gethui then local s, r = pcall(gethui); if s then hui = cloneref(r); end; end;

local GS = cloneref(game:GetService("GuiService"));
local Players = cloneref(game:GetService("Players"));
local UIS = cloneref(game:GetService("UserInputService"));
local LS = cloneref(game:GetService("LocalizationService"));
local plr = Players.LocalPlayer;
local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled and not UIS.MouseEnabled;

local get_id = loadstring(game:HttpGet("https://sneekysscripts.uk/Scripts/FOV_LIBRARY/get_id.luau"))();
local SG = loadstring(game:HttpGet("https://sneekysscripts.uk/Scripts/NOTIFICATION_LIBRARY/unrestricted_main.luau"))();
local Drawlib = loadstring(game:HttpGet("https://raw.githubusercontent.com/re-instated/kat-silent-aim/main/drawlib.lua"))();

if executor:match("Xeno", 1) or executor:match("Solara", 1) then
    SG["error"](executor .. " is not compatible with the silent aim!\nSwitch executors!");
    coroutine.yield();
    return function() return; end;
end;

return function(sFOV, tFunc, mCenter)
    SG["info"]("Loading UI...");
    getgenv().sneeky_fov_toggle = (getgenv().sneeky_fov_toggle == nil) and true or getgenv().sneeky_fov_toggle;

    local draw = Drawlib.new(getgenv().sneeky_fov_size or sFOV, tFunc, false);

    local p = Instance.new("ScreenGui", hui);
    p.Name = tostring(p:GetDebugId());

    local menu = Instance.new("CanvasGroup", p);
    menu.AnchorPoint = Vector2.new(0.5, 0.5);
    menu.Position = UDim2.new(0.5, 0, 0.5, 0);
    menu.Size = UDim2.new(0, 260, 0, 300);
    menu.BackgroundColor3 = Color3.fromRGB(25, 25, 25);
    menu.BorderMode = Enum.BorderMode.Outline;
    menu.BorderColor3 = Color3.fromRGB(50, 25, 25);
    menu.BorderSizePixel = 3;
    menu.Active = true;
    menu.Draggable = true;
    menu.ClipsDescendants = true;
    menu.Visible = true;

    local top = Instance.new("Frame", menu);
    top.AnchorPoint = Vector2.new(0.5, 0);
    top.Position = UDim2.new(0.5, 0, 0, 0);
    top.Size = UDim2.new(1, 0, 0, 50);
    top.BackgroundTransparency = 1;

    local drag = Instance.new("TextLabel", top);
    drag.AnchorPoint = Vector2.new(0.5, 0.5);
    drag.Position = UDim2.new(0.5, 0, 0.5, 0);
    drag.Size = UDim2.new(0.8, 0, 0.6, 0);
    drag.BackgroundTransparency = 1;
    drag.TextScaled = true;
    drag.TextColor3 = Color3.new(1, 1, 1);
    drag.Text = "HOLD TO DRAG";

    local closeBtn = Instance.new("TextButton", top);
    closeBtn.AnchorPoint = Vector2.new(1, 0.5);
    closeBtn.Position = UDim2.new(1, -5, 0.5, 0);
    closeBtn.Size = UDim2.new(0, 40, 0, 40);
    closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50);
    closeBtn.Text = "X";
    closeBtn.TextScaled = true;
    closeBtn.TextColor3 = Color3.new(1, 1, 1);
    closeBtn.MouseButton1Click:Connect(function()
        menu.Visible = not menu.Visible;
    end);

    local bottom = Instance.new("Frame", menu);
    bottom.AnchorPoint = Vector2.new(0.5, 1);
    bottom.Position = UDim2.new(0.5, 0, 1, 0);
    bottom.Size = UDim2.new(1, 0, 0, 240);
    bottom.BackgroundTransparency = 1;

    -- 1. SILENT AIM toggle
    local aimBtn = Instance.new("TextButton", bottom);
    aimBtn.Size = UDim2.new(0.9, 0, 0, 45);
    aimBtn.Position = UDim2.new(0.05, 0, 0, 10);
    aimBtn.TextScaled = true;
    local function refreshAim()
        local on = getgenv().sneeky_silent_aim;
        aimBtn.BackgroundColor3 = on and Color3.new(0, 1, 0) or Color3.new(1, 0, 0);
        aimBtn.Text = "SILENT AIM " .. (on and "Enabled" or "Disabled");
    end;
    refreshAim();
    aimBtn.MouseButton1Click:Connect(function()
        getgenv().sneeky_silent_aim = not getgenv().sneeky_silent_aim;
        refreshAim();
    end);

    -- 2. SILENT AIM PART cycle button
    local parts = {"Head", "Torso", "UpperTorso", "HumanoidRootPart"};
    local partBtn = Instance.new("TextButton", bottom);
    partBtn.Size = UDim2.new(0.9, 0, 0, 45);
    partBtn.Position = UDim2.new(0.05, 0, 0, 65);
    partBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40);
    partBtn.TextScaled = true;
    partBtn.TextColor3 = Color3.new(1, 1, 1);
    local function refreshPart()
        partBtn.Text = "SILENT AIM PART: " .. tostring(getgenv().sneeky_silent_aim_part);
    end;
    refreshPart();
    partBtn.MouseButton1Click:Connect(function()
        local cur = getgenv().sneeky_silent_aim_part;
        local idx = 1;
        for i, v in ipairs(parts) do if v == cur then idx = i; break; end; end;
        idx = idx % #parts + 1;
        getgenv().sneeky_silent_aim_part = parts[idx];
        refreshPart();
    end);

    -- 3. FOV TOGGLE
    local fovBtn = Instance.new("TextButton", bottom);
    fovBtn.Size = UDim2.new(0.9, 0, 0, 45);
    fovBtn.Position = UDim2.new(0.05, 0, 0, 120);
    fovBtn.TextScaled = true;
    local function refreshFov()
        local on = getgenv().sneeky_fov_toggle;
        fovBtn.BackgroundColor3 = on and Color3.new(0, 1, 0) or Color3.new(1, 0, 0);
        fovBtn.Text = "FOV TOGGLE " .. (on and "Enabled" or "Disabled");
        if on then draw:start() else draw:stop() end;
    end;
    refreshFov();
    fovBtn.MouseButton1Click:Connect(function()
        getgenv().sneeky_fov_toggle = not getgenv().sneeky_fov_toggle;
        refreshFov();
    end);

    -- 4. FOV SIZE input
    local sizeBox = Instance.new("TextBox", bottom);
    sizeBox.Size = UDim2.new(0.9, 0, 0, 45);
    sizeBox.Position = UDim2.new(0.05, 0, 0, 175);
    sizeBox.TextScaled = true;
    sizeBox.Text = "FOV SIZE: " .. tostring(getgenv().sneeky_fov_size or 300);
    sizeBox.FocusLost:Connect(function()
        local n = tonumber(sizeBox.Text:match("%d+"));
        if n and n > 20 then
            getgenv().sneeky_fov_size = n;
            draw:set(n);
            sizeBox.Text = "FOV SIZE: " .. tostring(n);
        else
            sizeBox.Text = "FOV SIZE: " .. tostring(getgenv().sneeky_fov_size or 300);
        end;
    end);

    if getgenv().sneeky_fov_toggle then draw:start(); end;
end;

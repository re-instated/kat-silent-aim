if not game:IsLoaded() then game.Loaded:Wait(); end;

local cloneref = cloneref or function(i: Instance) return i; end;
local clonefunction = clonefunction or function(f) return f; end;
local newcclosure = newcclosure or clonefunction;
local executor = identifyexecutor and identifyexecutor() or "Your executor";
local SG = loadstring(game:HttpGet("https://sneekysscripts.uk/Scripts/NOTIFICATION_LIBRARY/main.luau"))();

if not (hookfunction and require) then
    local err = executor .. " is missing hookfunction/require";
    SG["error"](err);
    return error(err);
end;

local Players = cloneref(game:GetService("Players"));
local UIS = cloneref(game:GetService("UserInputService"));

local plr = Players.LocalPlayer;
local cam = workspace.CurrentCamera;

-- DEFAULT OFF so joining doesn't freeze your camera. Toggle in the menu.
getgenv().sneeky_silent_aim = false;
getgenv().sneeky_silent_aim_part = "HumanoidRootPart";
getgenv().sneeky_fov_size = 300;
getgenv().sneeky_fov_toggle = false;

local function resolveTargetPart(char)
    local wanted = getgenv().sneeky_silent_aim_part or "HumanoidRootPart";
    local part = char:FindFirstChild(wanted);
    if part and part:IsA("BasePart") then return part; end;

    for _, name in ipairs({"UpperTorso", "Torso", "HumanoidRootPart"}) do
        local p = char:FindFirstChild(name);
        if p and p:IsA("BasePart") then return p; end;
    end;
    return char.PrimaryPart;
end;

local ctea = plr.PlayerGui:FindFirstChild("GameUI")
    and plr.PlayerGui.GameUI:FindFirstChild("ClientMaster")
    and plr.PlayerGui.GameUI.ClientMaster:FindFirstChild("ClientTriggers")
    and plr.PlayerGui.GameUI.ClientMaster.ClientTriggers:FindFirstChild("CreateThrowEffectAsync");

local cf = nil;
do
    if plr.PlayerGui:FindFirstChild("GameUI")
        and plr.PlayerGui.GameUI:FindFirstChild("ClientMaster")
        and plr.PlayerGui.GameUI.ClientMaster:FindFirstChild("CommonFunctions") then
        local s, r = pcall(require, plr.PlayerGui.GameUI.ClientMaster.CommonFunctions);
        if s then cf = r; end;
    end;
end;

local rp = RaycastParams.new();
rp.FilterType = Enum.RaycastFilterType.Exclude;
rp.IgnoreWater = true;

local inInternalRaycast = false;

local isVisible = function(part, origin)
    local char = plr.Character;
    if not (char and part) then return false, nil; end;
    rp.FilterDescendantsInstances = {char, workspace:FindFirstChild("WorldIgnore")};
    local origin = origin or (char:FindFirstChild("Head") and char.Head.Position) or cam.CFrame.Position;
    
    inInternalRaycast = true;
    local result = workspace:Raycast(origin, part.Position - origin, rp);
    inInternalRaycast = false;
    
    if not result then return true, nil; end;
    if result.Instance:IsDescendantOf(part.Parent) then return true, result.Instance; end;
    return false, result.Instance;
end;

local cachedTarget = nil;
local lastCache = 0;

local getTarget = function(origin)
    local now = os.clock();
    if now - lastCache < 0.1 then
        return cachedTarget;
    end;
    lastCache = now;

    local cPart, cDistance = nil, getgenv().sneeky_fov_size or 300;
    local cam = workspace.CurrentCamera;
    local mousePos = UIS:GetMouseLocation();

    for _, player in next, Players:GetPlayers() do
        if player == plr then continue; end;
        local char = player.Character;
        if not char or char:FindFirstChildOfClass("ForceField") or (char:FindFirstChild("Humanoid") and char.Humanoid.Health <= 0) then continue; end;

        local tPart = resolveTargetPart(char);
        if not tPart then continue; end;

        local pos, onScreen = cam:WorldToViewportPoint(tPart.Position);
        if not onScreen then continue; end;

        local v, nTPart = isVisible(tPart, origin);
        if not v then
            local body = char:FindFirstChild("HumanoidRootPart") or char.PrimaryPart;
            if body then v, nTPart = isVisible(body, origin); end;
            if not v then continue; end;
        end;
        if nTPart then tPart = nTPart; end;

        local distance = (Vector2.new(pos.X, pos.Y) - mousePos).Magnitude;
        if distance < cDistance then
            cPart = tPart;
            cDistance = distance;
        end;
    end;

    cachedTarget = cPart;
    return cPart;
end;

local UI_URL = "https://raw.githubusercontent.com/re-instated/kat-silent-aim/main/silent_aim_ui.lua";
pcall(function()
    loadstring(game:HttpGet(UI_URL))()(getgenv().sneeky_fov_size or 300, getTarget, false);
end);

if cf and rawget(cf, "RayCast") then
    local old = clonefunction(hookfunction(rawget(cf, "RayCast"), newcclosure(function(origin, _, ...)
        if getgenv().sneeky_silent_aim then
            local c = getTarget(origin);
            if c then return old(origin, c.Position, ...); end;
        end;
        return old(origin, _, ...);
    end)));
end;

if ctea then
    ctea.OnInvoke = function(_, data, __, ___)
        if data and rawget(data, "Start") and rawget(data, "Target") and getgenv().sneeky_silent_aim then
            local s = rawget(data, "Start");
            local c = getTarget(s);
            if c then
                local pos = c.Position;
                local r = rawset(_(rawset(data, "Target", pos), __, ___), "attackID", rawget(data, "attackID")) or {};
                (getrenv and getrenv() or _G).BUFFER_THROW_EFF_REPL_VALS = r;
                local ce = plr.Character:FindFirstChild("ClientEvent", true);
                if ce then
                    ce:FireServer("ChargeRelease", {0.1, false, s, pos, r, rawget(data, "attackID")});
                    coroutine.yield();
                end;
            end;
        end;
        local r = rawset(_(data, __, ___), "attackID", rawget(data, "attackID")) or {};
        (getrenv and getrenv() or _G).BUFFER_THROW_EFF_REPL_VALS = r;
        return r;
    end;
end;

-- HOOK 3: Only redirect when holding a Tool (weapon), and never during our own isVisible check
if hookmetamethod and getnamecallmethod then
    local oldNamecall;
    oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local method = getnamecallmethod();
        if not inInternalRaycast and not checkcaller() and getgenv().sneeky_silent_aim then
            local char = plr.Character;
            local hasTool = char and char:FindFirstChildOfClass("Tool") ~= nil;

            if hasTool then
                if method == "Raycast" and self == workspace then
                    local args = {...};
                    local origin, dir = args[1], args[2];
                    if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
                        local camCF = cam.CFrame;
                        local isCamRay = (origin - camCF.Position).Magnitude < 2 and dir.Unit:Dot(camCF.LookVector) > 0.95;
                        if not isCamRay then
                            local t = getTarget(origin);
                            if t then
                                args[2] = (t.Position - origin).Unit * dir.Magnitude;
                                return oldNamecall(self, unpack(args));
                            end;
                        end;
                    end;
                elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "FindPartOnRayWithWhitelist" then
                    local args = {...};
                    local ray = args[1];
                    if typeof(ray) == "Ray" then
                        local camCF = cam.CFrame;
                        local isCamRay = (ray.Origin - camCF.Position).Magnitude < 2 and ray.Direction.Unit:Dot(camCF.LookVector) > 0.95;
                        if not isCamRay then
                            local t = getTarget(ray.Origin);
                            if t then
                                args[1] = Ray.new(ray.Origin, t.Position - ray.Origin);
                                return oldNamecall(self, unpack(args));
                            end;
                        end;
                    end;
                end;
            end;
        end;
        return oldNamecall(self, ...);
    end));
end;

SG["success"]("Loaded! Silent Aim & FOV are OFF by default.\nTurn them ON in the menu.");

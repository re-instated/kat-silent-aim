local cloneref = cloneref or function(i: Instance) return i; end;

local RS = cloneref(game:GetService("RunService"));
local UIS = cloneref(game:GetService("UserInputService"));
local _ = cloneref(game:GetService("CoreGui"));
local hui = _:FindFirstChild("RobloxGui") or _;
if gethui then local s, r = pcall(gethui); if s then hui = cloneref(r); end; end;

local cam = workspace.CurrentCamera;

local code = function(n)
    if crypt and crypt.base64encode then
        return crypt.base64encode(n);
    end;
    return tostring(n);
end;

local DrawLib = {};
DrawLib.__index = DrawLib;

function DrawLib.new(sFOV, tFunc, mCenter)
    local self = setmetatable({}, DrawLib);
    self.size = sFOV or 300;
    self.func = tFunc;
    self.on = false;
    self.center = false;

    if Drawing and cleardrawcache then
        self.fov = Drawing.new("Circle");
        self.fov.Color = Color3.new(1, 0, 0);
        self.fov.Radius = self.size;
        self.fov.Thickness = 1;
        self.fov.Transparency = 1;
        self.fov.Filled = false;
        self.fov.NumSides = 128;
        self.fov.Visible = false;

        self.line = Drawing.new("Line");
        self.line.Thickness = 1.5;
        self.line.Color = Color3.new(1, 0, 0);
        self.line.Transparency = 0.5;
        self.line.Visible = false;
    else
        self.p = Instance.new("ScreenGui", hui);
        self.p.Name = code(self.p:GetDebugId());

        self.fov = Instance.new("Frame", self.p);
        self.fov.AnchorPoint = Vector2.new(0.5, 0.5);
        self.fov.Size = UDim2.new(0, self.size * 2, 0, self.size * 2);
        self.fov.BackgroundTransparency = 1;
        self.fov.Visible = false;

        local corner = Instance.new("UICorner", self.fov);
        corner.CornerRadius = UDim.new(1, 0);
        local stroke = Instance.new("UIStroke", self.fov);
        stroke.Color = Color3.new(1, 0, 0);
        stroke.Thickness = 1;

        self.line = Instance.new("Frame", self.p);
        self.line.AnchorPoint = Vector2.new(0.5, 0.5);
        self.line.BackgroundTransparency = 1;
        self.line.Visible = false;
        local lstroke = Instance.new("UIStroke", self.line);
        lstroke.Color = Color3.new(1, 0, 0);
        lstroke.Thickness = 1;
    end;

    local cSet = function(isGreen)
        local colour = isGreen and Color3.new(0, 1, 0) or Color3.new(1, 0, 0);
        if self.p then
            self.fov:FindFirstChildOfClass("UIStroke").Color = colour;
        else
            self.fov.Color = colour;
        end;
    end;

    local cachedTarget = nil;
    local lastCheck = 0;

    self.connection = RS.RenderStepped:Connect(function()
        local pos = UIS:GetMouseLocation();

        if self.on then
            if self.fov then
                if self.p then
                    self.fov.Position = UDim2.fromOffset(pos.X, pos.Y);
                    self.fov.Size = UDim2.new(0, self.size * 2, 0, self.size * 2);
                else
                    self.fov.Position = pos;
                    self.fov.Radius = self.size;
                end;
                self.fov.Visible = true;
            end;

            local now = os.clock();
            if now - lastCheck > 0.1 then
                lastCheck = now;
                cachedTarget = self.func(cam.CFrame.Position);
            end;

            if self.line then
                if cachedTarget then
                    local c = cachedTarget;
                    local worldPos = (c.ClassName == "Model" and c:GetPivot().Position or c.Position);
                    local p, onScreen = cam:WorldToViewportPoint(worldPos);
                    if onScreen then
                        p = Vector2.new(p.X, p.Y);
                        if self.p then
                            local npos = (pos + p) / 2;
                            local l = (pos - p).Magnitude;
                            local a = math.atan2(p.Y - pos.Y, p.X - pos.X);
                            self.line.Position = UDim2.fromOffset(npos.X, npos.Y);
                            self.line.Size = UDim2.fromOffset(l, 0);
                            self.line.Rotation = math.deg(a);
                        else
                            self.line.From = pos;
                            self.line.To = p;
                        end;
                        self.line.Visible = true;
                        cSet(true);
                    else
                        self.line.Visible = false;
                        cSet(false);
                    end;
                else
                    self.line.Visible = false;
                    cSet(false);
                end;
            end;
        else
            if self.fov then self.fov.Visible = false; end;
            if self.line then self.line.Visible = false; end;
        end;
    end);

    return self;
end;

function DrawLib:set(sFOV)
    self.size = sFOV;
end;

function DrawLib:start()
    self.on = true;
end;

function DrawLib:stop()
    self.on = false;
end;

function DrawLib:terminate()
    self.on = nil;
    if self.connection then self.connection:Disconnect(); self.connection = nil; end;
    if self.p then
        self.p:Destroy();
        self.p = nil;
    elseif Drawing and cleardrawcache then
        if self.fov then self.fov:Remove(); self.fov = nil; end;
        if self.line then self.line:Remove(); self.line = nil; end;
        cleardrawcache();
    end;
end;

return DrawLib;

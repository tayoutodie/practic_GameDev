local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local npc = workspace:WaitForChild("NPC")
local humanoid = npc:WaitForChild("Humanoid")
local root = npc:WaitForChild("HumanoidRootPart")
local notify = ReplicatedStorage:WaitForChild("Notify")
local patrol = {Vector3.new(-19, 1, -8), Vector3.new(19, 1, -18)}
local patrolIndex = 1
local tagCooldown = {}

-- Сервер владеет физикой NPC, а не случайный клиент.
local canSet = root:CanSetNetworkOwnership()
if canSet then root:SetNetworkOwner(nil) end

local function nearest()
    local best, distance = nil, Config.CHASE_RADIUS
    for _, player in Players:GetPlayers() do
        local character = player.Character
        local target = character and character:FindFirstChild("HumanoidRootPart")
        local body = character and character:FindFirstChildOfClass("Humanoid")
        if target and body and body.Health > 0 then
            local d = (target.Position - root.Position).Magnitude
            if d < distance then best, distance = player, d end
        end
    end
    return best, distance
end

local function follow(destination)
    local path = PathfindingService:CreatePath({AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4})
    local computed = pcall(function() path:ComputeAsync(root.Position, destination) end)
    if not computed or path.Status ~= Enum.PathStatus.Success then
        -- Не бежим вслепую через препятствие: новый путь будет вычислен в следующем цикле.
        return false
    end
    local waypoints = path:GetWaypoints()
    local blocked = false
    local current = 2
    local connection = path.Blocked:Connect(function(index)
        if index >= current then blocked = true end
    end)
    -- Короткий участок пути с повторным поиском, чтобы цель могла двигаться.
    for index = 2, math.min(4, #waypoints) do
        current = index
        if blocked or humanoid.Health <= 0 then break end
        local point = waypoints[index]
        if point.Action == Enum.PathWaypointAction.Jump then humanoid.Jump = true end
        humanoid:MoveTo(point.Position)
        local deadline = os.clock() + 1.5
        repeat task.wait(0.1)
        until blocked or humanoid.Health <= 0 or os.clock() >= deadline or (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(point.Position.X, 0, point.Position.Z)).Magnitude < 2.2
    end
    connection:Disconnect()
    return not blocked and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(destination.X, 0, destination.Z)).Magnitude < 4
end

Players.PlayerRemoving:Connect(function(player) tagCooldown[player] = nil end)

while humanoid.Health > 0 do
    local target, distance = nearest()
    if target then
        npc:SetAttribute("State", "CHASE")
        humanoid.WalkSpeed = 12
        if distance < 5 and os.clock() - (tagCooldown[target] or -math.huge) > 5 then
            local stats = target:FindFirstChild("leaderstats")
            if stats and stats.Time.Value > 0 then
                tagCooldown[target] = os.clock()
                stats.Coins.Value = math.max(0, stats.Coins.Value - 10)
                notify:FireClient(target, "Страж догнал вас: −10 монет!")
            end
        end
        local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if targetRoot then follow(targetRoot.Position) end
    else
        npc:SetAttribute("State", "PATROL")
        humanoid.WalkSpeed = 8
        if follow(patrol[patrolIndex]) then patrolIndex = patrolIndex % #patrol + 1 end
    end
    task.wait(0.35)
end

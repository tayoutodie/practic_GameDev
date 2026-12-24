local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Rules = require(script.Parent:WaitForChild("NetworkRules"))
local dash = RS:WaitForChild("RequestDash")
local lastDash = {}
local lastQuery = {}
local cached = {}
RS:WaitForChild("GetCoins").OnServerInvoke = function(player, ...)
    if select("#", ...) ~= 0 then return nil end
    local now = os.clock()
    if now - (lastQuery[player.UserId] or -math.huge) < 0.25 then return cached[player.UserId] end
    lastQuery[player.UserId] = now
    local stats = player:FindFirstChild("leaderstats")
    local coins = stats and stats:FindFirstChild("Coins")
    cached[player.UserId] = coins and coins.Value or nil
    return cached[player.UserId]
end
dash.OnServerEvent:Connect(function(player, ...)
    local model = player.Character
    local humanoid = model and model:FindFirstChildOfClass("Humanoid")
    local root = model and model:FindFirstChild("HumanoidRootPart")
    local stats = player:FindFirstChild("leaderstats")
    local moving = humanoid and humanoid.MoveDirection.Magnitude > 0.1
    local ok, reason = Rules.dash(lastDash, player.UserId, os.clock(),
        root ~= nil and humanoid ~= nil and humanoid.Health > 0 and stats ~= nil and stats.Time.Value > 0,
        humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air, moving, select("#", ...))
    if ok then
        local speed = 34
        local direction = humanoid.MoveDirection.Unit
        local velocity = root.AssemblyLinearVelocity
        root.AssemblyLinearVelocity = Vector3.new(direction.X * speed, velocity.Y, direction.Z * speed)
        print("[Server] dash", player.UserId)
    end
    dash:FireClient(player, reason)
end)
Players.PlayerRemoving:Connect(function(player)
    lastDash[player.UserId] = nil; lastQuery[player.UserId] = nil; cached[player.UserId] = nil
end)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local event = ReplicatedStorage:WaitForChild("BuyUpgrade")
local notify = ReplicatedStorage:WaitForChild("Notify")
local last = {}
local active = {}

event.OnServerEvent:Connect(function(player, ...)
    if select("#", ...) ~= 0 then event:FireClient(player, "bad_args"); return end
    local now = os.clock()
    if now - (last[player] or -math.huge) < Config.PURCHASE_COOLDOWN then event:FireClient(player, "cooldown"); return end
    last[player] = now
    local stats = player:FindFirstChild("leaderstats")
    if not stats then event:FireClient(player, "not_ready"); return end
    if stats.Time.Value <= 0 then
        event:FireClient(player, "expired")
        return
    end
    if active[player] then
        event:FireClient(player, "active")
        return
    end
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then event:FireClient(player, "dead"); return end
    if stats.Coins.Value < Config.BUY_SPEED_COST then
        event:FireClient(player, "no_money")
        return
    end
    active[player] = true
    stats.Coins.Value -= Config.BUY_SPEED_COST
    local oldSpeed = humanoid.WalkSpeed
    humanoid.WalkSpeed = Config.SPEED_BOOST
    event:FireClient(player, "ok")
    task.delay(Config.SPEED_DURATION, function()
        if humanoid.Parent then humanoid.WalkSpeed = oldSpeed end
        active[player] = nil
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    active[player] = nil
    last[player] = nil
end)

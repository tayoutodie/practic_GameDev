local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local event = ReplicatedStorage:WaitForChild("BuySpeed")
local notify = ReplicatedStorage:WaitForChild("Notify")
local last = {}
local active = {}

event.OnServerEvent:Connect(function(player)
    local now = os.clock()
    if now - (last[player] or -math.huge) < Config.PURCHASE_COOLDOWN then return end
    last[player] = now
    local stats = player:FindFirstChild("leaderstats")
    if not stats then return end
    if stats.Time.Value <= 0 then
        notify:FireClient(player, "Время вышло! Покупка недоступна.")
        return
    end
    if active[player] then
        notify:FireClient(player, "Рывок уже действует.")
        return
    end
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end
    if stats.Coins.Value < Config.BUY_SPEED_COST then
        notify:FireClient(player, "Не хватает монет: нужно " .. Config.BUY_SPEED_COST)
        return
    end
    active[player] = true
    stats.Coins.Value -= Config.BUY_SPEED_COST
    local oldSpeed = humanoid.WalkSpeed
    humanoid.WalkSpeed = Config.SPEED_BOOST
    notify:FireClient(player, "Рывок! 5 секунд ускорения.")
    task.delay(Config.SPEED_DURATION, function()
        if humanoid.Parent then humanoid.WalkSpeed = oldSpeed end
        active[player] = nil
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    active[player] = nil
    last[player] = nil
end)

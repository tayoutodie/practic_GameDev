local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local notify = ReplicatedStorage:WaitForChild("Notify")
local coins = workspace:WaitForChild("Coins")

local function attachCoin(coin)
    if not coin:IsA("BasePart") then return end
    local available = true
    coin.Touched:Connect(function(hit)
        if not available then return end
        local character = hit:FindFirstAncestorOfClass("Model")
        local player = character and Players:GetPlayerFromCharacter(character)
        if not player then return end
        local stats = player:FindFirstChild("leaderstats")
        if not stats or stats.Time.Value <= 0 then return end
        local root = character:FindFirstChild("HumanoidRootPart")
        if not root or (root.Position - coin.Position).Magnitude > 7 then return end

        -- Ставим блокировку до изменения значений: одна монета начисляется один раз.
        available = false
        -- CanTouch остаётся true: переключение отключило бы Touched.
        coin.Transparency = 1
        stats.Coins.Value = math.min(Config.MAX_COINS, stats.Coins.Value + Config.PICKUP_VALUE)
        stats.Score.Value += 1
        notify:FireClient(player, "+" .. Config.PICKUP_VALUE .. " монет")
        task.delay(Config.COIN_RESPAWN, function()
            if coin.Parent then
                coin.Transparency = 0
                available = true
            end
        end)
    end)
end
for _, coin in coins:GetChildren() do attachCoin(coin) end
coins.ChildAdded:Connect(attachCoin)

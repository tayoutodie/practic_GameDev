local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
local top = hud:WaitForChild("TopBar")
local toast = hud:WaitForChild("Toast")
local buy = hud:WaitForChild("Controls"):WaitForChild("BuySpeed")
local notification = ReplicatedStorage:WaitForChild("Notify")
local buyEvent = ReplicatedStorage:WaitForChild("BuySpeed")
local toastId = 0
local function show(message)
    toastId += 1
    local id = toastId
    toast.Text = message
    toast.Visible = true
    task.delay(2.5, function()
        if toastId == id then toast.Visible = false end
    end)
end
notification.OnClientEvent:Connect(function(message)
    if type(message) == "string" then show(message) end
end)

local stats = player:WaitForChild("leaderstats")
local coins, score, time = stats:WaitForChild("Coins"), stats:WaitForChild("Score"), stats:WaitForChild("Time")
local function refresh()
    top.CoinsLabel.Text = "Монеты: " .. coins.Value
    top.ScoreLabel.Text = "Счёт: " .. score.Value
    top.TimeLabel.Text = Config.formatTime(time.Value)
    buy.Text = time.Value > 0 and ("Рывок (" .. Config.BUY_SPEED_COST .. ")") or "Время вышло"
    buy.Active = time.Value > 0
    buy.AutoButtonColor = time.Value > 0
end
coins.Changed:Connect(refresh)
score.Changed:Connect(refresh)
time.Changed:Connect(refresh)
refresh()
buy.Activated:Connect(function()
    if time.Value > 0 then buyEvent:FireServer() end
end)
if player:GetAttribute("DataPersistent") == false then
    show("Локальная сессия: сохранение DataStore недоступно.")
end

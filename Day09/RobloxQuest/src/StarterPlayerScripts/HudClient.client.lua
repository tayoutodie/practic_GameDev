local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("HUD")
local top = hud:WaitForChild("TopBar")
local toast = hud:WaitForChild("Toast")
local buy = hud:WaitForChild("Controls"):WaitForChild("BuyUpgrade")
local notification = ReplicatedStorage:WaitForChild("Notify")
local buyEvent = ReplicatedStorage:WaitForChild("BuyUpgrade")
local toastId = 0
local pending = false
local requestId = 0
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
    buy.Text = time.Value > 0 and ("Улучшение (" .. Config.BUY_SPEED_COST .. ")") or "Время вышло"
    buy.Active = time.Value > 0 and not pending
    buy.AutoButtonColor = time.Value > 0 and not pending
end
coins.Changed:Connect(refresh)
score.Changed:Connect(refresh)
time.Changed:Connect(refresh)
refresh()
buy.Activated:Connect(function()
    if time.Value <= 0 or pending then return end
    pending = true
    requestId += 1
    local id = requestId
    refresh()
    buy.Text = "Ожидание…"
    buyEvent:FireServer()
    task.delay(3, function()
        if pending and requestId == id then pending = false; refresh(); show("Нет ответа сервера") end
    end)
end)
if player:GetAttribute("DataPersistent") == false then
    show("Локальная сессия: сохранение DataStore недоступно.")
end

buyEvent.OnClientEvent:Connect(function(result)
    pending = false
    refresh()
    local messages = {ok="Куплено: ускорение на 5 секунд", no_money="Не хватает монет", active="Уже активно", cooldown="Подождите", expired="Время вышло", dead="Игрок не активен", bad_args="Некорректный запрос", not_ready="Данные загружаются"}
    show(messages[result] or "Неизвестный ответ")
end)
task.spawn(function()
    local ok, value = pcall(function() return ReplicatedStorage:WaitForChild("GetCoins"):InvokeServer() end)
    if ok and typeof(value) == "number" then print("[Client] server balance", value) end
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local events = {
    ReplicatedStorage:WaitForChild("ChangeColor"),
    ReplicatedStorage:WaitForChild("ChangeColor2"),
}
local last = {}
local function change(which)
    local now = os.clock()
    if now - (last[which] or -math.huge) >= Config.COLOR_CHANGE_COOLDOWN then
        last[which] = now
        events[which]:FireServer()
    end
end
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.E then change(1) end
    if input.KeyCode == Enum.KeyCode.Q then change(2) end
end)

-- Во втором дне кнопки HUD дублируют клавиши для сенсорных экранов.
task.spawn(function()
    local gui = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HUD", 5)
    if not gui then return end
    local controls = gui:WaitForChild("Controls")
    controls:WaitForChild("Color1").Activated:Connect(function() change(1) end)
    controls:WaitForChild("Color2").Activated:Connect(function() change(2) end)
end)

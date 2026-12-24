local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local remote = RS:WaitForChild("RequestDash")
local busy = false
local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1,1)
flash.BackgroundColor3 = Color3.fromRGB(100, 235, 220)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.ZIndex = 0
flash.Parent = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("HUD")
UIS.InputBegan:Connect(function(input, processed)
    if processed or busy or input.KeyCode ~= Enum.KeyCode.LeftShift then return end
    busy = true
    remote:FireServer()
    task.delay(1, function() busy = false end)
end)
remote.OnClientEvent:Connect(function(result)
    print("[Client] dash", result)
    if result == "ok" then
        flash.BackgroundTransparency = 0.7
        TweenService:Create(flash,TweenInfo.new(0.25),{BackgroundTransparency=1}):Play()
    end
end)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ColorService = require(script.Parent:WaitForChild("ColorService"))
ColorService.bind(ReplicatedStorage:WaitForChild("ChangeColor"), workspace:WaitForChild("ColorBlock"), 1)
ColorService.bind(ReplicatedStorage:WaitForChild("ChangeColor2"), workspace:WaitForChild("ColorBlock2"), 3)

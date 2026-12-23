local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local ColorService = {}

function ColorService.bind(event, block, firstIndex)
    local index = firstIndex or 1
    local last = {}
    block.Color = Config.COLOURS[index]
    event.OnServerEvent:Connect(function(player)
        local now = os.clock()
        if now - (last[player] or -math.huge) < Config.COLOR_CHANGE_COOLDOWN then
            return
        end
        last[player] = now
        index = index % #Config.COLOURS + 1
        block.Color = Config.COLOURS[index]
        print(("[Color] %s: %s (%d)"):format(player.Name, block.Name, index))
    end)
    Players.PlayerRemoving:Connect(function(player)
        last[player] = nil
    end)
end

return ColorService

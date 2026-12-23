local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("GameConfig"))
local notify = ReplicatedStorage:WaitForChild("Notify")
local records = {}
local storeOk, store = pcall(function()
    return DataStoreService:GetDataStore("NeonIslands_Progress_v1")
end)

local function integer(value, maximum)
    if type(value) ~= "number" or value ~= value then return 0 end
    return math.clamp(math.floor(value), 0, maximum)
end

local function key(player)
    return "Player_" .. player.UserId
end

local function read(player)
    if not storeOk then return {}, false end
    for attempt = 1, 2 do
        local ok, result = pcall(function() return store:GetAsync(key(player)) end)
        if ok then return type(result) == "table" and result or {}, true end
        warn("DataStore: загрузка", player.Name, attempt, result)
        if attempt < 2 then task.wait(1) end
    end
    return {}, false
end

local function addValue(folder, name, initial)
    local value = Instance.new("IntValue")
    value.Name = name
    value.Value = initial
    value.Parent = folder
    return value
end

local function setup(player)
    if records[player] then return end
    local record = { loading = true, canSave = false, saving = false }
    records[player] = record
    local data, canSave = read(player)
    if player.Parent ~= Players then records[player] = nil; return end
    local stats = Instance.new("Folder")
    stats.Name = "leaderstats"
    record.coins = addValue(stats, "Coins", integer(data.coins, Config.MAX_COINS))
    record.score = addValue(stats, "Score", integer(data.score, 2147483647))
    record.time = addValue(stats, "Time", Config.ROUND_TIME)
    record.loading = false
    record.canSave = canSave
    player:SetAttribute("DataPersistent", canSave)
    stats.Parent = player
    player:SetAttribute("DataReady", true)
    local start = os.clock()
    while player.Parent == Players and record.time.Value > 0 do
        task.wait(0.25)
        record.time.Value = math.max(0, Config.ROUND_TIME - math.floor(os.clock() - start))
    end
    if player.Parent == Players then
        notify:FireClient(player, "Время вышло! Монеты сохранены при выходе, начните новую сессию.")
    end
end

local function save(player)
    local record = records[player]
    if not record or record.loading or not record.canSave then return end
    while record.saving do task.wait(0.1) end
    if record.saved then return end
    record.saving = true
    local snapshot = { coins = record.coins.Value, score = record.score.Value }
    for attempt = 1, 3 do
        local ok, err = pcall(function()
            store:UpdateAsync(key(player), function()
                return snapshot
            end)
        end)
        if ok then record.saved = true; break end
        warn("DataStore: сохранение", player.Name, attempt, err)
        if attempt < 3 then task.wait(attempt) end
    end
    record.saving = false
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do task.spawn(setup, player) end
Players.PlayerRemoving:Connect(function(player)
    save(player)
    records[player] = nil
end)
game:BindToClose(function()
    local count = 0
    for player in records do
        count += 1
        task.spawn(function()
            save(player)
            count -= 1
        end)
    end
    local deadline = os.clock() + 25
    while count > 0 and os.clock() < deadline do task.wait(0.1) end
end)

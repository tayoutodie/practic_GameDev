-- Общие настройки для клиента и сервера; сервер не принимает цену и цвет с клиента.
local Config = {
    COLOR_CHANGE_COOLDOWN = 0.5,
    PICKUP_VALUE = 10,
    MAX_COINS = 9999,
    BUY_SPEED_COST = 50,
    SPEED_BOOST = 32,
    SPEED_DURATION = 5,
    PURCHASE_COOLDOWN = 1,
    ROUND_TIME = 120,
    COIN_RESPAWN = 8,
    CHASE_RADIUS = 30,
    COLOURS = {
        Color3.fromRGB(255, 116, 87),
        Color3.fromRGB(55, 215, 187),
        Color3.fromRGB(72, 152, 255),
        Color3.fromRGB(198, 129, 255),
    },
}

function Config.formatTime(seconds)
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

return Config

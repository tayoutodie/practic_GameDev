-- Pure server-side validation, separately testable without Studio.
local Rules = {}
function Rules.dash(last, userId, now, alive, grounded, moving, extraCount)
    if extraCount ~= 0 then return false, "bad_args" end
    if not alive or not grounded or not moving then return false, "bad_state" end
    if now - (last[userId] or -math.huge) < 1 then return false, "cooldown" end
    last[userId] = now
    return true, "ok"
end
return Rules

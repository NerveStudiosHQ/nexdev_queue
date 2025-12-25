local Queue_Database       = {}
local Role_Cache           = {} 
local System_Gate_Locked   = false
local System_Gate_Owner    = nil
local System_Boot_Complete = false
local Live_Message_ID      = nil 
local Guild_Cache          = {}

function UpdateGuildCache()
    PerformHttpRequest("https://discord.com/api/v9/guilds/" .. Config.Server.DiscordServerID .. "?with_counts=true", function(code, res, head)
        if code == 200 then
            Guild_Cache = json.decode(res)
        end
    end, "GET", nil, {Authorization = "Bot " .. Config.Server.DiscordBotToken})
end

local function RunSystemDiagnostics()
    if Config.Server.DiscordBotToken == "" or Config.Server.DiscordBotToken == "YOUR_TOKEN" then
        return false
    end
    return true
end

local function SystemLog(level, msg)
    if not Config.Server.DebugMode then return end
    local timestamp = os.date("%H:%M:%S")
    local color = "^7"
    if level == "INFO" then color = "^5"
    elseif level == "SUCCESS" then color = "^2"
    elseif level == "ERROR" then color = "^1" end
    print(string.format("%s[%s] [%s] %s^7", color, timestamp, level, msg))
end

AddEventHandler('playerJoining', function()
    local _src = source
    if Queue_Database[_src] then
        Queue_Database[_src] = nil
        DispatchLiveFeed()
    end
end)

function DispatchLiveFeed()
    if not Config.Server.EnableLiveFeed or not Config.Server.LiveFeedChannelID then return end

    local queueListText = ""
    local count = 0
    local sorted = {}
    
    for k, v in pairs(Queue_Database) do table.insert(sorted, v) end
    table.sort(sorted, function(a,b) return a.priority > b.priority end)

    for _, data in ipairs(sorted) do
        count = count + 1
        queueListText = queueListText .. string.format("`#%s` **%s** (%s) - `Prio: %s` \n", count, data.name, data.discordName or "N/A", data.priority)
    end

    if queueListText == "" then queueListText = "_The queue is currently empty._" end

    local embed = {
        {
            ["title"] = "🛰️ T Live Queue Waitlist",
            ["description"] = "Showing players currently waiting for a slot.",
            ["color"] = 16753920,
            ["fields"] = {
                { ["name"] = "Waitlist Size", ["value"] = tostring(count) .. " Players", ["inline"] = true },
                { ["name"] = "Gate Status", ["value"] = System_Gate_Locked and "🔴 BUSY" or "🟢 OPEN", ["inline"] = true },
                { ["name"] = "Current Queue", ["value"] = queueListText, ["inline"] = false }
            },
            ["footer"] = { ["text"] = "T-Scripts Enterprise | Updated: " .. os.date("%H:%M:%S") }
        }
    }

    local method = Live_Message_ID and "PATCH" or "POST"
    local url = "https://discord.com/api/v9/channels/" .. Config.Server.LiveFeedChannelID .. "/messages"
    if Live_Message_ID then url = url .. "/" .. Live_Message_ID end

    PerformHttpRequest(url, function(code, res, head)
        if code == 200 or code == 201 then
            local data = json.decode(res)
            Live_Message_ID = data.id
        end
    end, method, json.encode({embeds = embed}), {
        ['Content-Type'] = 'application/json',
        ['Authorization'] = "Bot " .. Config.Server.DiscordBotToken
    })
end

local function CleanLiveFeedChannel()
    local url = "https://discord.com/api/v9/channels/" .. Config.Server.LiveFeedChannelID .. "/messages"
    PerformHttpRequest(url, function(code, res, head)
        if code == 200 then
            local messages = json.decode(res)
            for _, msg in ipairs(messages) do
                PerformHttpRequest(url .. "/" .. msg.id, function() end, "DELETE", "", {
                    ['Authorization'] = "Bot " .. Config.Server.DiscordBotToken
                })
            end
            SetTimeout(2000, function() DispatchLiveFeed() end)
        end
    end, "GET", "", {['Authorization'] = "Bot " .. Config.Server.DiscordBotToken})
end

function SaveQueueToDatabase()
    local data = { timestamp = os.time(), queue = Queue_Database }
    SetResourceKvp("T_queue_cache", json.encode(data))
end

function LoadQueueFromDatabase()
    local raw = GetResourceKvpString("T_queue_cache")
    if raw then
        local decoded = json.decode(raw)
        if (os.time() - decoded.timestamp) < (Config.Server.DataExpiry or 600) then
            Queue_Database = decoded.queue
        end
    end
end

local function BuildRoleBreakdown(roleIds)
    local lines = {}
    local total = 0
    for _, rid in ipairs(roleIds or {}) do
        local roleName = Role_Cache[rid]
        local prio = Config.Permissions.PriorityLevels[rid]
        if roleName then
            if prio then
                total = total + prio
                table.insert(lines, ("• %s (+%s)"):format(roleName, prio))
            else
                table.insert(lines, ("• %s"):format(roleName))
            end
        end
    end
    if #lines == 0 then table.insert(lines, "• No priority roles") end
    return table.concat(lines, "\n"), total
end

AddEventHandler("playerConnecting", function(name, kick, defer)
    local _src = source
    defer.defer()

    while not System_Boot_Complete do Wait(500) end

    local discordId = nil
    for i = 0, GetNumPlayerIdentifiers(_src) - 1 do
        local id = GetPlayerIdentifier(_src, i)
        if string.find(id, "discord:") then discordId = string.sub(id, 9) break end
    end
    if not discordId then
        defer.done("Discord must be open to join the T-System.")
        return
    end

    for existingSrc, data in pairs(Queue_Database) do
        if data.discordId == discordId or existingSrc == _src then 
            Queue_Database[existingSrc] = nil 
        end
    end

    PerformHttpRequest(
        "https://discord.com/api/v9/guilds/"..Config.Server.DiscordServerID.."/members/"..discordId,
        function(code, res, head)
            if code ~= 200 then
                defer.done("Verification failed. Join our Discord.")
                return
            end

            local data = json.decode(res)
            local totalPoints, canJoin, canBypass = 0, false, false
            local discordTag = data.user.global_name or data.user.username or "Unknown"
            local avatarUrl = (data.user and data.user.avatar) and ("https://cdn.discordapp.com/avatars/"..discordId.."/"..data.user.avatar..".png") or "https://s6.gifyu.com/images/bpsNp.png"

            for _, rid in pairs(data.roles) do
                for _, req in ipairs(Config.Permissions.RequiredRoles) do if rid == req then canJoin = true end end
                for _, byp in ipairs(Config.Permissions.BypassRoles) do if rid == byp then canBypass = true end end
                local p = Config.Permissions.PriorityLevels[rid]
                if p then totalPoints = totalPoints + p end
            end
            if not canJoin then defer.done("You are not whitelisted.") return end

            Queue_Database[_src] = {
                name = name,
                discordId = discordId,
                discordName = discordTag,
                priority = canBypass and 999999 or totalPoints,
                avatar = avatarUrl,
                roles = data.roles,
                start = os.time()
            }

            local roleText = BuildRoleBreakdown(data.roles)
            local waitDuration = math.random(30, 60)
            local startTime = os.time()
            local messages = {
                "Synchronizing data...",
                "Verifying Discord roles...",
                "Checking server slots...",
                "Optimizing your queue position...",
                "Preparing your entry..."
            }

            Citizen.CreateThread(function()
                while Queue_Database[_src] do
                    local elapsed = os.time() - startTime
                    local sorted = {}
                    for k,v in pairs(Queue_Database) do table.insert(sorted, {id=k, p=v.priority, t=v.start}) end
                    table.sort(sorted, function(a,b) if a.p ~= b.p then return a.p > b.p end return a.t < b.t end)

                    local pos = 0
                    for i,p in ipairs(sorted) do if p.id == _src then pos=i break end end
                    local msg = messages[math.random(1, #messages)]

                    defer.presentCard(json.encode({
                        type="AdaptiveCard",
                        body={
                            { type="TextBlock", text=Config.Interface.Header, weight="Bolder", size="Large", horizontalAlignment="Center", color="Accent" },
                            { type="ColumnSet", spacing="Medium", columns={
                                { type="Column", width="auto", items={{ type="Image", url=avatarUrl, size="Small", style="Person"}} },
                                { type="Column", width="stretch", items={
                                    { type="TextBlock", text=discordTag, weight="Bolder", wrap=true },
                                    { type="TextBlock", text="Discord Verified", isSubtle=true, spacing="None" }
                                }}
                            }},
                            { type="Image", url=Config.Interface.LoadingGif, size="Medium", horizontalAlignment="Center", spacing="Medium" },
                            { type="TextBlock", text=msg, weight="Bolder", horizontalAlignment="Center", spacing="Small" },
                            { type="FactSet", facts={
                                { title="Queue Position", value=tostring(pos) },
                                { title="Total Priority", value=tostring(Queue_Database[_src].priority) },
                                { title="Status", value=(pos == 1 and "Gate Opening..." or "Waiting in queue") }
                            }},
                            { type="TextBlock", text="Your Discord Roles", weight="Bolder", spacing="Medium" },
                            { type="TextBlock", text=roleText, wrap=true, spacing="Small" }
                        },
                        version="1.5"
                    }))

                    local currentPlayers = GetNumPlayerIndices()
                    if (os.time() - startTime >= waitDuration) and pos == 1 and currentPlayers < Config.Server.MaxSlots then
                        break
                    end
                    Wait(1000)
                end

                if Queue_Database[_src] then
                    Queue_Database[_src] = nil
                    DispatchLiveFeed()
                    defer.done()

                    Citizen.CreateThread(function()
                        Wait(Config.Server.HaltDuration * 1000)
                        if System_Gate_Owner == _src then
                            System_Gate_Locked = false
                            System_Gate_Owner = nil
                            DispatchLiveFeed()
                        end
                    end)
                end
            end)
        end,
        "GET",
        nil,
        { Authorization = "Bot "..Config.Server.DiscordBotToken }
    )
end)

AddEventHandler("playerDropped", function()
    local _src = source
    if Queue_Database[_src] then 
        Queue_Database[_src] = nil 
        DispatchLiveFeed() 
    end
    if System_Gate_Owner == _src then
        System_Gate_Locked = false 
        System_Gate_Owner = nil 
        DispatchLiveFeed() 
    end
    SaveQueueToDatabase() 
end)

Citizen.CreateThread(function()
    LoadQueueFromDatabase()
    if RunSystemDiagnostics() then
        local success = false
        while not success do
            local p = promise.new()
            PerformHttpRequest("https://discord.com/api/v9/guilds/" .. Config.Server.DiscordServerID .. "/roles", function(code, res, head)
                if code == 200 then
                    local roles = json.decode(res)
                    for _, role in ipairs(roles) do Role_Cache[role.id] = role.name end
                    success = true
                    p:resolve(true)
                else
                    p:resolve(false)
                end
            end, "GET", nil, {Authorization = "Bot " .. Config.Server.DiscordBotToken})
            Citizen.Await(p)
            if not success then Wait(60000) end
        end

        UpdateGuildCache() 
        CleanLiveFeedChannel() 
        Wait(3000)
        System_Boot_Complete = true
        DispatchLiveFeed() 
        
        while true do
            Wait(30000)
            UpdateGuildCache()
            SaveQueueToDatabase()
            DispatchLiveFeed()
        end
    end
end)

exports('GetTQueueCount', function()
    local count = 0
    for _ in pairs(Queue_Database) do count = count + 1 end
    return count
end)

exports('GetTQueueFullList', function()
    local adminList = {}
    for src, data in pairs(Queue_Database) do
        table.insert(adminList, {
            source = src,
            name = data.name,
            discordTag = data.discordName,
            priority = data.priority,
            waitTime = os.time() - data.start,
            avatar = data.avatar,
            roleIds = data.roles or {} 
        })
    end
    table.sort(adminList, function(a,b) return a.priority > b.priority end)
    return adminList
end)

exports('GetPlayerTStatus', function(source)
    local player = Queue_Database[source]
    if player then
        return {
            source = source,
            name = player.name,
            discordTag = player.discordName,
            priority = player.priority,
            startTime = player.start,
            totalWait = os.time() - player.start,
            avatar = player.avatar,
            roleIds = player.roles or {}
        }
    end
    return nil
end)

exports('GetRoleIdFromRoleName', function(roleName)
    for id, name in pairs(Role_Cache) do
        if name:lower() == roleName:lower() then return id end
    end
    return nil
end)

exports('CheckEqual', function(val1, val2) return val1 == val2 end)
exports('GetDiscordName', function(src) return Queue_Database[src] and Queue_Database[src].discordName or "Unknown" end)
exports('GetDiscordAvatar', function(src) return Queue_Database[src] and Queue_Database[src].avatar or nil end)
exports('GetDiscordNickname', function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return data and data.nick or nil
end)
exports('GetDiscordRoles', function(src) return Queue_Database[src] and Queue_Database[src].roles or {} end)
exports('GetDiscordEmail', function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return (data and data.user and data.user.email) or "Scope Missing"
end)
exports('IsDiscordEmailVerified', function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return (data and data.user and data.user.verified) or false
end)
exports('GetGuildName', function() return Guild_Cache.name or "T-Server" end)
exports('GetGuildDescription', function() return Guild_Cache.description or "" end)
exports('GetGuildMemberCount', function() return Guild_Cache.approximate_member_count or 0 end)
exports('GetGuildOnlineMemberCount', function() return Guild_Cache.approximate_presence_count or 0 end)
exports('GetGuildRoleList', function() return Role_Cache end)
exports('GetGuildIcon', function() 
    if not Guild_Cache.icon then return nil end
    return string.format("https://cdn.discordapp.com/icons/%s/%s.png", Config.Server.DiscordServerID, Guild_Cache.icon)
end)
exports('GetGuildSplash', function() 
    if not Guild_Cache.splash then return nil end
    return string.format("https://cdn.discordapp.com/splashes/%s/%s.png", Config.Server.DiscordServerID, Guild_Cache.splash)
end)
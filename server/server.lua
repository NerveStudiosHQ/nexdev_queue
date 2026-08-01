local Queue_Database       = {}
local Role_Cache           = {}
local System_Gate_Locked   = false
local System_Gate_Owner    = nil
local System_Boot_Complete = false
local Live_Message_ID      = nil
local Guild_Cache          = {}
local System_Base_Hostname = nil
local DiscordBotToken      = ''

local function ResolveDiscordBotToken()
    local token = GetConvar("nexdev_queue_bot_token", "")
    if token and token ~= '' then
        return token
    end

    -- Back-compat fallback (deprecated): older installs may still set it in config.lua.
    return (Config.Server and Config.Server.DiscordBotToken) or ''
end

local function UpdateHostnameTag()
    if not System_Base_Hostname then return end

    -- Queue_Database holds everyone mid-connection, but they aren't all
    -- "queued": while the server has open slots, connecting players get
    -- fast-tracked straight in. Only the overflow that exceeds the free
    -- slots is a genuine queue, so count that and nothing else.
    local inFlight = 0
    for _ in pairs(Queue_Database) do inFlight = inFlight + 1 end

    local currentPlayers    = GetNumPlayerIndices()
    local effectiveMaxSlots = GetConvarInt("sv_maxclients", 32) - (Config.Server.ReservedSlots or 0)
    local freeSlots         = math.max(0, effectiveMaxSlots - currentPlayers)
    local queued            = math.max(0, inFlight - freeSlots)

    -- Don't clutter the name with "[0] " when nobody is actually waiting.
    if queued > 0 then
        SetConvar("sv_hostname", ("[%d] %s"):format(queued, System_Base_Hostname))
    else
        SetConvar("sv_hostname", System_Base_Hostname)
    end
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Helpers
-- ──────────────────────────────────────────────────────────────────────────────

local function SystemLog(level, msg)
    if not Config.Server.DebugMode then return end
    local timestamp = os.date("%H:%M:%S")
    local color = "^7"
    if level == "INFO"        then color = "^5"
    elseif level == "SUCCESS" then color = "^2"
    elseif level == "ERROR"   then color = "^1" end
    print(string.format("%s[nexdev_queue] [%s] [%s] %s^7", color, timestamp, level, msg))
end

local function FormatElapsed(seconds)
    if seconds < 60 then
        return string.format("%ds", seconds)
    end
    local m = math.floor(seconds / 60)
    local s = seconds % 60
    return string.format("%d:%02ds", m, s)
end

local function ResolveTier(playerRoleIds)
    if not playerRoleIds then return Config.DefaultTier or "Standard" end
    local has = {}
    for _, rid in ipairs(playerRoleIds) do has[rid] = true end
    for _, tier in ipairs(Config.Tiers or {}) do
        if tier.role and has[tier.role] then return tier.name end
    end
    return Config.DefaultTier or "Standard"
end

local function BuildRoleBreakdown(roleIds)
    local lines, total = {}, 0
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
    if #lines == 0 then table.insert(lines, L("roles.none")) end
    return table.concat(lines, "\n"), total
end

local System_Boot_Error = nil

local function ValidateConfig()
    local token = DiscordBotToken
    if not token or token == "" or token:find("REPLACE_ME") or token == "INVALID" or token == "YOUR_TOKEN" then
        System_Boot_Error = L("boot.token_missing")
        SystemLog("ERROR", "Discord bot token is not configured. Set convar: setr nexdev_queue_bot_token \"YOUR_BOT_TOKEN_HERE\".")
        return false
    end
    local guild = Config.Server.DiscordServerID
    if not guild or guild == "" or guild:find("REPLACE_ME") then
        System_Boot_Error = L("boot.guild_missing")
        SystemLog("ERROR", "Config.Server.DiscordServerID is still a placeholder. Edit config.lua.")
        return false
    end
    return true
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Discord live feed (admin channel)
-- ──────────────────────────────────────────────────────────────────────────────

function UpdateGuildCache()
    PerformHttpRequest(
        "https://discord.com/api/v9/guilds/" .. Config.Server.DiscordServerID .. "?with_counts=true",
        function(code, res)
            if code == 200 then Guild_Cache = json.decode(res) end
        end,
        "GET", nil,
        { Authorization = "Bot " .. DiscordBotToken }
    )
end

function DispatchLiveFeed()
    UpdateHostnameTag()
    if not Config.Server.EnableLiveFeed or not Config.Server.LiveFeedChannelID then return end

    local sorted, queueListText, count = {}, "", 0
    for _, v in pairs(Queue_Database) do table.insert(sorted, v) end
    table.sort(sorted, function(a, b) return a.priority > b.priority end)

    for _, data in ipairs(sorted) do
        count = count + 1
        queueListText = queueListText .. L("livefeed.row", count, data.name, data.discordName or "N/A", data.priority) .. "\n"
    end
    if queueListText == "" then queueListText = L("livefeed.empty") end

    local embed = { {
        ["title"]       = L("livefeed.title"),
        ["description"] = L("livefeed.description"),
        ["color"]       = 5763719,
        ["fields"] = {
            { ["name"] = L("livefeed.waitlist_size"), ["value"] = tostring(count) .. " " .. L("livefeed.players_suffix"), ["inline"] = true },
            { ["name"] = L("livefeed.gate_status"),   ["value"] = System_Gate_Locked and L("livefeed.busy") or L("livefeed.open"), ["inline"] = true },
            { ["name"] = L("livefeed.theme"),         ["value"] = "`" .. (Config.Interface.Theme or "classic") .. "`", ["inline"] = true },
            { ["name"] = L("livefeed.current_queue"), ["value"] = queueListText,                                       ["inline"] = false }
        },
        ["footer"] = { ["text"] = L("livefeed.footer_updated", os.date("%H:%M:%S")) }
    } }

    local method = Live_Message_ID and "PATCH" or "POST"
    local url    = "https://discord.com/api/v9/channels/" .. Config.Server.LiveFeedChannelID .. "/messages"
    if Live_Message_ID then url = url .. "/" .. Live_Message_ID end

    PerformHttpRequest(url, function(code, res)
        if code == 200 or code == 201 then
            local data = json.decode(res)
            Live_Message_ID = data.id
        end
    end, method, json.encode({ embeds = embed }), {
        ['Content-Type']  = 'application/json',
        ['Authorization'] = "Bot " .. DiscordBotToken
    })
end

local function CleanLiveFeedChannel()
    local url = "https://discord.com/api/v9/channels/" .. Config.Server.LiveFeedChannelID .. "/messages"
    PerformHttpRequest(url, function(code, res)
        if code == 200 then
            local messages = json.decode(res)
            for _, msg in ipairs(messages) do
                PerformHttpRequest(url .. "/" .. msg.id, function() end, "DELETE", "", {
                    ['Authorization'] = "Bot " .. DiscordBotToken
                })
            end
            SetTimeout(2000, function() DispatchLiveFeed() end)
        end
    end, "GET", "", { ['Authorization'] = "Bot " .. DiscordBotToken })
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Persistence
-- ──────────────────────────────────────────────────────────────────────────────

function SaveQueueToDatabase()
    SetResourceKvp("nexdev_queue_cache", json.encode({ timestamp = os.time(), queue = Queue_Database }))
end

function LoadQueueFromDatabase()
    local raw = GetResourceKvpString("nexdev_queue_cache")
    if raw then
        local decoded = json.decode(raw)
        if decoded and decoded.timestamp and (os.time() - decoded.timestamp) < (Config.Server.DataExpiry or 600) then
            Queue_Database = decoded.queue or {}
        end
    end
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Player connect flow
-- ──────────────────────────────────────────────────────────────────────────────

AddEventHandler('playerJoining', function()
    local _src = source
    if Queue_Database[_src] then
        Queue_Database[_src] = nil
        DispatchLiveFeed()
    end
end)

local function ShowLoadingPhase(defer, phase, subtext)
    local card = BuildLoadingCard(
        Config.Interface.ServerIcon,
        Config.Interface.LoadingGif,
        phase, subtext
    )
    defer.presentCard(json.encode(card))
end

AddEventHandler("playerConnecting", function(name, kick, defer)
    local _src = source
    defer.defer()

    -- Wait up to ~30s for boot, then surface a clear error instead of hanging forever.
    local waited = 0
    while not System_Boot_Complete do
        if System_Boot_Error then defer.done(System_Boot_Error) return end
        Wait(500); waited = waited + 500
        if waited >= 30000 then
            defer.done(L("boot.still_booting"))
            return
        end
    end

    -- ── Phase 1: Establishing connection ──────────────────────────────────
    ShowLoadingPhase(defer,
        L("connect.phase_connecting_title"),
        L("connect.phase_connecting_sub"))
    Wait(800)

    local discordId
    for i = 0, GetNumPlayerIdentifiers(_src) - 1 do
        local id = GetPlayerIdentifier(_src, i)
        if id and id:find("discord:") then discordId = id:sub(9) break end
    end
    if not discordId then
        defer.done(L("connect.discord_required"))
        return
    end

    for existingSrc, data in pairs(Queue_Database) do
        if data.discordId == discordId or existingSrc == _src then
            Queue_Database[existingSrc] = nil
        end
    end

    -- Fetch member data and await the response so we can run the loading
    -- sequence sequentially around it.
    local memberPromise = promise.new()
    PerformHttpRequest(
        "https://discord.com/api/v9/guilds/" .. Config.Server.DiscordServerID .. "/members/" .. discordId,
        function(code, res)
            memberPromise:resolve({ code = code, res = res })
        end,
        "GET", nil,
        { Authorization = "Bot " .. DiscordBotToken }
    )
    local result = Citizen.Await(memberPromise)
    if result.code ~= 200 then
        defer.done(L("connect.verification_failed"))
        return
    end
    local data = json.decode(result.res)

    -- ── Phase 2: Checking roles and priority ──────────────────────────────
    ShowLoadingPhase(defer,
        L("connect.phase_roles_title"),
        L("connect.phase_roles_sub"))
    Wait(800)

    local discordTag = (data.user and (data.user.global_name or data.user.username)) or L("card.unknown")
    local avatarUrl = (data.user and data.user.avatar)
        and ("https://cdn.discordapp.com/avatars/" .. discordId .. "/" .. data.user.avatar .. ".png")
        or Config.Interface.DefaultAvatar

    local whitelist     = Config.Whitelist or {}
    local whitelistOn   = whitelist.Enabled == true
    local whitelistRoles = whitelist.Roles or {}
    local bypassRoles   = Config.Permissions.BypassRoles   or {}
    local priorityMap   = Config.Permissions.PriorityLevels or {}

    local totalPoints = 0
    local canJoin     = (not whitelistOn) or (#whitelistRoles == 0)
    local canBypass   = false

    for _, rid in pairs(data.roles or {}) do
        if not canJoin then
            for _, req in ipairs(whitelistRoles) do if rid == req then canJoin = true break end end
        end
        if not canBypass then
            for _, byp in ipairs(bypassRoles) do if rid == byp then canBypass = true break end end
        end
        local p = priorityMap[rid]
        if p then totalPoints = totalPoints + p end
    end
    -- Bypass roles override the whitelist (staff can always join).
    if not canJoin and not canBypass then
        defer.done(whitelist.KickMessage or L("connect.whitelist_only"))
        return
    end

    local effectivePriority = canBypass and 999999 or totalPoints

    Queue_Database[_src] = {
        name        = name,
        discordId   = discordId,
        discordName = discordTag,
        priority    = effectivePriority,
        avatar      = avatarUrl,
        roles       = data.roles or {},
        start       = os.time()
    }
    DispatchLiveFeed()

    -- ── Phase 3: All checks passed ────────────────────────────────────────
    ShowLoadingPhase(defer,
        L("connect.phase_passed_title"),
        L("connect.phase_passed_sub"))
    Wait(800)

    local roleText  = BuildRoleBreakdown(data.roles)
    local waitDuration = math.random(30, 60)
    local startTime = os.time()
    local statusMessages = L("status_messages")

            Citizen.CreateThread(function()
                local viewMode = "main"

                while Queue_Database[_src] do
                    local elapsedSec = os.time() - startTime

                    -- recompute position
                    local sorted = {}
                    for k, v in pairs(Queue_Database) do
                        table.insert(sorted, { id = k, p = v.priority, t = v.start })
                    end
                    table.sort(sorted, function(a, b)
                        if a.p ~= b.p then return a.p > b.p end
                        return a.t < b.t
                    end)
                    local pos = 0
                    for i, p in ipairs(sorted) do if p.id == _src then pos = i break end end

                    -- Build the wait list shown by the "Wait List" page.
                    -- Cap to keep the AdaptiveCard payload reasonable.
                    local WAITLIST_CAP = 25
                    local waitlist = {}
                    for i, entry in ipairs(sorted) do
                        if i > WAITLIST_CAP then break end
                        local d = Queue_Database[entry.id]
                        if d then
                            table.insert(waitlist, {
                                pos    = i,
                                name   = d.discordName or d.name or L("card.unknown"),
                                tier   = ResolveTier(d.roles),
                                points = d.priority,
                                avatar = d.avatar,
                                self   = entry.id == _src
                            })
                        end
                    end

                    local ctx = {
                        title          = Config.Interface.Title,
                        subtitle       = Config.Interface.ServerShortName,
                        header         = Config.Interface.Header,
                        banner         = Config.Interface.BannerImage,
                        boardingPass   = Config.BoardingPass,
                        brandIcon      = Config.Interface.ServerIcon,
                        brandIconData  = NexBrandIconData,
                        avatar         = avatarUrl,
                        discordTag     = discordTag,
                        position       = pos,
                        queueSize      = #sorted,
                        priorityPoints = effectivePriority,
                        tierName       = ResolveTier(data.roles),
                        elapsed        = FormatElapsed(elapsedSec),
                        statusMessage  = statusMessages[math.random(1, #statusMessages)],
                        loadingGif     = Config.Interface.LoadingGif,
                        defaultAvatar  = Config.Interface.DefaultAvatar,
                        buttons        = Config.Interface.Buttons,
                        waitlist       = waitlist,
                        waitlistTotal  = #sorted,
                        labels = {
                            position       = Config.Interface.PosLabel,
                            priority       = Config.Interface.PrioLabel,
                            time           = Config.Interface.TimeLabel,
                            tier           = Config.Interface.TierLabel,
                            statusQueue    = Config.Interface.StatusQueue,
                            statusBoarding = Config.Interface.StatusBoarding
                        },
                        roleText = roleText
                    }

                    -- Gate check runs every iteration regardless of view.
                    local currentPlayers = GetNumPlayerIndices()
                    local effectiveMaxSlots = GetConvarInt("sv_maxclients", 32) - (Config.Server.ReservedSlots or 0)
                    local serverHasRoom = currentPlayers < effectiveMaxSlots
                    local elapsedSinceJoin = os.time() - startTime
                    local fastTrackWait = Config.Server.EmptyQueueWait or 2
                    local aloneInQueue = (#sorted <= 1)

                    if pos == 1 and serverHasRoom and (
                        elapsedSinceJoin >= waitDuration or
                        (aloneInQueue and elapsedSinceJoin >= fastTrackWait)
                    ) then
                        break
                    end

                    if viewMode == "waitlist" then
                        -- Static waitlist page. No clock tick, doesn't auto-refresh.
                        local card = BuildWaitlistPage(ctx)
                        defer.presentCard(json.encode(card), function(submit)
                            if submit and submit.nexdev_action == "show_main" then
                                viewMode = "main"
                            end
                        end)
                        -- Park up to 30s waiting for ← Back. After that, the outer
                        -- loop re-runs the gate check and re-renders this page
                        -- (which pulls fresh positions).
                        for _ = 1, 60 do
                            if viewMode ~= "waitlist" or not Queue_Database[_src] then break end
                            Wait(500)
                        end
                    else
                        -- Main themed card. Refreshes every RefreshRate ms.
                        local card = BuildNexCard(Config.Interface.Theme or "classic", ctx)
                        defer.presentCard(json.encode(card), function(submit)
                            if submit and submit.nexdev_action == "show_waitlist" then
                                viewMode = "waitlist"
                            end
                        end)
                        Wait(Config.Server.RefreshRate or 1000)
                    end
                end

                if Queue_Database[_src] then
                    Queue_Database[_src] = nil
                    DispatchLiveFeed()
                    defer.done()

                    Citizen.CreateThread(function()
                        Wait(Config.Server.HaltDuration * 1000)
                        if System_Gate_Owner == _src then
                            System_Gate_Locked = false
                            System_Gate_Owner  = nil
                            DispatchLiveFeed()
                        end
                    end)
                end
            end)
end)

AddEventHandler("playerDropped", function()
    local _src = source
    if Queue_Database[_src] then
        Queue_Database[_src] = nil
        DispatchLiveFeed()
    end
    if System_Gate_Owner == _src then
        System_Gate_Locked = false
        System_Gate_Owner  = nil
        DispatchLiveFeed()
    end
    SaveQueueToDatabase()
end)

-- ──────────────────────────────────────────────────────────────────────────────
-- Boot
-- ──────────────────────────────────────────────────────────────────────────────

Citizen.CreateThread(function()
    DiscordBotToken = ResolveDiscordBotToken()
    LoadQueueFromDatabase()

    -- Validate the configured theme; fall back to classic if unknown.
    local validThemes = {}
    for _, t in ipairs(NEX_THEME_LIST or {}) do validThemes[t] = true end
    if not validThemes[Config.Interface.Theme] then
        SystemLog("ERROR", ("Unknown theme '%s'. Falling back to 'classic'. Valid: %s")
            :format(tostring(Config.Interface.Theme), table.concat(NEX_THEME_LIST or {}, ", ")))
        Config.Interface.Theme = "classic"
    else
        SystemLog("INFO", "Theme active: " .. Config.Interface.Theme)
    end

    if not ValidateConfig() then return end

    local success, attempts, lastCode = false, 0, nil
    while not success and attempts < 3 do
        attempts = attempts + 1
        local p = promise.new()
        PerformHttpRequest(
            "https://discord.com/api/v9/guilds/" .. Config.Server.DiscordServerID .. "/roles",
            function(code, res)
                lastCode = code
                if code == 200 then
                    local roles = json.decode(res)
                    for _, role in ipairs(roles) do Role_Cache[role.id] = role.name end
                    success = true
                    p:resolve(true)
                else
                    p:resolve(false)
                end
            end,
            "GET", nil,
            { Authorization = "Bot " .. DiscordBotToken }
        )
        Citizen.Await(p)
        if not success then
            SystemLog("ERROR", ("Failed to fetch Discord roles (HTTP %s, attempt %d/3). Retrying in 15s.")
                :format(tostring(lastCode), attempts))
            Wait(15000)
        end
    end

    if not success then
        if lastCode == 401 then
            System_Boot_Error = L("boot.token_rejected")
        elseif lastCode == 404 then
            System_Boot_Error = L("boot.guild_not_found")
        elseif lastCode == 403 then
            System_Boot_Error = L("boot.bot_forbidden")
        else
            System_Boot_Error = L("boot.discord_unreachable", tostring(lastCode))
        end
        SystemLog("ERROR", System_Boot_Error)
        return
    end

    -- Capture the original sv_hostname once so we can prefix it with the
    -- live queue count. Strip any pre-existing "[N] " tag in case the
    -- resource was restarted mid-session.
    System_Base_Hostname = (GetConvar("sv_hostname", "FXServer")):gsub("^%[%d+%]%s*", "")
    UpdateHostnameTag()

    -- Prefetch the server icon as an embedded data URI for the boarding-pass
    -- watermark. An SVG rendered as an <img> (which is how the connect card
    -- draws it) can't fetch remote URLs, so the bytes must be inlined. This is
    -- best-effort: on failure the ticket falls back to the drawn globe.
    if Config.Interface.Theme == "boardingpass"
       and (Config.BoardingPass and Config.BoardingPass.Watermark or "icon") == "icon"
       and Config.Interface.ServerIcon and Config.Interface.ServerIcon ~= "" then
        local iconUrl = Config.Interface.ServerIcon
        local ip = promise.new()
        PerformHttpRequest(iconUrl, function(code, body)
            if code == 200 and body and #body > 0 then ip:resolve(body) else ip:resolve(nil) end
        end, "GET")
        local iconBody = Citizen.Await(ip)
        if iconBody then
            local mime, lower = "image/png", iconUrl:lower()
            if     lower:find("%.jpe?g") then mime = "image/jpeg"
            elseif lower:find("%.gif")   then mime = "image/gif"
            elseif lower:find("%.webp")  then mime = "image/webp" end
            NexBrandIconData = "data:" .. mime .. ";base64," .. NexB64(iconBody)
            SystemLog("SUCCESS", "Boarding-pass watermark icon cached.")
        else
            SystemLog("INFO", "Could not fetch ServerIcon for watermark; using globe fallback.")
        end
    end

    UpdateGuildCache()
    CleanLiveFeedChannel()
    Wait(3000)
    System_Boot_Complete = true
    SystemLog("SUCCESS", "NEX.dev Queue is online.")
    DispatchLiveFeed()

    while true do
        Wait(30000)
        UpdateGuildCache()
        SaveQueueToDatabase()
        DispatchLiveFeed()
    end
end)

-- ──────────────────────────────────────────────────────────────────────────────
-- Public exports (NEX-prefixed; legacy T-prefixed exports kept as aliases)
-- ──────────────────────────────────────────────────────────────────────────────

local function getQueueCount()
    local count = 0
    for _ in pairs(Queue_Database) do count = count + 1 end
    return count
end

local function getQueueFullList()
    local list = {}
    for src, data in pairs(Queue_Database) do
        table.insert(list, {
            source     = src,
            name       = data.name,
            discordTag = data.discordName,
            priority   = data.priority,
            waitTime   = os.time() - data.start,
            avatar     = data.avatar,
            roleIds    = data.roles or {}
        })
    end
    table.sort(list, function(a, b) return a.priority > b.priority end)
    return list
end

local function getPlayerStatus(src)
    local player = Queue_Database[src]
    if not player then return nil end
    return {
        source     = src,
        name       = player.name,
        discordTag = player.discordName,
        priority   = player.priority,
        startTime  = player.start,
        totalWait  = os.time() - player.start,
        avatar     = player.avatar,
        roleIds    = player.roles or {}
    }
end

exports('GetNexQueueCount',    getQueueCount)
exports('GetNexQueueFullList', getQueueFullList)
exports('GetPlayerNexStatus',  getPlayerStatus)
exports('GetNexThemeList',     function() return NEX_THEME_LIST end)
exports('GetNexActiveTheme',   function() return Config.Interface.Theme end)
exports('SetNexActiveTheme',   function(themeName)
    for _, t in ipairs(NEX_THEME_LIST) do
        if t == themeName then
            Config.Interface.Theme = themeName
            SystemLog("INFO", "Theme changed at runtime to: " .. themeName)
            return true
        end
    end
    return false
end)

-- Back-compat aliases (older scripts may still call these names)
exports('GetTQueueCount',    getQueueCount)
exports('GetTQueueFullList', getQueueFullList)
exports('GetPlayerTStatus',  getPlayerStatus)

exports('CheckEqual',         function(val1, val2) return val1 == val2 end)
exports('GetDiscordName',     function(src) return Queue_Database[src] and Queue_Database[src].discordName or "Unknown" end)
exports('GetDiscordAvatar',   function(src) return Queue_Database[src] and Queue_Database[src].avatar or nil end)
exports('GetDiscordNickname', function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return data and data.nick or nil
end)
exports('GetDiscordRoles',    function(src) return Queue_Database[src] and Queue_Database[src].roles or {} end)
exports('GetDiscordEmail',    function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return (data and data.user and data.user.email) or "Scope Missing"
end)
exports('IsDiscordEmailVerified', function(src)
    local data = Queue_Database[src] and Queue_Database[src].rawDiscordData
    return (data and data.user and data.user.verified) or false
end)
exports('GetGuildName',              function() return Guild_Cache.name or "NEX Server" end)
exports('GetGuildDescription',       function() return Guild_Cache.description or "" end)
exports('GetGuildMemberCount',       function() return Guild_Cache.approximate_member_count or 0 end)
exports('GetGuildOnlineMemberCount', function() return Guild_Cache.approximate_presence_count or 0 end)
exports('GetGuildRoleList',          function() return Role_Cache end)
exports('GetGuildIcon', function()
    if not Guild_Cache.icon then return nil end
    return string.format("https://cdn.discordapp.com/icons/%s/%s.png", Config.Server.DiscordServerID, Guild_Cache.icon)
end)
exports('GetGuildSplash', function()
    if not Guild_Cache.splash then return nil end
    return string.format("https://cdn.discordapp.com/splashes/%s/%s.png", Config.Server.DiscordServerID, Guild_Cache.splash)
end)

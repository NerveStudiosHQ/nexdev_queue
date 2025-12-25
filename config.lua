Config = {
    Server = {
        DiscordServerID = "1403391537286479952", 
        DiscordBotToken = GetConvar("discord_bot_token", "INVALID"), 
        MaxSlots = 48,
        HaltDuration = 30,
        RefreshRate = 1000,
        
        LiveFeedChannelID = "1452725815799189756", 
        EnableLiveFeed = true,
        
        SaveFrequency = 5000,
        DataExpiry = 600,
        DebugMode = true 
    },

    Interface = {
        Title = "Illusion Queue",
        LoadingGif = "https://s6.gifyu.com/images/bpsxX.gif",
        AvatarSize = "Small",
        PrimarySize = "Medium",    
        ThemeColor = "Accent", 
        Header = "Illusion Queue System",
        Footer = "VIRTUAL SLOT ENFORCEMENT ACTIVE",
        PosLabel = "Queue Position",
        PrioLabel = "Active Priority Rank",
        TimeLabel = "Wait Duration",
        StatusQueue = "In Priority Queue"
    },

    Permissions = {
        RequiredRoles = { "1433186337149947986" },
        PriorityLevels = { 
            ['1432585480834383892'] = 100000, 
            ['1432585910121136229'] = 50000, 
            ['1432588165591470111'] = 1000, 
            ['1443539456614207538'] = 1500, 
            ['1432588487583989811'] = 2500, 
            ['1432588645986074624'] = 5000, 
            ['1432588784360489021'] = 8500, 
            ['1437949673997598720'] = 40754, 
            ['1432587689919647915'] = 0
        },
        BypassRoles = { "1359223225443160346" }
    }
}
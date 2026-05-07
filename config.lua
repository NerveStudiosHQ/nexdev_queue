-- ════════════════════════════════════════════════════════════════════════════
--   NEX Queue — Configuration
-- ════════════════════════════════════════════════════════════════════════════
--   Quick start
--     1.  Set your Discord bot token via server convar:
--             set discord_bot_token "YOUR_BOT_TOKEN_HERE"
--         (do NOT paste the token into this file)
--     2.  Replace every "REPLACE_ME_*" placeholder below with the matching
--         Discord ID from your guild (enable Discord Developer Mode → right
--         click → Copy ID).
--     3.  Pick a Theme from the list under Interface.Theme.
--     4.  Restart the resource.
-- ════════════════════════════════════════════════════════════════════════════

Config = {}

-- ────────────────────────────────────────────────────────────────────────────
--  Server / runtime
-- ────────────────────────────────────────────────────────────────────────────
Config.Server = {
    -- REQUIRED. Your Discord guild (server) ID.
    DiscordServerID  = "REPLACE_ME_GUILD_ID",

    -- REQUIRED. Read from the `discord_bot_token` convar; never hardcode.
    DiscordBotToken  = GetConvar("discord_bot_token", "INVALID"),

    -- Slots reserved off the top of `sv_maxclients` (e.g. set this to 2 to
    -- keep 2 slots free for staff bypass). Leave at 0 to use every slot.
    -- The queue automatically reads sv_maxclients from your server.cfg —
    -- you do NOT set the player cap here.
    ReservedSlots    = 0,

    -- After a player joins, how long (in seconds) the slot stays "reserved"
    -- so the next queued player has time to load in.
    HaltDuration     = 30,

    -- How often (ms) the queue card refreshes for a waiting player.
    RefreshRate      = 1000,

    -- How often (ms) the queue snapshot is persisted to KVP storage.
    SaveFrequency    = 5000,

    -- Stale snapshots older than this (in seconds) are discarded on boot.
    DataExpiry       = 600,

    -- ── Optional: live waitlist embed posted to a Discord channel ────────
    -- Set EnableLiveFeed = true and provide a channel ID. The bot must
    -- have View Channel + Send Messages + Manage Messages permissions.
    EnableLiveFeed   = false,
    LiveFeedChannelID = "REPLACE_ME_CHANNEL_ID",

    -- Print verbose diagnostics to the server console. Disable in production.
    DebugMode        = true
}

-- ────────────────────────────────────────────────────────────────────────────
--  Interface / branding (text shown on the Adaptive Card the player sees)
-- ────────────────────────────────────────────────────────────────────────────
Config.Interface = {
    -- ── Branding ────────────────────────────────────────────────────────
    ServerName      = "Your Server Name",       -- full name (used in disclaimer)
    ServerShortName = "YOUR RP",                -- short name (boarding-pass / factset themes)
    Title           = "NEX Queue",              -- card title bar
    Header          = "Priority Queue",         -- header text on classic theme
    Footer          = "Disclaimer: UI above has been provided by the server and is not part of the FiveM UI",
    Disclaimer      = "You are waiting in line to join %s. Tired of waiting? Visit our website by clicking the button below to boost your position in the queue.",

    -- ── Visuals ─────────────────────────────────────────────────────────
    -- Wide banner shown at the top of most themes. Leave "" to hide.
    BannerImage     = "",

    -- Loading spinner used by the classic theme.
    LoadingGif      = "https://i.imgur.com/llF5iyg.gif",

    -- Avatar shown when a player has no Discord avatar set.
    DefaultAvatar   = "https://i.imgur.com/T7eE2sB.png",

    AvatarSize      = "Small",   -- Small | Medium | Large

    -- ── Theme ───────────────────────────────────────────────────────────
    -- One of: classic | banner | factset | boardingpass | compactbar | minimal | neon | stealth
    Theme           = "classic",

    -- ── Labels (shown on cards, translate freely) ───────────────────────
    PosLabel        = "Position",
    PrioLabel       = "Priority",
    TimeLabel       = "Time",
    TierLabel       = "Tier",
    StatusQueue     = "In Priority Queue",
    StatusBoarding  = "Now Boarding",

    -- ── Action buttons rendered at the bottom of every theme ────────────
    -- Set url to "" to hide an individual button. Set Buttons = {} to hide all.
    Buttons = {
        { title = "Shop",      url = "https://your-shop.tebex.io/"   },
        { title = "Discord",   url = "https://discord.gg/your-invite" },
        { title = "Wait List", url = "https://your-website.com/queue" }
    }
}

-- ────────────────────────────────────────────────────────────────────────────
--  Discord roles → Tier label
--  Used by every theme that displays a tier (Diamond Tier, Gold Tier, etc.).
--  Order = priority. The first entry whose role the player holds wins.
--  Put your highest-status tier first.
-- ────────────────────────────────────────────────────────────────────────────
Config.Tiers = {
    -- { name = "Diamond Tier",  role = "REPLACE_ME_DIAMOND_ROLE_ID"  },
    -- { name = "Platinum Tier", role = "REPLACE_ME_PLATINUM_ROLE_ID" },
    -- { name = "Gold Tier",     role = "REPLACE_ME_GOLD_ROLE_ID"     },
    -- { name = "Silver Tier",   role = "REPLACE_ME_SILVER_ROLE_ID"   },
    -- { name = "Bronze Tier",   role = "REPLACE_ME_BRONZE_ROLE_ID"   },
}

-- Fallback tier label shown when the player holds none of the roles above.
Config.DefaultTier = "Standard"

-- ────────────────────────────────────────────────────────────────────────────
--  Permissions
--  Every gate in this script is keyed on Discord guild role IDs.
-- ────────────────────────────────────────────────────────────────────────────
Config.Permissions = {
    -- Players must hold at least ONE of these roles to be allowed past the queue.
    -- Leave the table empty (`{}`) to allow everyone (open server).
    RequiredRoles = {
        -- "REPLACE_ME_WHITELIST_ROLE_ID",
    },

    -- Holders of any of these roles bypass the queue entirely.
    -- Typical use: staff / owner roles.
    BypassRoles = {
        -- "REPLACE_ME_STAFF_ROLE_ID",
    },

    -- Discord role ID → priority points. A player's effective priority is
    -- the SUM of points across every matching role they hold. Higher = served sooner.
    -- These points only affect queue ordering — the *display* tier comes from
    -- Config.Tiers above, not from this number.
    PriorityLevels = {
        -- ["REPLACE_ME_DIAMOND_ROLE_ID"]  = 8500,
        -- ["REPLACE_ME_PLATINUM_ROLE_ID"] = 5000,
        -- ["REPLACE_ME_GOLD_ROLE_ID"]     = 2500,
        -- ["REPLACE_ME_SILVER_ROLE_ID"]   = 1500,
        -- ["REPLACE_ME_BRONZE_ROLE_ID"]   = 1000,
    }
}

-- ════════════════════════════════════════════════════════════════════════════
--   NEX.dev Queue — Configuration
-- ════════════════════════════════════════════════════════════════════════════
--   Quick start
--     1.  Set your Discord bot token in server.cfg:
--         setr nexdev_queue_bot_token "YOUR_BOT_TOKEN_HERE"
--         The bot must already be a member of your guild.
--     2.  Replace every "REPLACE_ME_*" placeholder below with the matching
--         Discord ID from your guild (enable Discord Developer Mode → right
--         click → Copy ID).
--     3.  Pick a Theme from the list under Interface.Theme.
--     4.  Restart the resource.
--
--   Security note: never store your Discord bot token in resource configs.
--   Keep it in server.cfg as a convar instead.
-- ════════════════════════════════════════════════════════════════════════════

Config = {}

-- ────────────────────────────────────────────────────────────────────────────
--  Language
--  Pick the language used for the queue cards, loading screens and connect
--  messages. The code must match a file in locales/ (e.g. "en" → locales/en.json).
--  Shipped: "en" (English), "es" (Spanish). Add your own by dropping a new
--  locales/<code>.json next to them. Missing keys fall back to English.
--
--  Note: the per-label overrides under Config.Interface below (PosLabel, etc.)
--  still win where set — they let you tweak individual words without editing
--  the locale file.
-- ────────────────────────────────────────────────────────────────────────────
Config.Locale = "en"

-- ────────────────────────────────────────────────────────────────────────────
--  Server / runtime
-- ────────────────────────────────────────────────────────────────────────────
Config.Server = {
    -- REQUIRED. Your Discord guild (server) ID.
    DiscordServerID  = "1392724197410869339",
    -- Replace with your guild ID.

    -- REQUIRED. This is read from server.cfg using:
    -- setr nexdev_queue_bot_token "YOUR_BOT_TOKEN_HERE"
    DiscordBotToken  = "",

    -- Slots reserved off the top of `sv_maxclients` (e.g. set this to 2 to
    -- keep 2 slots free for staff bypass). Leave at 0 to use every slot.
    -- The queue automatically reads sv_maxclients from your server.cfg —
    -- you do NOT set the player cap here.
    ReservedSlots    = 0,

    -- After a player joins, how long (in seconds) the slot stays "reserved"
    -- so the next queued player has time to load in.
    HaltDuration     = 30,

    -- Fast-track: when a player is the ONLY one in the queue (no other
    -- waiters) and the server has room, let them in after this many
    -- seconds instead of the full 30–60s queue wait. Set to 0 for
    -- effectively instant passthrough on an empty queue.
    EmptyQueueWait   = 15,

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
    LiveFeedChannelID = "1460691606243119114",
    -- Replace with your channel ID, in your guild, that your bot is in.

    -- Print verbose diagnostics to the server console. Disable in production.
    DebugMode        = true
}

-- ────────────────────────────────────────────────────────────────────────────
--  Interface / branding (text shown on the Adaptive Card the player sees)
-- ────────────────────────────────────────────────────────────────────────────
Config.Interface = {
    -- ── Branding ────────────────────────────────────────────────────────
    ServerShortName = "NEX RP",                -- short name shown as the card subtitle (boarding-pass / factset / cards)
    Title           = "Queue System",               -- card title bar
    Header          = "Priority Queue",             -- header text on classic theme

    -- ── Visuals ─────────────────────────────────────────────────────────
    -- Wide banner shown at the top of most themes. Leave "" to hide.
    BannerImage     = "https://r2.fivemanage.com/R7IAid9kRm2Lfcw4iVs2o/fivembanner.png",

    -- Square server icon/logo shown in the top-left of every card and on
    -- the Wait List subhead. Use a square image (PNG with transparency
    -- works best, ~128x128).
    ServerIcon      = "https://r2.fivemanage.com/R7IAid9kRm2Lfcw4iVs2o/fivemiconwatermark.png",

    -- Loading spinner used by the classic theme.
    LoadingGif      = "https://i.imgur.com/llF5iyg.gif",

    -- Fallback avatar for queued players who have no Discord avatar set.
    -- (Real player avatars come straight from Discord.)
    DefaultAvatar   = "https://i.imgur.com/T7eE2sB.png",

    AvatarSize      = "Small",   -- Small | Medium | Large

    -- ── Theme ───────────────────────────────────────────────────────────
    -- One of: classic | banner | factset | boardingpass | compactbar | minimal | centered | cards
    Theme           = "boardingpass",

    -- ── Labels (shown on cards, translate freely) ───────────────────────
    PosLabel        = "Position",
    PrioLabel       = "Priority",
    TimeLabel       = "Time",
    TierLabel       = "Tier",
    StatusQueue     = "In Priority Queue",
    StatusBoarding  = "Now Boarding",

    -- ── Action buttons rendered at the bottom of every theme ────────────
    -- Two button kinds:
    --   { title = "...", url = "https://..."  } → opens an external URL
    --   { title = "...", action = "waitlist" } → opens an in-card panel listing
    --                                            the other players in queue
    -- Set Buttons = {} to hide them all.
    Buttons = {
        { title = "Shop",      url    = "https://nexdev.store/" },
        { title = "Discord",   url    = "https://discord.gg/nexdev"   },
        { title = "Wait List", action = "waitlist"                    }
    }
}

-- ────────────────────────────────────────────────────────────────────────────
--  Boarding Pass theme — secondary config
--  Only read when Config.Interface.Theme = "boardingpass". This theme draws a
--  full airline ticket (blue header band, watermark, barcodes, tear-off stub)
--  as a single image, with each player's live queue data baked in. Other
--  themes ignore everything here.
-- ────────────────────────────────────────────────────────────────────────────
Config.BoardingPass = {
    -- Accent colour of the header band and field labels — any "#rrggbb" hex.
    -- A darker shade is derived automatically for the header gradient.
    -- Default is a classic airline-ticket blue.
    AccentColor = "#2f6bd8",

    -- The "FROM" endpoint text (origin). The "TO" endpoint is always your
    -- Config.Interface.ServerShortName.
    OriginName  = "Lobby",

    -- Small label printed above the tier in the header corner box.
    ClassLabel  = "Priority",

    -- Background watermark on the ticket body:
    --   "icon"  → your Config.Interface.ServerIcon (fetched once at boot and
    --             embedded — an SVG shown as an image can't load remote URLs,
    --             so it must be embedded; falls back to the globe if unreachable)
    --   "globe" → a faint globe drawn in SVG (no image needed)
    --   "none"  → clean body, no watermark
    Watermark        = "icon",
    WatermarkOpacity = 0.10,
}

-- ────────────────────────────────────────────────────────────────────────────
--  Discord roles → Tier label
--  Used by every theme that displays a tier (Diamond Tier, Gold Tier, etc.).
--  Order = priority. The first entry whose role the player holds wins.
--  Put your highest-status tier first.
-- ────────────────────────────────────────────────────────────────────────────
Config.Tiers = {
    -- { name = "Diamond Tier",  role = "1504241244962820327"  },
    -- { name = "Platinum Tier", role = "1504241274868469972" },
    -- { name = "Gold Tier",     role = "1504241301091258438"     },
    -- { name = "Silver Tier",   role = "1504241317813948566"   },
    -- { name = "Bronze Tier",   role = "1504241337032118474"   },
}

-- Fallback tier label shown when the player holds none of the roles above.
Config.DefaultTier = "Standard"

-- ────────────────────────────────────────────────────────────────────────────
--  Whitelist
--  Flip Enabled = true to lock the server to Discord-role holders. Any player
--  who does NOT hold one of Roles below will be rejected at connect with
--  KickMessage. Whitelisted players still wait in queue normally.
-- ────────────────────────────────────────────────────────────────────────────
Config.Whitelist = {
    Enabled = false,

    -- Discord role IDs that grant whitelist access. Holding ANY one is enough.
    Roles = {
        -- "REPLACE_ME_WHITELIST_ROLE_ID",
    },

    -- Shown to non-whitelisted players when they try to connect.
    KickMessage = "This server is whitelist only. Join our Discord to apply for access."
}

-- ────────────────────────────────────────────────────────────────────────────
--  Permissions
--  Every gate in this script is keyed on Discord guild role IDs.
-- ────────────────────────────────────────────────────────────────────────────
Config.Permissions = {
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
        -- ["1504241244962820327"] = 8500,  -- Diamond
        -- ["1504241274868469972"] = 5000,  -- Platinum
        -- ["1504241301091258438"] = 2500,  -- Gold
        -- ["1504241317813948566"] = 1500,  -- Silver
        -- ["1504241337032118474"] = 1000,  -- Bronze
    }
}

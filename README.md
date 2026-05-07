# NEX Queue

Advanced Discord priority queue for FiveM with 8+ customizable card themes.

---

## Install

1. Drop the `nex_queue` folder into your `resources` directory.
2. Add to `server.cfg`:
   ```
   set discord_bot_token "YOUR_BOT_TOKEN_HERE"
   ensure nex_queue
   ```
3. Invite your Discord bot to your guild with the **View Channels**, **Send Messages**, **Manage Messages**, and **Read Member List** permissions.

## Configure

Open `config.lua` (in the resource root) and replace every `REPLACE_ME_*` placeholder:

| Field | What to paste |
|---|---|
| `Config.Server.DiscordServerID` | Your Discord guild ID |
| `Config.Server.LiveFeedChannelID` | (optional) channel ID for the live waitlist embed |
| `Config.Permissions.RequiredRoles` | Whitelist role IDs — leave `{}` for an open server |
| `Config.Permissions.BypassRoles` | Staff/owner role IDs that skip the queue |
| `Config.Permissions.PriorityLevels` | `["roleId"] = points` map for queue ordering |
| `Config.Tiers` | Discord role → display tier (Diamond, Gold, …) |

Then edit `Config.Interface` to match your branding (`ServerName`, `Title`, `BannerImage`, `Buttons`).

> Tip: enable Discord Developer Mode → right-click → **Copy ID** to grab any role/guild/channel ID.

## Themes

Pick one with `Config.Interface.Theme = "..."`:

| Theme | Look |
|---|---|
| `classic` | Centered card, 3-column metrics row |
| `banner` | Wide banner + emoji status list |
| `factset` | "Connecting to" header + fact table |
| `boardingpass` | Boarding-pass aesthetic with origin → destination |
| `compactbar` | Avatar+name left, action buttons right |
| `minimal` | Plain "You are in the queue" rows |
| `neon` | Accent-colored stats with role breakdown |
| `stealth` | Text-only, no banner |

Restart the resource after changing the theme.

## Runtime exports

```lua
exports.nex_queue:GetNexQueueCount()        -- total players in queue
exports.nex_queue:GetNexQueueFullList()     -- sorted list of waiters
exports.nex_queue:GetPlayerNexStatus(src)   -- per-player snapshot
exports.nex_queue:GetNexThemeList()         -- list of valid theme names
exports.nex_queue:SetNexActiveTheme("neon") -- swap themes without restart
```

## Support

For issues or customization help, contact **NEX Development | Donk** via your purchase channel.

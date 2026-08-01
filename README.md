# nexdev_queue

Advanced Discord priority queue for FiveM with 8+ customizable card themes.

---

## Install

1. Drop the `nexdev_queue` folder into your `resources` directory.
2. Add `ensure nexdev_queue` to your `server.cfg`.
3. Invite your Discord bot to your guild with the **View Channels**, **Send Messages**, **Manage Messages**, and **Read Member List** permissions.
4. Paste the bot token into `Config.Server.DiscordBotToken` in `config.lua`.

## Configure

Open `config.lua` (in the resource root) and replace every `REPLACE_ME_*` placeholder:

| Field | What to paste |
|---|---|
| `Config.Server.DiscordServerID` | Your Discord guild ID |
| `Config.Server.LiveFeedChannelID` | (optional) channel ID for the live waitlist embed |
| `Config.Whitelist.Enabled` | `true` to lock the server to whitelisted Discord roles |
| `Config.Whitelist.Roles` | Whitelist role IDs (any one grants access) |
| `Config.Permissions.BypassRoles` | Staff/owner role IDs that skip the queue (and the whitelist) |
| `Config.Permissions.PriorityLevels` | `["roleId"] = points` map for queue ordering |
| `Config.Tiers` | Discord role → display tier (Diamond, Gold, …) |

Then edit `Config.Interface` to match your branding (`ServerShortName`, `Title`, `BannerImage`, `Buttons`).

> Tip: enable Discord Developer Mode → right-click → **Copy ID** to grab any role/guild/channel ID.

### Boarding-pass extras

The `boardingpass` theme draws a full airline ticket — blue header band, watermark, real barcodes, dashed perforation and a tear-off stub — as a single SVG image with each player's live queue data baked in (passenger = Discord name, from → to = Lobby → your server, position/flight/priority/date, tier in the corner). The card renders on the FiveM connect screen (CEF), which draws SVG natively. Tune it with `Config.BoardingPass`:

| Field | What it does |
|---|---|
| `AccentColor` | Header band + label colour (`#rrggbb`). A darker gradient shade is derived automatically. |
| `OriginName` | The `FROM` text (origin). `TO` is always your `ServerShortName`. |
| `ClassLabel` | Small label above the tier in the header corner (e.g. `Priority`). |
| `Watermark` / `WatermarkOpacity` | Body watermark: `"icon"` (your `ServerIcon`, embedded at boot), `"globe"` (drawn, no image), or `"none"`. Falls back to the globe if the icon can't be fetched. |

## Themes

Pick one with `Config.Interface.Theme = "..."`:

| Theme | Look |
|---|---|
| `classic` | Centered server hero icon + 3-column metrics row |
| `banner` | Wide banner inside card + centered emoji bullet status |
| `factset` | "Connecting to" subhead + tabular FactSet |
| `boardingpass` | Airline ticket — banner + Origin ✈ Destination + flight stat grid + barcode (see `Config.BoardingPass`) |
| `compactbar` | Avatar+name+inline buttons row, bullet list with right-aligned values |
| `minimal` | Plain "You are in the queue!" + 3 short text rows |
| `centered` | Hero identity card — name dominant, bold position |
| `cards` | Three separated stat tiles (emphasis containers) |

Restart the resource after changing the theme.

## Runtime exports

```lua
exports.nexdev_queue:GetNexQueueCount()        -- total players in queue
exports.nexdev_queue:GetNexQueueFullList()     -- sorted list of waiters
exports.nexdev_queue:GetPlayerNexStatus(src)   -- per-player snapshot
exports.nexdev_queue:GetNexThemeList()         -- list of valid theme names
exports.nexdev_queue:SetNexActiveTheme("neon") -- swap themes without restart
```

## Support

For issues or customization help, contact us in a ticket at https://discord.gg/nexdev !

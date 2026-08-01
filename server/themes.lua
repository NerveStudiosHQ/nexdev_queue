-- NEX.dev Queue — Theme Library
-- Each theme returns an AdaptiveCard 1.5 body. Themes receive a `ctx` table:
--   ctx.title            string  Card title (server brand)
--   ctx.subtitle         string  Server short name / sub-brand
--   ctx.header           string  Long header text (e.g. "<Server> Queue")
--   ctx.banner           string  Banner image url (only shown by `banner`/`compactbar`)
--   ctx.boardingPass     table   Boarding-pass secondary config (banner + SVG accents)
--   ctx.brandIcon        string  Server logo url (hero/subhead icon for themes that use one)
--   ctx.avatar           string  Connecting player's Discord avatar url
--   ctx.discordTag       string  Player discord display name
--   ctx.position         number  Queue position (1-based)
--   ctx.queueSize        number  Total players in queue
--   ctx.priorityPoints   number  Total priority points
--   ctx.tierName         string  Resolved tier name (Diamond, Gold, ...)
--   ctx.elapsed          string  Pretty-printed elapsed time (e.g. "1:09s")
--   ctx.statusMessage    string  Rotating status line ("Synchronizing data...")
--   ctx.loadingGif       string  Loading gif url
--   ctx.defaultAvatar    string  Fallback avatar for waitlist rows
--   ctx.buttons          table   List of {title, url} or {title, action}
--   ctx.labels           table   { position, priority, time, tier, statusQueue, statusBoarding }
--   ctx.roleText         string  Newline-joined role list
--   ctx.waitlist         table   List of {pos, name, tier, points, avatar, self}
--   ctx.waitlistTotal    number  Total queue size

NexThemes = {}

-- ──────────────────────────────────────────────────────────────────────────────
-- Helpers
-- ──────────────────────────────────────────────────────────────────────────────

local function actions(ctx)
    local buttons = ctx and ctx.buttons or {}
    if #buttons == 0 then return nil end
    local list = {}
    for _, b in ipairs(buttons) do
        if not b.title then
            -- skip
        elseif b.action == "waitlist" then
            table.insert(list, {
                type  = "Action.Submit",
                title = b.title,
                data  = { nexdev_action = "show_waitlist" }
            })
        elseif b.url and b.url ~= "" then
            table.insert(list, { type = "Action.OpenUrl", title = b.title, url = b.url })
        end
    end
    if #list == 0 then return nil end
    return list
end

local function actionSet(ctx, alignment, opts)
    local list = actions(ctx)
    if not list then return nil end
    local set = {
        type = "ActionSet",
        horizontalAlignment = alignment or "Center",
        actions = list,
        spacing = "Medium"
    }
    if not opts or opts.separator ~= false then
        set.separator = true
    end
    return set
end

local function bannerImage(url)
    if not url or url == "" then return nil end
    return {
        type = "Image", url = url, size = "Stretch",
        horizontalAlignment = "Center", spacing = "None"
    }
end

local function appendIf(list, item)
    if item ~= nil then table.insert(list, item) end
end

local function metricColumn(value, label)
    return {
        type = "Column", width = "stretch", items = {
            { type = "TextBlock", text = value,
              weight = "Bolder", size = "Medium",
              horizontalAlignment = "Center", wrap = true },
            { type = "TextBlock", text = label,
              isSubtle = true, size = "Small",
              horizontalAlignment = "Center", spacing = "None" }
        }
    }
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: classic
-- Hero server icon centered on the card, three-column metrics row below.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.classic(ctx)
    local body = {}
    table.insert(body, {
        type = "TextBlock", text = ctx.header,
        weight = "Bolder", size = "Large",
        horizontalAlignment = "Center", spacing = "Medium", wrap = true
    })
    if ctx.brandIcon and ctx.brandIcon ~= "" then
        table.insert(body, {
            type = "Image", url = ctx.brandIcon, size = "Medium",
            horizontalAlignment = "Center", spacing = "Medium"
        })
    end
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            metricColumn(ctx.position .. " " .. L("card.of") .. " " .. ctx.queueSize, ctx.labels.position),
            metricColumn(ctx.tierName,                            ctx.labels.priority),
            metricColumn(ctx.elapsed,                             ctx.labels.time)
        }
    })
    appendIf(body, actionSet(ctx, "Center"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: banner
-- Wide promo banner inside the card, centered emoji-bullet status list.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.banner(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    table.insert(body, {
        type = "Container", spacing = "Medium",
        horizontalAlignment = "Center",
        items = {
            { type = "TextBlock", text = "🔴  " .. L("card.queue_status"),
              weight = "Bolder", size = "Large",
              horizontalAlignment = "Center", wrap = true },
            { type = "TextBlock",
              text = "📍  " .. L("card.position_in_queue") .. ": **" .. ctx.position .. " " .. L("card.of") .. " " .. ctx.queueSize .. "**",
              horizontalAlignment = "Center", wrap = true, spacing = "Small" },
            { type = "TextBlock",
              text = "⭐  " .. L("card.priority_tier") .. ": **" .. ctx.tierName .. "**",
              horizontalAlignment = "Center", wrap = true, spacing = "Small" },
            { type = "TextBlock",
              text = "🟡  " .. L("card.priority_points") .. ": **" .. ctx.priorityPoints .. " " .. L("card.points_suffix") .. "**",
              horizontalAlignment = "Center", wrap = true, spacing = "Small" },
            { type = "TextBlock",
              text = "🕒  " .. L("card.time_in_queue") .. ": **" .. ctx.elapsed .. "**",
              horizontalAlignment = "Center", wrap = true, spacing = "Small" }
        }
    })
    appendIf(body, actionSet(ctx, "Center"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: factset
-- "Connecting to <SERVER>" subhead + tabular FactSet of metrics.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.factset(ctx)
    local body = {}
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            { type = "Column", width = "auto", verticalContentAlignment = "Center",
              items = { {
                type = "Image", url = ctx.brandIcon, size = "Small", style = "Person"
              } } },
            { type = "Column", width = "stretch", verticalContentAlignment = "Center",
              items = {
                { type = "TextBlock", text = L("card.connecting_to"),
                  isSubtle = true, size = "Small", spacing = "None" },
                { type = "TextBlock", text = ctx.subtitle or ctx.title,
                  weight = "Bolder", size = "Large", spacing = "None", wrap = true }
              } }
        }
    })
    table.insert(body, {
        type = "FactSet", spacing = "Medium",
        facts = {
            { title = "🔓 " .. ctx.labels.position,
              value = ctx.position .. "/" .. ctx.queueSize },
            { title = "🏆 " .. ctx.labels.tier,
              value = ctx.tierName .. " (" .. ctx.priorityPoints .. " " .. L("card.points_suffix") .. ")" },
            { title = "⏱ " .. L("card.time_elapsed"),
              value = ctx.elapsed }
        }
    })
    appendIf(body, actionSet(ctx, "Left"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: boardingpass
-- A full airline-ticket rendered as a single inline SVG image (blue header
-- band, brand/globe watermark, real barcodes, dashed perforation + stub).
-- This card is shown via defer.presentCard() on the FiveM connect screen,
-- which renders through CEF/Chromium — so SVG data URIs draw correctly.
-- The player's live queue data is baked into the SVG each refresh.
-- ──────────────────────────────────────────────────────────────────────────────

-- Base64 encoder (global so server.lua can reuse it for the watermark icon).
-- Relies on Lua 5.4 bitwise operators (fxmanifest sets lua54 'yes').
local B64C = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
function NexB64(data)
    local out, n, i = {}, #data, 1
    while i <= n do
        local a = string.byte(data, i)
        local b = string.byte(data, i + 1)
        local c = string.byte(data, i + 2)
        local n1 = a >> 2
        local n2 = ((a & 0x3) << 4) | ((b or 0) >> 4)
        local n3 = b and (((b & 0xF) << 2) | ((c or 0) >> 6)) or 64
        local n4 = c and (c & 0x3F) or 64
        out[#out + 1] = B64C:sub(n1 + 1, n1 + 1)
        out[#out + 1] = B64C:sub(n2 + 1, n2 + 1)
        out[#out + 1] = (n3 == 64) and "=" or B64C:sub(n3 + 1, n3 + 1)
        out[#out + 1] = (n4 == 64) and "=" or B64C:sub(n4 + 1, n4 + 1)
        i = i + 3
    end
    return table.concat(out)
end

-- Escape a string for inclusion in SVG/XML text.
local function xmlEscape(s)
    s = tostring(s or "")
    s = s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
         :gsub('"', "&quot;"):gsub("'", "&apos;")
    return s
end

-- Multiply an "#rrggbb" hex colour toward black by factor f (0..1).
local function darken(hex, f)
    hex = tostring(hex or ""):gsub("#", "")
    if #hex < 6 then return "#0a2a8c" end
    local r = tonumber(hex:sub(1, 2), 16) or 0
    local g = tonumber(hex:sub(3, 4), 16) or 0
    local b = tonumber(hex:sub(5, 6), 16) or 0
    return string.format("#%02x%02x%02x", math.floor(r * f), math.floor(g * f), math.floor(b * f))
end

local PLANE_PATH = "M480 192H268L160 32h-48l56 160H72l-32-48H8l24 112-24 112h32l32-48h96l-56 160h48l108-160h212c18 0 32-14 32-32v-64c0-18-14-32-32-32z"

-- Deterministic-ish bar patterns so barcodes look real without randomness.
local V_BARS = { 3, 2, 4, 2, 3, 2, 5, 2, 3, 2, 4, 3, 2, 3, 5, 2, 3, 2, 4, 2, 3, 2, 4, 3, 2, 3, 2, 3 }
local H_BARS = { 3, 2, 4, 2, 3, 2, 4, 2, 3, 2, 4, 3, 2, 3, 2, 4, 2, 3 }

-- Vertical barcode: horizontal bars stacked down a narrow column.
local function vBarcode(x, y, w, gap, col)
    local parts, cy = {}, y
    for _, h in ipairs(V_BARS) do
        parts[#parts + 1] = ('<rect x="%d" y="%d" width="%d" height="%d"/>'):format(x, cy, w, h)
        cy = cy + h + gap
    end
    return '<g fill="' .. col .. '">' .. table.concat(parts) .. '</g>'
end

-- Horizontal barcode: vertical bars laid across a row.
local function hBarcode(x, y, h, gap, col)
    local parts, cx = {}, x
    for _, w in ipairs(H_BARS) do
        parts[#parts + 1] = ('<rect x="%d" y="%d" width="%d" height="%d"/>'):format(cx, y, w, h)
        cx = cx + w + gap
    end
    return '<g fill="' .. col .. '">' .. table.concat(parts) .. '</g>'
end

-- Faint globe drawn as SVG (fallback watermark; no external image needed).
local function globeSVG(cx, cy, r, col)
    local g = { ('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="2"/>'):format(cx, cy, r, col) }
    for _, rxf in ipairs({ 0.35, 0.7 }) do
        g[#g + 1] = ('<ellipse cx="%d" cy="%d" rx="%d" ry="%d" fill="none" stroke="%s" stroke-width="2"/>')
            :format(cx, cy, math.floor(r * rxf), r, col)
    end
    for _, dyf in ipairs({ -0.55, -0.2, 0.2, 0.55 }) do
        local dy = r * dyf
        local w = math.sqrt(r * r - dy * dy)
        g[#g + 1] = ('<line x1="%d" y1="%d" x2="%d" y2="%d" stroke="%s" stroke-width="2"/>')
            :format(math.floor(cx - w), math.floor(cy + dy), math.floor(cx + w), math.floor(cy + dy), col)
    end
    g[#g + 1] = ('<circle cx="%d" cy="%d" r="%d" fill="%s" opacity="0.12"/>'):format(cx, cy, r, col)
    return '<g clip-path="url(#main)">' .. table.concat(g) .. '</g>'
end

local function svgLabel(x, y, text, col)
    return ('<text x="%d" y="%d" font-size="11" font-weight="700" letter-spacing="1.2" fill="%s">%s</text>')
        :format(x, y, col, text)
end
local function svgValue(x, y, text, size)
    return ('<text x="%d" y="%d" font-size="%d" font-weight="800" fill="#132437">%s</text>')
        :format(x, y, size, text)
end

-- Build the full boarding-pass SVG string for a player's ctx.
local function buildTicketSVG(ctx, bp)
    local accent   = (bp.AccentColor and bp.AccentColor ~= "" and bp.AccentColor) or "#2f6bd8"
    local accentLo = darken(accent, 0.42)
    local labelCol = accent

    local function UP(s) return string.upper(tostring(s or "")) end
    local function LB(key) return xmlEscape(UP(L(key))) .. " :" end

    local originNm  = (bp.OriginName and bp.OriginName ~= "" and bp.OriginName) or L("card.lobby")
    local subtitle  = tostring(ctx.subtitle or "")
    local passenger = xmlEscape(UP(ctx.discordTag))
    local fromTxt   = xmlEscape(UP(originNm))
    local toTxt     = xmlEscape(UP(subtitle))
    local fromShort = xmlEscape(UP(originNm:match("%S+") or originNm))
    local toShort   = xmlEscape(UP(subtitle:match("%S+") or subtitle))
    local posTxt    = ctx.position .. " / " .. ctx.queueSize
    local flightTxt = "NX " .. string.format("%04d", ctx.position)
    local prioTxt   = tostring(ctx.priorityPoints)
    local dateTxt   = UP(os.date("%d %b"))
    local tierTxt   = xmlEscape(UP(ctx.tierName))
    local classLbl  = xmlEscape(UP((bp.ClassLabel and bp.ClassLabel ~= "" and bp.ClassLabel) or L("card.priority_word")))
    local title     = xmlEscape(L("card.boarding_pass"))

    -- Watermark: server icon (embedded data URI) → globe → none.
    local mode = bp.Watermark or "icon"
    local watermark
    if mode ~= "none" and ctx.brandIconData and ctx.brandIconData ~= "" then
        watermark = ('<g clip-path="url(#main)" opacity="%s"><image xlink:href="%s" x="230" y="90" width="180" height="180" preserveAspectRatio="xMidYMid meet"/></g>')
            :format(tostring(bp.WatermarkOpacity or 0.10), ctx.brandIconData)
    elseif mode == "none" then
        watermark = ""
    else
        watermark = globeSVG(320, 185, 120, "#c9d3e2")
    end

    local s = {}
    s[#s + 1] = '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 860 300" font-family="Arial, Helvetica, sans-serif">'
    s[#s + 1] = '<defs>'
    s[#s + 1] = ('<linearGradient id="hdr" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>')
        :format(accentLo, accent)
    s[#s + 1] = '<linearGradient id="body" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#eef2f7"/><stop offset="1" stop-color="#ffffff"/></linearGradient>'
    s[#s + 1] = '<clipPath id="main"><rect x="0" y="0" width="612" height="300"/></clipPath>'
    s[#s + 1] = '</defs>'

    -- grounds + watermark + header band
    s[#s + 1] = '<rect x="0" y="0" width="860" height="300" rx="10" fill="url(#body)"/>'
    s[#s + 1] = watermark
    s[#s + 1] = '<rect x="0" y="0" width="860" height="64" fill="url(#hdr)"/>'

    -- header: airplane + title
    s[#s + 1] = ('<g transform="translate(24,14) scale(0.072)"><path d="%s" fill="#ffffff"/></g>'):format(PLANE_PATH)
    s[#s + 1] = ('<text x="86" y="42" font-size="28" font-weight="800" letter-spacing="1.5" fill="#ffffff">%s</text>'):format(title)

    -- header corner boxes (main + stub): class label + tier
    for _, bx in ipairs({ 470, 700 }) do
        local cxb = bx + 59
        s[#s + 1] = ('<rect x="%d" y="14" width="118" height="36" rx="4" fill="none" stroke="#ffffff" stroke-width="1.5"/>'):format(bx)
        s[#s + 1] = ('<text x="%d" y="30" font-size="11" font-weight="700" letter-spacing="1.5" fill="#fff" text-anchor="middle">%s</text>'):format(cxb, classLbl)
        s[#s + 1] = ('<text x="%d" y="45" font-size="12" font-weight="800" letter-spacing="1" fill="#fff" text-anchor="middle">%s</text>'):format(cxb, tierTxt)
    end

    -- left vertical barcode
    s[#s + 1] = vBarcode(20, 96, 26, 3, "#14243a")

    -- main fields
    s[#s + 1] = svgLabel(95, 110, LB("card.passenger"),     labelCol) .. svgValue(95, 134, passenger, 21)
    s[#s + 1] = svgLabel(95, 164, LB("card.time_waited"),   labelCol) .. svgValue(95, 188, xmlEscape(ctx.elapsed), 21)
    s[#s + 1] = svgLabel(330, 110, LB("card.from"),         labelCol) .. svgValue(330, 134, fromTxt, 21)
    s[#s + 1] = svgLabel(330, 164, LB("card.to"),           labelCol) .. svgValue(330, 188, toTxt, 21)

    -- bottom row
    s[#s + 1] = svgLabel(95, 232, LB("card.position_word"), labelCol) .. svgValue(95, 256, posTxt, 18)
    s[#s + 1] = svgLabel(200, 232, LB("card.flight"),       labelCol) .. svgValue(200, 256, flightTxt, 18)
    s[#s + 1] = svgLabel(330, 232, LB("card.priority_word"),labelCol) .. svgValue(330, 256, prioTxt, 18)
    s[#s + 1] = svgLabel(440, 232, LB("card.date"),         labelCol) .. svgValue(440, 256, dateTxt, 18)

    -- perforation
    s[#s + 1] = '<line x1="618" y1="8" x2="618" y2="292" stroke="#9fb0c7" stroke-width="2" stroke-dasharray="6 6"/>'

    -- stub
    s[#s + 1] = svgLabel(648, 110, LB("card.passenger"), labelCol) .. svgValue(648, 136, passenger, 20)
    s[#s + 1] = svgLabel(648, 176, LB("card.from"), labelCol)
        .. ('<text x="648" y="200" font-size="17" font-weight="800" fill="#132437">%s</text>'):format(fromShort)
    s[#s + 1] = ('<g transform="translate(726,182) scale(0.03)"><path d="%s" fill="%s"/></g>'):format(PLANE_PATH, accent)
    s[#s + 1] = svgLabel(770, 176, LB("card.to"), labelCol)
        .. ('<text x="770" y="200" font-size="17" font-weight="800" fill="#132437">%s</text>'):format(toShort)
    s[#s + 1] = svgLabel(648, 238, LB("card.date"), labelCol) .. svgValue(648, 262, dateTxt, 18)
    s[#s + 1] = hBarcode(742, 205, 44, 3, "#14243a")

    s[#s + 1] = '</svg>'
    return table.concat(s)
end

function NexThemes.boardingpass(ctx)
    local bp  = ctx.boardingPass or {}
    local svg = buildTicketSVG(ctx, bp)
    local body = { {
        type    = "Image",
        url     = "data:image/svg+xml;base64," .. NexB64(svg),
        size    = "Stretch",
        horizontalAlignment = "Center",
        spacing = "None",
        altText = L("card.boarding_pass")
    } }
    appendIf(body, actionSet(ctx, "Center"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: compactbar
-- Wide banner inside card. Avatar+name row with buttons inline on the right.
-- Bullet status list with right-aligned values.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.compactbar(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))

    local topRowColumns = {
        { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
            type = "Image", url = ctx.avatar, size = "Small", style = "Person"
        } } },
        { type = "Column", width = "stretch", verticalContentAlignment = "Center", items = {
            { type = "TextBlock", text = ctx.discordTag,
              weight = "Bolder", size = "Large", wrap = true },
            { type = "TextBlock", text = L("card.connecting_player"),
              isSubtle = true, size = "Small", spacing = "None", wrap = true }
        } }
    }
    -- Inline buttons on the right (no auto-separator since it's nested in a Column)
    local rightActions = actionSet(ctx, "Right", { separator = false })
    if rightActions then
        table.insert(topRowColumns, {
            type = "Column", width = "auto", verticalContentAlignment = "Center",
            items = { rightActions }
        })
    end
    table.insert(body, {
        type = "ColumnSet", spacing = "Medium", columns = topRowColumns
    })

    -- Status: each label/value pair on its own row so they align perfectly.
    local function statusRow(label, value)
        return {
            type = "ColumnSet", spacing = "Small",
            columns = {
                { type = "Column", width = "stretch", verticalContentAlignment = "Center",
                  items = { {
                    type = "TextBlock", text = label, wrap = true
                  } } },
                { type = "Column", width = "auto", verticalContentAlignment = "Center",
                  items = { {
                    type = "TextBlock", text = value, weight = "Bolder",
                    horizontalAlignment = "Right"
                  } } }
            }
        }
    end

    table.insert(body, {
        type = "Container", separator = true, spacing = "Medium",
        items = {
            { type = "TextBlock", text = "🔴  " .. L("card.queue_status"),
              weight = "Bolder", size = "Large", wrap = true },
            statusRow("📍  " .. L("card.position_in_queue"),
                      ctx.position .. " " .. L("card.of") .. " " .. ctx.queueSize),
            statusRow("⭐  " .. L("card.priority_tier"), ctx.tierName),
            statusRow("🟡  " .. L("card.priority_points"),
                      ctx.priorityPoints .. " " .. L("card.points_suffix")),
            statusRow("🕒  " .. L("card.time_in_queue"), ctx.elapsed)
        }
    })
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: minimal
-- Plain "You are in the queue!" with three short text rows. No banner, no
-- disclaimer paragraph — just the essentials. Buttons left-aligned.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.minimal(ctx)
    local body = {}
    table.insert(body, {
        type = "TextBlock", text = L("card.you_are_in_queue"),
        weight = "Bolder", size = "Large", spacing = "Medium", wrap = true
    })
    table.insert(body, {
        type = "TextBlock",
        text = "🔓 " .. L("card.position_word") .. ": " .. ctx.position .. " / " .. ctx.queueSize,
        wrap = true, spacing = "Small"
    })
    table.insert(body, {
        type = "TextBlock",
        text = "🏆 " .. L("card.priority_word") .. ": " .. ctx.tierName .. " (" .. ctx.priorityPoints .. " " .. L("card.points_suffix") .. ")",
        wrap = true, spacing = "Small"
    })
    table.insert(body, {
        type = "TextBlock", text = L("card.time_elapsed") .. ": " .. ctx.elapsed,
        isSubtle = true, wrap = true, spacing = "Small"
    })
    appendIf(body, actionSet(ctx, "Left"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: centered (NEW)
-- Hero-style identity card: big centered name, tier subtitle,
-- prominent "#N of M" position line.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.centered(ctx)
    local body = {}

    if ctx.brandIcon and ctx.brandIcon ~= "" then
        table.insert(body, {
            type = "Image", url = ctx.brandIcon, size = "Medium",
            horizontalAlignment = "Center", spacing = "Large"
        })
    end
    table.insert(body, {
        type = "TextBlock", text = ctx.discordTag,
        weight = "Bolder", size = "ExtraLarge",
        horizontalAlignment = "Center", spacing = "Small", wrap = true
    })
    table.insert(body, {
        type = "TextBlock",
        text = ctx.tierName .. " · " .. ctx.priorityPoints .. " " .. L("card.points_suffix"),
        isSubtle = true, size = "Small",
        horizontalAlignment = "Center", spacing = "None"
    })
    table.insert(body, {
        type = "TextBlock",
        text = "#" .. ctx.position .. " " .. L("card.of") .. " " .. ctx.queueSize,
        weight = "Bolder", size = "ExtraLarge",
        horizontalAlignment = "Center", spacing = "Medium",
        separator = true
    })
    table.insert(body, {
        type = "TextBlock", text = L("card.queue_position"),
        isSubtle = true, size = "Small",
        horizontalAlignment = "Center", spacing = "None"
    })
    table.insert(body, {
        type = "TextBlock", text = "🕒  " .. ctx.elapsed,
        horizontalAlignment = "Center", spacing = "Medium"
    })
    appendIf(body, actionSet(ctx, "Center"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: cards (NEW)
-- Three separated stat cards (each in its own "emphasis" container so they
-- visually distinct). Player identity strip across the top.
-- ──────────────────────────────────────────────────────────────────────────────
local function statCard(value, labelEmoji, labelText)
    return {
        type = "Column", width = "stretch", items = { {
            type = "Container", style = "emphasis", spacing = "None",
            items = {
                { type = "TextBlock", text = value,
                  weight = "Bolder", size = "Medium",
                  horizontalAlignment = "Center", wrap = true },
                { type = "TextBlock", text = labelEmoji .. "  " .. labelText,
                  isSubtle = true, size = "Small",
                  horizontalAlignment = "Center", spacing = "Small" }
            }
        } }
    }
end

function NexThemes.cards(ctx)
    local body = {}

    -- Player identity strip
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            { type = "Column", width = "auto", verticalContentAlignment = "Center",
              items = { {
                type = "Image", url = ctx.avatar, size = "Small", style = "Person"
              } } },
            { type = "Column", width = "stretch", verticalContentAlignment = "Center",
              items = {
                { type = "TextBlock", text = ctx.discordTag,
                  weight = "Bolder", size = "Large", color = "Accent", wrap = true },
                { type = "TextBlock", text = L("card.connecting_player"),
                  isSubtle = true, size = "Small", spacing = "None" }
              } }
        }
    })

    -- Three stat cards
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            statCard(ctx.position .. " / " .. ctx.queueSize, "📍", ctx.labels.position),
            statCard(ctx.tierName,                            "🏆", ctx.labels.tier),
            statCard(ctx.elapsed,                             "🕒", L("card.elapsed"))
        }
    })
    appendIf(body, actionSet(ctx, "Left"))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Public dispatcher
-- ──────────────────────────────────────────────────────────────────────────────

NEX_THEME_LIST = { "classic", "banner", "factset", "boardingpass", "compactbar", "minimal", "centered", "cards" }

function BuildNexCard(themeName, ctx)
    local builder = NexThemes[themeName] or NexThemes.classic
    return {
        type    = "AdaptiveCard",
        version = "1.5",
        ['$schema'] = "http://adaptivecards.io/schemas/adaptive-card.json",
        body    = builder(ctx)
    }
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Public: pre-queue loading card. Used to show "Establishing connection",
-- "Checking roles and priority", "All checks passed" sequentially before
-- the player drops into the main themed queue card.
-- ──────────────────────────────────────────────────────────────────────────────
function BuildLoadingCard(brandIcon, loadingGif, phase, subtext)
    local body = {}
    if brandIcon and brandIcon ~= "" then
        table.insert(body, {
            type = "Image", url = brandIcon, size = "Medium",
            horizontalAlignment = "Center", spacing = "Large"
        })
    end
    table.insert(body, {
        type = "TextBlock", text = phase,
        weight = "Bolder", size = "Large",
        horizontalAlignment = "Center",
        spacing = "Medium", wrap = true
    })
    if subtext and subtext ~= "" then
        table.insert(body, {
            type = "TextBlock", text = subtext,
            isSubtle = true, wrap = true,
            horizontalAlignment = "Center", spacing = "Small"
        })
    end
    if loadingGif and loadingGif ~= "" then
        table.insert(body, {
            type = "Image", url = loadingGif, size = "Small",
            horizontalAlignment = "Center", spacing = "Medium"
        })
    end
    return {
        type    = "AdaptiveCard",
        version = "1.5",
        ['$schema'] = "http://adaptivecards.io/schemas/adaptive-card.json",
        body    = body
    }
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Public: full-screen Wait List page (rendered when the player clicks the
-- "Wait List" button). The page is static — clock does not tick on it — so
-- the list stays put until the player clicks ← Back.
-- ──────────────────────────────────────────────────────────────────────────────
function BuildWaitlistPage(ctx)
    local body = {}

    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
                type = "Image", url = ctx.brandIcon, size = "Small", style = "Person"
            } } },
            { type = "Column", width = "stretch", verticalContentAlignment = "Center", items = {
                { type = "TextBlock", text = L("waitlist.title"),
                  isSubtle = true, size = "Small", spacing = "None" },
                { type = "TextBlock", text = ctx.subtitle or ctx.title,
                  weight = "Bolder", size = "Medium", spacing = "None", wrap = true }
            } }
        }
    })

    local total = (ctx.waitlistTotal) or (ctx.waitlist and #ctx.waitlist) or 0
    local shown = (ctx.waitlist and #ctx.waitlist) or 0
    local caption
    if total == 0 then
        caption = L("waitlist.empty")
    elseif shown < total then
        caption = L("waitlist.top_n", shown)
    elseif total == 1 then
        caption = L("waitlist.one")
    else
        caption = L("waitlist.many", total)
    end
    table.insert(body, {
        type = "TextBlock", text = caption,
        isSubtle = true, size = "Small", spacing = "Medium"
    })

    if ctx.waitlist then
        for _, entry in ipairs(ctx.waitlist) do
            local nameText  = "#" .. entry.pos .. " | " .. (entry.name or L("waitlist.unknown"))
            local nameBlock = {
                type = "TextBlock", text = nameText, wrap = true, weight = "Bolder"
            }
            if entry.self then nameBlock.color = "Accent" end

            table.insert(body, {
                type = "ColumnSet", spacing = "Small",
                columns = {
                    { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
                        type = "Image",
                        url  = entry.avatar or ctx.defaultAvatar,
                        size = "Small", style = "Person"
                    } } },
                    { type = "Column", width = "stretch", verticalContentAlignment = "Center",
                      items = { nameBlock } },
                    { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
                        type = "TextBlock", text = (entry.points or 0) .. " " .. L("waitlist.points_suffix"),
                        isSubtle = true
                    } } }
                }
            })
        end
    end

    table.insert(body, {
        type = "ActionSet", separator = true, spacing = "Medium",
        horizontalAlignment = "Left",
        actions = { {
            type  = "Action.Submit",
            title = L("waitlist.back"),
            data  = { nexdev_action = "show_main" }
        } }
    })


    return {
        type    = "AdaptiveCard",
        version = "1.5",
        ['$schema'] = "http://adaptivecards.io/schemas/adaptive-card.json",
        body    = body
    }
end

-- NEX Queue — Theme Library
-- Each theme returns an AdaptiveCard 1.5 body. Themes receive a `ctx` table:
--   ctx.title            string  Card title (server brand)
--   ctx.subtitle         string  Server short name / sub-brand
--   ctx.header           string  Long header text
--   ctx.disclaimer       string  Footer paragraph
--   ctx.footer           string  Tiny disclaimer line
--   ctx.banner           string  Banner image url
--   ctx.avatar           string  Player avatar url
--   ctx.discordTag       string  Player discord display name
--   ctx.position         number  Queue position (1-based)
--   ctx.queueSize        number  Total players in queue
--   ctx.priorityPoints   number  Total priority points
--   ctx.tierName         string  Resolved tier name (Diamond, Gold, ...)
--   ctx.elapsed          string  Pretty-printed elapsed time (e.g. "1:09s")
--   ctx.statusMessage    string  Rotating status line ("Synchronizing data...")
--   ctx.loadingGif       string  Loading gif url
--   ctx.buttons          table   List of {title, url}
--   ctx.labels           table   { position, priority, time, tier, statusQueue, statusBoarding }
--   ctx.roleText         string  Newline-joined role list (used in some themes)

NexThemes = {}

-- ──────────────────────────────────────────────────────────────────────────────
-- Helpers
-- ──────────────────────────────────────────────────────────────────────────────

local function actions(buttons)
    if not buttons or #buttons == 0 then return nil end
    local list = {}
    for _, b in ipairs(buttons) do
        if b.title and b.url and b.url ~= "" then
            table.insert(list, { type = "Action.OpenUrl", title = b.title, url = b.url })
        end
    end
    if #list == 0 then return nil end
    return list
end

local function actionSet(buttons, alignment)
    local list = actions(buttons)
    if not list then return nil end
    return {
        type = "ActionSet",
        horizontalAlignment = alignment or "Center",
        actions = list,
        spacing = "Medium"
    }
end

local function bannerImage(url)
    if not url or url == "" then return nil end
    return {
        type = "Image",
        url = url,
        size = "Stretch",
        horizontalAlignment = "Center",
        spacing = "None"
    }
end

local function brandRow(avatar, title, subtitle)
    return {
        type = "ColumnSet",
        spacing = "Small",
        columns = {
            { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
                type = "Image", url = avatar, size = "Small", style = "Person"
            } } },
            { type = "Column", width = "stretch", verticalContentAlignment = "Center", items = {
                { type = "TextBlock", text = title, weight = "Bolder", size = "Medium", wrap = true },
                subtitle and { type = "TextBlock", text = subtitle, isSubtle = true, spacing = "None", size = "Small", wrap = true } or nil
            } }
        }
    }
end

local function disclaimerBlock(ctx)
    return {
        type = "TextBlock",
        text = ctx.disclaimer,
        isSubtle = true,
        wrap = true,
        size = "Small",
        spacing = "Medium"
    }
end

local function footerBlock(ctx)
    return {
        type = "TextBlock",
        text = ctx.footer,
        isSubtle = true,
        wrap = true,
        size = "Small",
        horizontalAlignment = "Center",
        spacing = "Small"
    }
end

local function appendIf(list, item)
    if item ~= nil then table.insert(list, item) end
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: classic
-- Centered card with banner, title, subtitle, divider, three-column metrics row.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.classic(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, ctx.title, ctx.discordTag))
    table.insert(body, {
        type = "TextBlock", text = ctx.header, weight = "Bolder", size = "Medium",
        horizontalAlignment = "Center", spacing = "Medium", wrap = true
    })
    table.insert(body, {
        type = "Image", url = ctx.loadingGif, size = "Small",
        horizontalAlignment = "Center", spacing = "Small"
    })
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = ctx.position .. " of " .. ctx.queueSize, weight = "Bolder", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.labels.position, isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = ctx.tierName, weight = "Bolder", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.labels.priority, isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = ctx.elapsed, weight = "Bolder", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.labels.time, isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" }
            } }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: banner
-- Wide banner top, bullet-list status with emoji icons.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.banner(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, ctx.title, ctx.subtitle))
    table.insert(body, {
        type = "Container", separator = true, spacing = "Medium", items = {
            { type = "TextBlock", text = "🔴  Your Queue Status", weight = "Bolder", wrap = true },
            { type = "TextBlock", text = "📍  Position in queue " .. ctx.position .. " of " .. ctx.queueSize, wrap = true, spacing = "Small" },
            { type = "TextBlock", text = "⭐  Priority tier: " .. ctx.tierName, wrap = true, spacing = "Small" },
            { type = "TextBlock", text = "🟡  Priority points: " .. ctx.priorityPoints .. " pts", wrap = true, spacing = "Small" },
            { type = "TextBlock", text = "🕒  Time in queue: " .. ctx.elapsed, wrap = true, spacing = "Small" }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: factset
-- Banner top, "Connecting to / SERVER" subhead, FactSet table of metrics.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.factset(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, ctx.title, ctx.discordTag))
    table.insert(body, {
        type = "Container", separator = true, spacing = "Medium", items = {
            { type = "TextBlock", text = "Connecting to", isSubtle = true, size = "Small", spacing = "None" },
            { type = "TextBlock", text = ctx.subtitle, weight = "Bolder", size = "Medium", spacing = "None" }
        }
    })
    table.insert(body, {
        type = "FactSet", spacing = "Medium", facts = {
            { title = "📍 " .. ctx.labels.position, value = ctx.position .. "/" .. ctx.queueSize },
            { title = "⭐ " .. ctx.labels.tier,     value = ctx.tierName .. " (" .. ctx.priorityPoints .. " pts)" },
            { title = "🕒 Time Elapsed",            value = ctx.elapsed }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: boardingpass
-- Boarding pass aesthetic: origin → destination, flight metrics rows.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.boardingpass(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, ctx.title, ctx.discordTag))
    table.insert(body, {
        type = "Container", separator = true, spacing = "Medium", items = {
            { type = "TextBlock", text = "BOARDING PASS", isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" },
            { type = "TextBlock", text = ctx.subtitle, weight = "Bolder", size = "Large", horizontalAlignment = "Center", spacing = "None" }
        }
    })
    table.insert(body, {
        type = "ColumnSet", spacing = "Medium", columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "LOBBY", weight = "Bolder", size = "Large", horizontalAlignment = "Center" },
                { type = "TextBlock", text = "Origin", isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "auto", verticalContentAlignment = "Center", items = {
                { type = "TextBlock", text = "✈", size = "ExtraLarge", horizontalAlignment = "Center" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = string.upper(ctx.subtitle), weight = "Bolder", size = "Large", horizontalAlignment = "Center", wrap = true },
                { type = "TextBlock", text = "Destination", isSubtle = true, size = "Small", horizontalAlignment = "Center", spacing = "None" }
            } }
        }
    })
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium", columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Flight Status", isSubtle = true, size = "Small" },
                { type = "TextBlock", text = string.upper(ctx.position == 1 and ctx.labels.statusBoarding or ctx.labels.statusQueue), weight = "Bolder", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Queue Position", isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.position .. " of " .. ctx.queueSize, weight = "Bolder", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Priority Pts", isSubtle = true, size = "Small", horizontalAlignment = "Right" },
                { type = "TextBlock", text = tostring(ctx.priorityPoints), weight = "Bolder", horizontalAlignment = "Right", spacing = "None" }
            } }
        }
    })
    table.insert(body, {
        type = "ColumnSet", spacing = "Medium", columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Passenger", isSubtle = true, size = "Small" },
                { type = "TextBlock", text = ctx.discordTag, weight = "Bolder", spacing = "None", wrap = true }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Time Waited", isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.elapsed, weight = "Bolder", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "Boarding Class", isSubtle = true, size = "Small", horizontalAlignment = "Right" },
                { type = "TextBlock", text = ctx.tierName, weight = "Bolder", horizontalAlignment = "Right", spacing = "None" }
            } }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: compactbar
-- Avatar+name on the left, action buttons on the right (compact),
-- bullet list with right-aligned values.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.compactbar(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    -- top bar: avatar+name | buttons
    local topRowColumns = {
        { type = "Column", width = "auto", verticalContentAlignment = "Center", items = { {
            type = "Image", url = ctx.avatar, size = "Small", style = "Person"
        } } },
        { type = "Column", width = "stretch", verticalContentAlignment = "Center", items = {
            { type = "TextBlock", text = ctx.title, weight = "Bolder", size = "Medium", wrap = true },
            { type = "TextBlock", text = ctx.discordTag, isSubtle = true, size = "Small", spacing = "None", wrap = true }
        } }
    }
    local rightActions = actionSet(ctx.buttons, "Right")
    if rightActions then
        table.insert(topRowColumns, {
            type = "Column", width = "auto", verticalContentAlignment = "Center", items = { rightActions }
        })
    end
    table.insert(body, { type = "ColumnSet", spacing = "Small", columns = topRowColumns })

    -- two-column status: bullets left, values right
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium", columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "🔴  Your Queue Status", weight = "Bolder", wrap = true },
                { type = "TextBlock", text = "📍  Position in queue", spacing = "Small" },
                { type = "TextBlock", text = "⭐  Priority tier",      spacing = "Small" },
                { type = "TextBlock", text = "🟡  Priority points",    spacing = "Small" },
                { type = "TextBlock", text = "🕒  Time in queue",      spacing = "Small" }
            } },
            { type = "Column", width = "auto", items = {
                { type = "TextBlock", text = " ", spacing = "None" },
                { type = "TextBlock", text = ctx.position .. " of " .. ctx.queueSize, horizontalAlignment = "Right", spacing = "Small", weight = "Bolder" },
                { type = "TextBlock", text = ctx.tierName,                              horizontalAlignment = "Right", spacing = "Small", weight = "Bolder" },
                { type = "TextBlock", text = ctx.priorityPoints .. " pts",              horizontalAlignment = "Right", spacing = "Small", weight = "Bolder" },
                { type = "TextBlock", text = ctx.elapsed,                               horizontalAlignment = "Right", spacing = "Small", weight = "Bolder" }
            } }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: minimal
-- Banner + "You are in the queue" headline + plain Position/Priority/Time rows.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.minimal(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, ctx.title, nil))
    table.insert(body, {
        type = "TextBlock", text = "You are in the queue",
        weight = "Bolder", size = "Medium", spacing = "Medium", wrap = true
    })
    table.insert(body, {
        type = "TextBlock", text = "📍  Position: " .. ctx.position .. "/" .. ctx.queueSize,
        wrap = true, spacing = "Small"
    })
    table.insert(body, {
        type = "TextBlock", text = "⭐  Priority: " .. ctx.tierName .. " (" .. ctx.priorityPoints .. " pts)",
        wrap = true, spacing = "Small"
    })
    table.insert(body, {
        type = "TextBlock", text = "Time Elapsed: " .. ctx.elapsed,
        isSubtle = true, wrap = true, spacing = "Small"
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Left"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: neon
-- Banner top + lightning/diamond emoji styling, role breakdown panel.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.neon(ctx)
    local body = {}
    appendIf(body, bannerImage(ctx.banner))
    appendIf(body, brandRow(ctx.avatar, "⚡ " .. ctx.title, ctx.discordTag))
    table.insert(body, {
        type = "TextBlock", text = "💎  " .. ctx.tierName .. "  •  " .. ctx.priorityPoints .. " pts",
        weight = "Bolder", size = "Medium", color = "Accent",
        horizontalAlignment = "Center", spacing = "Medium", wrap = true
    })
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium", columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "▰▰  POSITION",   isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.position .. " / " .. ctx.queueSize, weight = "Bolder", size = "Large", horizontalAlignment = "Center", color = "Accent", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = "▰▰  WAIT TIME",  isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.elapsed, weight = "Bolder", size = "Large", horizontalAlignment = "Center", color = "Accent", spacing = "None" }
            } }
        }
    })
    if ctx.roleText and ctx.roleText ~= "" then
        table.insert(body, {
            type = "Container", separator = true, spacing = "Medium", items = {
                { type = "TextBlock", text = "✦ Active Roles", weight = "Bolder", spacing = "None" },
                { type = "TextBlock", text = ctx.roleText, wrap = true, isSubtle = true, spacing = "Small" }
            }
        })
    end
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Theme: stealth
-- Text-only minimalist (no banner). Designed for low-distraction UIs.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.stealth(ctx)
    local body = {}
    table.insert(body, {
        type = "TextBlock", text = ctx.title, weight = "Bolder",
        size = "Medium", horizontalAlignment = "Center"
    })
    table.insert(body, {
        type = "TextBlock", text = ctx.subtitle, isSubtle = true, size = "Small",
        horizontalAlignment = "Center", spacing = "None"
    })
    table.insert(body, {
        type = "TextBlock", text = ctx.statusMessage, weight = "Bolder",
        horizontalAlignment = "Center", spacing = "Medium", wrap = true
    })
    table.insert(body, {
        type = "FactSet", spacing = "Medium", facts = {
            { title = ctx.labels.position, value = ctx.position .. " of " .. ctx.queueSize },
            { title = ctx.labels.tier,     value = ctx.tierName },
            { title = ctx.labels.priority, value = ctx.priorityPoints .. " pts" },
            { title = ctx.labels.time,     value = ctx.elapsed }
        }
    })
    table.insert(body, disclaimerBlock(ctx))
    appendIf(body, actionSet(ctx.buttons, "Center"))
    table.insert(body, footerBlock(ctx))
    return body
end

-- ──────────────────────────────────────────────────────────────────────────────
-- Public dispatcher
-- ──────────────────────────────────────────────────────────────────────────────

NEX_THEME_LIST = { "classic", "banner", "factset", "boardingpass", "compactbar", "minimal", "neon", "stealth" }

function BuildNexCard(themeName, ctx)
    local builder = NexThemes[themeName] or NexThemes.classic
    return {
        type    = "AdaptiveCard",
        version = "1.5",
        ['$schema'] = "http://adaptivecards.io/schemas/adaptive-card.json",
        body    = builder(ctx)
    }
end

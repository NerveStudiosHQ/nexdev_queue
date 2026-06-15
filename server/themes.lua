-- NEX Queue — Theme Library
-- Each theme returns an AdaptiveCard 1.5 body. Themes receive a `ctx` table:
--   ctx.title            string  Card title (server brand)
--   ctx.subtitle         string  Server short name / sub-brand
--   ctx.header           string  Long header text (e.g. "<Server> Queue")
--   ctx.banner           string  Banner image url (only shown by `banner`/`compactbar`)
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
                data  = { nex_action = "show_waitlist" }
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
-- Airline-ticket aesthetic: Origin → ✈ → Destination + flight stat grid.
-- ──────────────────────────────────────────────────────────────────────────────
function NexThemes.boardingpass(ctx)
    local body = {}
    table.insert(body, {
        type = "Container", separator = true, spacing = "Medium", items = {
            { type = "TextBlock", text = L("card.boarding_pass"),
              isSubtle = true, size = "Small",
              horizontalAlignment = "Center", spacing = "None" },
            { type = "TextBlock", text = ctx.subtitle,
              weight = "Bolder", size = "ExtraLarge",
              horizontalAlignment = "Center", spacing = "None" }
        }
    })
    table.insert(body, {
        type = "ColumnSet", spacing = "Medium",
        columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.lobby"), weight = "Bolder", size = "Large",
                  horizontalAlignment = "Center" },
                { type = "TextBlock", text = L("card.origin"), isSubtle = true, size = "Small",
                  horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "auto", verticalContentAlignment = "Center", items = {
                { type = "TextBlock", text = "✈", size = "ExtraLarge",
                  horizontalAlignment = "Center" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = string.upper(ctx.subtitle),
                  weight = "Bolder", size = "Large",
                  horizontalAlignment = "Center", wrap = true },
                { type = "TextBlock", text = L("card.destination"), isSubtle = true, size = "Small",
                  horizontalAlignment = "Center", spacing = "None" }
            } }
        }
    })
    table.insert(body, {
        type = "ColumnSet", separator = true, spacing = "Medium",
        columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.flight_status"),
                  isSubtle = true, size = "Small" },
                { type = "TextBlock",
                  text = string.upper(ctx.position == 1 and ctx.labels.statusBoarding or ctx.labels.statusQueue),
                  weight = "Bolder", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.queue_position"),
                  isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock",
                  text = ctx.position .. " " .. L("card.of") .. " " .. ctx.queueSize,
                  weight = "Bolder", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.priority_pts"),
                  isSubtle = true, size = "Small", horizontalAlignment = "Right" },
                { type = "TextBlock", text = tostring(ctx.priorityPoints),
                  weight = "Bolder", horizontalAlignment = "Right", spacing = "None" }
            } }
        }
    })
    table.insert(body, {
        type = "ColumnSet", spacing = "Medium",
        columns = {
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.passenger"),
                  isSubtle = true, size = "Small" },
                { type = "TextBlock", text = ctx.discordTag,
                  weight = "Bolder", spacing = "None", wrap = true }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.time_waited"),
                  isSubtle = true, size = "Small", horizontalAlignment = "Center" },
                { type = "TextBlock", text = ctx.elapsed,
                  weight = "Bolder", horizontalAlignment = "Center", spacing = "None" }
            } },
            { type = "Column", width = "stretch", items = {
                { type = "TextBlock", text = L("card.boarding_class"),
                  isSubtle = true, size = "Small", horizontalAlignment = "Right" },
                { type = "TextBlock", text = ctx.tierName,
                  weight = "Bolder", horizontalAlignment = "Right", spacing = "None" }
            } }
        }
    })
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
            data  = { nex_action = "show_main" }
        } }
    })


    return {
        type    = "AdaptiveCard",
        version = "1.5",
        ['$schema'] = "http://adaptivecards.io/schemas/adaptive-card.json",
        body    = body
    }
end

# Changelog

All notable changes to **nexdev_queue** are documented here. The top entry is what
gets published to the GitHub release and the Discord announcement, so keep it
curated. Format follows [Keep a Changelog](https://keepachangelog.com/) and this
project adheres to [Semantic Versioning](https://semver.org/).

> How releases work: bump `version` in `fxmanifest.lua`, add a matching
> `## vX.Y.Z` section at the top of this file, then push to `main`. The release
> workflow tags the version, pulls these notes via `detect-version-bump.mjs`
> (`curatedNotes()`), and posts them to Discord. With no matching section it falls
> back to auto-generated notes parsed from commit messages.
## v1.0.5

### Changed
- Plane Boarding  Pass Template Overhaul


## v1.0.4

### Changed
- Discord bot token loading now uses a queue-specific server convar: `setr nexdev_queue_bot_token "YOUR_BOT_TOKEN_HERE"`. The queue no longer expects a token hardcoded in `config.lua`.

## v1.0.3

Baseline changelog entry for the current shipped release.
NEX Queue — advanced Discord priority queue with 8+ customizable themes.

_Curated, per-version notes are tracked here from this release onward — add a new
`## vX.Y.Z` section above this one on each version bump._

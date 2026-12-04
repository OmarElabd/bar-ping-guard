# Ping Guard

A Beyond All Reason widget that stops ping spam from flooding your ears. It replaces the stock **Mapmark Ping** widget and only changes when a ping plays a sound. Markers, glow and the minimap tracker are untouched.

## Behavior

- **Pings on your stuff** (any of your units within 400 elmos): each player gets 2 sounds, then at most one every 3 seconds.
- **Pings on anything else** (a teammate's base, empty ground, enemy units): one sound per burst. The burst ends once that player has gone 10 seconds without pinging off your stuff.
- **No stacking:** no two ping sounds within 0.25 seconds of each other.
- **Your own pings** always play.
- **Spectating:** no limits; every ping plays, same as stock.
- Ignored players stay silent, as with the stock widget.

## Install

Copy `snd_ping_guard.lua` into `Beyond-All-Reason/data/LuaUI/Widgets/`. Ping Guard declares `replaces = "Mapmark Ping"`, so the stock widget switches off while Ping Guard is on and comes back if you remove it. The map mark volume slider in Settings → Sound still works.

## Tuning

All limits are constants at the top of the file:

| Constant | Default | Meaning |
|---|---|---|
| `MY_STUFF_RADIUS` | 400 | Distance from your units that counts as "your stuff" |
| `MINE_BURST` | 2 | Sounds allowed right away for pings on your stuff |
| `MINE_REFILL_SECONDS` | 3 | One more sound allowed every this many seconds |
| `OTHER_MODE` | `"once"` | `"once"` = one sound per burst, `"never"` = silent |
| `OTHER_QUIET_SECONDS` | 10 | Quiet time that ends a burst |
| `GLOBAL_MIN_GAP` | 0.25 | Minimum seconds between any two ping sounds |
| `THROTTLE_OWN_PINGS` | `false` | Set `true` to test the limits solo in a skirmish |

## License

GPL v2 or later.

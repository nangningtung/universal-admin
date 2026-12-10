# UniversalAdmin

Roblox admin panel in two parts:

| Part | File | Where | Gives you |
|---|---|---|---|
| Client | `UniversalAdmin.lua` | executor, any map | local admin: god, fly, speed, ESP, teleport, body scale, anti-void |
| Server | `Server/UniversalAdminServer.lua` | `ServerScriptService` | real server admin: kick, ban, bring, goto, freeze, server-wide actions |

The client works alone. The server part is optional and only unlocks when the place has it installed.

## Load the client

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()
```

Toggle: `RightShift`, or the `A` button on mobile. Header badge shows `LOCAL` or `SERVER`.

## Install the server part

1. Open your place in Roblox Studio.
2. Insert a `Script` into `ServerScriptService`.
3. Paste the contents of [Server/UniversalAdminServer.lua](Server/UniversalAdminServer.lua) into it.
4. Set `OWNER_IDS = { <your user id> }` in the CONFIG block, or keep `ALLOW_GAME_OWNER = true` and publish the game from your own account.
5. Publish. The client then shows `SERVER` and the server tab fills itself.

Paste, do not loadstring: server scripts need `HttpService` enabled, and pasting avoids that dependency.

## Server config

```lua
OWNER_IDS = {},          -- extra user ids
OWNER_NAMES = {},        -- extra usernames
ALLOW_GAME_OWNER = true, -- game creator (CreatorId) is admin automatically
ALLOW_EVERYONE = false,  -- true = anyone with the panel can admin (dev only)
RATE_LIMIT = 25,         -- calls per second per player
BAN_STORE = "UniversalAdmin_Bans_v1", -- DataStore name, set false to disable bans
```

Bans are keyed by user id, enforced on join, and persist through DataStore when it is available.

## Categories

**Character** god mode, heal, respawn, invisible, anti-afk, anti-void, body scale  
**Movement** walk speed, jump power, infinite jump, fly, noclip, click teleport, sprint, fly speed  
**World** fullbright, X-ray, gravity, camera FOV, remove fog, brightness, disable shadows  
**Players** ESP, teleport picker, plus server kick/ban/bring/goto/kill/heal/respawn/freeze/god/speed/jump/give tool when the server part is online  
**Server** teleport all, announce, shutdown, ban list  
**Violence District** auto skill check, auto repair generator (nearby), auto parry, auto heal, auto moonwalk, instant escape, TP nearest generator, survivor/killer auto farm, `VD ESP (All)` + customizable ESP (players, generators, pallets, vaults, gates), inline ESP styles & color palettes, quick save/load & config profiles, keybind manager, gun, ragdoll, give tool, kill all

Search box filters inside the current category.

## Server command list

| Command | Arguments |
|---|---|
| Kick | player, reason |
| Ban | player, reason |
| Unban | userid |
| Bring | player |
| Goto | player |
| Kill | player |
| Heal | player |
| Respawn | player |
| Freeze | player, on/off |
| God | player, on/off |
| Speed | player, value |
| JumpPower | player, value |
| Give Tool | player, tool name |
| Teleport All | none |
| Announce | text |
| Shutdown | none |
| Ban List | none |

`player` accepts a name, display name, prefix, or `all`.

## Limits

- Client-side features are local to your client. The server part is what makes actions real for other players.
- Teleporting other players, kicking and banning only work when `UniversalAdminServer` is installed and you are in `OWNER_IDS` (or you own the game).
- ESP needs an executor with the `Drawing` API.
- Server hop uses `TeleportService` and can fail inside a Studio playtest.
- `Announce` uses a client-side label, because the server cannot draw UI. Games with their own announce system need a hook.

## License

MIT

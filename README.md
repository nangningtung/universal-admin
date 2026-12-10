# UniversalAdmin

Client-side admin panel for Roblox. Works on any map, no game-side install.
Owner is auto-detected from the executor, so only you get the panel.

## Load

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()
```

Toggle: `RightShift` (or the `A` button on mobile).

## Features

- God mode, heal, respawn
- Walk speed / jump power / gravity / camera FOV sliders
- Fly (WASD + Space / LeftCtrl), noclip, infinite jump
- Invisible, fullbright, X-ray, player ESP with distance
- Teleport list (players + world parts), copy position
- Server hop, rejoin, unload

Search box filters the list.

## Config

Top of `UniversalAdmin.lua`:

```lua
AUTO_OWNER = true,        -- executor becomes owner
OWNER_IDS = {},           -- extra user ids
OWNER_NAMES = {},         -- extra usernames
TOGGLE_KEY = Enum.KeyCode.RightShift,
```

## Limits

This is a client script, so everything is local to your client.

- Teleport to other players works through your own character, not the server.
  Pushing other players needs a server-side script or a game that trusts client remotes.
- `give tool`, `kill all`, `bring` are not included because they differ per game.
- Server hop uses `TeleportService`, so it can fail inside a studio playtest.
- ESP needs an executor with the `Drawing` API. Unsupported executors get a toast.

## Files

- `UniversalAdmin.lua` - the whole admin, single file
- `LICENSE` - MIT

## License

MIT

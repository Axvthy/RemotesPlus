# Remotes+

A Roblox Studio debugging toolkit for inspecting server-received RemoteEvent calls, explicitly wrapped RemoteFunction calls, remote instances, arguments, call history, and generated Luau examples.

> **Compatibility:** Studio / normal Roblox experiences. This is not an executor script and does not use executor hooks, `getrawmetatable`, `hookmetamethod`, or `loadstring`.

## Features

- Live server-side logging of incoming `RemoteEvent.OnServerEvent` calls.
- Opt-in logging of `RemoteFunction.OnServerInvoke` through a wrapper.
- RemoteEvent and RemoteFunction explorer.
- Argument viewer with basic type/value inspection.
- Timestamped history (last 500 calls).
- Search and per-remote blacklist (UI filtering only).
- Luau call-template generator.
- Developer UserId allowlist for viewing logs.

## Installation

1. Copy `src/Server/RemoteSpyServer.lua` into a **ModuleScript** named `RemoteSpyServer` under `ServerScriptService`.
2. Copy `src/Server/Bootstrap.server.lua` into a **Script** under `ServerScriptService`, named `RemoteSpyBootstrap`.
3. Copy `src/Client/RemoteSpyClient.client.lua` into a **LocalScript** under `StarterPlayer > StarterPlayerScripts`.
4. Open `RemoteSpyServer.lua` and replace the example UserId in `AUTHORIZED_USER_IDS` with your Roblox UserId.
5. Start a Studio test session. Open the output window to see startup messages.

The server creates `ReplicatedStorage/RemoteSpy/LogUpdate` automatically.

## RemoteEvent monitoring

RemoteEvents are observed on the server through `OnServerEvent`. The logger records the player who fired the event and a safe, display-oriented representation of the arguments. It does not modify the event's behavior.

## RemoteFunction monitoring

Roblox exposes one `OnServerInvoke` callback per RemoteFunction. For that reason, RemoteFunctions must be explicitly wrapped after their normal handler is assigned.

Example server code:

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Spy = require(game.ServerScriptService.RemoteSpyServer)

local remote = ReplicatedStorage:WaitForChild("GetPlayerData")

remote.OnServerInvoke = function(player)
    return {
        Cash = player.leaderstats.Cash.Value
    }
end

Spy.WrapFunction(remote)
```

Call `Spy.WrapFunction(remote)` after assigning `OnServerInvoke`. If another script later replaces `OnServerInvoke`, wrap it again after that assignment.

## Using the code generator

Select a history entry and press **GENERATE CODE**. The output is a Luau template showing the remote path and captured arguments. Instance arguments are represented as comments/placeholders because an instance path may not be stable or uniquely resolvable later.

Generated code is for controlled testing in your own experience. Review it before running it.

## Security notes

- Keep the allowlist restricted to trusted developer UserIds.
- Do not leave debugging logs enabled in production unless intentionally required.
- Logs can contain sensitive gameplay data. Avoid logging credentials, private tokens, or personal information.
- Blacklisting hides entries in this UI; it does not block, disable, or secure the underlying remote.
- This tool is observational, not a security boundary. Validate all remote arguments and permissions in your actual server gameplay code.
- A client-side LocalScript cannot universally intercept every other LocalScript's `FireServer` call. Server-side `OnServerEvent` logging is the reliable observation point for incoming RemoteEvents.

## Repository layout

```text
RemotesPlus/
├── README.md
├── LICENSE
├── default.project.json
├── src/
│   ├── Server/
│   │   ├── RemoteSpyServer.lua
│   │   └── Bootstrap.server.lua
│   └── Client/
│       └── RemoteSpyClient.client.lua
└── docs/
    └── SECURITY.md
```

## License

MIT. See [LICENSE](LICENSE).

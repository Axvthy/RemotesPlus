# Security and limitations

## What the tool observes

- `RemoteEvent.OnServerEvent` provides the server-side observation point for client-to-server RemoteEvent calls.
- `RemoteFunction.OnServerInvoke` can be observed only when the game's existing callback is wrapped with `Spy.WrapFunction`.
- The tool does not globally intercept arbitrary client Lua execution or every client-side method call.

## What the tool does not do

- It does not bypass game permissions.
- It does not block or modify remote calls.
- The blacklist only filters the local UI.
- It does not grant currency, gamepasses, admin privileges, or other entitlements.
- It does not provide executor-specific hooks.

## Recommended testing

Use a private Studio test server and test accounts. Validate authorization, ownership, prices, quantities, cooldowns, and all important state changes on the server. Never rely on client-supplied values as proof of permission or payment.

# GhostNet 👻

A lightweight, strictly-typed (`--!strict`) networking wrapper for Roblox Luau featuring automatic `RemoteEvent` management and built-in per-player rate limiting.

## Features
- **Zero Setup Remotes:** Automatically creates and fetches `RemoteEvent` instances under `ReplicatedStorage`.
- **Anti-Spam Rate Limiting:** Built-in token bucket rate limiting on the server drops excessive requests before callbacks execute.
- **Memory Safe:** Automatically cleans up player rate-limit buckets when a player leaves the server.
- **Strict Luau Typing:** Written with `--!strict` for clean autocomplete in Roblox Studio and external editors.

## Installation
1. Download `src/GhostNet.luau` or copy its contents into a `ModuleScript` named `GhostNet` inside `ReplicatedStorage`.
2. Require the module from both Server and Client scripts.

## Quick Example

### Server (`ServerScriptService`)
```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GhostNet = require(ReplicatedStorage.GhostNet)

-- Allow max 5 requests every 2 seconds per player
local AttackRemote = GhostNet.new("PlayerAttack", {
	MaxRequests = 5,
	WindowSeconds = 2,
})

AttackRemote:OnServerEvent(function(player, targetPosition)
	if typeof(targetPosition) ~= "Vector3" then return end
	print(player.Name .. " attacked at:", targetPosition)
end)

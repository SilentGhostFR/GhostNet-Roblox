--!strict
-- GhostNet: Lightweight, rate-limited networking wrapper for Roblox
-- Author: SilentGhostFR

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GhostNet = {}
GhostNet.__index = GhostNet

local FOLDER_NAME = "_GhostNetRemotes"
local IS_SERVER = RunService:IsServer()

export type RateLimitConfig = {
	MaxRequests: number,
	WindowSeconds: number,
}

local function getRemoteFolder(): Folder
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if not folder then
		if IS_SERVER then
			local newFolder = Instance.new("Folder")
			newFolder.Name = FOLDER_NAME
			newFolder.Parent = ReplicatedStorage
			return newFolder
		else
			folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
		end
	end
	return folder :: Folder
end

function GhostNet.new(name: string, rateLimit: RateLimitConfig?)
	local self = setmetatable({}, GhostNet)
	self.Name = name
	self.RateLimit = rateLimit or { MaxRequests = 15, WindowSeconds = 1 }
	self._buckets = {} :: { [number]: { count: number, resetTime: number } }

	local folder = getRemoteFolder()
	if IS_SERVER then
		local existing = folder:FindFirstChild(name)
		if existing then
			self._remote = existing :: RemoteEvent
		else
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
			self._remote = remote
		end

		Players.PlayerRemoving:Connect(function(player)
			self._buckets[player.UserId] = nil
		end)
	else
		self._remote = folder:WaitForChild(name) :: RemoteEvent
	end

	return self
end

function GhostNet:_isAllowed(player: Player): boolean
	local now = os.clock()
	local bucket = self._buckets[player.UserId]

	if not bucket or now >= bucket.resetTime then
		self._buckets[player.UserId] = {
			count = 1,
			resetTime = now + self.RateLimit.WindowSeconds,
		}
		return true
	end

	if bucket.count < self.RateLimit.MaxRequests then
		bucket.count += 1
		return true
	end

	return false
end

function GhostNet:FireServer(...: any)
	assert(not IS_SERVER, "[GhostNet] FireServer can only be called from the Client.")
	self._remote:FireServer(...)
end

function GhostNet:FireClient(player: Player, ...: any)
	assert(IS_SERVER, "[GhostNet] FireClient can only be called from the Server.")
	self._remote:FireClient(player, ...)
end

function GhostNet:FireAllClients(...: any)
	assert(IS_SERVER, "[GhostNet] FireAllClients can only be called from the Server.")
	self._remote:FireAllClients(...)
end

function GhostNet:OnServerEvent(callback: (player: Player, ...any) -> ()): RBXScriptConnection
	assert(IS_SERVER, "[GhostNet] OnServerEvent can only be bound on the Server.")
	return self._remote.OnServerEvent:Connect(function(player: Player, ...: any)
		if self:_isAllowed(player) then
			callback(player, ...)
		end
	end)
end

function GhostNet:OnClientEvent(callback: (...any) -> ()): RBXScriptConnection
	assert(not IS_SERVER, "[GhostNet] OnClientEvent can only be bound on the Client.")
	return self._remote.OnClientEvent:Connect(callback)
end

return GhostNet

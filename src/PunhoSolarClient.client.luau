local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local packageFolder = ReplicatedStorage:WaitForChild("PunhoSolar")
local config = require(packageFolder:WaitForChild("Config"))
local vfx = require(packageFolder:WaitForChild("Visuals"))
local request = packageFolder:WaitForChild("Request")
local effects = packageFolder:WaitForChild("Effects")

local cameraShake = require(packageFolder:WaitForChild("CameraShake"))
local react = require(packageFolder:WaitForChild("HitReaction"))
local motion = require(packageFolder:WaitForChild("Movimento"))
local audio = require(packageFolder:WaitForChild("Sonoplastia"))

local nextRequest = 0
local poses = {}
local origins = {}
local impacts = {}

cameraShake.Start()
script.Destroying:Connect(cameraShake.Reset)
script.Destroying:Connect(audio.Destroy)

local function beginPose(id, character, startedAt, direction)
	if not character then
		return
	end
	local pose =
		{ character = character, joints = {}, applied = {}, startedAt = startedAt, direction = direction }
	motion.bind(pose)
	poses[id] = pose
end

local function restorePose(pose)
	for joint, sample in pose.applied do
		if joint.Parent and joint.Transform == sample.written then
			joint.Transform = sample.original
		end
		pose.applied[joint] = nil
	end
end

RunService.PreAnimation:Connect(function()
	for _, pose in poses do
		restorePose(pose)
	end
end)

player.CharacterRemoving:Connect(function(character)
	for id, pose in poses do
		if pose.character == character then
			restorePose(pose)
			poses[id] = nil
			vfx.Cancel(id)
			audio.Cancel(id)
		end
	end
	cameraShake.Reset()
end)

RunService.PreSimulation:Connect(function(dt)
	if not next(poses) then
		return
	end
	local now = workspace:GetServerTimeNow()
	for id, pose in poses do
		restorePose(pose)
		if not pose.character.Parent or not motion.apply(pose, now, dt) then
			poses[id] = nil
		end
	end
end)

local function windup(id, character, start, direction)
	if not character then
		return
	end
	beginPose(id, character, start, direction)
	vfx.Windup(id, character, start)
	audio.Windup(id, character, start)
end

local function cast(id, character, origin, direction, start)
	if not poses[id] then
		beginPose(id, character, start - config.Windup, direction)
	end
	local pose = poses[id]
	if pose then
		pose.launchedAt = start
		pose.direction = direction
	end
	origins[id] = origin
	task.delay(config.StreamDuration + 1, function()
		origins[id] = nil
	end)
	vfx.Cast(id, origin, direction, start, character)
	audio.Cast(id, origin, direction, start)
end

local function impact(id, position, normal, color, material)
	local origin = origins[id]
	origins[id] = nil
	local progress = if origin then math.clamp((position - origin).Magnitude / config.Range, 0, 1) else 0
	impacts[id] = progress
	task.delay(1, function()
		impacts[id] = nil
	end)
	vfx.Impact(id, position, normal, color, material, progress)
	audio.Impact(id, position)
end

local function hit(id, targets, position, direction)
	react(targets, position, direction, impacts[id] or 0)
	audio.Hit(id, position)
end

local function cancel(id)
	origins[id] = nil
	vfx.Cancel(id)
	audio.Cancel(id)
	local pose = poses[id]
	if pose and not pose.releaseAt then
		pose.releaseAt = workspace:GetServerTimeNow()
	end
end

local handlers = { Windup = windup, Cast = cast, Impact = impact, Hit = hit, Cancel = cancel }

effects.OnClientEvent:Connect(function(action, ...)
	local handle = handlers[action]
	if handle then
		handle(...)
	end
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or input.KeyCode ~= Enum.KeyCode.Z or UserInputService:GetFocusedTextBox() then
		return
	end
	local now = os.clock()
	if now < nextRequest then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	nextRequest = now + 0.15

	local ray = mouse.UnitRay
	local direction = ray.Direction * 700
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(ray.Origin, direction, params)
	request:FireServer(if hit then hit.Position else ray.Origin + direction)
end)

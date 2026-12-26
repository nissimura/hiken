local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ability = ReplicatedStorage:WaitForChild("PunhoSolar")
local request = ability:WaitForChild("Request")
local effects = ability:WaitForChild("Effects")
local config = require(ability:WaitForChild("Config"))

local lastRequest = {}
local readyAt = {}
local projectiles = {}
local burns = setmetatable({}, { __mode = "k" })
local nextId = 0

local function getRoot(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root and root:IsA("BasePart") and root or nil
end

local function getLivingCharacter(player)
	local character = player.Character
	if not character or not character:IsDescendantOf(workspace) then
		return nil
	end
	local root = getRoot(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 or humanoid.Sit or humanoid.PlatformStand then
		return nil
	end
	return character, root
end

local function finitePoint(point)
	return typeof(point) == "Vector3"
		and math.abs(point.X) <= 1e7
		and math.abs(point.Y) <= 1e7
		and math.abs(point.Z) <= 1e7
end

local function aimFrom(origin, target, fallback)
	local offset = target - origin
	return if offset.Magnitude > 0.1 then offset.Unit else fallback
end

local function closeToPath(point, origin, direction, length)
	local offset = point - origin
	local along = math.clamp(offset:Dot(direction), 0, length)
	return (offset - direction * along).Magnitude <= config.ViewDistance
end

local function sendAlongPath(owner, origin, direction, length, ...)
	local recipients = {}
	for _, player in Players:GetPlayers() do
		local root = getRoot(player.Character)
		if player == owner or (root and closeToPath(root.Position, origin, direction, length)) then
			recipients[player] = true
			effects:FireClient(player, ...)
		end
	end
	return recipients
end

local function cancelFor(recipients, id)
	for player in recipients do
		if player.Parent == Players then
			effects:FireClient(player, "Cancel", id)
		end
	end
end

local function findHumanoid(instance)
	local ancestor = instance.Parent
	while ancestor and ancestor ~= workspace do
		if ancestor:IsA("Model") then
			local humanoid = ancestor:FindFirstChildOfClass("Humanoid")
			if humanoid then
				return humanoid, ancestor
			end
		end
		ancestor = ancestor.Parent
	end
	return nil, nil
end

local function isEnemy(owner, character)
	local victim = Players:GetPlayerFromCharacter(character)
	if victim == owner then
		return false
	end
	return not (
		victim
		and owner.Team
		and victim.Team == owner.Team
		and not owner.Neutral
		and not victim.Neutral
	)
end

local function applyBurn(humanoid)
	local token = {}
	burns[humanoid] = token
	task.spawn(function()
		for _ = 1, config.BurnDuration do
			task.wait(1)
			if burns[humanoid] ~= token or not humanoid:IsDescendantOf(workspace) or humanoid.Health <= 0 then
				break
			end
			humanoid:TakeDamage(config.BurnDamage)
		end
		if burns[humanoid] == token then
			burns[humanoid] = nil
		end
	end)
end

local function damageTarget(projectile, visited, humanoid, character, center)
	if
		not humanoid
		or visited[humanoid]
		or humanoid.Health <= 0
		or not isEnemy(projectile.owner, character)
	then
		return
	end
	visited[humanoid] = true
	local health = humanoid.Health
	humanoid:TakeDamage(config.Damage)
	if humanoid.Health >= health then
		return
	end

	table.insert(projectile.hitModels, character)
	local root = getRoot(character)
	if root and root.AssemblyRootPart and not root.AssemblyRootPart.Anchored then
		local away = root.Position - center
		local horizontal = Vector3.new(away.X, 0, away.Z)
		if horizontal.Magnitude < 0.5 then
			horizontal = Vector3.new(projectile.direction.X, 0, projectile.direction.Z)
		end
		if horizontal.Magnitude < 0.01 then
			horizontal = Vector3.zAxis
		end
		local velocityDirection = (horizontal.Unit + Vector3.yAxis * 0.32).Unit
		root:ApplyImpulse(velocityDirection * (config.Knockback * root.AssemblyMass))
	end
	if humanoid.Health > 0 then
		applyBurn(humanoid)
	end
end

local function surfaceAppearance(hit)
	local surface = hit.Instance
	if surface == workspace.Terrain then
		if hit.Material == Enum.Material.Water then
			return surface.WaterColor, Enum.Material.SmoothPlastic
		end
		return surface:GetMaterialColor(hit.Material), hit.Material
	end
	return surface.Color, hit.Material
end

local function finishImpact(projectile, hit)
	projectiles[projectile.id] = nil
	local position = hit.Position
	local directlyHit, directCharacter = findHumanoid(hit.Instance)
	local textureHit = hit
	if directCharacter then
		local floorParams = RaycastParams.new()
		floorParams.ExcludeInstances = { projectile.character, directCharacter }
		floorParams.RespectCanCollide = true
		textureHit = workspace:Raycast(position, -Vector3.yAxis * config.Radius, floorParams) or hit
	end
	local color, material = surfaceAppearance(textureHit)
	local notified = sendAlongPath(
		projectile.owner,
		position,
		Vector3.zero,
		0,
		"Impact",
		projectile.id,
		position,
		hit.Normal,
		color,
		material
	)
	for player in projectile.recipients do
		if not notified[player] and player.Parent == Players then
			effects:FireClient(player, "Cancel", projectile.id)
		end
	end

	local overlap = OverlapParams.new()
	overlap.ExcludeInstances = { projectile.character }
	projectile.hitModels = {}
	local visited = {}
	damageTarget(projectile, visited, directlyHit, directCharacter, position)
	for _, part in workspace:GetPartBoundsInRadius(position, config.Radius, overlap) do
		local humanoid, character = findHumanoid(part)
		damageTarget(projectile, visited, humanoid, character, position)
	end
	if #projectile.hitModels > 0 then
		for observer in notified do
			if observer.Parent == Players then
				effects:FireClient(
					observer,
					"Hit",
					projectile.id,
					projectile.hitModels,
					position,
					projectile.direction
				)
			end
		end
	end
end

local function trace(projectile, origin, delta, radius)
	local params = projectile.raycastParams
	for _ = 1, 12 do
		local hit
		if radius > 0 then
			hit = workspace:Spherecast(origin, radius, delta, params)
		end

		hit = hit or workspace:Raycast(origin, delta, params)
		if not hit then
			return nil, true
		end

		local humanoid, character = findHumanoid(hit.Instance)
		if humanoid and humanoid.Health > 0 and isEnemy(projectile.owner, character) then
			return hit, true
		end
		if not humanoid and (hit.Instance == workspace.Terrain or hit.Instance.CanCollide) then
			return hit, true
		end

		table.insert(projectile.exclusions, character or hit.Instance)
		params.ExcludeInstances = projectile.exclusions
	end

	return nil, false
end

local function launch(id, player, character, target, windupRecipients)
	local liveCharacter, root = getLivingCharacter(player)
	if player.Parent ~= Players or liveCharacter ~= character then
		cancelFor(windupRecipients, id)
		return
	end

	local chest = root.Position + Vector3.yAxis * 0.85
	local look = aimFrom(chest, target, root.CFrame.LookVector)
	local horizontal = Vector3.new(look.X, 0, look.Z)
	local right = root.CFrame.RightVector
	if horizontal.Magnitude > 0.05 then
		local facing = CFrame.lookAt(root.Position, root.Position + horizontal.Unit)
		right = facing.RightVector
		if not root.Anchored and root.CFrame.LookVector:Dot(facing.LookVector) < 0.99 then
			root.CFrame = facing
		end
	end

	local muzzleOffset = right * 0.95 + look * 1.05
	local origin = chest + muzzleOffset
	local direction = aimFrom(origin, target, look)

	if direction:Dot(look) <= 0 then
		direction = look
	end
	local launchedAt = workspace:GetServerTimeNow()
	local exclusions = { character }
	local params = RaycastParams.new()
	params.ExcludeInstances = exclusions
	local projectile = {
		id = id,
		owner = player,
		character = character,
		origin = origin,
		direction = direction,
		launchedAt = launchedAt,
		distance = 0,
		raycastParams = params,
		exclusions = exclusions,
	}
	local muzzleHit, muzzleClear = trace(projectile, chest, muzzleOffset, 0)
	if not muzzleClear then
		cancelFor(windupRecipients, id)
		return
	end
	if muzzleHit then
		projectile.origin = chest
		projectile.recipients =
			sendAlongPath(player, chest, direction, 0, "Cast", id, character, chest, direction, launchedAt)
		finishImpact(projectile, muzzleHit)
		return
	end

	projectile.recipients = sendAlongPath(
		player,
		origin,
		direction,
		config.Range,
		"Cast",
		id,
		character,
		origin,
		direction,
		launchedAt
	)
	projectiles[id] = projectile
end

request.OnServerEvent:Connect(function(player, target)
	local now = workspace:GetServerTimeNow()
	if now - (lastRequest[player] or -math.huge) < 0.12 then
		return
	end
	lastRequest[player] = now
	if now < (readyAt[player] or 0) or not finitePoint(target) then
		return
	end

	local character, root = getLivingCharacter(player)
	if not character then
		return
	end
	readyAt[player] = now + config.Cooldown
	nextId += 1
	local id = nextId
	local direction = aimFrom(root.Position + Vector3.yAxis * 0.85, target, root.CFrame.LookVector)
	local recipients =
		sendAlongPath(player, root.Position, Vector3.zero, 0, "Windup", id, character, now, direction)
	task.delay(config.Windup, launch, id, player, character, target, recipients)
end)

RunService.Heartbeat:Connect(function()
	if next(projectiles) == nil then
		return
	end
	local now = workspace:GetServerTimeNow()
	for id, projectile in projectiles do
		local distance = math.min(config.Range, (now - projectile.launchedAt) * config.Speed)
		local step = distance - projectile.distance
		if step > 0 then
			local origin = projectile.origin + projectile.direction * projectile.distance
			local hitRadius = math.min(config.MaxSize * 0.125, 0.85 + distance * 0.045)
			local hit, checked = trace(projectile, origin, projectile.direction * step, hitRadius)
			if hit then
				finishImpact(projectile, hit)
			elseif checked then
				projectile.distance = distance
				if distance >= config.Range then
					projectiles[id] = nil
					local remaining = math.max(0, config.StreamDuration - (now - projectile.launchedAt))
					task.delay(remaining, cancelFor, projectile.recipients, id)
				end
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastRequest[player] = nil
	readyAt[player] = nil
	for id, projectile in projectiles do
		if projectile.owner == player then
			projectiles[id] = nil
			cancelFor(projectile.recipients, id)
		end
	end
end)

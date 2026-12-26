local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local config = require(script.Parent.Config)
local Particles = require(script.Parent.Particles)
local Fx = {}
local V, CF, Y, rgb = Vector3.new, CFrame.new, Vector3.yAxis, Color3.fromRGB
local random = Random.new()
local jobs, connection = {}, nil
local ringPool = {}
Fx.white, Fx.lemon, Fx.gold, Fx.orange, Fx.red =
	rgb(255, 253, 196), rgb(255, 219, 85), rgb(255, 148, 29), rgb(255, 77, 15), rgb(189, 20, 9)

function Fx.random(a, b)
	return random:NextNumber(a, b)
end

function Fx.quality(pos)
	local cam, player = workspace.CurrentCamera, Players.LocalPlayer
	local distance = if cam then (cam.CFrame.Position - pos).Magnitude else 0
	if distance > config.ViewDistance + config.Range then
		return 0
	end
	local override = player and player:GetAttribute("PunhoSolarQuality")
	local tier = if Input.PreferredInput == Enum.PreferredInput.Touch then 2 else 3
	if cam and cam.ViewportSize.Y < 550 then
		tier = math.min(2, tier)
	end
	local graphics = UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	if graphics > 0 and graphics <= 3 then
		tier = 1
	end
	if typeof(override) == "number" then
		tier = math.clamp(math.round(override), 1, 3)
	end
	local q = ({ 0.36, 0.65, 1 })[tier]
	if distance > 175 then
		q *= 0.24
	elseif distance > 85 then
		q *= 0.56
	end
	if #jobs > 65 then
		q *= 0.56
	end
	return math.max(0.12, q)
end

function Fx.falloff(pos, limit)
	local player = Players.LocalPlayer
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local cam = workspace.CurrentCamera
	local eye = if root then root.Position elseif cam then cam.CFrame.Position else nil
	return if eye then math.clamp(1 - (eye - pos).Magnitude / limit, 0, 1) else 0
end

local function tickJobs(dt)
	local now = os.clock()
	for i = #jobs, 1, -1 do
		local job = jobs[i]
		local age = now - job.start
		if age < 0 then
			continue
		end
		if
			not job.host.Parent
			or job.run(math.min(1, age / job.life), age, dt) == false
			or age >= job.life
		then
			jobs[i] = jobs[#jobs]
			jobs[#jobs] = nil
			if job.finish then
				job.finish()
			end
		end
	end
	if #jobs == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

function Fx.animate(host, life, run, finish, delay)
	table.insert(
		jobs,
		{ host = host, life = life, run = run, finish = finish, start = os.clock() + (delay or 0) }
	)
	if not connection then
		connection = RunService.PreRender:Connect(tickJobs)
	end
end

function Fx.tween(o, life, props)
	TweenService:Create(o, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

function Fx.group(name, life)
	local f = Instance.new("Folder")
	f.Name = "PunhoSolar_" .. name
	f.Parent = workspace
	Debris:AddItem(f, life)
	return f
end

function Fx.frame(p, d)
	return CFrame.lookAt(p, p + d, if math.abs(d.Y) > 0.97 then Vector3.zAxis else Y)
end

function Fx.anchor(group, cf, name)
	local a = Instance.new("Part")
	a.Name = name or "Origem"
	a.Anchored = true
	a.CanCollide, a.CanTouch, a.CanQuery, a.CastShadow = false, false, false, false
	a.Size, a.Transparency, a.CFrame = Vector3.one * 0.12, 1, cf
	a.Parent = group
	return a
end

function Fx.attach(host, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf or CFrame.identity
	a.Parent = host
	return a
end

function Fx.light(host, brightness, range)
	local light = Instance.new("PointLight")
	light.Color, light.Shadows, light.Brightness, light.Range = Fx.orange, false, brightness, range
	light.Parent = host
	return light
end

function Fx.beam(a, b, width, tail, color, fade)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.Width0, beam.Width1 = width, tail
	beam.Segments = 9
	beam.Color, beam.Transparency = color, fade
	beam.LightEmission, beam.LightInfluence = 0.66, 0
	beam.Parent = a
	return beam
end

local function getRing()
	local ring = table.remove(ringPool)
	if ring then
		return ring
	end
	local host = Fx.anchor(nil, CFrame.identity, "Onda")
	local nodes, arcs = {}, {}
	for i = 1, 4 do
		nodes[i] = Fx.attach(host)
	end
	for i = 1, 4 do
		arcs[i] =
			Fx.beam(nodes[i], nodes[i % 4 + 1], 0, 0, ColorSequence.new(Fx.white), NumberSequence.new(1))
		arcs[i].Segments = 22
	end
	return { part = host, nodes = nodes, arcs = arcs }
end

function Fx.ring(group, origin, axis, r0, r1, width, life, color, opacity, drift)
	local ring = getRing()
	local base = Fx.frame(origin, axis)
	local host = ring.part
	host.CFrame, host.Parent = base, group
	for i, beam in ring.arcs do
		beam.Color = ColorSequence.new(color)
		beam.Transparency = NumberSequence.new(1)
	end
	Fx.animate(host, life, function(u)
		local e = 1 - (1 - u) ^ 2
		local r = r0 + (r1 - r0) * e
		host.CFrame = base + axis * ((drift or 0) * e)
		local fade = NumberSequence.new(1 - opacity * (1 - u) ^ 1.55)
		for i, beam in ring.arcs do
			local a = (i - 1) * math.pi / 2
			local x, y = math.cos(a), math.sin(a)
			ring.nodes[i].CFrame = CFrame.fromMatrix(V(x * r, y * r, 0), V(-y, x, 0), Vector3.zAxis)
			beam.CurveSize0, beam.CurveSize1 = r * 0.552285, r * 0.552285
			beam.Width0, beam.Width1 = width * (1 - u), width * (1 - u)
			beam.Transparency = fade
		end
	end, function()
		if not host.Parent then
			return
		end
		host.Parent = nil
		if #ringPool < 10 then
			table.insert(ringPool, ring)
		else
			host:Destroy()
		end
	end)
end

function Fx.helix(host, segments, width, color, alpha)
	local nodes, beams = {}, {}
	for i = 1, segments + 1 do
		nodes[i] = Fx.attach(host)
		if i > 1 then
			local start, finish = color.Keypoints[1].Value, color.Keypoints[2].Value
			local tint = ColorSequence.new(
				start:Lerp(finish, (i - 2) / segments),
				start:Lerp(finish, (i - 1) / segments)
			)
			local b = Fx.beam(nodes[i - 1], nodes[i], 0, 0, tint, NumberSequence.new(alpha))
			b.LightEmission = 0.42
			beams[i - 1] = b
		end
	end
	return function(phase, radius, length, turns, weight)
		local sweep = math.pi * 2 * turns
		local curve = math.sqrt((radius * sweep) ^ 2 + length ^ 2) / (3 * segments)
		local last = 0
		for i, node in nodes do
			local t = (i - 1) / segments
			local a = phase + sweep * t
			local x, y = math.cos(a), math.sin(a)
			local r = radius * (1 + 0.085 * math.sin(phase * 1.8 + t * 11))
			local d = V(-y * r * sweep, x * r * sweep, length).Unit
			node.CFrame = CFrame.fromMatrix(V(x * r, y * r, t * length), d, V(x, y, 0))
			local w = width
				* weight
				* math.max(0, math.sin(t * math.pi)) ^ 0.65
				* (0.81 + 0.19 * math.sin(phase + 15 * t))
			if i > 1 then
				local beam = beams[i - 1]
				beam.CurveSize0, beam.CurveSize1 = curve, curve
				beam.Width0, beam.Width1 = last, w
			end
			last = w
		end
	end
end

function Fx.rays(group, center, axis, count, radius, life, q)
	local base = Fx.frame(center, axis)
	local anchor = Fx.anchor(group, base, "Linhas")
	local rays = {}
	for i = 1, math.ceil(count * q) do
		local a = i * 2.4 + Fx.random(-0.26, 0.26)
		local d = V(math.cos(a), math.sin(a), Fx.random(-0.85, 0.06)).Unit * radius * Fx.random(0.48, 1.2)
		local from, to = Fx.attach(anchor), Fx.attach(anchor)
		local w = Fx.random(0.035, 0.23) * radius / 15
		local b = Fx.beam(from, to, w, 0, ColorSequence.new(Fx.white, Fx.gold), NumberSequence.new(0.14))
		rays[i] = { d, w, b, from, to }
	end
	Fx.animate(anchor, life, function(t)
		local e = 1 - (1 - t) ^ 3
		for _, ray in rays do
			ray[4].Position = ray[1] * (0.07 + 0.93 * t)
			ray[5].Position = ray[1] * (0.31 + 0.69 * e)
			ray[3].Width0 = ray[2] * (1 - t)
		end
	end, function()
		anchor:Destroy()
	end)
end

function Fx.floor(pos, depth)
	local params = RaycastParams.new()
	local exclude = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(exclude, player.Character)
		end
	end
	params.ExcludeInstances, params.RespectCanCollide = exclude, true
	for _ = 1, 4 do
		local hit = workspace:Raycast(pos + Y * 0.75, -Y * (depth + 0.75), params)
		if not hit or hit.Material == Enum.Material.Water then
			break
		end
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if not model or not model:FindFirstChildOfClass("Humanoid") then
			return if hit.Normal.Y > 0.5 then hit else nil
		end
		table.insert(exclude, model)
		params.ExcludeInstances = exclude
	end
	return nil
end

function Fx.rubble(group, hit, count, power, q, color, material)
	if not hit then
		return
	end
	local pos = hit.Position + hit.Normal * 0.17
	local anchor = Fx.anchor(group, Fx.frame(pos, hit.Normal), "Poeira")
	Particles.burst(anchor, "Dust", power * 0.37, 16, q)
	if q < 0.24 then
		return
	end
	local tint = color
		or (
			if hit.Instance == workspace.Terrain
				then workspace.Terrain:GetMaterialColor(hit.Material)
				else hit.Instance.Color
		)
	for i = 1, math.ceil(count * q) do
		local t = i * 2.4
		local radial = V(math.cos(t), 0, math.sin(t))
		local start = pos + radial * Fx.random(0.04, 0.26) * power
		local p = Fx.anchor(group, CF(start), "Fragmento")
		local size = Fx.random(0.015, 0.066) * power
		p.Size = V(size, size * Fx.random(0.34, 0.83), size * Fx.random(0.67, 1.55))
		p.Color, p.Material, p.Transparency = tint:Lerp(rgb(42, 18, 12), 0.29), material or hit.Material, 0
		local vel = radial * Fx.random(0.64, 1.62) * power + Y * Fx.random(1.9, 3.3) * power
		local spin = Fx.random(-11, 11)
		local hot = power > 8 and q > 0.43 and i % 3 == 1
		if hot then
			vel = radial * Fx.random(1.72, 2.49) * power + Y * Fx.random(3.25, 4.95) * power
		end
		local rockColor = p.Color
		if hot then
			local trail = Instance.new("Trail")
			trail.Attachment0 = Fx.attach(p, CF(0, size * 0.31, 0))
			trail.Attachment1 = Fx.attach(p, CF(0, -size * 0.31, 0))
			trail.FaceCamera = true
			trail.Lifetime = 0.135
			trail.Texture = "rbxassetid://258126401"
			trail.LightEmission = 0.46
			trail.Color = ColorSequence.new(Fx.lemon, Fx.red)
			trail.Transparency = NumberSequence.new(0.18, 1)
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Parent = p
			local spark = Particles.make(p, "Embers", 0.66, 27 * q)
			spark.Lifetime = NumberRange.new(0.12, 0.29)
			spark.Speed = NumberRange.new(0.7, 4)
			spark.Acceleration = -Y * 21
		end
		local gravity = math.max(1, workspace.Gravity)

		local life = math.clamp(2 * vel:Dot(hit.Normal) / (gravity * math.max(0.5, hit.Normal.Y)), 0.095, 1.1)
		Fx.animate(p, life, function(u, age)
			local elapsed = math.min(age, life)
			p.CFrame = CF(start + vel * elapsed - Y * (0.5 * gravity * elapsed ^ 2))
				* CFrame.Angles(spin * elapsed, t, elapsed * 8)
			if hot then
				p.Color = Fx.gold:Lerp(Fx.orange, math.min(1, u * 4)):Lerp(rockColor, math.min(1, u * 1.31))
			end
			p.Transparency = math.clamp((u - 0.69) / 0.31, 0, 1)
		end, function()
			if hot and p.Parent then
				local land = Fx.floor(p.Position + Y * 0.9, 2)
				if land then
					local chip = Fx.attach(anchor)
					chip.WorldCFrame = Fx.frame(land.Position + land.Normal * 0.09, land.Normal)
					Particles.burst(chip, "Embers", 0.41, 5, q)
					Particles.burst(chip, "Dust", 0.84, 2, q)
				end
			end
			p:Destroy()
		end)
	end
end

return Fx

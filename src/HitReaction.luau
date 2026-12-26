local Run = game:GetService("RunService")
local Fx = require(script.Parent.EffectsKit)
local Particles = require(script.Parent.Particles)
local config = require(script.Parent.Config)
local reactions = {}
local before, after

local function reset(state)
	for j, sample in state.applied do
		if j.Parent and j.Transform == sample[2] then
			j.Transform = sample[1]
		end
		state.applied[j] = nil
	end
end

local function update()
	for model, state in reactions do
		reset(state)
		local t = os.clock() - state.start
		if t > 1.46 or not model.Parent then
			reactions[model] = nil
			continue
		end

		local rise = math.clamp(t / 0.066, 0, 1)
		local blow = (1 - (1 - rise) ^ 3) * math.exp(-math.max(0, t - 0.145) * 5.4)
		local bend = blow
			- 0.39 * math.exp(-((t - 0.55) ^ 2) / 0.054)
			+ 0.16 * math.exp(-((t - 1.08) ^ 2) / 0.009)
		local sway = math.sin(t * 13) * blow
		local delay = math.max(0, t - 0.047)
		local lag = (1 - math.exp(-delay * 42)) * math.exp(-math.max(0, delay - 0.14) * 6.4)
		local brace = math.exp(-((t - 0.43) ^ 2) / 0.045)
		local weight = math.clamp((1.46 - t) / 0.3, 0, 1)
		for name, j in state.joints do
			if not j.Parent then
				continue
			end
			local side = if string.sub(name, 1, 4) == "Left" then -1 else 1
			local pose
			if name == "Waist" then
				pose = CFrame.Angles(0.72 * bend * state.z, 0.32 * sway, -0.5 * bend * state.x)
			elseif name == "Neck" then
				pose = CFrame.Angles(
					-(0.19 * bend + 0.19 * lag) * state.z + 0.12 * sway,
					-0.16 * sway,
					0.18 * bend * state.x
				)
			elseif string.find(name, "Shoulder") then
				pose = CFrame.Angles(
					-0.71 * bend,
					0.14 * sway,
					side * (0.87 * blow + 0.13 * sway + 0.25 * math.abs(bend))
				)
			elseif string.find(name, "Elbow") then
				pose = CFrame.Angles(0.56 * lag + 0.43 * math.abs(bend), 0, 0)
			else
				pose = CFrame.Angles(-0.32 * math.abs(bend) - 0.14 * brace, 0, 0)
			end
			local old = j.Transform
			j.Transform = CFrame.identity:Lerp(pose, weight) * old
			state.applied[j] = { old, j.Transform }
		end
	end
	if not next(reactions) then
		before:Disconnect()
		after:Disconnect()
		before, after = nil, nil
	end
end

local joints = {
	Waist = true,
	Neck = true,
	LeftShoulder = true,
	RightShoulder = true,
	LeftElbow = true,
	RightElbow = true,
	LeftKnee = true,
	RightKnee = true,
}

local function hit(model, center, dir)
	local root = model:FindFirstChild("HumanoidRootPart")
	local body = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or root
	if not root or not body then
		return
	end
	local q = Fx.quality(root.Position)
	if q <= 0 then
		return
	end
	local diff = root.Position - center
	local close = diff.Magnitude < 5
	local flat = Vector3.new(diff.X, 0, diff.Z)
	local away = if flat.Magnitude > 0.55 then flat.Unit else dir
	local localDir = root.CFrame:VectorToObjectSpace(away)
	if reactions[model] then
		reset(reactions[model])
	end
	if q > 0.2 then
		local state = { start = os.clock(), applied = {}, joints = {}, x = localDir.X, z = localDir.Z }
		for _, j in model:GetDescendants() do
			if joints[j.Name] and (j:IsA("AnimationConstraint") or j:IsA("Motor6D")) then
				state.joints[j.Name] = j
			end
		end
		reactions[model] = state
		if not before then
			before = Run.PreAnimation:Connect(function()
				for _, s in reactions do
					reset(s)
				end
			end)
			after = Run.PreSimulation:Connect(update)
		end
	end
	local group = Fx.group("Acerto", config.BurnDuration + 1.16)
	local h = Instance.new("Highlight")
	h.Adornee = model
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.FillColor, h.OutlineColor = Fx.white, Fx.lemon
	h.FillTransparency, h.OutlineTransparency = 0.12, 0
	h.Parent = group
	local a = Fx.anchor(group, Fx.frame(body.Position, Vector3.yAxis), "Queimadura")
	local fire = Particles.make(a, "Combustao", 2.34, 23 * q)
	local sparks = Particles.make(a, "Embers", 0.45, 16 * q)
	local smoke = Particles.make(a, "Rescaldo", 2.47, 7 * q)
	smoke.Lifetime = NumberRange.new(0.45, 0.94)
	local jet = Fx.attach(a)
	jet.WorldCFrame = Fx.frame(body.Position, away)
	Particles.burst(jet, "Sparks", 0.93, 19, q)

	local contact = Fx.anchor(group, Fx.frame(body.Position - away * 0.82, -away), "Contato")
	local size = if close then 8.9 else 4.85
	if Particles.ready("HitSpark") then
		Particles.burst(contact, "HitSpark", size, 1, q)
	end
	if Particles.ready("Facho") then
		Particles.burst(contact, "Facho", size * 0.51, if close then 14 else 6, q)
	end
	if Particles.ready("Choque") then
		Particles.burst(contact, "Choque", size, 1, q)
	end
	local nextTick = 1
	local wake
	if q >= 0.47 and Particles.ready("Conveccao") then
		wake = Particles.make(a, "Conveccao", 2.4, 18 * q)
		wake.Lifetime = NumberRange.new(0.17, 0.33)
		wake.Speed = NumberRange.new(0.5, 2)
	end
	Fx.animate(group, config.BurnDuration, function(u, t)
		if not body:IsDescendantOf(workspace) then
			return false
		end
		a.CFrame = Fx.frame(
			body.Position + Vector3.new(0.58 * math.cos(9 * t), -0.45, 0.44 * math.sin(9 * t)),
			Vector3.yAxis
		)
		local pulse = math.exp(-(t % 1) * 6)
		local power = math.clamp((1 - u) * 3, 0, 1)
		if t >= nextTick and nextTick <= config.BurnDuration then
			nextTick += 1
			sparks:Emit(math.ceil(11 * q))
			fire:Emit(math.ceil(6 * q))
			if wake then
				wake:Emit(2)
			end
		end
		if wake and t > 0.46 then
			wake.Enabled = false
		end
		h.FillColor = Fx.white:Lerp(Fx.orange, math.min(t * 7, 1))
		h.FillTransparency = 1 - (0.064 + 0.38 * pulse) * power
		h.OutlineTransparency = 1 - (0.14 + 0.42 * pulse) * power
		if t < 0.075 then
			h.FillColor = Color3.fromRGB(61, 14, 6)
			h.FillTransparency, h.OutlineTransparency = 0.03, 0
		elseif t < 0.18 then
			h.FillColor, h.FillTransparency = Fx.lemon, 0.1 + 0.18 * (t - 0.075) / 0.105
		elseif t < 0.52 then
			local fade = (t - 0.18) / 0.34
			h.FillColor = Fx.gold:Lerp(Fx.orange, fade)
			h.FillTransparency = 0.28 + 0.63 * fade
			h.OutlineTransparency = 0.11 + 0.69 * fade
		end
		fire.Rate = (12 + 19 * pulse) * q * power
		smoke.Rate = 9 * q * power
		sparks.Rate = (9 + 18 * pulse) * q * power
		return true
	end, function()
		fire.Enabled, sparks.Enabled, smoke.Enabled = false, false, false
		if wake then
			wake.Enabled = false
		end
		h:Destroy()
	end)
end

local function expand(center, dir, progress)
	local q = Fx.quality(center)
	if q <= 0 then
		return
	end
	local group = Fx.group("Abertura", 1.36)
	local axis = Fx.frame(center, dir)
	local lateral = axis.RightVector
	local count = if q > 0.72 then 4 elseif q > 0.35 then 3 else 2
	local reach = config.Radius * (0.91 + 2.26 * (progress or 0) ^ 0.8)
	local lobes = {}
	for _, sign in { -1, 1 } do
		for i = 1, count do
			local level = (i - 1) / count
			local rise = 0.07 + level * 0.98
			local side = sign * math.cos(level * 1.29)
			local forward = if i % 2 == 1 then 0.17 else -0.09
			local delta = (lateral * side + Vector3.yAxis * rise + dir * forward)
				* reach
				* Fx.random(0.9, 1.03)
			local a = Fx.anchor(group, Fx.frame(center, delta.Unit), "FrenteRadial")
			local flame = Particles.make(
				a,
				if i % 2 == 1 then "Combustao" else "Deflagracao",
				reach * (if i % 2 == 1 then 0.64 else 0.96)
			)
			flame.LightEmission, flame.Brightness = 0.056, 1.26
			flame.Speed = NumberRange.new(5, 12)
			flame.Lifetime = NumberRange.new(0.39, 0.59)
			flame.SpreadAngle = Vector2.new(38, 38)
			local tip = Particles.make(a, "Conveccao", reach * 0.55)
			tip.Speed, tip.Lifetime = NumberRange.new(7, 16), NumberRange.new(0.21, 0.35)
			tip.Acceleration = Vector3.yAxis * 17
			table.insert(
				lobes,
				{ anchor = a, flame = flame, tip = tip, delta = delta, delay = level * 0.09, side = sign }
			)
		end
	end
	Fx.animate(group, 0.39, function(_, age)
		for _, v in lobes do
			local u = math.clamp((age - v.delay) / 0.31, 0, 1)
			if u <= 0 then
				continue
			end
			local pace = 1 - (1 - u) ^ 2.45
			local pos = center + v.delta * pace + Vector3.yAxis * (2.75 * u * u)
			local curl = dir * (v.side * math.sin(math.pi * u) * 1.54)
			v.anchor.CFrame = Fx.frame(pos + curl, (v.delta + Vector3.yAxis * (u * u * reach)).Unit)
			if not v.lit and u < 1 then
				v.lit = true
				v.flame:Emit(2)
				v.flame.Enabled, v.tip.Enabled = true, true
			end
			v.flame.Rate = (1 - u * u) * 37 * q
			v.tip.Rate = math.sin(u * math.pi) * 21 * q
			if u >= 1 then
				v.flame.Enabled, v.tip.Enabled = false, false
			end
		end
	end, function()
		for _, v in lobes do
			v.flame.Enabled, v.tip.Enabled = false, false
		end
	end, 0.081)
end

return function(targets, pos, dir, progress)
	local opened = false
	for _, target in targets do
		if target and target.Parent then
			hit(target, pos, dir)
			local root = target:FindFirstChild("HumanoidRootPart")
			if not opened and root and (root.Position - pos).Magnitude < 6 then
				opened = true
				expand(pos, dir, progress)
			end
		end
	end
end

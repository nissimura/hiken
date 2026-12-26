local Fx = require(script.Parent.EffectsKit)
local Particles = require(script.Parent.Particles)
local Floor = {}
local Y, V, CF = Vector3.yAxis, Vector3.new, CFrame.new

local function mark(group, hit, size, spin, life)
	local n = hit.Normal
	local plate = Fx.anchor(
		group,
		Fx.frame(hit.Position + n * 0.035, n) * CFrame.Angles(-math.pi / 2, spin, 0),
		"Fuligem"
	)
	plate.Size = V(size, 0.025, size * Fx.random(0.68, 1.1))
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.Texture = "rbxasset://textures/particles/smoke_main.dds"
	decal.Color3 = Color3.fromRGB(39, 15, 14)
	decal.Transparency = 0.12
	decal.Parent = plate
	task.delay(life * 0.6, function()
		if plate.Parent then
			Fx.tween(decal, life * 0.92, { Transparency = 1 })
		end
	end)
end

local function kindle(group, hit, q, size, life, smoky, lit)
	local normal = hit.Normal
	local orient = Fx.frame(hit.Position + normal * 0.05, normal)
	local a = Fx.anchor(group, orient, "Braseiro")
	local hot = Fx.attach(a, CF(0, 0, -0.55 * size))
	local seat = Fx.attach(a, CF(0, 0, -0.65 * size))
	local curl = Fx.attach(a, CF(0, 0, -0.71 * size))
	local base = Particles.make(hot, "BaseQuente", 2.11 * size, 8 * q)
	local fire = Particles.make(seat, "Combustao", 2.35 * size, 11 * q)
	local tongue = Particles.make(curl, "Conveccao", Fx.random(2.49, 3.72) * size, 11 * q)
	local flecks = Particles.make(a, "Embers", 0.66 * size, 6 * q)

	base.Orientation = Enum.ParticleOrientation.FacingCamera
	local seed = Fx.random(0.1, 50)
	local bed = Fx.anchor(group, orient * CFrame.Angles(-math.pi / 2, seed, 0), "Carvao")
	bed.Size = V(3.46 * size, 0.018, 2.75 * size)
	local halo = Instance.new("Decal")
	halo.Texture = "rbxassetid://251657030"
	halo.Face = Enum.NormalId.Top
	halo.Color3 = Color3.fromRGB(255, 75, 6)
	halo.Transparency = 0.28
	halo.Parent = bed
	local embers = Particles.make(a, "Calor", 0.92 * size, 13 * q)
	embers:Emit(3)
	local lean = Fx.random(-0.5, 0.5)
	local exhaust = if smoky and q > 0.4 then Particles.make(curl, "Rescaldo", 2.21 * size) else nil
	local haze, light
	for _, p in { base, fire, tongue } do
		p.Rotation = NumberRange.new(-11, 11)
		p.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	end
	base:Emit(1)
	fire:Emit(2)
	tongue:Emit(1)
	flecks.Acceleration = V(2, 8, -1)
	flecks.Speed = NumberRange.new(1, 5.6)
	if smoky then
		haze = Particles.make(curl, "Rescaldo", 2.74 * size, 5 * q)
		haze.Speed = NumberRange.new(1.7, 3.4)
		haze.Acceleration = V(2, 8, -2)
		haze.Lifetime = NumberRange.new(0.51, 0.89)
	end
	if lit and q > 0.4 then
		light = Fx.light(curl, 0.15, 5.2 * size)
		light.Color = Color3.fromRGB(255, 114, 35)
	end
	local last = -1
	Fx.animate(a, life, function(t, age)
		if age - last < 0.033 then
			return
		end
		last = age
		local gust = math.noise(seed, age * 3.6, 0.4)
		local swell = math.noise(7.6, age * 5.9, seed)

		local air = workspace.GlobalWind
		local shared = math.noise(os.clock() * 1.44, 0.38, 0.87)
		local power = math.min(1, 0.38 + t * 7) * (1 - t ^ 2.6) * (1 + 0.57 * swell + 0.18 * shared) * q
		local wind = V(1.8 + 6 * gust + 5 * shared, 0, -1.1 + 3 * swell) + air * 0.24
		hot.Position = V(0.52 * gust, 0.47 * swell, -0.57) * size
		seat.Position = V(
			0.57 * math.cos(seed + age * 6),
			0.56 * math.sin(seed + age * 5),
			-0.71 - 0.21 * swell
		) * size
		curl.Position = V(math.sin(seed + age * 4) * 0.44, lean + 0.48 * gust, -0.99 - 0.33 * swell) * size
		halo.Transparency = 1 - math.min(0.47, power * 0.48)
		halo.Color3 = Fx.orange:Lerp(Color3.fromRGB(86, 19, 7), t * t)
		embers.Rate = 14 * power
		fire.Acceleration = Y * 3 + wind * 0.56
		tongue.Acceleration = Y * 6 + wind
		base.Rate, fire.Rate, tongue.Rate, flecks.Rate = 4 * power, 10 * power, 9 * power, 5 * power
		if haze then
			haze.Rate = 5 * power
			haze.Acceleration = wind * 0.9 + Y * 9
		end
		if light then
			light.Brightness = power * (1.17 + 0.46 * gust)
			light.Color = Fx.gold:Lerp(Fx.orange, t)
		end
	end, function()
		Fx.tween(halo, 0.42, { Transparency = 1 })
		for _, p in { base, fire, tongue, flecks, embers } do
			p.Enabled = false
		end
		if haze then
			haze.Enabled = false
		end
		if exhaust and a.Parent and group.Parent then
			exhaust.Acceleration = Y * 7 + workspace.GlobalWind * 0.33
			exhaust.Speed = NumberRange.new(1.8, 3.6)
			exhaust.Lifetime = NumberRange.new(0.54, 0.91)
			exhaust:Emit(2)
		end
		if light then
			Fx.tween(light, 0.32, { Brightness = 0 })
		end
	end)
end

function Floor.charge(group, root, q, remaining, alive)
	local floor = Fx.floor(root.Position, 6)
	if not floor then
		return
	end
	local count = math.max(3, math.ceil(q * 9))
	for i = 1, count do
		local delay = remaining * (0.08 + i / count * 0.56)
		task.delay(delay, function()
			if not alive() or not group.Parent or not root.Parent then
				return
			end
			if not Particles.ready("Combustao") then
				return
			end
			local a = i * 2.4
			local r = Fx.random(2.8, 5.4)
			local hit = Fx.floor(root.Position + V(math.sin(a) * r, 0, math.cos(a) * r), 6)
			if not hit then
				return
			end
			kindle(group, hit, q, Fx.random(0.71, 1.18), remaining - delay, i % 3 == 0, i % 4 == 0)
		end)
	end
end

function Floor.impact(group, ground, r, q)
	if not ground then
		return
	end
	mark(group, ground, r * 1.78, 0.6, 1.74)
	if Particles.ready("Coroa") then
		local crown =
			Fx.anchor(group, Fx.frame(ground.Position + ground.Normal * 0.31, ground.Normal), "Coroa")
		Particles.burst(crown, "Coroa", r * 1.8, 2, q)
	end
	local count = math.max(3, math.ceil(7 * q))
	for i = 1, count do
		local a = i * 2.4
		local unit = V(math.sin(a), 0, math.cos(a))
		local side = V(unit.Z, 0, -unit.X)
		local last = ground
		local reach = r * Fx.random(0.59, 1.08)
		local steps = if q > 0.49 then 3 else 2
		for j = 1, steps do
			local t = j / steps
			local site = ground.Position + unit * reach * t + side * Fx.random(-0.92, 0.92)
			local hit = Fx.floor(site + Y * 1.9, 4)
			if not hit or math.abs(hit.Position.Y - last.Position.Y) > 1.25 then
				break
			end
			last = hit
			local delay = 0.06 + t * 0.38 + Fx.random(0, 0.065)
			task.delay(delay, function()
				if not group.Parent then
					return
				end
				local life = Fx.random(1.26, 1.84)
				local size = Fx.random(0.74, 1.43) * (1.17 - 0.24 * t)
				mark(group, hit, 3.55 * size, a, life)
				kindle(group, hit, q, size, life, j == steps, j == 2 and i % 2 == 1)
			end)
		end
	end
end
return Floor

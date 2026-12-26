local Fx = require(script.Parent.EffectsKit)
local Particles = require(script.Parent.Particles)
local Config = require(script.Parent.Config)
local Burst = {}
local R, V, Y = NumberRange.new, Vector3.new, Vector3.yAxis

local function curve(a, b, c, d)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, a),
		NumberSequenceKeypoint.new(0.24, b),
		NumberSequenceKeypoint.new(0.65, c),
		NumberSequenceKeypoint.new(1, d),
	})
end

local function unit(t)
	return math.clamp(t, 0, 1)
end

local function fireRibbon(name, texture, edge)
	local p = Instance.new("Trail")
	p.Name = name
	p.Enabled = false
	p.Texture = "rbxassetid://" .. texture
	p.FaceCamera = true
	p.TextureMode = if edge then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
	p.TextureLength = if edge then 12.6 else 1
	p.Lifetime = if edge then 0.245 else 0.305
	p.MinLength = 0.08
	p.MaxLength = if edge then 39 else 49
	p.LightInfluence = 0
	p.LightEmission = if edge then 0.39 else 0.27
	p.Brightness = if edge then 1.92 else 1.79
	p.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, if edge then Fx.lemon else Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.39, if edge then Fx.gold else Fx.white),
		ColorSequenceKeypoint.new(0.79, if edge then Fx.orange else Fx.gold),
		ColorSequenceKeypoint.new(1, Fx.red),
	})
	p.WidthScale = curve(1, 0.99, 0.71, 0)
	p.Transparency = if edge then curve(0.96, 0.12, 0.43, 1) else curve(0.91, 0.015, 0.17, 1)
	return p
end
local flameTrail = fireRibbon("RastroDeFogo", "306272582", false)
local wispTrail = fireRibbon("LabaredasDoRastro", "258126401", true)

local loaded = {}
if game:GetService("RunService"):IsClient() then
	local content = game:GetService("ContentProvider")
	for _, template in { flameTrail, wispTrail } do
		task.spawn(function()
			local image = Instance.new("ImageLabel")
			image.Image = template.Texture
			pcall(function()
				content:PreloadAsync({ image, template }, function(_, status)
					if status == Enum.AssetFetchStatus.Success then
						loaded[template] = true
					end
				end)
			end)
			image:Destroy()
		end)
	end
end

local function mountTrail(head, template)
	local trail = template:Clone()
	trail.Attachment0 = Fx.attach(head, CFrame.new(0, 0.45, 0))
	trail.Attachment1 = Fx.attach(head, CFrame.new(0, -0.45, 0))
	trail.Parent = head
	return trail
end

local function makeAfterburn(nozzle, dir, right, up, q, duration)
	local a = Fx.attach(nozzle)
	a.Name = "DissipacaoDoRastro"
	local flame = Particles.make(a, "Combustao", 3.04)
	flame.Speed, flame.Lifetime = R(4.5, 9.3), R(0.38, 0.54)
	flame.Drag, flame.Acceleration = 2.1, Y * 13
	flame.SpreadAngle = Vector2.new(33, 33)
	flame.Transparency = curve(0.22, 0.05, 0.45, 1)
	flame.Brightness = 1.55
	local curl = Particles.make(a, "Conveccao", 3.94)
	curl.Speed, curl.Lifetime = R(4, 9), R(0.29, 0.43)
	curl.Acceleration = Y * 16
	curl.SpreadAngle = Vector2.new(40, 40)
	curl.Orientation = Enum.ParticleOrientation.VelocityParallel
	local smoke = Particles.make(a, "Rescaldo", 3.8)
	smoke.Speed, smoke.Lifetime = R(2.2, 5.9), R(0.44, 0.72)
	smoke.Acceleration = Y * 17
	smoke.Drag = 1.65
	smoke.SpreadAngle = Vector2.new(48, 48)
	smoke.Transparency = curve(1, 0.58, 0.68, 1)
	local ash = Particles.make(a, "Embers", 0.36)
	ash.Speed, ash.Lifetime = R(6, 13), R(0.26, 0.51)
	ash.Acceleration = Y * 9
	ash.SpreadAngle = Vector2.new(57, 57)
	for _, p in { flame, curl, smoke, ash } do
		p.LockedToPart = false
	end
	local samples = {}
	local count = math.ceil(7 + 12 * q)
	local nextSample, nextBurn = 1, 1
	local lastTime, lastPos = 0, nil
	local phase = Fx.random(0, 6.28)
	return function(t, position, start)
		if nextBurn > count then
			return
		end
		if nextSample <= count then
			lastPos = lastPos or start
			while nextSample <= count do
				local u = (nextSample - 0.5) / count
				local at = u * duration
				if t < at then
					break
				end
				local point = lastPos:Lerp(position, unit((at - lastTime) / math.max(t - lastTime, 0.001)))
				local theta = phase + u * 17
				local side = right * math.cos(theta) + up * math.sin(theta)
				local drift = (dir * 0.69 + side * 0.56 + Y * 0.78).Unit
				local pos = point + side * (0.24 + 0.67 * math.sin(u * math.pi))
				samples[nextSample] = { frame = Fx.frame(pos, drift), time = at + 0.16 + 0.04 * u }
				nextSample += 1
			end
			lastTime, lastPos = t, position
		end
		while nextBurn < nextSample do
			local sample = samples[nextBurn]
			if t < sample.time then
				break
			end

			if t - sample.time < 0.09 then
				a.WorldCFrame = sample.frame
				flame:Emit(if nextBurn <= count * 0.71 and q > 0.45 then 2 else 1)
				curl:Emit(1)
				if nextBurn % 2 == 0 then
					smoke:Emit(2)
				end
				if nextBurn % 3 == 1 then
					ash:Emit(2)
				end
			end
			nextBurn += 1
		end
	end
end

function Burst.new(group, origin, dir, hand, q)
	local axis = Fx.frame(origin, dir)
	local right, up = axis.RightVector, axis.UpVector
	local radius = Config.FlameRadius
	local flight = Config.Range / Config.Speed
	local nozzle = Fx.anchor(group, axis, "SaidaDaMao")
	local head = Fx.anchor(group, axis, "FrenteDeChamas")
	local ribbon = mountTrail(head, flameTrail)
	local wisps = if q > 0.33 then mountTrail(head, wispTrail) else nil
	local light = Fx.light(head, 4, 20)
	local palm = Fx.light(nozzle, 2.5, 10)
	palm.Color = Fx.gold

	local stream = Particles.make(nozzle, "Turbulencia", 1)
	stream.Speed, stream.Drag = R(Config.Speed * 0.85, Config.Speed), 0.36
	stream.Lifetime = R(0.32, 0.46)
	stream.SpreadAngle = Vector2.new(4.6, 4.3)
	stream.Size = curve(1.35, 3.85, 6.9, 0.28)
	stream.Squash = curve(-0.21, -0.47, -0.23, 0.1)
	stream.Orientation = Enum.ParticleOrientation.VelocityParallel
	stream.Rotation, stream.RotSpeed = R(-36, 36), R(-97, 97)
	stream.Brightness = 1.56
	stream.Transparency = curve(0.35, 0.29, 0.73, 1)
	local jet = Particles.make(nozzle, "Combustao", 1)
	jet.Lifetime = R(0.39, 0.49)
	jet.Orientation = Enum.ParticleOrientation.VelocityParallel
	jet.Rotation, jet.RotSpeed = R(-56, 56), R(-89, 89)
	jet.Speed, jet.Drag = R(Config.Speed * 0.77, Config.Speed * 0.96), 0.28
	jet.Size = curve(1.58, 4.58, 7.31, 0.35)
	jet.Squash = curve(-0.18, -0.41, -0.23, 0.19)
	jet.SpreadAngle = Vector2.new(7, 6)
	jet.Acceleration = Y * 9
	local spine = Particles.make(nozzle, "Conveccao", 1, 58 * q)
	spine.Speed, spine.Drag = R(Config.Speed * 0.67, Config.Speed * 0.93), 0.18
	spine.Acceleration, spine.SpreadAngle = Y * 7, Vector2.new(6.6, 6.6)
	spine.Orientation = Enum.ParticleOrientation.VelocityParallel
	spine.Squash = curve(-0.29, -0.54, -0.25, 0.06)
	spine.Size = curve(1.86, 3.67, 5.32, 0.19)
	spine.Lifetime = R(0.26, 0.39)
	spine.Rotation, spine.LightEmission = R(-21, 21), 0.093
	local link = Particles.make(nozzle, "Combustao", 1)
	link.Lifetime = R(0.23, 0.36)
	link.Speed = R(Config.Speed * 0.56, Config.Speed * 0.86)
	link.Drag = 0.4
	link.SpreadAngle = Vector2.new(5, 5)
	link.Orientation = Enum.ParticleOrientation.VelocityParallel
	link.Squash = curve(-0.16, -0.31, -0.18, 0.08)
	link.Size = curve(1.6, 3.84, 4.22, 0.15)
	link.Acceleration = Y * 5
	link.Enabled = true
	local source = Particles.make(nozzle, "Combustao", 2.33)
	source.Speed, source.Lifetime = R(8, 19), R(0.18, 0.28)
	source.SpreadAngle = Vector2.new(25, 25)

	local filaments = {}
	local layers = if q > 0.7 then 7 elseif q > 0.33 then 5 else 3
	for i = 1, layers do
		local node = Fx.attach(nozzle)
		local f = Particles.make(node, if i % 2 == 0 then "Conveccao" else "Combustao", 1)
		f.Orientation = Enum.ParticleOrientation.VelocityParallel
		f.Speed = R(Config.Speed * 0.37, Config.Speed * 0.67)
		f.SpreadAngle = Vector2.new(5.2, 5.2)
		f.Acceleration = Y * 5.8
		f.Lifetime = R(0.19, 0.34)
		f.Drag = 0.62
		f.Rotation, f.RotSpeed = R(-21, 21), R(-94, 94)
		f.Color = ColorSequence.new(Fx.white, Color3.fromRGB(255, 162, 81))
		f.LightEmission = 0.055
		f.Size = curve(0.66, 1.47, 2.39, 0.12)
		f.Squash = curve(-0.05, -0.43, -0.19, 0.03)
		f.Enabled = true
		filaments[i] = { a = node, fire = f, phase = i * 2.4 }
	end

	local throat = {}
	for i, z in { 0.34, 1.19, 2.26, 3.65, 5.46, 7.71, 10.32, 13.8 } do
		local a = Fx.attach(nozzle)
		local f = Particles.make(a, if i % 3 == 0 then "Turbulencia" else "Combustao", 1.5 + z * 0.224)
		f.Speed = R(7 + z, 13 + z * 1.6)
		f.SpreadAngle = Vector2.new(9, 9)
		f.Lifetime = R(0.18, 0.29)
		f.Acceleration = Y * 2.4
		f.Drag = 0.23
		f.Color = ColorSequence.new(Fx.white, Fx.gold)
		f.LightEmission, f.Brightness = 0.074, 1.49
		f.Orientation = Enum.ParticleOrientation.VelocityParallel
		f.Rotation, f.RotSpeed = R(-17, 17), R(-40, 40)
		f.Squash = curve(-0.21, -0.42, -0.34, -0.13)
		throat[i] = { f = f, a = a, z = z }
	end
	local streak = Particles.make(nozzle, "Embers", 0.35)
	streak.Lifetime = R(0.19, 0.36)
	streak.Speed, streak.Drag, streak.SpreadAngle = R(49, 83), 1.3, Vector2.new(26, 24)

	local core = Particles.make(head, "Combustao", 1)
	core.Speed, core.Lifetime = R(44, 69), R(0.29, 0.42)
	core.SpreadAngle = Vector2.new(26, 26)
	core.Transparency = curve(0.08, 0.04, 0.18, 1)
	local heat = Particles.make(head, "Turbulencia", 1)
	heat.LightEmission, heat.Brightness = 0.24, 1.55
	heat.Lifetime, heat.Speed = R(0.17, 0.28), R(10, 28)
	local flare = Particles.make(head, "Deflagracao", 1)
	flare.Acceleration = Y * 23
	flare.Speed, flare.Lifetime = R(38, 66), R(0.31, 0.46)
	flare.SpreadAngle = Vector2.new(42, 42)
	flare.Transparency = curve(0.13, 0.23, 0.94, 1)

	local stages = { { core, heat, flare } }
	local function flameStage(progress)
		local slot = if progress < 0.143 then 1 elseif progress < 0.38 then 2 else 3
		if not stages[slot] then
			local bank = {}
			for i, base in stages[1] do
				local clone = base:Clone()
				clone.Parent = head
				bank[i] = clone
			end
			stages[slot] = bank
		end
		return table.unpack(stages[slot])
	end
	local cinders = Particles.make(head, "Embers", 0.81, 30 * q)
	cinders.SpreadAngle = Vector2.new(79, 79)
	cinders.Speed = R(15, 36)
	local tongues = {}
	local count = math.max(5, math.ceil(13 * q))
	for i = 1, count do
		local a = Fx.attach(head)
		local outer = Particles.make(a, "Combustao", 1)
		outer.Acceleration = Y * 15
		outer.Speed, outer.Drag = R(28, 62), 1.16
		outer.SpreadAngle = Vector2.new(24, 24)
		outer.Lifetime = R(0.28, 0.43)
		outer.Rotation = R(-135, 135)
		local skin = Particles.make(a, if i % 2 == 0 then "Deflagracao" else "Conveccao", 1)
		skin.Speed, skin.Lifetime = R(28, 51), R(0.35, 0.55)
		skin.Rotation, skin.RotSpeed = R(-48, 48), R(-88, 88)
		skin.Acceleration = Y * 21
		if i % 2 == 0 then
			skin.Transparency = curve(0.19, 0.16, 0.68, 1)
		end
		local edge = Particles.make(a, "Rescaldo", 1)
		edge.Lifetime, edge.Speed = R(0.51, 0.87), R(12, 26)
		edge.Acceleration = Y * 31
		edge.Transparency = curve(1, 0.42, 0.55, 1)
		tongues[i] = {
			a = a,
			outer = outer,
			skin = skin,
			edge = edge,
			angle = 2 * math.pi * i / count,
			seed = Fx.random(0, 26),
		}
	end

	local spray
	if q > 0.46 then
		spray = Fx.attach(head)
		local hot = Particles.make(spray, "Combustao", 1)
		hot.Lifetime = R(0.24, 0.35)
		hot.Speed = R(24, 48)
		hot.SpreadAngle = Vector2.new(24, 24)
		hot.Acceleration = Y * 22
		hot.Brightness = 1.39
		local ember = Particles.make(spray, "Embers", 0.67)
		ember.Lifetime, ember.Speed = R(0.32, 0.69), R(21, 54)
		ember.Acceleration = -Y * 27
		ember.SpreadAngle = Vector2.new(36, 36)
		spray = { a = spray, hot = hot, ember = ember }
	end
	local curls = {}
	for i = 1, math.ceil(6 * q) do
		local a = Fx.attach(head)
		local tongue = Particles.make(a, "Conveccao", 1)
		tongue.Speed = R(34, 58)
		tongue.SpreadAngle = Vector2.new(16, 16)
		tongue.Drag = 1.6
		tongue.Lifetime = R(0.29, 0.42)
		tongue.Acceleration = Y * 24
		tongue.Orientation = Enum.ParticleOrientation.VelocityParallel
		tongue.Squash = curve(-0.22, -0.49, -0.38, -0.19)
		curls[i] = { a = a, flame = tongue }
	end

	local last, step, pulse = -1, 0, 0
	local cadence = 1 / (19 + 14 * q)

	local fadeStart, fadeEnd = 0.115, 0.32
	local trailEnd = 0.395
	local shed = makeAfterburn(nozzle, dir, right, up, q, trailEnd)
	local detached = false
	local function ease(x)
		local a = unit(x)
		return a * a * (3 - 2 * a)
	end
	jet.Enabled = true
	stream.Enabled, source.Enabled, streak.Enabled = true, true, true
	return function(t)
		local dist = math.min(Config.Range, t * Config.Speed)
		local progress = unit(dist / Config.Range)
		local cool = unit((t - flight) / math.max(0.01, Config.StreamDuration - flight))
		local power = 1 - cool * cool
		local start = origin
		if hand and hand.Parent then
			local shift = (hand.Position - origin).Magnitude
			start = (hand.Position + dir * 0.18):Lerp(origin, ease((shift - 3.5) / 4))
		end
		if t < fadeEnd then
			local supply = 1 - ease((t - fadeStart) / (fadeEnd - fadeStart))
			nozzle.CFrame = Fx.frame(start, (origin + dir * Config.Range - start).Unit)
			stream.Rate, source.Rate, streak.Rate = 29 * q * supply, 34 * q * supply, 22 * q * supply
			jet.Rate = 42 * q * supply
			spine.Rate = 31 * q * supply * supply
			local tether = supply * supply
			link.Rate = (36 + 23 * (1 - ease(t / 0.22))) * q * tether
			for _, section in throat do
				local z = section.z
				local roll = 13 * t - z * 0.61
				local curl = right * math.sin(roll) + up * math.cos(roll * 1.17)
				local drift = (dir + curl * 0.095).Unit
				section.a.WorldCFrame = Fx.frame(start + dir * z + curl * (0.053 + z * 0.032), drift)
				local fire = section.f
				fire.Rate = (7 + 5 * q) * tether
				if dist >= z and tether > 0 and not fire.Enabled then
					fire.Enabled = true
					fire:Emit(1)
				end
			end
			for i, w in filaments do
				local theta = w.phase + t * (if i % 2 == 0 then 6.1 else -4.3)
				local x, y = math.cos(theta), math.sin(theta)
				local flank = right * x + up * y
				local tangent = up * x - right * y
				local noise = math.noise(i * 3.26, t * 6, 0.18)
				local offset = flank * (0.28 + noise * 0.36)
				local aim = (dir + flank * (0.087 + noise * 0.14) + tangent * 0.075).Unit
				w.a.WorldCFrame = Fx.frame(start + offset + dir * (0.08 + 0.38 * (i % 3)), aim)
				w.fire.Rate = (7 + 5 * q + noise * 7) * tether
			end
			palm.Brightness = 3.17 * tether
		elseif not detached then
			detached = true
			palm.Brightness = 0

			for _, p in nozzle:GetDescendants() do
				if p:IsA("ParticleEmitter") then
					p.Enabled = false
					p.Rate = 0
				end
			end
		end
		local size = (1.04 + radius * progress ^ 0.68) * (1 - 0.16 * cool)
		local swell = ease((progress - 0.12) / 0.79) * (1 - ease(cool))
		local tip = size * (1 + 0.23 * swell)
		local launchPoint = start:Lerp(origin, ease(t / 0.139))
		local lift = (0.31 + 0.15 * ease((0.27 - math.abs(dir.Y)) / 0.22)) * ease(progress / 0.63)
		local center = launchPoint
			+ dir * math.max(0, dist - 0.42 * size)
			+ up * ((lift + cool * 0.29) * size)
		head.CFrame = axis + (center - origin)

		shed(t, center, start)
		if t < trailEnd then
			local taper = 1 - ease((t - 0.11) / (trailEnd - 0.11))
			local half = (1.83 + 0.195 * math.min(size, 9.5)) * taper
			local drift = 0.13 * half * math.sin(31 * t)
			ribbon.Attachment0.Position = V(0, drift + half, 0)
			ribbon.Attachment1.Position = V(0, drift - half, 0)
			ribbon.Enabled = loaded[flameTrail] == true
			if wisps then
				local width = half * (1.41 + 0.13 * math.sin(47 * t))
				local roll = half * 0.19 * math.sin(28 * t)
				wisps.Attachment0.Position = V(roll, width - drift, 0)
				wisps.Attachment1.Position = V(-roll, -width - drift, 0)
				wisps.Enabled = loaded[wispTrail] == true
			end
		elseif ribbon.Enabled or (wisps and wisps.Enabled) then
			ribbon.Enabled = false
			if wisps then
				wisps.Enabled = false
			end
		end
		light.Color = Fx.orange:Lerp(Fx.lemon, 0.45 + 0.19 * math.noise(t * 10, 3.7, 0.4))
		light.Brightness = (3.3 + 0.53 * swell + 0.63 * math.noise(t * 15, 0.2, 5.1)) * power
		light.Range = math.min(55, 10 + 1.95 * size)
		if t < last + cadence then
			return
		end
		last = math.max(t - cadence * 0.5, last + cadence)
		step += 1
		local vigor = q * power
		if vigor < 0.05 then
			return
		end
		local core, heat, flare = flameStage(progress)
		Particles.resize(core, tip * 1.7)
		Particles.resize(flare, tip * 1.83)
		Particles.resize(heat, tip * 1.65)
		if dist > 5 then
			core:Emit(math.ceil(2 * vigor))
		end
		if dist > 24 and step % 2 == 0 then
			flare:Emit(1)
		end
		if step % 2 == 1 then
			heat:Emit(1)
		end
		for i, v in tongues do
			local phase = v.angle
				+ 0.18 * math.sin(v.seed + t * 9)
				+ 0.53 * t
				+ 0.17 * math.noise(v.seed, 1.9 * t, 4)
			local x, y = math.cos(phase), math.sin(phase)
			local radial = right * x + up * y
			local swirl = up * x - right * y
			local noise = math.noise(v.seed, t * 5, 1)
			local width = size * (0.67 + 0.16 * swell + noise * 0.35 + 0.08 * math.sin(v.seed + t * 17))
			local side = right * x * (1.12 + 0.17 * swell)
				+ up * y * (if y < 0 and dir.Y > -0.25 then 0.82 else 1.03)
			local depth = 0.49 + 0.45 * math.sin(v.seed + t * 8)
			local point = center + side * width - dir * size * (depth + (depth - 0.32) * 0.28 * swell)
			local flow = (
				radial * (0.28 + 0.32 * swell)
				+ dir * (1.28 - 0.6 * cool)
				+ swirl * (0.45 + 0.51 * noise)
				+ Y * 0.08
			).Unit
			v.a.WorldCFrame = Fx.frame(point, flow)
			if spray and dist > 19 and i == 1 + (-step % count) and cool < 0.54 then
				local rim = point + radial * size * 0.41
				spray.a.WorldCFrame = Fx.frame(rim, (radial + swirl * 0.46 - dir * 0.4 + Y * 0.21).Unit)
				Particles.resize(spray.hot, math.min(10.5, tip * 0.32))
				spray.hot:Emit(2)
				spray.ember:Emit(3)
			end
			if dist > 21 and (step + i) % 3 == 0 then
				Particles.resize(
					v.skin,
					tip * (if i % 2 == 0 then 1.12 + noise * 0.38 else 0.97 + noise * 0.39)
				)
				v.skin:Emit(1)
			end
			if dist > 12 and (step + i) % 3 ~= 0 then
				Particles.resize(v.outer, size * (1.12 + 0.47 * noise))
				v.outer:Emit(1)
			elseif dist > 27 and (step + i) % 6 == 0 then
				Particles.resize(v.edge, tip * (0.72 + 0.29 * noise))
				v.edge:Emit(1)
			end
		end
		if dist > 10 and cool < 0.77 then
			for i, c in curls do
				if (step + i) % 3 ~= 0 then
					continue
				end
				local angle = i * 2 * math.pi / #curls + t * 5.7
				local x, y = math.cos(angle), math.sin(angle)
				local flank = right * x * 1.18 + up * y
				local tangent = up * x - right * y
				local root = center
					+ flank * size * (0.82 + 0.14 * swell)
					- dir * size * (0.25 + 0.24 * math.cos(angle * 3))
				c.a.WorldCFrame = Fx.frame(root, (-dir * 0.88 + flank * 0.49 + tangent * 0.76).Unit)
				Particles.resize(c.flame, tip * (0.92 + 0.16 * math.sin(angle)))
				c.flame:Emit(1)
			end
		end
		if progress > 0.17 + pulse * 0.34 and q > 0.4 and Particles.ready("Onda") then
			pulse += 1
			local wave = Fx.anchor(group, Fx.frame(center + dir * size * 0.54, dir), "Pressao")
			local p = Particles.make(wave, "Onda", size * 3.12)
			p.Transparency = curve(0.59, 0.74, 0.92, 1)
			p:Emit(1)
			if Particles.ready("Turbina") then
				local arc = Particles.make(wave, "Turbina", size * 2.89)
				arc.Transparency = curve(0.56, 0.67, 0.87, 1)
				arc:Emit(1)
			end

			local floor = Fx.floor(origin + dir * dist, math.min(10, 3 + size * 0.67))
			if floor and math.abs(dir.Y) < 0.35 then
				for _, sign in { -1, 1 } do
					local side = (right * sign + dir * 0.32 + Y * 0.14).Unit
					local dustOrigin = Fx.anchor(group, Fx.frame(floor.Position + Y * 0.3, side), "Esteira")
					local puff = Particles.make(dustOrigin, "Dust", math.min(5.3, size * 0.39))
					puff.Speed = R(23, 44)
					puff.SpreadAngle = Vector2.new(27, 21)
					puff:Emit(math.ceil(6 * q))
					Particles.burst(dustOrigin, "Embers", 0.78, 5, q)
				end
			end
		end
	end
end
return Burst

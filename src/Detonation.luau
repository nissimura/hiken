local Fx = require(script.Parent.EffectsKit)
local Atlas = require(script.Parent.SolarAtlas)
local Particles = require(script.Parent.Particles)
local Camera = require(script.Parent.CameraShake)
local config = require(script.Parent.Config)
local V, Y, CF = Vector3.new, Vector3.yAxis, CFrame.new
local blast = {}

local Floor = require(script.Parent.GroundFlames)

local function embers(group, pos, q, r)
	local center = Fx.anchor(group, CF(pos + Y * r * 0.58), "Cinzas")
	local rain = Particles.make(center, "Embers", 0.69)
	rain.Lifetime = NumberRange.new(0.75, 1.45)
	rain.Speed, rain.SpreadAngle = NumberRange.new(5, 17), Vector2.new(172, 172)
	rain.Drag, rain.Acceleration = 0.89, workspace.GlobalWind * 0.19 - Y * 26
	rain.EmissionDirection = Enum.NormalId.Top
	rain:Emit(math.ceil(42 * q))
	for i = 1, math.ceil(10 * q) do
		local phi = i * 2.4
		local radius = r * Fx.random(0.46, 0.91)
		local source =
			Fx.attach(center, CF(math.cos(phi) * radius, Fx.random(-0.23, 0.39) * r, math.sin(phi) * radius))
		if not Particles.ready("Rescaldo") and q > 0.41 then
			Atlas.sprite(source, 0.97 * r, 0.84 * r, 1.37, i * 37, 0.42, true)
		end
		local smoke = Particles.make(source, "Rescaldo", Fx.random(0.58, 0.89) * r)
		smoke.EmissionDirection = Enum.NormalId.Top
		smoke.Acceleration = V(math.cos(phi) * 8, 17, math.sin(phi) * 8) + workspace.GlobalWind * 0.28
		smoke.Lifetime = NumberRange.new(1.05, 1.87)
		smoke:Emit(if q < 0.45 then 2 else 3)
		local glints = Particles.make(source, "Embers", 0.4)
		glints.Acceleration = -Y * 19
		glints.EmissionDirection = Enum.NormalId.Top
		glints:Emit(4)
	end
end

local function columns(group, center, r, q)
	for i = 1, math.ceil(7 * q) do
		local a = 2.4 * i
		local radial = V(math.cos(a), 0, math.sin(a))
		local p = center + radial * Fx.random(0.24, 0.52) * r
		local top = (Y * Fx.random(0.41, 1.21) + radial * Fx.random(0.18, 0.58)) * r
		local column = Fx.anchor(group, Fx.frame(p, top.Unit), "Labareda")
		local core = Particles.make(column, "FireCore", 0.26 * r)
		local outer = Particles.make(column, "Combustao", 0.56 * r)
		local skirt = Particles.make(column, "Deflagracao", 0.81 * r)
		skirt.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.23),
			NumberSequenceKeypoint.new(0.34, 0.19),
			NumberSequenceKeypoint.new(1, 1),
		})
		if not Particles.ready("Combustao") and q > 0.41 then
			Atlas.sprite(column, 0.68 * r, 0.84 * r, 0.45, Fx.random(-30, 30), 0.95)
		end
		local lit = false
		Fx.animate(column, Fx.random(0.23, 0.35), function(u)
			if not lit then
				lit = true
				core.Enabled, outer.Enabled, skirt.Enabled = true, true, true
				outer:Emit(4)
			end
			local motion = top * (1 - (1 - u) ^ 2)
				+ radial * math.sin(u * 6) * 0.84
				+ V(-radial.Z, 0, radial.X) * math.sin(u * math.pi) * 0.13 * r
			column.CFrame = Fx.frame(p + motion, (top + radial * math.sin(u * 8)).Unit)
			local power = (1 - u * u) * q
			core.Rate, outer.Rate, skirt.Rate = 22 * power, 27 * power, 8 * power
		end, function()
			core.Enabled, outer.Enabled, skirt.Enabled = false, false, false
		end, Fx.random(0, 0.06))
	end
end

local function shockFront(group, ground, r, q)
	if not ground then
		return
	end
	local axis = ground.Normal
	local base = Fx.frame(ground.Position + axis * 0.16, axis)
	local floor = Fx.anchor(group, base, "PressaoNoSolo")
	local texture = Particles.texture("Fissura")
	if texture then
		local width = 2.28 * r

		for _, side in { base.RightVector, -base.RightVector, base.UpVector, -base.UpVector } do
			local foot = ground.Position + side * width * 0.39
			local sample = Fx.floor(foot + Y * 1.1, 2)
			if not sample or math.abs((sample.Position - foot):Dot(axis)) > 0.28 then
				width = width * 0.55
			end
		end
		if width > 4 then
			local face = Fx.frame(ground.Position + axis * 0.072, axis)
				* CFrame.Angles(-math.pi / 2, Fx.random(-3, 3), 0)
			local surface = Fx.anchor(group, face, "Rachaduras")
			surface.Size = V(1.2, 0.015, 1.2)
			local fracture = Instance.new("Decal")
			fracture.Face = Enum.NormalId.Top
			fracture.Texture = texture
			fracture.Color3 = Fx.lemon
			fracture.Parent = surface
			Fx.tween(surface, 0.16, { Size = V(width, 0.015, width) })
			Fx.tween(fracture, 1.38, { Color3 = Color3.fromRGB(240, 57, 6) })
			task.delay(1.46, function()
				if surface.Parent then
					Fx.tween(fracture, 1.52, { Color3 = Color3.fromRGB(56, 19, 13), Transparency = 1 })
				end
			end)
		end
	end
	if Particles.ready("Turbina") then
		Particles.burst(floor, "Turbina", r * 2.18, 1, q)
	end
	if q < 0.32 then
		return
	end
	local count = math.ceil(9 * q)
	for i = 1, count do
		local angle = 2 * math.pi * i / count + Fx.random(-0.13, 0.13)
		local side = base.RightVector * math.cos(angle) + base.UpVector * math.sin(angle)
		local dist = Fx.random(0.48, 0.88) * r
		local point = Fx.floor(ground.Position + side * dist + Y * 2, 4)
		if not point or math.abs(point.Position.Y - ground.Position.Y) > 1.9 then
			continue
		end
		task.delay(dist * 0.013, function()
			if not group.Parent then
				return
			end
			local outward = (side + point.Normal * 0.24).Unit
			local crest = Fx.attach(floor)
			crest.WorldCFrame = Fx.frame(point.Position + point.Normal * 0.35, outward)
			if Particles.ready("FumacaDeChoque") then
				Particles.burst(crest, "FumacaDeChoque", Fx.random(3.1, 5.9), 3, q)
			end
			local dust = Particles.make(crest, "Dust", 2.1)
			dust.SpreadAngle = Vector2.new(29, 21)
			dust.Speed = NumberRange.new(21, 42)
			dust:Emit(math.ceil(5 * q))
			Particles.burst(crest, "Embers", 0.82, 5, q)
		end)
	end
end

function blast.play(pos, normal, color, material, direction, progress)
	local q = Fx.quality(pos)
	if q == 0 then
		return
	end
	local n = if normal.Magnitude > 0.01 then normal.Unit else Y
	local center = pos + n * 0.72
	local group = Fx.group("Impacto", 3.65)
	local groundRadius = math.clamp(config.Radius * 0.62, 7, 18)
	local r = groundRadius * (1.14 + 2.28 * (progress or 0) ^ 0.81)
	local gain = Fx.falloff(pos, math.max(88, config.Range * 1.22))
	if gain > 0 then
		Camera.Shake(gain * 0.44, 26, 0.108, 0.008, 0.054, { kick = -0.39 * gain, fov = -6.65 * gain })
		Camera.Shake(
			gain * 1.59,
			18,
			0.46,
			0.031,
			0.41,
			{ delay = 0.068, kick = 0.61 * gain, fov = 5.7 * gain }
		)
		Camera.Shake(gain * 0.51, 10, 0.31, 0.03, 0.28, { delay = 0.26, kick = 0.13 * gain })
		Camera.Flash(gain, true, q < 0.5)
	end

	local flash = Fx.anchor(group, Fx.frame(center, n), "Plasma")
	local light = Fx.light(flash, 5.9, math.min(60, 2.06 * r))
	light.Color = Fx.lemon
	local axis = if direction then -direction else n
	local face = Fx.anchor(group, Fx.frame(center + axis * 0.36, axis), "Ruptura")
	if Particles.ready("Centelha") then
		Particles.burst(face, "Centelha", r * 1.09, 1, q)
	end
	if Particles.ready("Estilhas") then
		Particles.burst(face, "Estilhas", r * 1.85, 1, q)
	end
	local plasma = Particles.make(flash, "FireCore", r * 0.48)
	plasma.Lifetime = NumberRange.new(0.13, 0.22)
	plasma.Speed = NumberRange.new(2, 6)
	plasma:Emit(math.ceil(8 * q))
	if Particles.ready("Facho") then
		Particles.burst(face, "Facho", 3.7, 22, q)
	end
	Fx.rays(group, center, n, 16, r * 1.37, 0.14, q)
	Fx.ring(group, center, n, 0.42, r, 0.87, 0.16, Fx.white, 0.96, 1.3)

	local ground = Fx.floor(center, math.min(8, r * 0.64))
	local spray = Fx.attach(face)
	spray.WorldCFrame = Fx.frame(center, axis)
	local fragments = Particles.make(spray, "Embers", 0.59)
	fragments.Acceleration = -Y * 46
	fragments.Speed = NumberRange.new(24, 57)
	fragments.Drag = 1.15
	fragments.Lifetime = NumberRange.new(0.31, 0.79)
	fragments.SpreadAngle = Vector2.new(78, 78)
	fragments:Emit(math.ceil(34 * q))

	task.delay(0.084, function()
		if not group.Parent then
			return
		end
		light.Color, light.Brightness = Fx.gold, 4.75
		Fx.tween(light, 1.48, { Brightness = 0, Range = 5, Color = Fx.red })
		shockFront(group, ground, groundRadius, q)
		if Particles.ready("Turbina") then
			Particles.burst(face, "Turbina", r * 1.62, 1, q)
		end
		if Particles.ready("Deflagracao") then
			local whirl = Particles.make(flash, "Deflagracao", r * 1.25)
			whirl.Speed = NumberRange.new(12, 26)
			whirl.SpreadAngle = Vector2.new(161, 161)
			whirl:Emit(math.ceil(6 * q))
		end
		Particles.burst(flash, "ImpactBurst", r * 0.48, 22, q)
		Particles.burst(flash, "Sparks", 0.77, 56, q)
		Particles.burst(flash, "Shockwave", 2.36, 21, q)
		Particles.burst(flash, "SpeedLines", 0.94, 23, q)
		Fx.rays(group, center, n, 27, r * 1.85, 0.28, q)
		Fx.ring(group, center, n, 1.1, r * 1.49, 0.31, 0.33, Fx.lemon, 0.76, 2.6)
		local floorOrigin = if ground then ground.Position + ground.Normal * 0.21 else center
		local axis = if ground then ground.Normal else n
		Fx.ring(group, floorOrigin, axis, 3, r * 1.85, 0.42, 0.47, Fx.gold, 0.74, 0.21)
		if q > 0.43 then
			Fx.ring(group, floorOrigin, axis, 1, r * 1.67, 0.16, 0.61, Fx.white, 0.56, 0.51)
		end

		local far = math.clamp(((progress or 0) - 0.22) / 0.59, 0, 1)
		if far > 0.025 then
			local scale = r * far
			local lift = Fx.anchor(group, Fx.frame(center + Y * scale * 0.38, Y), "NucleoDaExpansao")
			local surge = Particles.make(lift, "Combustao", scale * 2.16)
			surge.Color = ColorSequence.new(Fx.white, Fx.lemon)
			surge.LightEmission = 0.13
			surge.Speed = NumberRange.new(scale * 0.65, scale * 1.35)
			surge.SpreadAngle = Vector2.new(51, 51)
			surge.Lifetime = NumberRange.new(0.42, 0.61)
			surge:Emit(3 + math.ceil(3 * q))
			local side = Fx.frame(center, direction or n).RightVector
			for _, sign in { -1, 1 } do
				local flare = Fx.anchor(
					group,
					Fx.frame(
						center + Y * scale * 0.25 + side * sign * scale * 0.43,
						(side * sign + Y * 0.68).Unit
					),
					"Leque"
				)
				local fire = Particles.make(flare, "Conveccao", scale * 1.12)
				fire.Speed = NumberRange.new(1.38 * scale, 2.44 * scale)
				fire.Lifetime = NumberRange.new(0.38, 0.63)
				fire.Drag = 0.76
				fire.SpreadAngle = Vector2.new(29, 29)
				fire.Color = ColorSequence.new(Fx.white, Fx.gold)
				fire:Emit(3 + math.ceil(4 * q))
			end
		end
		columns(group, center, r, q)
		Fx.rubble(group, ground, 18, groundRadius, q, color, material)
		Floor.impact(group, ground, groundRadius, q)
	end)

	task.delay(0.5, function()
		if group.Parent then
			embers(group, center, q, r)
		end
	end)
end

return blast

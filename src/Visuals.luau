local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local Config = require(script.Parent.Config)
local Particles = require(script.Parent.Particles)
local Fx = require(script.Parent.EffectsKit)
local Camera = require(script.Parent.CameraShake)
local Burst = require(script.Parent.Rajada)
local Floor = require(script.Parent.GroundFlames)
local Detonation = require(script.Parent.Detonation)

local VFX = {}
local charges, shots = {}, {}
local active = 0
local V, Y, CF = Vector3.new, Vector3.yAxis, CFrame.new

local function sat(v)
	return math.clamp(v, 0, 1)
end

local function handOf(character)
	return character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
end

local function stopGroup(group, fadeTime)
	if not group.Parent then
		return
	end
	for _, o in group:GetDescendants() do
		if o:IsA("Highlight") then
			Fx.tween(o, fadeTime, { FillTransparency = 1, OutlineTransparency = 1 })
		elseif o:IsA("ParticleEmitter") or o:IsA("Trail") then
			o.Enabled = false
		elseif o:IsA("ImageLabel") then
			o.Parent:SetAttribute("Fade", true)
			Fx.tween(o, fadeTime, { ImageTransparency = 1 })
		elseif o:IsA("Beam") then
			Fx.tween(o, fadeTime, { Width0 = 0, Width1 = 0 })
		elseif o:IsA("PointLight") then
			Fx.tween(o, fadeTime, { Brightness = 0 })
		elseif o:IsA("BasePart") and o.Transparency < 1 then
			Fx.tween(o, fadeTime, { Transparency = 1 })
		end
	end
	Debris:AddItem(group, 1.38)
end

local function stopCharge(id)
	local group = charges[id]
	if group then
		charges[id] = nil
		stopGroup(group, 0.13)
	end
	Camera.EndCharge(id)
end

function VFX.Windup(id, character, startedAt)
	local hand = handOf(character)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not hand or not root or charges[id] then
		return
	end
	local q = Fx.quality(root.Position)
	local now = workspace:GetServerTimeNow()
	local age = math.max(0, now - startedAt)
	if q == 0 or age >= Config.Windup then
		return
	end
	local group = Fx.group("Carga", Config.Windup + 1.9)
	charges[id] = group
	Floor.charge(group, root, q, Config.Windup - age, function()
		return charges[id] == group
	end)
	if character == Players.LocalPlayer.Character then
		Camera.Charge(id, character, Config.Windup, age, q)
	end

	local lower = character:FindFirstChild("RightLowerArm") or hand
	local upper = character:FindFirstChild("RightUpperArm") or lower
	local limbs = if lower == hand then { hand } else { hand, lower, upper }
	local skin = Fx.group("Braco", Config.Windup + 1.38)
	local length = 0
	for _, part in limbs do
		length += part.Size.Y
	end
	local segments = {}
	local nodes = {}
	local R = NumberRange.new
	local distance = 0
	local function smooth(t)
		local x = sat(t)
		return x * x * (3 - 2 * x)
	end
	for i, part in limbs do
		local h = part.Size.Y
		local count = if #limbs == 1 then 7 elseif i == 1 then 2 else 3
		local segment =
			{ part = part, base = part.LocalTransparencyModifier, at = (distance + h * 0.46) / length }
		table.insert(segments, segment)
		for j = 1, count do
			local y = (j - 0.5) / count
			local along = (distance + h * y) / length
			local width = math.clamp((part.Size.X + part.Size.Z) * 0.5, 0.54, 1.55)
			local point = Fx.anchor(skin, part.CFrame, "Combustao")
			local body = Particles.make(point, "Combustao", width * (1.29 - 0.32 * along))
			body.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(255, 209, 135))
			body.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.26),
				NumberSequenceKeypoint.new(0.18, 0.04),
				NumberSequenceKeypoint.new(0.61, 0.17),
				NumberSequenceKeypoint.new(1, 1),
			})
			body.LockedToPart = true
			body.Speed, body.Acceleration = R(0.3, 1.1), Y * 1.2
			body.LightEmission, body.Brightness = 0.08, 1.52
			body.Lifetime = R(0.28, 0.39)
			local outside = Fx.attach(point)
			local fire = Particles.make(outside, "Conveccao", width * (1.74 - 0.54 * along))
			fire.Speed, fire.Acceleration = R(0.78, 2.21), Y * 7.6
			fire.Lifetime = R(0.27, 0.44)
			fire.SpreadAngle = Vector2.new(24, 24)
			fire.LockedToPart = false
			local lick = Particles.make(
				point,
				if j == 1 then "Rescaldo" else "Turbulencia",
				width * (if j == 1 then 1.24 else 0.92)
			)
			lick.Speed, lick.Acceleration = R(2.2, 4.8), Y * 7
			lick.Lifetime = if j == 1 then R(0.47, 0.72) else R(0.16, 0.26)
			lick.SpreadAngle = Vector2.new(31, 31)
			table.insert(nodes, {
				part = part,
				along = along,
				offset = CF(0, (y - 0.5) * h, 0),
				point = point,
				edge = outside,
				body = body,
				fire = fire,
				lick = lick,
				width = width,
			})
		end
		distance += h
	end

	local pilot
	if not Particles.ready("Combustao") then
		pilot = Instance.new("Fire")
		pilot.Name = "IgnicaoInicial"
		pilot.Color, pilot.SecondaryColor = Fx.gold, Fx.orange
		pilot.Size, pilot.Heat = 1.8, 2.2
		pilot.Parent = nodes[1].point
	end
	local light = Fx.light(nodes[1].point, 0, 8)
	light.Color = Fx.gold

	local flecks = Fx.attach(nodes[1].point)
	local grit = Particles.make(flecks, "Embers", 0.24)
	grit.Speed, grit.Lifetime = R(1.8, 4.8), R(0.21, 0.49)
	grit.Acceleration = Y * 5
	grit.SpreadAngle = Vector2.new(73, 73)
	grit.Enabled = true
	local reflected = if q > 0.46 then Fx.light(nodes[#nodes - 1].point, 0, 5.1) else nil
	local restored = false
	local function restore()
		if restored then
			return
		end
		restored = true
		for _, s in segments do
			if
				s.part.Parent
				and s.written
				and math.abs(s.part.LocalTransparencyModifier - s.written) < 0.001
			then
				s.part.LocalTransparencyModifier = s.base
			end
		end
	end
	skin.Destroying:Once(restore)
	local released
	local function finish()
		if pilot then
			pilot.Enabled = false
		end
		restore()
		stopGroup(skin, 0.12)
		if charges[id] == group then
			stopCharge(id)
		end
	end
	Fx.animate(skin, Config.Windup - age + 0.68, function()
		if not root:IsDescendantOf(workspace) then
			return false
		end
		local now = workspace:GetServerTimeNow()
		if charges[id] ~= group then
			if not shots[id] and not released then
				return false
			end
			released = released or now
		end
		local post = if released then now - released else 0
		if post >= 0.44 then
			return false
		end
		local time = now - startedAt
		local t = sat(time / Config.Windup)
		local function burn(x)
			local spread = smooth((t - 0.05 - 0.65 * x) / 0.24)
			return spread * (1 - smooth((post - 0.18 * (1 - x)) / 0.23))
		end
		for _, s in segments do
			if not s.part.Parent then
				return false
			end
			local alpha = if Particles.ready("Combustao") then 0.96 else 0.49
			local current = s.part.LocalTransparencyModifier
			if not s.written or math.abs(current - s.written) > 0.001 then
				s.base = current
			end
			s.written = math.max(s.base, alpha * smooth((burn(s.at) - 0.22) / 0.78))
			s.part.LocalTransparencyModifier = s.written
		end
		if pilot then
			pilot.Size = 1.6 + 1.35 * burn(0)
			if Particles.ready("Combustao") or post > 0 then
				pilot.Enabled = false
				pilot = nil
			end
		end
		local pulse = smooth((t - 0.72) / 0.17) * (1 - smooth(post / 0.16))
		for i, node in nodes do
			local energy = burn(node.along)
			local phase = i * 2.4 + time * 5.3 + math.sin(time * 9 + i) * 0.68 + 1.34 * pulse
			local flutter = math.noise(1.4 * i, time * 7.1, 0.2)
			local spread = V(math.cos(phase), 0, math.sin(phase))
			local frame = node.part.CFrame * node.offset
			local drift = (frame:VectorToWorldSpace(spread) * 0.56 + Y).Unit
			node.point.CFrame = Fx.frame(frame.Position, Y)
			node.edge.WorldCFrame =
				Fx.frame(frame:PointToWorldSpace(spread * node.width * (0.26 + 0.12 * flutter)), drift)
			local body = node.body
			if energy > 0.05 and not node.lit and Particles.ready("Combustao") then
				node.lit = true
				body:Emit(3)
				node.lick:Emit(1)
				node.fire:Emit(1)
				body.Enabled = true
			end
			if node.lit then
				node.fire.Enabled = Particles.ready("Conveccao")
				node.lick.Enabled = Particles.ready(node.lick.Name)
			end
			body.Rate = (8 + 7 * q + 4 * pulse) * energy
			node.fire.Rate = (5 + 6 * q + 4 * pulse + 4 * flutter) * energy
			node.lick.Rate = (4 + 6 * pulse) * q * energy
		end
		local heat = burn(0)
		local flicker = math.noise(time * 11, 0.5, 1.6)
		local index = math.clamp(math.floor(smooth((t - 0.12) / 0.65) * (#nodes - 1)) + 1, 1, #nodes)
		flecks.WorldCFrame = nodes[index].point.CFrame
		grit.Rate = if Particles.ready("Embers") then (8 + 11 * pulse) * q * heat else 0
		light.Brightness = heat * (1.19 + 0.71 * t + 0.4 * flicker + 0.55 * pulse)
		light.Color = Fx.orange:Lerp(Fx.lemon, 0.38 + 0.35 * t + 0.18 * flicker)
		light.Range = 5.7 + 4.4 * t
		if reflected then
			reflected.Color = Fx.gold
			reflected.Brightness = burn(0.65) * (0.81 + 0.21 * flicker)
		end
		return true
	end, finish)
end

local function release(origin, dir, character, q)
	local group = Fx.group("Disparo", 1.55)
	local own = character and character == Players.LocalPlayer.Character
	local gain = if own then 1 else Fx.falloff(origin, 32) * 0.52
	if gain > 0 then
		Camera.Shake(
			0.81 * gain,
			16,
			0.32,
			0.043,
			0.27,
			{ fov = 5.85 * gain, kick = 0.51 * gain, rise = 0.091 }
		)
		if own then
			Camera.Shake(0, 1, 1.18, 0.12, 0.58, { fov = 4.65, kick = 0.24, rise = 0.224 })
		end
		Camera.Flash(gain * 0.46, false, q < 0.5)
	end
	local hand = handOf(character)
	if hand and (hand.Position - origin).Magnitude < 3.5 then
		origin = hand.Position + dir * 0.18
	end
	local back = Fx.anchor(group, Fx.frame(origin - dir * 0.39, -dir), "Contrajato")
	local front = Fx.anchor(group, Fx.frame(origin, dir))
	Particles.burst(back, "Embers", 0.38, 13, q)
	Particles.burst(back, "Conveccao", 1.66, 7, q)
	Particles.burst(front, "SpeedLines", 0.54, 18, q)
	Particles.burst(front, "Shockwave", 1.25, 8, q)
	if Particles.ready("Turbina") then
		Particles.burst(front, "Turbina", 6.6, 1, q)
	end
	if Particles.ready("Onda") then
		Particles.burst(front, "Onda", 7.2, 1, q)
	end
	Particles.burst(front, "Combustao", 2.55, 5, q)
	local light = Fx.light(front, 3.5, 16)
	light.Color = Fx.gold
	Fx.tween(light, 0.25, { Brightness = 0, Range = 6 })
	for i = 1, if q > 0.45 then 2 else 1 do
		Fx.ring(
			group,
			origin + dir * (i - 1) * 1.27,
			dir,
			0.85,
			3.55 + i * 0.84,
			0.145 / i,
			0.17 + 0.093 * i,
			if i == 1 then Fx.white else Fx.gold,
			0.69 - (i - 1) * 0.16,
			1.16 * i
		)
	end

	if hand and q > 0.3 then
		local trace = Fx.anchor(group, hand.CFrame, "Arranque")
		local p = Particles.make(trace, "Combustao", 1.5, 23 * q)
		p.Speed, p.Lifetime = NumberRange.new(1, 3), NumberRange.new(0.26, 0.39)
		p.Acceleration = Y * 7
		p.LightEmission = 0.12
		p.Color = ColorSequence.new(Fx.white, Fx.gold)
		Fx.animate(trace, 0.24, function()
			if not hand.Parent then
				return false
			end
			trace.CFrame = hand.CFrame
			return true
		end, function()
			p.Enabled = false
		end)
	end
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hit = Fx.floor(if root then root.Position else origin, 6.5)
	Fx.rubble(group, hit, 8, 5.4, q)
end

local function stopShot(id, impact)
	local shot = shots[id]
	if not shot then
		return
	end
	shots[id] = nil
	active -= 1
	stopGroup(shot.group, if impact then 0.08 else 0.19)
	if impact then
		for _, p in shot.group:GetDescendants() do
			if
				p:IsA("ParticleEmitter")
				and p.Name ~= "Smoke"
				and p.Name ~= "Rescaldo"
				and p.Parent.Name ~= "DissipacaoDoRastro"
				and p.Name ~= "Embers"
				and p.Name ~= "Sparks"
			then
				p.TimeScale = 0.08
				p.Transparency = NumberSequence.new(0.83, 1)
			end
		end
		task.delay(0.078, function()
			if not shot.group.Parent then
				return
			end
			for _, p in shot.group:GetDescendants() do
				if p:IsA("ParticleEmitter") and p.TimeScale < 0.1 then
					p:Clear()
				end
			end
		end)
	end
end

function VFX.Cancel(id)
	stopCharge(id)
	stopShot(id, false)
end

function VFX.Cast(id, origin, dir, startedAt, character)
	stopCharge(id)
	local age = math.max(0, workspace:GetServerTimeNow() - startedAt)
	local q = Fx.quality(origin)
	if q == 0 or shots[id] or age > Config.StreamDuration then
		return
	end
	if age < 0.26 then
		release(origin, dir, character, q)
	end
	if active >= 9 and character ~= Players.LocalPlayer.Character then
		return
	end
	local group = Fx.group("Voo", Config.StreamDuration + 1.75)
	local shot = { group = group, dir = dir }
	shots[id] = shot
	active += 1
	local advance = Burst.new(group, origin, dir, handOf(character), q)
	local function update()
		if shots[id] ~= shot then
			return false
		end
		local elapsed = math.max(0, workspace:GetServerTimeNow() - startedAt)
		if elapsed >= Config.StreamDuration then
			stopShot(id, false)
			return false
		end
		advance(elapsed)
		return true
	end
	update()
	Fx.animate(group, Config.StreamDuration + 0.1, update, function()
		if shots[id] == shot then
			stopShot(id, false)
		end
	end)
end

function VFX.Impact(id, position, normal, color, material, progress)
	stopCharge(id)
	local dir = shots[id] and shots[id].dir
	stopShot(id, true)
	Detonation.play(position, normal, color, material, dir, progress)
end

return VFX

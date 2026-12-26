local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local CameraShake = {}
local before, after = "PunhoSolar_Base", "PunhoSolar_Impulse"
local impulses, bound, charge, applied, grade = {}, false, nil, nil, nil

local enabled = false

function CameraShake.Start()
	enabled = true
end

local serial = 0
local clip = RaycastParams.new()
clip.RespectCanCollide = true

local function sat(x)
	return math.clamp(x, 0, 1)
end

local function smooth(x)
	x = sat(x)
	return x * x * (3 - 2 * x)
end

local function restore()
	local a = applied
	if not a then
		return
	end
	applied = nil
	local cam = a.camera
	if cam.Parent then
		if cam.CFrame == a.written then
			cam.CFrame = a.base
		end
		if math.abs(cam.FieldOfView - a.writtenFov) < 0.001 then
			cam.FieldOfView = a.fov
		end
	end
end

local function unbind()
	if bound then
		RunService:UnbindFromRenderStep(before)
		RunService:UnbindFromRenderStep(after)
		bound = false
	end
end

local Y = Vector3.yAxis

local function arcProgress(t)
	local x = sat((t - 0.486) / 0.734)
	local ramp = 0.255
	local function start(u)
		local z = u / ramp
		return ramp * z ^ 3 * (1 - 0.5 * z) / (1 - ramp)
	end
	if x < ramp then
		return start(x)
	end
	if x > 1 - ramp then
		return 1 - start(1 - x)
	end
	return (x - 0.5 * ramp) / (1 - ramp)
end

local function clearShot()
	if charge and charge.focus then
		charge.focus:Destroy()
	end
	if charge and charge.tint then
		charge.tint:Destroy()
	end
	charge = nil
end

local function compose(cam, now)
	local s = charge
	if not s then
		return
	end
	local root = s.character:FindFirstChild("HumanoidRootPart")
	local head = s.character:FindFirstChild("Head")
	local age = now - s.start
	local t = age / s.duration
	local turn = arcProgress(t)
	local back = smooth((t - 0.93) / 0.66)
	if s.cancel then
		local out = smooth((now - s.cancel) / 0.37)
		turn = s.from + (1 - s.from) * out
		back = out
	end
	if
		(turn >= 1 and (not s.wide or back >= 1))
		or not root
		or not head
		or not s.character:IsDescendantOf(workspace)
	then
		clearShot()
		return
	end
	if
		not cam
		or cam.CameraType == Enum.CameraType.Scriptable
		or (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.25
	then
		clearShot()
		return
	end
	local right, front = s.right, s.forward
	local push = smooth(t / 0.49)
	local sweep = math.sin(turn * math.pi)
	local focus = head.Position + right * (0.31 + 0.23 * push) - Y * (0.81 - 0.46 * push)
	local hand = s.character:FindFirstChild("RightHand") or s.character:FindFirstChild("Right Arm")
	if hand then
		focus = focus:Lerp(hand.Position, 0.07 * push + 0.21 * sweep)
	end

	local dt = math.max(0, now - (s.last or now))
	local relative = focus - root.Position
	s.aim = s.aim and s.aim:Lerp(relative, 1 - math.exp(-dt * 22)) or relative
	s.last = now
	focus = root.Position + s.aim
	local cf = cam.CFrame
	local offset = cf.Position - focus
	local localX, localZ = offset:Dot(right), offset:Dot(front)
	local goal = math.atan2(localX, localZ)

	if s.goal then
		goal = s.goal + (goal - s.goal + math.pi) % (2 * math.pi) - math.pi
	elseif goal < -math.pi * 0.84 then
		goal += 2 * math.pi
	end
	s.goal = goal
	local yaw = (0.32 - 0.20 * push) * (1 - turn) + goal * turn

	local opening = smooth(turn)
	local distance = math.sqrt(localX ^ 2 + localZ ^ 2)
	local dolly = turn + (opening - turn) * 0.48

	local travel = math.max(offset.Magnitude, 0.01)
	local ratio = math.min(1, 15 / travel)
	local reach = ratio + (1 - ratio) * back
	local dist = (8.04 - 2.34 * push) * (1 - dolly) + distance * dolly * reach + 0.54 * sweep
	local lift = (0.36 - 0.49 * push) * (1 - turn) + offset.Y * turn * reach - 1.11 * sweep
	local ray = (front * math.cos(yaw) + right * math.sin(yaw)) * dist + Y * lift
	clip.ExcludeInstances = { s.character }
	local block = workspace:Raycast(focus, ray, clip)
	if block then
		local usable = math.max(0.38, block.Distance - 0.35)
		if usable < 2.1 and turn < 0.05 then
			clearShot()
			return
		end
		ray = ray.Unit * usable
	end
	local eye = focus + ray
	local roll = -0.027 * (1 - push) + 0.026 * sweep
	local view = CFrame.lookAt(eye, focus) * CFrame.Angles(0, 0, roll)

	local blend = smooth((turn - 0.32) / 0.68)
	local target = focus + (offset + cf.LookVector * travel) * reach
	local lead = front * (2.5 * sweep * smooth((turn - 0.32) / 0.55))
	local aim = focus:Lerp(target, blend) + lead
	if (aim - eye).Magnitude > 0.08 then
		view = CFrame.lookAt(eye, aim) * CFrame.Angles(0, 0, roll)
	end
	if turn > 0.93 then
		local align = smooth((turn - 0.93) / 0.07)

		view = view:Lerp(CFrame.new(eye) * cf.Rotation, align)
	end
	if s.tint then
		local heat = smooth(t / 0.49) * (1 - smooth((turn - 0.42) / 0.44))
		s.tint.Brightness = -0.041 * heat
		s.tint.Contrast = 0.105 * heat
		s.tint.Saturation = -0.068 * heat
		s.tint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 246, 233), heat)
	end
	if s.focus then
		s.focus.FocusDistance = math.max(1, ray.Magnitude)
		s.focus.FarIntensity = 0.37 * push * (1 - smooth(turn * 1.45))
	end
	local fov = 60 - 15.5 * push
	return view, fov + (cam.FieldOfView - fov) * opening
end

local function render()
	local now = os.clock()
	local offset, angle, zoom, recoil = Vector3.zero, Vector3.zero, 0, 0
	local cam = workspace.CurrentCamera
	local closeFrame, closeFov = compose(cam, now)
	for i = #impulses, 1, -1 do
		local s = impulses[i]
		local t = now - s.start
		if t >= s.duration then
			table.remove(impulses, i)
		elseif t >= 0 then
			local u = t / s.duration
			local gain = s.intensity * smooth(t / s.attack) * smooth((s.duration - t) / s.decay)
			local phase = t * s.frequency
			local seed = s.seed
			local x = math.noise(phase, seed, 0.1)
			local y = math.noise(seed, phase, 1.5)
			local z = math.noise(phase, 3.8, seed)
			offset += Vector3.new(x, y, z * 0.56) * (0.38 * gain)
			angle += Vector3.new(y, -x, z * 0.6) * (0.045 * gain)
			local kick = smooth(t / s.rise) * (1 - smooth(u))
			zoom += s.fov * kick
			recoil += s.kick * kick
		end
	end
	if not charge and #impulses == 0 then
		unbind()
		return
	end
	if not cam or cam.CameraType == Enum.CameraType.Scriptable or not player.Character then
		return
	end
	local cf, fov = cam.CFrame, cam.FieldOfView
	local firstPerson = (cf.Position - cam.Focus.Position).Magnitude < 1.2
	local scale = if firstPerson then 0.23 else 1
	if offset.Magnitude > 0.32 then
		offset = offset.Unit * 0.32
	end
	if angle.Magnitude > 0.04 then
		angle = angle.Unit * 0.04
	end
	local delta = (offset + Vector3.zAxis * math.clamp(recoil, -0.48, 0.68)) * scale
	local basis = if closeFrame and not firstPerson then closeFrame else cf
	if delta.Magnitude > 0.1 then
		clip.ExcludeInstances = { player.Character }
		local wall = workspace:Raycast(basis.Position, basis:VectorToWorldSpace(delta), clip)
		if wall then
			delta = delta.Unit * math.max(0, wall.Distance - 0.14)
		end
	end
	local frame = basis * CFrame.new(delta) * CFrame.Angles(angle.X, angle.Y, angle.Z)
	cam.CFrame = frame
	cam.FieldOfView =
		math.clamp((if basis == closeFrame then closeFov else fov) + math.clamp(zoom, -7, 12), 1, 120)
	applied = { camera = cam, base = cf, fov = fov, written = cam.CFrame, writtenFov = cam.FieldOfView }
end

function CameraShake.Shake(intensity, frequency, duration, fadeIn, fadeOut, options)
	if not enabled then
		return
	end
	local opts = options or {}
	serial += 1
	local s = {
		intensity = intensity,
		frequency = frequency,
		duration = duration,
		attack = math.max(0.001, fadeIn),
		decay = math.max(0.001, fadeOut),
		seed = serial * 4.31,
		start = os.clock() + (opts.delay or 0),
		id = opts.id,
		fov = opts.fov or 0,
		kick = opts.kick or 0,
		rise = opts.rise or 0.038,
	}
	if #impulses >= 6 then
		table.remove(impulses, 1)
	end
	table.insert(impulses, s)
	if not bound then
		bound = true
		RunService:BindToRenderStep(before, Enum.RenderPriority.Camera.Value - 1, restore)
		RunService:BindToRenderStep(after, Enum.RenderPriority.Camera.Value + 2, render)
	end
end

function CameraShake.Charge(id, character, duration, age, quality)
	if not enabled then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	clearShot()
	local cam = workspace.CurrentCamera
	if not cam or age > duration * 0.65 or (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.25 then
		return
	end
	local front = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if front.Magnitude < 0.05 then
		return
	end
	charge = {
		id = id,
		character = character,
		duration = duration,
		start = os.clock() - age,
		right = front.Unit:Cross(Y),
		forward = front.Unit,
		wide = (cam.CFrame.Position - root.Position).Magnitude > 14,
	}
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "PunhoSolar_Contraste"
	tint.Parent = cam
	charge.tint = tint
	if (quality or 1) > 0.47 then
		local dof = Instance.new("DepthOfFieldEffect")
		dof.Name = "PunhoSolar_Foco"
		dof.InFocusRadius = 4.3
		dof.NearIntensity, dof.FarIntensity = 0, 0
		dof.Parent = cam
		charge.focus = dof
	end
	CameraShake.Shake(0.19, 9, 0.71, 0.56, 0.15, { id = id, delay = duration - age - 0.77 })
end

function CameraShake.EndCharge(id)
	if not charge or charge.id ~= id then
		return
	end

	local t = (os.clock() - charge.start) / charge.duration
	if t < 0.92 and not charge.cancel then
		charge.from = arcProgress(t)
		charge.cancel = os.clock()
	end
	for i = #impulses, 1, -1 do
		if impulses[i].id == id then
			table.remove(impulses, i)
		end
	end
end

local function clearGrade()
	if not grade then
		return
	end
	for _, object in grade.objects do
		object:Destroy()
	end
	grade = nil
end

local function fade(object, time, goal)
	TweenService:Create(object, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
		:Play()
end

function CameraShake.Flash(strength, explosion, low)
	if not enabled then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or strength < 0.075 then
		return
	end
	if grade and os.clock() - grade.time < 0.09 and grade.gain >= strength then
		return
	end
	clearGrade()
	local color = Instance.new("ColorCorrectionEffect")
	local bloom = Instance.new("BloomEffect")
	local blur = Instance.new("BlurEffect")
	local g = { objects = { color, bloom, blur }, time = os.clock(), gain = strength }
	grade = g
	local white = Color3.new(1, 1, 1)
	color.TintColor = white:Lerp(Color3.fromRGB(255, 203, 137), strength)
	color.Contrast = (if explosion then 0.68 else 0.49) * strength
	color.Saturation = -0.64 * strength
	color.Brightness = (if explosion then -0.23 else -0.105) * strength
	bloom.Intensity = 0.29 * strength
	bloom.Size = 19
	bloom.Threshold = 1.31
	blur.Size = 0
	for _, o in g.objects do
		o.Name = "PunhoSolar_" .. o.ClassName
		o.Parent = cam
	end
	task.delay(if explosion then 0.068 else 0.05, function()
		if g ~= grade or not cam.Parent then
			return
		end
		color.Contrast = 0.135 * strength
		color.Saturation = 0.15 * strength
		color.Brightness = (if explosion then 0.022 else 0.04) * strength
		color.TintColor = white:Lerp(Color3.fromRGB(255, 180, 106), strength * 0.7)
		blur.Size = (if low then 1.2 elseif explosion then 1.85 else 1.38) * strength
		fade(blur, 0.105, { Size = 0 })
		fade(
			color,
			if explosion then 0.31 else 0.2,
			{ Contrast = 0, Saturation = 0, Brightness = 0, TintColor = white }
		)
		fade(bloom, 0.24, { Intensity = 0 })
	end)
	task.delay(0.42, function()
		if grade == g then
			clearGrade()
		end
	end)
end

function CameraShake.Reset()
	table.clear(impulses)
	clearShot()
	restore()
	unbind()
	clearGrade()
end

return CameraShake

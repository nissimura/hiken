local Config = require(script.Parent.Config)
local frame, angles, vec3 = CFrame.new, CFrame.Angles, Vector3.new
local Motion = {}

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function phase(t, a, b)
	return smooth((t - a) / (b - a))
end

local function pulse(t, a, b, c)
	return phase(t, a, b) * (1 - phase(t, b, c))
end

local keyframes = {
	RightShoulder = {
		angles(0.51, 0.30, 0.48),
		angles(-0.83, 0.21, 0.91),
		angles(0.47, 0.09, 0.59),
		angles(1.53, 0, 0.035),
		angles(0.39, -0.08, 0.31),
	},
	RightElbow = {
		angles(2.05, 0, 0),
		angles(1.71, 0, 0),
		angles(1.34, 0, 0),
		angles(0.084, 0, 0),
		angles(1.24, 0, 0),
	},
	RightWrist = {
		angles(-0.26, -0.15, 0.1),
		angles(-0.10, 0.15, 0.12),
		angles(-0.12, 0, 0),
		angles(-0.02, 0, -0.05),
		angles(-0.11, 0, 0),
	},
	Waist = {
		angles(-0.12, -0.035, -0.045),
		angles(-0.15, -0.59, -0.14),
		angles(-0.11, 0.032, -0.04),
		angles(-0.135, 0.38, 0.055),
		angles(-0.08, -0.13, 0.02),
	},
	Neck = {
		angles(0.10, 0.015, 0.065),
		angles(0.105, 0.58, 0.08),
		angles(0.061, -0.04, 0),
		angles(0.104, -0.40, -0.045),
		angles(0.05, 0.12, -0.02),
	},
	LeftShoulder = {
		angles(0.24, 0.12, -0.38),
		angles(1.01, 0.12, -0.34),
		angles(0.48, 0.03, -0.43),
		angles(-0.84, 0.09, -0.31),
		angles(0.18, 0.18, -0.27),
	},
	LeftElbow = {
		angles(1.06, 0, 0),
		angles(0.87, 0, 0),
		angles(1.31, 0, 0),
		angles(1.37, 0, 0),
		angles(1.07, 0, 0),
	},
	LeftWrist = { frame(), angles(-0.15, 0, 0), frame(), angles(-0.12, 0, 0), frame() },
}

local gather = {
	RightShoulder = angles(0.16, 0.42, 0.20),
	RightElbow = angles(1.41, 0, 0),
	RightWrist = angles(-0.12, -0.03, 0.29),
	Waist = angles(-0.19, 0.14, -0.096),
	Neck = angles(-0.14, -0.38, 0),
	LeftShoulder = angles(-0.12, -0.08, -0.29),
	LeftElbow = angles(0.71, 0, 0),
	LeftWrist = frame(),
}

local function frames(joint)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	return joint.Attachment0.CFrame, joint.Attachment1.CFrame
end

function Motion.bind(pose)
	local character = pose.character
	pose.root = character:FindFirstChild("HumanoidRootPart")
	pose.hum = character:FindFirstChildOfClass("Humanoid")
	local joints = pose.joints
	for _, joint in character:GetDescendants() do
		if
			(joint:IsA("Motor6D") or joint:IsA("AnimationConstraint"))
			and (
				keyframes[joint.Name]
				or joint.Name == "Root"
				or joint.Name:match("Hip$")
				or joint.Name:match("Knee$")
				or joint.Name:match("Ankle$")
			)
		then
			joints[joint.Name] = joint
		end
	end
	pose.legs = {}
	pose.stance = 0
	if not joints.Root then
		return
	end
	for _, side in { "Right", "Left" } do
		local hip, knee, ankle = joints[side .. "Hip"], joints[side .. "Knee"], joints[side .. "Ankle"]
		if not (hip and knee and ankle) then
			continue
		end
		local h0, h1 = frames(hip)
		local k0, k1 = frames(knee)
		local a0 = frames(ankle)
		local upperLength, lowerLength =
			(h1.Position - k0.Position).Magnitude, (k1.Position - a0.Position).Magnitude
		if math.min(upperLength, lowerLength) < 0.05 then
			continue
		end
		table.insert(pose.legs, {
			sign = if side == "Right" then 1 else -1,
			h = h0.Position,
			upperLength = upperLength,
			lowerLength = lowerLength,
			hip = hip,
			knee = knee,
			ankle = ankle,
		})
	end
end

local function write(pose, joint, target, weight)
	if not joint or not joint.Parent or weight <= 0 then
		return
	end
	local base = joint.Transform
	joint.Transform = base:Lerp(target, weight)
	pose.applied[joint] = { original = base, written = joint.Transform }
end

local function plant(pose, shift, turn, weight, step, heel)
	for _, leg in pose.legs do
		local sign, upperLength, lowerLength = leg.sign, leg.upperLength, leg.lowerLength
		local scale = (upperLength + lowerLength) / 2.45
		local lift = if sign > 0 then heel * 0.126 else 0
		local foot = leg.h
			+ vec3(
				sign * 0.29 * scale,
				-upperLength - lowerLength + (0.008 + lift) * scale,
				(sign * 0.49 * step - 0.17) * scale
			)
		local d = foot - shift - turn:VectorToWorldSpace(leg.h)
		local dist = math.clamp(
			d.Magnitude,
			math.abs(upperLength - lowerLength) + 0.001,
			upperLength + lowerLength - 0.001
		)
		local flex = math.acos(
			math.clamp(
				(dist * dist - upperLength * upperLength - lowerLength * lowerLength)
					/ (2 * upperLength * lowerLength),
				-1,
				1
			)
		)
		local bend = math.atan2(lowerLength * math.sin(flex), upperLength + lowerLength * math.cos(flex))
		local yaw = angles(0, -sign * 0.18, 0)
		local v = yaw:VectorToObjectSpace(d)
		local thigh = yaw
			* angles(0, 0, math.atan2(v.X, -v.Y))
			* angles(bend + math.atan2(-v.Z, math.sqrt(v.X * v.X + v.Y * v.Y)), 0, 0)
		local shin = angles(-flex, 0, 0)
		write(pose, leg.hip, turn:Inverse() * thigh, weight)
		write(pose, leg.knee, shin, weight)
		write(pose, leg.ankle, (thigh * shin):Inverse() * yaw * angles(-lift * 2.1, 0, 0), weight)
	end
end

function Motion.apply(pose, now, dt)
	if not pose.root or not pose.root.Parent or (pose.hum and pose.hum.Health <= 0) then
		return false
	end
	local age = now - pose.startedAt
	local chargeTime = age / Config.Windup
	local cast = pose.launchedAt and now - pose.launchedAt
	local releaseTime = cast or math.min(age - Config.Windup, 0)
	local recover = phase(releaseTime, 0.21, 0.64)
	local fade = if cast
		then phase(releaseTime, 0.56, 1.02)
		else phase(now - (pose.releaseAt or pose.startedAt + Config.Windup + 0.32), 0, 0.24)
	if fade >= 1 then
		return false
	end
	local blend = phase(chargeTime, 0, 0.235) * (1 - fade)
	local direction = pose.direction or pose.root.CFrame.LookVector
	local pitch = math.asin(math.clamp(direction.Y, -0.95, 0.95))
	local aim = pose.root.CFrame:VectorToObjectSpace(direction)
	local yaw = if aim.X * aim.X + aim.Z * aim.Z > 0.003 then math.atan2(-aim.X, -aim.Z) else 0
	if pose.lastYaw and math.abs(pose.lastYaw - yaw) < 5.5 and not pose.launchedAt then
		yaw = pose.lastYaw + math.atan2(math.sin(yaw - pose.lastYaw), math.cos(yaw - pose.lastYaw))
	end
	pose.lastYaw = yaw
	local coil = phase(chargeTime, 0.392, 0.78)
	local drive = phase(releaseTime, -0.27, -0.015)
	local thrust = phase(releaseTime, -0.154, 0.02)
	local snap = pulse(releaseTime, -0.025, 0.068, 0.29)
	local bounce = pulse(releaseTime, 0.09, 0.24, 0.48)
	local roll = coil * (1 - drive)
	local reach = drive * (1 - recover)
	local bodyYaw = -0.16 * roll + 0.115 * reach
	local turn = angles(0, bodyYaw, 0)
	local line = angles(0, yaw * phase(chargeTime, 0.49, 0.96), 0)
	local inhale = pulse(chargeTime, 0, 0.15, 0.38)
	local shift = vec3(
		0.17 * roll - 0.11 * reach,
		-0.102 - 0.065 * inhale - 0.145 * roll - 0.082 * reach + 0.038 * snap,
		0.20 * roll - 0.24 * reach - 0.066 * snap
	)
	local humanoid = pose.hum
	local horizontalVelocity = pose.root.AssemblyLinearVelocity * vec3(1, 0, 1)
	local still = humanoid
		and humanoid.FloorMaterial ~= Enum.Material.Air
		and not humanoid.Sit
		and horizontalVelocity.Magnitude < 2
	pose.stance += ((if still then 1 else 0) - pose.stance) * (1 - math.exp(-dt * 18))
	if #pose.legs == 2 then
		local base = pose.joints.Root.Transform
		write(pose, pose.joints.Root, line * base:Lerp(frame(shift) * turn, pose.stance), blend)
		plant(pose, shift, turn, blend * pose.stance, phase(chargeTime, 0.18, 0.72) * (1 - recover), reach)
	end
	for name, poses in keyframes do
		local spine = name == "Waist" or name == "Neck" or name:find("Left")
		local forearm = name == "RightElbow" or name == "RightWrist"
		local draw = if spine
			then coil
			elseif forearm then phase(chargeTime, 0.54, 0.82)
			else phase(chargeTime, 0.455, 0.79)
		local push = if spine then drive elseif forearm then phase(releaseTime, -0.103, 0.018) else thrust
		local lift = if spine
			then phase(chargeTime, 0.134, 0.375)
			elseif forearm then phase(chargeTime, 0.205, 0.45)
			else phase(chargeTime, 0.145, 0.414)
		local ready = gather[name]:Lerp(poses[1], lift)
		local target = ready:Lerp(poses[2], draw):Lerp(poses[4], push)
		if name == "RightShoulder" then
			target = target:Lerp(poses[3], 0.52 * math.sin(math.pi * push) ^ 2)
			target = angles(
				pitch * (0.25 + 0.72 * thrust) + 0.042 * snap - 0.089 * bounce,
				-0.19 * thrust,
				0.064 * pulse(chargeTime, 0.31, 0.44, 0.56) + 0.27 * math.sin(math.pi * draw)
			) * target
		elseif name == "RightElbow" then
			target *= angles(0.24 * bounce + 0.12 * math.sin(math.pi * draw), 0, 0)
		elseif name == "RightWrist" then
			target *= angles(0, 0, -0.35 * push - 0.13 * snap)
		elseif name == "Waist" then
			target *= angles(-0.07 * snap + 0.053 * bounce, 0.079 * snap - 0.1 * bounce, -0.038 * roll)
		elseif name == "Neck" then
			target *= angles(
				0.47 * pitch * drive + 0.036 * snap + 0.074 * pulse(chargeTime, 0.29, 0.44, 0.58),
				-bodyYaw,
				0
			)
		elseif name == "LeftShoulder" then
			target *= angles(-0.13 * snap, 0, -0.07 * roll)
		end
		local back = if forearm then phase(releaseTime, 0.155, 0.56) else recover
		local weight = if spine
			then blend
			else (1 - fade) * phase(
				chargeTime,
				if forearm then 0.048 else 0.018,
				if forearm then 0.26 else 0.218
			)
		write(pose, pose.joints[name], target:Lerp(poses[5], back), weight)
	end
	return true
end
return Motion

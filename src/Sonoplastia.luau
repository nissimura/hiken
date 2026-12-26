local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)
local Audio = {}
local bank = Instance.new("Folder")
bank.Name = "PunhoSolarAudio"
bank.Parent = SoundService
local clips = {
	Hiken = 129509580669601,
	Acender = 9114446852,
	Armar = 9114446277,
	Soco = 9120728815,
	Rajada = 9117985933,
	Pressao = 9120705982,
	Explosao = 9116973611,
	Acerto = 9117969687,
	Lenha = 158853971,
}
local templates = {}
for key, id in clips do
	local source = Instance.new("AudioPlayer")
	source.Asset = "rbxassetid://" .. id
	source.Name = key
	source.Volume = 0
	source.Parent = bank
	templates[key] = source
end
local voices = {}
local random = Random.new()

local function clock()
	return workspace:GetServerTimeNow()
end

local function stop(voice)
	voices[voice] = nil
	voice.point:Destroy()
end

local function release(id, kind, fade)
	for voice in voices do
		if voice.id == id and (not kind or voice.kind == kind) then
			local age = clock() - voice.start
			if age < 0 or not voice.playing then
				stop(voice)
			elseif age + fade < voice.duration then
				voice.duration = age + fade
				voice.out = fade
			end
		end
	end
end

local function cue(
	id,
	kind,
	key,
	where,
	start,
	gain,
	speed,
	offset,
	duration,
	fadeIn,
	fadeOut,
	reach,
	direction
)
	local position = if typeof(where) == "Vector3" then where else where.Position
	local cam = workspace.CurrentCamera
	if
		clock() - start >= duration
		or (cam and (position - cam.CFrame.Position).Magnitude > reach and not direction)
	then
		return
	end
	local point = Instance.new("Attachment")
	point.Name = "Solar_" .. key
	point.Parent = workspace.Terrain
	point.WorldPosition = position
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[17] = 1,
		[reach * 0.33] = 0.68,
		[reach * 0.74] = 0.24,
		[reach] = 0,
	})
	emitter.Parent = point
	local player = templates[key]:Clone()
	player.PlaybackSpeed = if key == "Hiken" then speed else speed * random:NextNumber(0.978, 1.022)
	player.Parent = point
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = player
	local voice = {
		id = id,
		kind = kind,
		point = point,
		player = player,
		start = start,
		gain = gain,
		offset = offset,
		duration = duration,
		attack = fadeIn,
		out = fadeOut,
		where = where,
		direction = direction,
	}
	voices[voice] = true
end
local tickAudio = RunService.Heartbeat:Connect(function()
	if not next(voices) then
		return
	end
	local now = clock()
	for voice in voices do
		local t = now - voice.start
		local player = voice.player
		if t >= voice.duration or not voice.point.Parent then
			stop(voice)
			continue
		end
		if t < 0 then
			continue
		end
		if typeof(voice.where) == "Instance" then
			if not voice.where.Parent then
				stop(voice)
				continue
			end
			voice.point.WorldPosition = voice.where.Position
		elseif voice.direction then
			voice.point.WorldPosition = voice.where
				+ voice.direction * math.min(Config.Range, t * Config.Speed)
		end
		if not player.IsReady then
			continue
		end
		local level = math.min(1, t / voice.attack, (voice.duration - t) / voice.out)
		player.Volume = voice.gain * math.max(0, level)
		if not voice.playing then
			local pos = voice.offset + t * player.PlaybackSpeed
			if pos >= player.TimeLength then
				stop(voice)
				continue
			end
			player.TimePosition = pos
			player:Play()
			voice.playing = true
		end
	end
end)

function Audio.Windup(id, character, start)
	local hand = character:FindFirstChild("RightHand")
		or character:FindFirstChild("Right Arm")
		or character:FindFirstChild("HumanoidRootPart")
	if not hand then
		return
	end
	local fire = start + Config.Windup
	local head = character:FindFirstChild("Head") or hand
	cue(id, "voice", "Hiken", head, fire - 1.023, 9.8, 1, 0.32, 1.25, 0.038, 0.17, 175)
	cue(id, "charge", "Acender", hand, start + 0.08, 0.79, 0.88, 0.055, 0.74, 0.024, 0.18, 135)
	cue(id, "charge", "Lenha", hand, start + 0.18, 0.57, 1.13, 1.5, 1.26, 0.33, 0.21, 100)
	cue(id, "charge", "Armar", hand, fire - 0.565, 0.30, 0.77, 0.138, 0.61, 0.036, 0.19, 132)
	cue(id, "swing", "Soco", hand, fire - 0.142, 0.59, 0.88, 0.024, 0.44, 0.009, 0.1, 150)
end

function Audio.Cast(id, origin, direction, start)
	release(id, "charge", 0.11)
	cue(id, "launch", "Pressao", origin, start, 0.32, 1.08, 0.031, 0.9, 0.012, 0.42, 218)
	cue(
		id,
		"flight",
		"Rajada",
		origin,
		start,
		0.84,
		0.83,
		0.247,
		Config.StreamDuration,
		0.017,
		0.46,
		272,
		direction
	)
end

function Audio.Impact(id, position)
	release(id, "flight", 0.12)
	release(id, "launch", 0.19)
	local now = clock()
	cue(id, "impact", "Explosao", position, now, 0.57, 0.78, 0.008, 1.32, 0.007, 0.35, 325)
	cue(id, "impact", "Rajada", position, now + 0.059, 0.41, 0.69, 0.25, 1.93, 0.055, 0.64, 280)
	cue(
		id,
		"embers",
		"Lenha",
		position,
		now + 0.29,
		0.94,
		0.91,
		random:NextNumber(1, 7),
		3.16,
		0.26,
		1.23,
		139
	)
end

function Audio.Hit(id, position)
	cue(id, "contact", "Acerto", position, clock(), 0.49, 0.92, 0.012, 0.56, 0.005, 0.15, 268)
end

function Audio.Cancel(id)
	release(id, nil, 0.12)
end

function Audio.Destroy()
	tickAudio:Disconnect()
	for voice in voices do
		stop(voice)
	end
	bank:Destroy()
end
return Audio

local ContentProvider = game:GetService("ContentProvider")
local library = script.Parent:FindFirstChild("SelecaoVFX")
local catalog = {
	Combustao = { "FogoNatural", "11489199156", "Grid8x8" },
	Conveccao = { "FogoNatural", "14202464705", "Grid8x8" },
	Turbulencia = { "FogoNatural", "11627077002", "Grid8x8" },
	Deflagracao = { "FogoNatural", "15194500627", "Grid8x8" },
	Rescaldo = { "FogoNatural", "11414939890", "Grid8x8" },
	MeiaLua = { "Carga", "18781804767", "None" },
	Fagulhas = { "Carga", "13795988483", "Grid4x4" },
	Brilho = { "Carga", "18221168996", "Grid4x4" },
	Fissura = { "Impacto", "18875567921", "None" },
	Vortice = { "Impacto", "15467188159", "Grid4x4" },
	Choque = { "Impacto", "9132707475", "None" },
	Centelha = { "Impacto", "10861714452", "None" },
	Facho = { "Impacto", "11349678373", "None" },
	Turbina = { "Impacto", "15257847818", "None" },
	FumacaDeChoque = { "Impacto", "18245525527", "Grid4x4" },
	Estilhas = { "Impacto", "13843291069", "None" },
	ChamaSolar = { "Voo", "11499447365", "Grid4x4" },
	LinguaSolar = { "Voo", "13734332372", "Grid4x4" },
	Calor = { "Chao", "251657030", "None" },
	Ignicao = { "Carga", "13818306392", "Grid4x4" },
	Arco = { "Carga", "6770889554", "None" },
	EnergyGather = { "Carga", "8130415181", "None" },
	FireOuter = { "Voo", "13136714025", "Grid4x4" },
	FireWisps = { "Voo", "13894904991", "Grid4x4" },
	Embers = { "Voo", "11489193012", "Grid8x8" },
	SpeedLines = { "Voo", "11026658044", "None" },
	Smoke = { "Voo", "11414936089", "Grid8x8" },
	GroundFire = { "Chao", "11489199156", "Grid8x8" },
	Labareda = { "Chao", "14202464705", "Grid8x8" },
	BaseQuente = { "Chao", "11490546802", "Grid8x8" },
	Dust = { "Chao", "1946917526", "None" },
	Sparks = { "Impacto", "13128514350", "None" },
	ImpactBurst = { "Impacto", "11489199156", "Grid8x8" },
	HitSpark = { "Impacto", "16467645316", "Grid4x4" },
	Onda = { "Impacto", "13172482223", "None" },
	Coroa = { "Impacto", "13398555541", "Grid4x4" },
	Estouro = { "Impacto", "7541669000", "None" },
}
local Particles = {}
local fire = "rbxasset://textures/particles/fire_main.dds"
local smoke = "rbxasset://textures/particles/smoke_main.dds"
local star = "rbxasset://textures/particles/sparkles_main.dds"
local range, rgb = NumberRange.new, Color3.fromRGB

local function seq(...)
	local values, points = { ... }, {}
	for i, v in values do
		points[i] = NumberSequenceKeypoint.new((i - 1) / (#values - 1), v)
	end
	return NumberSequence.new(points)
end

local function ramp(a, b, c, d)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, a),
		ColorSequenceKeypoint.new(0.28, b),
		ColorSequenceKeypoint.new(0.66, c),
		ColorSequenceKeypoint.new(1, d),
	})
end

local sun, lemon, amber = rgb(255, 255, 224), rgb(255, 231, 101), rgb(255, 151, 24)
local flame, red, ash = rgb(255, 70, 9), rgb(184, 22, 8), rgb(52, 27, 35)
local hot = ramp(sun, sun, lemon, amber)
local orange = ramp(lemon, amber, flame, red)
local edge = ramp(amber, flame, red, ash)
local cinder = ramp(sun, lemon, flame, red)

local styles = {
	FireCore = {
		smoke,
		hot,
		seq(0.72, 0.52, 0.64, 1),
		{ 0.46, 1, 0.12 },
		range(0.13, 0.26),
		range(2, 6),
		3,
		12,
		52,
		85,
		0.88,
		0,
		seq(0, 0.22, 0.44),
		false,
	},
	FireOuter = {
		fire,
		orange,
		seq(0.68, 0.16, 0.36, 0.67, 1),
		{ 0.43, 1, 0.18 },
		range(0.21, 0.39),
		range(5, 13),
		2.5,
		15,
		57,
		136,
		0.62,
		0.04,
		seq(0.12, 0.36, 0.14),
		false,
	},
	FireWisps = {
		fire,
		edge,
		seq(0.54, 0.24, 0.48, 1),
		{ 0.53, 1, 0.06 },
		range(0.22, 0.47),
		range(8, 22),
		2.1,
		21,
		37,
		44,
		0.43,
		0.09,
		seq(0.28, 0.74, 0.35),
		true,
	},
	Embers = {
		star,
		cinder,
		seq(0.21, 0, 0.09, 0.36, 1),
		{ 0.48, 1, 0.12 },
		range(0.44, 0.94),
		range(2, 12),
		1.4,
		12,
		80,
		98,
		0.83,
		0,
		seq(0.11, 0.34, 0),
		false,
	},
	Sparks = {
		star,
		cinder,
		seq(0, 0.04, 0.24, 1),
		{ 0.9, 1, 0.06 },
		range(0.19, 0.54),
		range(24, 67),
		2.6,
		-26,
		134,
		7,
		0.94,
		0,
		seq(1.48, 1.14, 0.14),
		true,
	},
	Smoke = {
		fire,
		ramp(rgb(158, 84, 49), rgb(118, 100, 114), rgb(87, 72, 84), rgb(118, 103, 114)),
		seq(1, 0.21, 0.43, 0.73, 1),
		{ 0.35, 1, 1.44 },
		range(0.74, 1.32),
		range(3, 12),
		1.8,
		12,
		72,
		100,
		0.015,
		0.42,
		seq(-0.08, 0.06, 0),
		false,
	},
	Dust = {
		smoke,
		ramp(rgb(246, 177, 117), rgb(153, 111, 92), rgb(113, 90, 86), rgb(80, 69, 71)),
		seq(0.8, 0.42, 0.72, 1),
		{ 0.24, 1, 1.65 },
		range(0.32, 0.76),
		range(13, 36),
		4,
		4,
		158,
		136,
		0.04,
		0.46,
		seq(-0.46, -0.23, -0.1),
		false,
	},
	Shockwave = {
		smoke,
		ramp(sun, lemon, rgb(255, 175, 134), rgb(180, 115, 103)),
		seq(0.36, 0.62, 0.84, 1),
		{ 0.62, 1, 1.8 },
		range(0.11, 0.24),
		range(19, 45),
		2,
		0,
		145,
		14,
		0.56,
		0.06,
		seq(-1.21, -1.46, -1.6),
		true,
	},
	SpeedLines = {
		star,
		hot,
		seq(0.36, 0.02, 0.24, 1),
		{ 0.6, 1, 0.13 },
		range(0.09, 0.22),
		range(45, 93),
		0.8,
		0,
		25,
		0,
		0.95,
		0,
		seq(1.8, 2.8, 1.96),
		true,
	},
	ImpactBurst = {
		fire,
		ramp(sun, lemon, flame, red),
		seq(0.21, 0.09, 0.31, 0.66, 1),
		{ 0.38, 1, 0.11 },
		range(0.24, 0.49),
		range(24, 59),
		2.9,
		20,
		149,
		27,
		0.69,
		0,
		seq(0.24, 0.71, 0.07),
		true,
	},
	EnergyGather = {
		star,
		hot,
		seq(1, 0.15, 0, 0.28, 1),
		{ 0.31, 1, 0.2 },
		range(0.24, 0.26),
		range(19.4, 20.6),
		0,
		0,
		1,
		0,
		0.99,
		0,
		seq(0.3, 1.17, 0.12),
		true,
	},
}
styles.Ignicao = {
	fire,
	hot,
	seq(0.4, 0.06, 0.22, 0.43, 1),
	{ 0.33, 1, 0.41 },
	range(0.29, 0.48),
	range(1.5, 4),
	3,
	11,
	47,
	67,
	0.36,
	0,
	seq(0.06, 0.17, 0.23),
	false,
}
styles.Arco = {
	star,
	cinder,
	seq(1, 0.15, 0.34, 1),
	{ 1, 0.76, 0.12 },
	range(0.26, 0.43),
	range(0),
	0,
	0,
	0,
	315,
	0.72,
	0,
	seq(0, 0, 0),
	false,
}
styles.HitSpark = {
	star,
	hot,
	seq(0, 0, 0.25, 1),
	{ 0.5, 1, 1.13 },
	range(0.14, 0.2),
	range(0),
	0,
	0,
	0,
	36,
	0.56,
	0,
	seq(0, 0, 0),
	false,
}
styles.Onda = {
	smoke,
	hot,
	seq(0.04, 0.32, 0.68, 1),
	{ 0.21, 1, 1.7 },
	range(0.18, 0.26),
	range(0.1),
	0,
	0,
	0,
	80,
	0.84,
	0,
	seq(0, 0, 0),
	false,
}
styles.Coroa = {
	fire,
	orange,
	seq(0.12, 0.1, 0.31, 1),
	{ 0.34, 1, 1.46 },
	range(0.37, 0.44),
	range(0.45),
	0,
	0,
	0,
	44,
	0.49,
	0,
	seq(0, 0, 0),
	false,
}
styles.Estouro = {
	star,
	hot,
	seq(0, 0.05, 0.48, 1),
	{ 0.31, 1, 1.67 },
	range(0.12, 0.19),
	range(0),
	0,
	0,
	0,
	31,
	0.68,
	0,
	seq(0, 0, 0),
	false,
}
local hearth = ramp(sun, rgb(255, 240, 182), rgb(255, 185, 118), rgb(177, 75, 45))
styles.GroundFire = {
	fire,
	hearth,
	seq(0.38, 0.08, 0.21, 0.58, 1),
	{ 0.77, 1, 0.68 },
	range(0.53, 0.85),
	range(0.28, 1),
	1.6,
	2.7,
	24,
	9,
	0.37,
	0,
	seq(-0.12, 0.04, 0.21),
	false,
}
styles.Labareda = {
	fire,
	hearth,
	seq(0.72, 0.13, 0.21, 0.51, 1),
	{ 0.72, 1, 0.48 },
	range(0.49, 0.82),
	range(0.6, 1.6),
	1.5,
	5,
	22,
	15,
	0.44,
	0,
	seq(-0.03, 0.17, 0.26),
	false,
}
styles.BaseQuente = {
	fire,
	ramp(rgb(255, 194, 58), rgb(255, 186, 63), rgb(255, 129, 35), red),
	seq(0.69, 0.23, 0.4, 1),
	{ 0.91, 1, 0.62 },
	range(0.41, 0.64),
	range(0.1, 0.54),
	2,
	1,
	18,
	5,
	0.62,
	0,
	seq(-0.29, -0.19, -0.1),
	false,
}
styles.Calor = {
	smoke,
	orange,
	seq(0.46, 0.12, 0.29, 1),
	{ 0.38, 1, 0.07 },
	range(0.23, 0.52),
	range(0.8, 2.4),
	2,
	1,
	156,
	15,
	0.93,
	0,
	seq(-0.72, -0.14, 0.1),
	false,
}

styles.ChamaSolar = {
	fire,
	ramp(sun, sun, rgb(255, 183, 86), flame),
	seq(0.22, 0.03, 0.11, 0.39, 1),
	{ 0.67, 1, 0.68 },
	range(0.27, 0.38),
	range(8, 18),
	1.9,
	13,
	56,
	118,
	0.34,
	0,
	seq(0.08, 0.18, 0.05),
	false,
}
styles.LinguaSolar = {
	fire,
	ramp(rgb(255, 211, 34), rgb(255, 104, 9), rgb(239, 46, 9), red),
	seq(0.21, 0.04, 0.13, 0.51, 1),
	{ 0.43, 1, 0.22 },
	range(0.23, 0.38),
	range(21, 37),
	2.3,
	15,
	19,
	52,
	0.17,
	0,
	seq(0.21, 0.44, 0.15),
	true,
}

styles.Fissura = {
	smoke,
	ramp(sun, amber, flame, ash),
	seq(0.04, 0, 0.19, 1),
	{ 0.65, 1, 1 },
	range(1.67),
	range(0.012),
	0,
	0,
	0,
	0,
	0.18,
	0,
	seq(0, 0),
	false,
}
styles.Vortice = {
	fire,
	orange,
	seq(0.19, 0.02, 0.16, 0.41, 1),
	{ 0.33, 1, 1.21 },
	range(0.31, 0.47),
	range(3, 9),
	1.6,
	10,
	79,
	185,
	0.24,
	0,
	seq(0.02, 0.13, 0),
	false,
}
styles.Choque = {
	star,
	cinder,
	seq(0, 0.09, 0.36, 1),
	{ 0.31, 1, 1.62 },
	range(0.16, 0.21),
	range(0.1),
	0,
	0,
	0,
	37,
	0.39,
	0,
	seq(0, 0),
	false,
}
styles.Centelha = {
	star,
	hot,
	seq(0.03, 0, 0.22, 1),
	{ 0.62, 1, 0.07 },
	range(0.105, 0.15),
	range(0),
	0,
	0,
	0,
	15,
	1,
	0,
	seq(0, 0),
	false,
}
styles.Facho = {
	star,
	cinder,
	seq(0.14, 0.04, 0.38, 1),
	{ 0.8, 1, 0.16 },
	range(0.15, 0.31),
	range(38, 95),
	2.3,
	-19,
	171,
	0,
	1,
	0,
	seq(-0.06, -0.27, 0),
	true,
}
styles.Turbina = {
	smoke,
	ramp(sun, lemon, amber, flame),
	seq(0.08, 0.17, 0.51, 1),
	{ 0.17, 1, 1.58 },
	range(0.28, 0.39),
	range(0.25),
	0,
	0,
	0,
	225,
	0.63,
	0,
	seq(0, 0),
	false,
}
styles.FumacaDeChoque = {
	smoke,
	ramp(rgb(244, 178, 116), rgb(150, 105, 90), rgb(111, 88, 88), rgb(97, 89, 101)),
	seq(1, 0.38, 0.53, 0.83, 1),
	{ 0.31, 1, 1.49 },
	range(0.43, 0.76),
	range(14, 26),
	3.6,
	13,
	25,
	74,
	0.04,
	0.23,
	seq(0, -0.23, 0),
	false,
}
styles.Estilhas = {
	star,
	cinder,
	seq(0.04, 0.14, 0.52, 1),
	{ 0.51, 1, 1.38 },
	range(0.13, 0.19),
	range(0.05),
	0,
	0,
	0,
	35,
	0.88,
	0,
	seq(0, 0),
	false,
}
styles.MeiaLua = {
	fire,
	cinder,
	seq(0.54, 0.08, 0.21, 0.56, 1),
	{ 0.61, 1, 1.22 },
	range(0.26, 0.36),
	range(0.12),
	0,
	0,
	0,
	0,
	0.64,
	0,
	seq(0, 0),
	false,
}
styles.Fagulhas = {
	star,
	cinder,
	seq(0.53, 0.16, 0.35, 0.54, 1),
	{ 0.64, 1, 1.39 },
	range(0.35, 0.54),
	range(1, 4),
	1.2,
	5,
	87,
	126,
	0.87,
	0,
	seq(0, 0.14, 0),
	false,
}
styles.Brilho = {
	star,
	hot,
	seq(0.35, 0.12, 0.23, 0.64, 1),
	{ 0.34, 1, 0.68 },
	range(0.23),
	range(0),
	0,
	0,
	0,
	0,
	1,
	0,
	seq(-0.11, -0.38, -0.21),
	false,
}

local natural = ramp(sun, rgb(255, 250, 224), rgb(255, 211, 168), rgb(231, 123, 73))
styles.Combustao = {
	fire,
	natural,
	seq(0.28, 0.04, 0.16, 0.59, 1),
	{ 0.72, 1, 1.16 },
	range(0.39, 0.64),
	range(3, 8),
	0.9,
	9,
	24,
	65,
	0.065,
	0,
	seq(-0.04, 0.09, 0.22),
	false,
}
styles.Conveccao = {
	fire,
	natural,
	seq(0.56, 0.1, 0.19, 0.42, 1),
	{ 0.59, 1, 0.61 },
	range(0.35, 0.69),
	range(2, 6),
	1,
	9,
	22,
	30,
	0.12,
	0,
	seq(0.03, 0.18, 0.11),
	false,
}
styles.Deflagracao = {
	fire,
	ColorSequence.new(Color3.new(1, 1, 1), rgb(211, 189, 174)),
	seq(0.17, 0.12, 0.46, 0.79, 1),
	{ 0.87, 1, 1.52 },
	range(0.59, 0.88),
	range(2, 10),
	1.7,
	11,
	35,
	38,
	0.035,
	0,
	seq(-0.08, 0.13, 0.08),
	false,
}
styles.Turbulencia = {
	smoke,
	ramp(sun, lemon, amber, red),
	seq(0.38, 0.15, 0.36, 0.79, 1),
	{ 0.57, 1, 0.85 },
	range(0.22, 0.38),
	range(2, 7),
	1.1,
	5,
	35,
	90,
	0.18,
	0,
	seq(0, 0.1, 0.2),
	false,
}
styles.Rescaldo = {
	smoke,
	ramp(rgb(255, 173, 88), rgb(114, 74, 54), rgb(66, 58, 56), rgb(131, 126, 127)),
	seq(1, 0.43, 0.25, 0.61, 1),
	{ 0.71, 1.05, 1.61 },
	range(0.54, 1.07),
	range(2, 6),
	1.2,
	16,
	41,
	52,
	0,
	0.24,
	seq(0.02, 0.16, 0.09),
	false,
}
local templates = {}
for name, s in styles do
	local p = Instance.new("ParticleEmitter")
	p.Name, p.Enabled, p.Rate = name, false, 0
	p.Texture, p.Color, p.Transparency = s[1], s[2], s[3]
	p.Lifetime, p.Speed, p.Drag, p.Acceleration = s[5], s[6], s[7], Vector3.yAxis * s[8]
	p.SpreadAngle = Vector2.new(s[9], s[9])
	p.Rotation = if s[14] then range(-3, 3) else range(-180, 180)
	p.RotSpeed = range(-s[10], s[10])
	p.LightEmission, p.LightInfluence, p.Squash = s[11], s[12], s[13]
	p.EmissionDirection = Enum.NormalId.Front
	if s[14] then
		p.Orientation = Enum.ParticleOrientation.VelocityParallel
	end
	templates[name] = p
end

local selected = {}

local priority = {
	Combustao = true,
	Conveccao = true,
	Rescaldo = true,
	Turbulencia = true,
	Deflagracao = true,
	BaseQuente = true,
	Embers = true,
}
local warmFallback = ColorSequence.new(lemon, flame)
local waiting = {}
for name in priority do
	waiting[name] = setmetatable({}, { __mode = "k" })
end

local function finishLoading(name, preset)
	local list = waiting[name]
	if not list then
		return
	end
	waiting[name] = nil
	if not preset then
		return
	end
	for emitter in list do
		if not emitter.Parent then
			continue
		end
		emitter:Clear()
		emitter.Texture = preset.Texture
		if emitter.Color == warmFallback then
			emitter.Color = preset.Color
		end
		emitter.FlipbookLayout = preset.FlipbookLayout
		emitter.FlipbookMode = preset.FlipbookMode
		emitter.FlipbookFramerate = preset.FlipbookFramerate
		emitter.FlipbookStartRandom = preset.FlipbookStartRandom
		if emitter.Brightness == templates[name].Brightness then
			emitter.Brightness = preset.Brightness
		end
		if emitter.Rotation == templates[name].Rotation then
			emitter.Rotation = preset.Rotation
		end
		if emitter.Enabled and emitter.Rate > 0 then
			emitter:Emit(1)
		end
	end
end

local function prepare(name, entry)
	local group = library and library:FindFirstChild(entry[1])
	local source = group and group:FindFirstChild(name)
	local uri = if source then source.Texture else "rbxassetid://" .. entry[2]
	local image = Instance.new("ImageLabel")
	image.Image = uri
	local valid = false
	local ok = pcall(function()
		ContentProvider:PreloadAsync({ image }, function(_, status)
			valid = status == Enum.AssetFetchStatus.Success
		end)
	end)
	image:Destroy()
	if not ok or not valid then
		finishLoading(name, nil)
		return
	end
	local p = templates[name]:Clone()
	p.Texture = uri
	p:SetAttribute("Origem", if source then source:GetAttribute("Origem") else entry[1])
	local layout = if source then source.FlipbookLayout else Enum.ParticleFlipbookLayout[entry[3]]
	if layout ~= Enum.ParticleFlipbookLayout.None then
		p.FlipbookLayout = layout
		local loop = name == "Embers" or name == "Smoke"
		p.FlipbookMode = if source
			then source.FlipbookMode
			elseif loop then Enum.ParticleFlipbookMode.Loop
			else Enum.ParticleFlipbookMode.OneShot
		if loop then
			p.FlipbookFramerate = NumberRange.new(26, 35)
		end
		p.FlipbookStartRandom = loop
	end
	if name == "Combustao" then
		p.Brightness = 1.26
		p.Rotation = range(-48, 48)
	elseif name == "Conveccao" then
		p.Brightness = 2.28
		p.Rotation = range(-17, 17)
		p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		p.FlipbookFramerate = range(24, 30)
		p.FlipbookStartRandom = true
	elseif name == "Turbulencia" then
		p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		p.FlipbookFramerate = range(22, 30)
		p.FlipbookStartRandom = true
		p.Brightness = 1.8
	elseif name == "Deflagracao" then
		p.Brightness = 1.25
		p.Rotation = range(-29, 29)
	elseif name == "MeiaLua" then
		p.RotSpeed = range(280, 360)
		p.Brightness = 1.38
	elseif name == "Fagulhas" then
		p.Brightness = 2.12
	elseif name == "Brilho" then
		p.Rotation = range(-9, 9)
		p.Brightness = 1.63
	elseif name == "Fissura" or name == "Turbina" then
		p.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif name == "Facho" then
		p.Rotation = range(-93, -87)
		p.Brightness = 2.15
	elseif name == "Centelha" then
		p.Brightness = 2.2
		p.Rotation = range(-21, 21)
	elseif name == "Vortice" then
		p.Brightness = 1.53
	elseif name == "GroundFire" or name == "Labareda" or name == "BaseQuente" then
		p.Rotation = range(-9, 9)
		p.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		p.Brightness = if name == "Labareda" then 2.25 else 1.19
	elseif name == "Estouro" then
		p.LightEmission = 1
	elseif name == "LinguaSolar" then
		p.Rotation = range(-113, -67)
		p.Brightness = 1.65
	elseif name == "ChamaSolar" then
		p.LightEmission = 1
		p.Brightness = 0.34
		p.Color = ColorSequence.new(rgb(255, 182, 48), rgb(243, 61, 6))
	elseif name == "FireWisps" then
		p.Rotation = NumberRange.new(-107, -73)
		p.RotSpeed = NumberRange.new(-38, 38)
		p.Orientation = Enum.ParticleOrientation.VelocityParallel
		p.LightEmission = 0.38
	elseif name == "Sparks" or name == "SpeedLines" then
		p.Rotation = NumberRange.new(-2, 2)
		p.Squash = if name == "SpeedLines" then seq(0.7, 1.21, 0.7) else seq(0.7, 1, 0.08)
	elseif name == "Coroa" or name == "Onda" then
		p.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	elseif name == "Embers" then
		p.Rotation = range(-35, 35)
		p.Brightness = 1.75
		p.LightEmission = 0.68
	elseif name == "ImpactBurst" then
		p.Orientation = Enum.ParticleOrientation.FacingCamera
		p.Color = ramp(sun, sun, lemon, flame)
		p.LightEmission = 0.33
	elseif name == "FireOuter" then
		p.LightEmission = 0.29
		p.Rotation = range(-55, 55)
	elseif name == "Smoke" then
		p.Color = ramp(rgb(218, 120, 69), rgb(127, 102, 110), rgb(91, 77, 95), rgb(131, 115, 128))
	end
	selected[name] = p
	finishLoading(name, p)
end
for _, name in { "Combustao", "Conveccao", "Rescaldo", "Turbulencia", "Embers", "BaseQuente", "Deflagracao" } do
	task.spawn(prepare, name, catalog[name])
end
for name, entry in catalog do
	if not priority[name] then
		task.defer(prepare, name, entry)
	end
end

function Particles.ready(name)
	return selected[name] ~= nil
end

function Particles.texture(name)
	local p = selected[name]
	return if p then p.Texture else nil
end

function Particles.resize(p, size)
	local profile = styles[p.Name][4]
	p.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, profile[1] * size),
		NumberSequenceKeypoint.new(0.34, profile[2] * size, size * 0.15),
		NumberSequenceKeypoint.new(1, profile[3] * size),
	})
end

function Particles.make(parent, name, size, rate)
	local p = (selected[name] or templates[name]):Clone()
	if priority[name] and not selected[name] then
		p.Texture = smoke
		if name ~= "Rescaldo" then
			p.Color = warmFallback
		end
		if waiting[name] then
			waiting[name][p] = true
		end
	end
	Particles.resize(p, size)
	p.Rate = rate or 0
	p.Enabled = p.Rate > 0
	p.Parent = parent
	return p
end

function Particles.burst(parent, name, size, count, q)
	local p = Particles.make(parent, name, size)
	p:Emit(math.max(1, math.floor(count * q + 0.5)))
	return p
end

return Particles

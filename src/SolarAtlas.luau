local assets = game:GetService("AssetService")
local Fx = require(script.Parent.EffectsKit)
local Atlas = {}

local function canvas(size, paint)
	local dim = Vector2.new(size, size)
	local img = assets:CreateEditableImage({ Size = dim })
	if not img then
		return nil
	end
	local bytes = buffer.create(size * size * 4)
	for j = 0, size - 1 do
		for i = 0, size - 1 do
			local r, g, b, a = paint(i, j)
			local k = (j * size + i) * 4
			buffer.writeu8(bytes, k, r)
			buffer.writeu8(bytes, k + 1, g)
			buffer.writeu8(bytes, k + 2, b)
			buffer.writeu8(bytes, k + 3, math.clamp(a, 0, 255))
		end
		if (j + 1) * size % 4096 == 0 then
			task.wait()
		end
	end
	img:WritePixelsBuffer(Vector2.zero, dim, bytes)
	return img
end

local function flame(i, j)
	local cell = math.floor(i / 64) + math.floor(j / 64) * 4
	local x, y = (i % 64 - 31.5) / 29, (61 - j % 64) / 59
	if math.abs(x) > 0.98 or y < 0 or y > 1 then
		return 0, 0, 0, 0
	end
	local phase = math.pi * cell / 8
	local s, c = math.sin(phase), math.cos(phase)
	x += (0.04 + 0.19 * y) * math.sin(phase - 8 * y) + 0.07 * math.cos(phase * 2 - 14 * y)
	local n = math.noise(x * 3.4, 2 * y + 0.63 * s, c * 0.68) + 0.5 * math.noise(7 * x + 4, 3 * y + c, s)
	local taper = 0.84 * (1 - y) ^ 0.7
	local base = math.sqrt(math.max(0, 1 - ((y - 0.32) / 0.31) ^ 2))
	local d = math.min(taper, if y < 0.32 then base * 0.68 else 1) - math.abs(x)
	d += (0.27 + 0.37 * y) * n + math.sin(12 * x + 3 * y + phase) * 0.095
	local edge = math.min(y, 1 - y, 0.98 - math.abs((i % 64 - 31.5) / 29))
	local alpha = math.clamp(edge * 14, 0, 1) * math.clamp(0.52 + d * 13, 0, 1) * 246
	if d < 0.095 then
		return 255, 111, 40, alpha
	end
	if d < 0.27 + y * 0.19 then
		return 255, 193, 66, alpha
	end
	return 255, 255, 207, alpha
end

local function cloud(i, j)
	local x, y = (i - 63.5) / 62, (j - 63.5) / 62
	local radius = math.sqrt(x * x + y * y)
	local fold = math.noise(3 * x, 3 * y, 0.74)
	local eddy = math.noise(x * 6 + fold, 6 * y - fold, 4.15)
	local value = 0.72 - radius + 0.38 * fold + 0.18 * eddy + 0.052 * math.noise(17 * x, 17 * y, 1.31)
	local rim = math.clamp(0.5 + value * 10, 0, 1) * math.clamp((1 - radius) * 8, 0, 1)
	local tone = if value < 0.09 then 208 elseif value < 0.24 then 165 else 117
	return tone, tone, tone, 215 * rim * (0.87 + 0.11 * eddy)
end

local function start()
	task.spawn(function()
		local ok, img = pcall(canvas, 256, flame)
		if ok and img then
			Atlas.flame = Content.fromObject(img)
		end
		local made, smoke = pcall(canvas, 128, cloud)
		if made and smoke then
			Atlas.smoke = Content.fromObject(smoke)
		end
	end)
end

start()

function Atlas.sprite(host, width, height, life, rotation, alpha, smoke, delay)
	local content = if smoke then Atlas.smoke else Atlas.flame
	if not content then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = if smoke then "Cinza" else "Fagulha"
	g.Size = UDim2.fromScale(width, height)
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.MaxDistance = 150
	g.Parent = host
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency, im.ImageTransparency = 1, 1
	im.AnchorPoint, im.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	im.ImageContent = content
	im.ImageColor3 = if smoke then Color3.fromRGB(88, 66, 80) else Color3.fromRGB(255, 227, 171)
	if not smoke then
		im.ImageRectSize = Vector2.new(64, 64)
	end
	im.Parent = g
	local initial = math.random(0, 15)
	local last = -1
	Fx.animate(g, life, function(t, age)
		if g:GetAttribute("Fade") then
			return false
		end
		local step = math.floor(age * 30)
		if step == last then
			return
		end
		last = step
		local frame = (initial + step) % 16
		if not smoke then
			im.ImageRectOffset = Vector2.new(frame % 4 * 64, math.floor(frame / 4) * 64)
		end
		local size = if smoke then 0.42 + 0.78 * t else 0.88 + 0.12 * math.sin(frame * 0.79)
		im.Size = UDim2.fromScale(size, size)
		local tilt = rotation
		if not tilt then
			local cam = workspace.CurrentCamera
			local vec = cam and cam.CFrame:VectorToObjectSpace(-host.Parent.CFrame.LookVector)
				or Vector3.yAxis
			tilt = math.deg(math.atan2(vec.X, vec.Y))
		end
		im.Rotation = tilt + (if smoke then 57 * t else 9 * math.sin(frame * 0.39))
		im.ImageTransparency = 1 - alpha * math.min(1, t * 6, (1 - t) * 3.3)
		return true
	end, function()
		if g.Parent and not g:GetAttribute("Fade") then
			g:Destroy()
		end
	end, delay)
end

return Atlas

local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local textures = {
	11489199156,
	14202464705,
	11414939890,
	11627077002,
	15194500627,
	11489193012,
	11490546802,
	306272582,
	258126401,
}
local emitters = {}
local images = {}
for i, id in textures do
	local image = Instance.new("ImageLabel")
	image.Image = "rbxassetid://" .. id
	table.insert(images, image)
	if i <= 7 then
		local p = Instance.new("ParticleEmitter")
		p.Texture = image.Image
		p.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid8x8
		p.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		p.FlipbookFramerate = NumberRange.new(26)
		p.Speed = NumberRange.new(0)
		p.Size = NumberSequence.new(0.03)
		p.Transparency = NumberSequence.new(0.999)
		p.Lifetime = NumberRange.new(0.5)
		p.Rate = 3
		table.insert(emitters, p)
	end
end
task.spawn(function()
	pcall(function()
		ContentProvider:PreloadAsync(images)
	end)
	for _, image in images do
		image:Destroy()
	end
end)

local holder = Instance.new("Part")
holder.Name = "PreparoTermico"
holder.Anchored = true
holder.Transparency = 1
holder.CastShadow = false
holder.CanCollide, holder.CanTouch, holder.CanQuery = false, false, false
holder.Size = Vector3.new(0.05, 0.05, 0.05)
for _, p in emitters do
	p.Parent = holder
end
while not workspace.CurrentCamera do
	RunService.RenderStepped:Wait()
end
holder.CFrame = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -10)
holder.Parent = workspace.CurrentCamera
Debris:AddItem(holder, 10)
local start = os.clock()
local loaded
repeat
	RunService.RenderStepped:Wait()
	if not holder.Parent then
		return
	end
	local camera = workspace.CurrentCamera
	if camera then
		holder.CFrame = camera.CFrame * CFrame.new(0, 0, -10)
	end
	if game:IsLoaded() and not loaded then
		loaded = os.clock()
	end
until (loaded and os.clock() - loaded > 3.5) or os.clock() - start > 9
holder:Destroy()

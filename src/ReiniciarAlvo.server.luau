local npc = script.Parent
local humanoid = npc:WaitForChild("Humanoid")
local root = npc:WaitForChild("HumanoidRootPart")
local home = npc:GetPivot()
local backup = npc:Clone()
local hud = npc.Head.VidaAlvo

local function updateHealth(health)
	local ratio = math.clamp(health / humanoid.MaxHealth, 0, 1)
	hud.Pontos.Text = string.format("Treino  •  %d / %d", math.ceil(health), humanoid.MaxHealth)
	hud.Fundo.Barra.Size = UDim2.fromScale(ratio, 1)
	hud.Fundo.Barra.BackgroundColor3 = Color3.fromRGB(255, 75, 49):Lerp(Color3.fromRGB(91, 232, 147), ratio)
end
updateHealth(humanoid.Health)
local previous = humanoid.Health
local revision = 0

local function reset()
	if not npc:IsDescendantOf(workspace) then
		return
	end
	if humanoid.Health <= 0 or not root.Parent then
		backup:PivotTo(home)
		backup.Parent = npc.Parent
		npc:Destroy()
		return
	end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	npc:PivotTo(home)
	humanoid.Health = humanoid.MaxHealth
end

humanoid.HealthChanged:Connect(function(health)
	updateHealth(health)
	local damaged = health < previous
	previous = health
	if not damaged then
		return
	end
	revision += 1
	local current = revision
	task.delay(1.8, function()
		if current == revision then
			reset()
		end
	end)
end)

-- 투기장 관리. 대전마다 고른 맵을 복사해 놓고, 여러 대전이 동시에 열리면 옆자리에 하나씩 더 만듭니다
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Arenas = {}
local MAX = 16
local SPACING = 552 -- 지형 칸(4)으로 나누어떨어져야 합니다

local templates = ServerStorage:WaitForChild("Maps")
local folder = Workspace:WaitForChild("Arenas")
local pool = {}
Workspace.Terrain.WaterColor = Color3.fromRGB(40, 150, 175)
Workspace.Terrain.WaterTransparency = 0.55
Workspace.Terrain.WaterWaveSize = 0.1

-- 시소: 받침대에 축을 달아 밟는 쪽으로 기울게 합니다
local function hingeSeesaws(model: Model)
	local bases = {}
	for _, item in model:GetChildren() do
		if item.Name == "SeesawBase" then
			table.insert(bases, item)
		end
	end
	for _, plank in model:GetChildren() do
		if plank.Name == "SeesawPlank" and plank:IsA("BasePart") then
			for _, base in bases do
				local offset = plank.Position - base.Position
				if Vector2.new(offset.X, offset.Z).Magnitude < 1 then
					local a, b = Instance.new("Attachment"), Instance.new("Attachment")
					a.Parent, b.Parent = base, plank
					a.WorldCFrame, b.WorldCFrame = plank.CFrame, plank.CFrame
					local hinge = Instance.new("HingeConstraint")
					hinge.Attachment0, hinge.Attachment1 = a, b
					hinge.LimitsEnabled = true
					hinge.LowerAngle, hinge.UpperAngle = -13, 13
					hinge.Parent = plank
					plank.Anchored = false
				end
			end
		end
	end
end

-- 산, 강, 수영장을 진짜 지형과 물로 만듭니다. 높이표는 tools/themes.py가 만듭니다
local CELL, LOW, LAYERS = 4, -24, 30
local AIR = Enum.Material.Air

-- 지형 칸을 일부만 채웠을 때 표면이 실제로 어디에 생기는지 멀리 떨어진 곳에 만들어 직접 잽니다
-- 결과: { 채운 양, 칸 바닥에서 표면까지 높이 } 목록. 땅과 물을 따로 잽니다
local LEVELS, WIDE = 32, 5
local measured = {}
local function measure(liquid: boolean)
	if measured[liquid] then
		return measured[liquid]
	end
	local terrain = Workspace.Terrain
	local corner = Vector3.new(4000, 400, 4000)
	local nx = LEVELS * WIDE
	local solids, fills, liquids = table.create(nx), table.create(nx), table.create(nx)
	for x = 1, nx do
		local level = math.ceil(x / WIDE) / LEVELS
		solids[x], fills[x], liquids[x] = {}, {}, {}
		for y = 1, 4 do
			local fill = if y < 3 then 1 elseif y == 3 then level else 0
			solids[x][y] = table.create(WIDE, if fill > 0 and not liquid then Enum.Material.Grass else AIR)
			fills[x][y] = table.create(WIDE, if liquid then 0 else fill)
			liquids[x][y] = table.create(WIDE, if liquid then fill else 0)
		end
	end
	local size = Vector3.new(nx, 4, WIDE) * CELL
	terrain:WriteVoxelChannels(Region3.new(corner, corner + size), CELL, { SolidMaterial = solids, SolidOccupancy = fills, LiquidOccupancy = liquids })
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { terrain }
	params.IgnoreWater = not liquid
	local result = {}
	for i = 1, LEVELS do
		local from = corner + Vector3.new((i - 0.5) * WIDE * CELL, 30, WIDE * CELL / 2)
		local hit = Workspace:Raycast(from, Vector3.new(0, -30, 0), params)
		if hit then
			table.insert(result, { i / LEVELS, hit.Position.Y - corner.Y - 2 * CELL })
		end
	end
	terrain:FillBlock(CFrame.new(corner + size / 2), size + Vector3.new(8, 8, 8), AIR)
	if #result < LEVELS then
		warn("지형 높이를 재지 못해 계산값을 씁니다:", #result)
		result = {}
		for i = 1, LEVELS do
			result[i] = { i / LEVELS, i / LEVELS * CELL }
		end
	end
	measured[liquid] = result
	return result
end

-- 표면이 원하는 높이에 가장 가깝게 생기도록 채울 양. LOW부터 센 칸 수로 돌려줍니다 (6.5 = 여섯 칸 가득, 일곱째 칸 절반)
local function fillFor(height: number, levels): number
	local best, bestError = 0, math.huge
	for _, level in levels do
		local full = math.round((height - LOW - level[2]) / CELL)
		local miss = math.abs(LOW + full * CELL + level[2] - height)
		if miss < bestError - 0.001 then
			best, bestError = full + level[1], miss
		end
	end
	return best
end

local function buildGround(name: string, center: Vector3)
	local terrain = Workspace.Terrain
	terrain:FillBlock(CFrame.new(center + Vector3.new(0, 40, 0)), Vector3.new(400, 160, 400), AIR)
	local module = script.Parent.ground:FindFirstChild(name)
	if not module then
		return
	end
	local ground = require(module) :: any
	for _, pool in ground.pools or {} do
		local x0, x1, y0, y1, z0, z1 = table.unpack(pool)
		terrain:FillBlock(CFrame.new(center + Vector3.new(x0 + x1, y0 + y1, z0 + z1) / 2), Vector3.new(x1 - x0, y1 - y0, z1 - z0), Enum.Material.Water)
	end
	if not ground.heights then
		return
	end
	local materials = {}
	for i, material in ground.materials do
		materials[i] = (Enum.Material :: any)[material]
	end
	local nx, nz = ground.nx, ground.nz
	local land, columns = measure(false), table.create(#ground.heights)
	for i, height in ground.heights do
		columns[i] = fillFor(height, land)
	end
	local waterTop = if ground.water then fillFor(ground.water, measure(true)) else 0
	local solids, fills, liquids = table.create(nx), table.create(nx), table.create(nx)
	for x = 1, nx do
		local solidX, fillX, liquidX = table.create(LAYERS), table.create(LAYERS), table.create(LAYERS)
		for y = 1, LAYERS do
			local wet = math.clamp(waterTop - (y - 1), 0, 1)
			local solidY, fillY, liquidY = table.create(nz, AIR), table.create(nz, 0), table.create(nz, 0)
			for z = 1, nz do
				local index = (x - 1) * nz + z
				local fill = math.clamp(columns[index] - (y - 1), 0, 1)
				if fill > 0.01 then
					solidY[z], fillY[z] = materials[ground.mats[index]], fill
				end
				if fill < 1 then
					liquidY[z] = wet -- 꽉 찬 땅에는 물이 들어갈 수 없습니다
				end
			end
			solidX[y], fillX[y], liquidX[y] = solidY, fillY, liquidY
		end
		solids[x], fills[x], liquids[x] = solidX, fillX, liquidX
	end
	local corner = center + Vector3.new(-nx * CELL / 2, LOW, -nz * CELL / 2)
	terrain:WriteVoxelChannels(Region3.new(corner, corner + Vector3.new(nx, LAYERS, nz) * CELL), CELL, {
		SolidMaterial = solids, SolidOccupancy = fills, LiquidOccupancy = liquids,
	})
end

function Arenas.setMap(arena, map: string?)
	local name = if map and templates:FindFirstChild(map) then map else "Castle"
	if arena.map ~= name then
		if arena.model then
			arena.model:Destroy()
		end
		local model = templates[name]:Clone()
		model:TranslateBy(arena.center)
		buildGround(name, arena.center)
		model.Parent = folder
		hingeSeesaws(model)
		arena.model, arena.map = model, name
	end
	return arena
end

-- map이 없으면 빈자리를 지금 맵 그대로 줍니다 (투표로 정한 뒤 setMap)
function Arenas.acquire(map: string?)
	-- 같은 맵이 비어 있으면 그대로 쓰고, 없으면 빈자리의 맵을 바꿉니다
	local arena = nil
	for _, other in pool do
		if not other.busy and (not arena or other.map == map) then
			arena = other
		end
	end
	if not arena then
		if #pool >= MAX then
			return nil
		end
		arena = { center = Vector3.new(SPACING * #pool, 0, 0) }
		table.insert(pool, arena)
	end
	Arenas.setMap(arena, map or arena.map)
	arena.busy = true
	return arena
end

function Arenas.release(arena)
	arena.busy = false
end

return Arenas

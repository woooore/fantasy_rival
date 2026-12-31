-- 모험 길 안내: 다음에 갈 곳까지 바닥에 흐르는 화살표를 깝니다. 집과 벽은 돌아서 갑니다
local PathfindingService = game:GetService("PathfindingService")
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local QuestPath = {}
local COUNT, GAP, START, FLOW = 14, 4.5, 4, 5 -- 화살표 수, 간격, 발밑에서 떨어진 거리, 흐르는 속도

local folder = Instance.new("Folder")
folder.Name = "QuestPath"
folder.Parent = Workspace

local arrows = {}
for i = 1, COUNT do
	local arms = {}
	for _, side in { 1, -1 } do
		local arm = Instance.new("Part")
		arm.Name = "Arrow"
		arm.Size = Vector3.new(0.65, 0.12, 2.4)
		arm.Color = Ui.GOLD
		arm.Material = Enum.Material.Neon
		arm.Anchored = true
		arm.CanCollide, arm.CanQuery, arm.CanTouch, arm.CastShadow = false, false, false, false
		arms[side] = arm
	end
	arrows[i] = arms
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { Workspace:WaitForChild("Arenas"), Workspace.Terrain }
local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { Workspace.Terrain }

local points: { Vector3 }? = nil -- 지금 따라가는 길
local straight = false -- 걸어갈 길을 못 찾아 똑바로 가리키는 중
local pathTarget: Vector3? = nil
local madeAt, busy = 0, false

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function findPath(from: Vector3, target: Vector3)
	busy = true
	task.spawn(function()
		local path = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6, Costs = { Water = 4 } })
		local ok = pcall(function()
			path:ComputeAsync(from, target)
		end)
		local found = {}
		if ok and path.Status == Enum.PathStatus.Success then
			for _, waypoint in path:GetWaypoints() do
				table.insert(found, waypoint.Position)
			end
		end
		straight = #found < 2
		points = if straight then { from, target } else found
		pathTarget, madeAt, busy = target, os.clock(), false
	end)
end

-- 길에서 나와 가장 가까운 곳: 길 처음부터의 거리와, 길에서 벗어난 정도
local function nearest(list: { Vector3 }, position: Vector3): (number, number)
	local along, bestAlong, bestOff = 0, 0, math.huge
	for i = 2, #list do
		local a, line = flat(list[i - 1]), flat(list[i] - list[i - 1])
		local length = line.Magnitude
		if length > 0.01 then
			local t = math.clamp((flat(position) - a):Dot(line) / (length * length), 0, 1)
			local off = (a + line * t - flat(position)).Magnitude
			if off < bestOff then
				bestAlong, bestOff = along + length * t, off
			end
			along += length
		end
	end
	return bestAlong, bestOff
end

-- 길 처음부터 distance만큼 간 곳과 그곳에서의 방향. 길이 끝났으면 nil
local function pointAt(list: { Vector3 }, distance: number): (Vector3?, Vector3?)
	for i = 2, #list do
		local line = list[i] - list[i - 1]
		local length = flat(line).Magnitude
		if length > 0.01 then
			if distance <= length then
				return list[i - 1] + line * (distance / length), flat(line).Unit
			end
			distance -= length
		end
	end
	return nil, nil
end

local function hide(from: number)
	for i = from, COUNT do
		for _, arm in arrows[i] do
			arm.Parent = nil
		end
	end
end

function QuestPath.update(target: Vector3?, root: BasePart?)
	if not target or not root or flat(target - root.Position).Magnitude < 10 then
		hide(1)
		points, pathTarget = nil, nil
		return
	end
	local position = root.Position
	local along, off = 0, 0
	if points then
		along, off = nearest(points, position)
	end
	local moved = pathTarget == nil or (pathTarget - target).Magnitude > 3
	if not busy and (moved or off > 7 or (straight and os.clock() - madeAt > 3)) and os.clock() - madeAt > 0.5 then
		findPath(position, target)
	end
	local list = points
	if not list or moved then
		hide(1)
		return
	end
	local flow = os.clock() * FLOW % GAP
	local distance = math.ceil((along + START - flow) / GAP) * GAP + flow
	local shown = 0
	for _ = 1, COUNT do
		local at, dir = pointAt(list, distance)
		if not at or not dir then
			break
		end
		-- 바닥에 붙입니다. 똑바로 가리킬 때는 높이를 모르므로 위에서 땅만 찾습니다
		local up = if straight then 60 else 4
		local hit = Workspace:Raycast(at + Vector3.new(0, up, 0), Vector3.new(0, -up - 60, 0), if straight then terrainParams else groundParams)
		if hit then
			shown += 1
			local facing = CFrame.lookAt(hit.Position, hit.Position + dir)
			local normal = hit.Normal
			local ahead = dir - normal * dir:Dot(normal)
			if normal.Y > 0.3 and ahead.Magnitude > 0.1 then
				facing = CFrame.lookAt(hit.Position, hit.Position + ahead, normal)
			end
			facing *= CFrame.new(0, 0.25, 0)
			-- 발밑과 끝에서 부드럽게 나타나고 사라집니다
			local far = distance - along
			local fade = math.max(1 - (far - START) / 3, (far - (COUNT - 3) * GAP) / (3 * GAP), 0)
			for side, arm in arrows[shown] do
				arm.CFrame = facing * CFrame.new(side * 0.75, 0, 0) * CFrame.Angles(0, side * math.rad(45), 0)
				arm.Transparency = math.clamp(0.15 + fade * 0.85, 0.15, 1)
				arm.Parent = folder
			end
		end
		distance += GAP
	end
	hide(shown + 1)
end

return QuestPath

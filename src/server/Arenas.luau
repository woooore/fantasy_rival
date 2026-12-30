-- 투기장 관리. 대전마다 고른 맵을 복사해 놓고, 여러 대전이 동시에 열리면 옆자리에 하나씩 더 만듭니다
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Arenas = {}
local MAX = 8
local SPACING = 500

local templates = ServerStorage:WaitForChild("Maps")
local folder = Workspace:WaitForChild("Arenas")
local pool = {}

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

function Arenas.acquire(map: string?)
	local name = if map and templates:FindFirstChild(map) then map else "Castle"
	-- 같은 맵이 비어 있으면 그대로 쓰고, 없으면 빈자리의 맵을 바꿉니다
	local arena = nil
	for _, other in pool do
		if not other.busy and (not arena or other.map == name) then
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
	if arena.map ~= name then
		if arena.model then
			arena.model:Destroy()
		end
		local model = templates[name]:Clone()
		model:TranslateBy(arena.center)
		model.Parent = folder
		hingeSeesaws(model)
		arena.model, arena.map = model, name
	end
	arena.busy = true
	return arena
end

function Arenas.release(arena)
	arena.busy = false
end

return Arenas

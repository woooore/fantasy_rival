-- 투기장 사본 관리. 여러 대전이 동시에 열리면 옆에 하나씩 더 만듭니다
local Workspace = game:GetService("Workspace")

local Arenas = {}
local MAX = 8
local SPACING = 500

local folder = Workspace:WaitForChild("Arenas")
local template = folder:WaitForChild("Arena")
local pool = { { model = template, center = Vector3.zero, busy = false } }

function Arenas.acquire()
	for _, arena in pool do
		if not arena.busy then
			arena.busy = true
			return arena
		end
	end
	if #pool >= MAX then
		return nil
	end
	local center = Vector3.new(SPACING * #pool, 0, 0)
	local arena = { model = template:Clone(), center = center, busy = true }
	table.insert(pool, arena)
	arena.model:TranslateBy(center)
	arena.model.Parent = folder
	return arena
end

function Arenas.release(arena)
	arena.busy = false
end

return Arenas

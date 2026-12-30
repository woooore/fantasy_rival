-- 벽 타기. 가려는 방향에 벽이 있으면 위로 올라갑니다. 매 물리 계산 직전에 부릅니다
local Workspace = game:GetService("Workspace")

return function(root: BasePart, wish: Vector3, speed: number, params: RaycastParams): boolean
	if wish.Magnitude < 0.1 then
		return false
	end
	local dir = wish.Unit
	-- 발, 허리, 머리 높이를 차례로 봅니다. 발까지 벽 위로 올라오면 그대로 넘어갑니다
	for _, height in { -2.6, -0.5, 1.5 } do
		local hit = Workspace:Raycast(root.Position + Vector3.new(0, height, 0), dir * 2.4, params)
		if hit and math.abs(hit.Normal.Y) < 0.3 and hit.Instance.Transparency < 1 then
			root.AssemblyLinearVelocity = Vector3.new(dir.X * 5, speed, dir.Z * 5)
			return true
		end
	end
	return false
end

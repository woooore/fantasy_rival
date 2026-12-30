-- 짧은 시간 동안 캐릭터를 밀어 줍니다 (돌진, 넉백, 슈퍼 점프).
-- 캐릭터를 움직이는 쪽(플레이어는 클라이언트, 봇은 서버)에서 실행해야 합니다.
-- mode: 없음 = 수평으로만, "Launch" = 위로 쏘아 올린 뒤 수평 속도 유지
local Debris = game:GetService("Debris")

return function(root: BasePart, velocity: Vector3, duration: number, mode: string?)
	local old = root:FindFirstChild("PushForce")
	if old then
		old:Destroy()
	end
	local attachment = root:FindFirstChild("PushAttachment") :: Attachment?
	if not attachment then
		local new = Instance.new("Attachment")
		new.Name = "PushAttachment"
		new.Parent = root
		attachment = new
	end
	if mode == "Launch" then
		local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Freefall) -- 바닥에 붙잡히지 않게
		end
		root.AssemblyLinearVelocity = velocity
	end
	local force = Instance.new("LinearVelocity")
	force.Name = "PushForce"
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	force.PrimaryTangentAxis = Vector3.xAxis
	force.SecondaryTangentAxis = Vector3.zAxis
	force.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	force.ForceLimitsEnabled = false
	force.Parent = root
	Debris:AddItem(force, duration)
end

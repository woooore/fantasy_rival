-- 짧은 시간 동안 캐릭터를 밀어 줍니다 (돌진, 넉백, 슈퍼 점프).
-- 캐릭터를 움직이는 쪽(플레이어는 클라이언트, 봇은 서버)에서 실행해야 합니다.
-- mode: 없음 = 수평으로만, "Launch" = 위로 쏘아 올린 뒤 수평 속도 유지
-- "Rope" = 밧줄 쪽으로 곧장 날아간 뒤 살짝 뛰어오름, "Reel" = 갈고리에 끌려간 뒤 멈춤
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
	local straight = mode == "Rope" or mode == "Reel"
	if mode == "Launch" or straight then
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
	if straight then
		force.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		force.VectorVelocity = velocity
	else
		force.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		force.PrimaryTangentAxis = Vector3.xAxis
		force.SecondaryTangentAxis = Vector3.zAxis
		force.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
	end
	force.ForceLimitsEnabled = false
	force.Parent = root
	if straight then
		task.delay(duration, function()
			if force.Parent then -- 그사이 다른 힘으로 바뀌었으면 그대로 둡니다
				force:Destroy()
				local ahead = Vector3.new(velocity.X, 0, velocity.Z)
				root.AssemblyLinearVelocity = if mode == "Reel" then Vector3.zero
					else (if ahead.Magnitude > 1 then ahead.Unit * 14 else Vector3.zero) + Vector3.new(0, 42, 0)
			end
		end)
		return
	end
	Debris:AddItem(force, duration)
end

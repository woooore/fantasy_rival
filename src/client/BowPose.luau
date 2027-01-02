-- 활 쏘는 자세. 몸을 옆으로 틀고 왼팔로 활을 뻗은 뒤, 오른팔 팔꿈치를 굽혀 시위를 당깁니다
-- 모든 계산은 윗몸(UpperTorso) 기준이며 관절 회전값을 돌려줍니다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Attach = require(ReplicatedStorage.Shared.Attach)

local BowPose = {}
BowPose.YAW = -60 -- 활을 쏠 때 윗몸을 오른쪽으로 트는 각도
BowPose.REST = 0.88 -- 당기지 않은 시위의 위치 (활 손잡이에서 뒤로)
BowPose.FULL = 2 -- 끝까지 당긴 위치

local rad = math.rad

local function turned(turn: number, roll: number): CFrame
	return CFrame.Angles(0, rad(turn), 0) * CFrame.Angles(rad(90), 0, 0) * CFrame.Angles(0, rad(roll), 0)
end

-- 팔이 향하는 방향(-Y)과 팔꿈치가 접히는 축으로 회전을 만듭니다
local function basis(direction: Vector3, hinge: Vector3): CFrame
	local y = -direction.Unit
	local x = (hinge - y * hinge:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end

-- joints: 관절별 { p0 = 부모 쪽 위치, p1 = 자식 쪽 위치 }. 하나라도 없으면(R6) nil
function BowPose.solve(joints, yaw: number, pull: number)
	local rs, re, rw = joints.RightShoulder, joints.RightElbow, joints.RightWrist
	local ls, le, lw = joints.LeftShoulder, joints.LeftElbow, joints.LeftWrist
	if not (rs and re and rw and ls and le and lw) then
		return nil
	end
	-- 왼팔은 살짝 안쪽으로 뻗고, 손목을 돌려 활이 몸의 정면을 향하게 합니다
	local left = turned(35, 180)
	local bow = turned(-yaw, 0)
	local wrist = ls.p0 + left * (le.p0 - ls.p1 + lw.p0 - le.p1)
	local grip = wrist - bow * lw.p1
	local nock = grip + bow * Vector3.new(0, pull, 0)

	-- 오른손이 시위에 닿도록 어깨와 팔꿈치 각도를 구합니다
	local upper, lower = re.p0 - rs.p1, rw.p0 - re.p1 - rw.p1
	local a, b = upper.Magnitude, lower.Magnitude
	local reach = nock - rs.p0
	local distance = math.clamp(reach.Magnitude, math.abs(a - b) + 0.05, a + b - 0.02)
	local dir = reach.Unit
	local pole = Vector3.new(1, 0.15, 0.2)
	pole = (pole - dir * pole:Dot(dir)).Unit
	local cos = math.clamp((a * a + distance * distance - b * b) / (2 * a * distance), -1, 1)
	local d1 = dir * cos + pole * math.sqrt(1 - cos * cos)
	local d2 = (dir * distance - d1 * a).Unit
	local hinge = d1:Cross(d2)
	hinge = if hinge.Magnitude > 0.001 then hinge.Unit else Vector3.yAxis
	local shoulder = basis(d1, hinge) * basis(upper, Vector3.xAxis):Inverse()
	local forearm = basis(d2, hinge) * basis(lower, Vector3.xAxis):Inverse()
	return {
		RightShoulder = shoulder, RightElbow = shoulder:Inverse() * forearm, RightWrist = CFrame.identity,
		LeftShoulder = left, LeftElbow = CFrame.identity, LeftWrist = left:Inverse() * bow,
	}
end

-- 손을 따라 꺾이는 시위와, 시위에 걸린 화살
function BowPose.string(model: Model)
	local hand = model:FindFirstChild("LeftHand") :: BasePart?
	local holder = model:FindFirstChild("Weapon")
	local old = holder and holder:FindFirstChild("String") :: BasePart?
	if not hand or not holder or not old then
		return nil
	end
	old.Transparency = 1
	for _, item in hand:GetChildren() do
		if item.Name == "BowString" then
			item:Destroy() -- 전에 들던 활의 시위
		end
	end
	local half = old.Size.Z / 2 -- 새총은 시위가 짧습니다
	local nock = Instance.new("Attachment")
	nock.Name = "BowString"
	nock.Position = Vector3.new(0, BowPose.REST, 0)
	nock.Parent = hand
	for _, side in { 1, -1 } do
		local tip = Instance.new("Attachment")
		tip.Name = "BowString"
		tip.Position = Vector3.new(0, BowPose.REST, side * half)
		tip.Parent = hand
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = tip, nock
		beam.Width0, beam.Width1 = 0.06, 0.06
		beam.Segments = 1
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1))
		beam.LightInfluence = 0.3
		beam.Parent = holder
	end
	local arrow = Attach(holder, hand, "NockedArrow", Vector3.new(0.13, 2.8, 0.13), CFrame.identity, Color3.fromRGB(235, 220, 180), Enum.Material.Wood)
	arrow.Transparency = 1
	return { nock = nock, arrow = arrow, weld = arrow:FindFirstChildOfClass("Weld") :: Weld }
end

function BowPose.updateString(line, pull: number, loaded: boolean)
	line.nock.Position = Vector3.new(0, pull, 0)
	line.weld.C0 = CFrame.new(0, pull - 1.4, 0)
	line.arrow.Transparency = if loaded then 0 else 1
end

return BowPose

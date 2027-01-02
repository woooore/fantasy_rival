-- 행운 돌림판: 대기실에 세워 둔 판과 돌리는 화면. 무엇이 나올지는 서버가 정하고 여기서는 그 칸까지 돌려 보여 줍니다
-- 로블록스 규칙: 돈을 내고 돌리기 전에 나올 수 있는 것과 확률을 모두 보여 줘야 합니다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Items = require(ReplicatedStorage.Shared.Items)
local Shop = require(script.Parent.Shop)
local Ui = require(script.Parent.Ui)
local Remote = ReplicatedStorage.Remotes.Lobby
local player = Players.LocalPlayer

local make, round, text, button = Ui.make, Ui.round, Ui.text, Ui.button
local INK, PAPER, GOLD, MUTED, LINE = Ui.INK, Ui.PAPER, Ui.GOLD, Ui.MUTED, Ui.LINE
local PINK, CARD = Color3.fromRGB(240, 88, 165), Color3.fromRGB(38, 35, 47)
local LEFT = Enum.TextXAlignment.Left
local PRIZES = Items.Wheel
local STEP = 360 / #PRIZES
local SPIN_TIME, TURNS = 4.5, 6

local Wheel = {}
Wheel.close = function() end

---------------------------------------------------------------- 판 만들기 (앞면은 -Z, 각도는 앞에서 볼 때 맨 위부터 시계 방향)
local function point(degrees: number, radius: number): Vector3
	local a = math.rad(degrees)
	return Vector3.new(-math.sin(a), math.cos(a), 0) * radius
end

-- bulbs에는 둘레의 전구를 순서대로 담습니다
local function disc(radius: number, bulbs: { BasePart }): Model
	local model = Instance.new("Model")
	model.Name = "PrizeWheel"
	local function add(class: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType?): any
		local part = Instance.new(class) :: any
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Size, part.CFrame, part.Color, part.Material = size, at, color, material
		if shape then
			part.Shape = shape
		end
		part.Parent = model
		return part
	end
	-- 직각삼각형 하나: corner가 직각이고 a와 b가 나머지 꼭짓점
	local function triangle(corner: Vector3, a: Vector3, b: Vector3, color: Color3)
		local up, look = a - corner, b - corner
		add("WedgePart", Vector3.new(0.4, up.Magnitude, look.Magnitude), CFrame.fromMatrix((a + b) / 2, look:Cross(up).Unit, up.Unit), color, Enum.Material.SmoothPlastic)
	end
	for i, prize in PRIZES do
		for k = -1, 1, 2 do -- 칸마다 이등변삼각형 두 개로 나눠 둥글게
			local middle = (i - 1) * STEP + k * STEP / 4
			local a, b = point(middle - STEP / 4, radius), point(middle + STEP / 4, radius)
			triangle((a + b) / 2, a, Vector3.zero, prize.Color)
			triangle((a + b) / 2, b, Vector3.zero, prize.Color)
			add("Part", Vector3.new((a - b).Magnitude + 0.2, radius * 0.06, 0.7), CFrame.Angles(0, 0, math.rad(middle)) * CFrame.new(0, (a + b).Magnitude / 2, 0), GOLD, Enum.Material.Metal)
			bulbs[#bulbs + 1] = add("Part", Vector3.one * radius * 0.07, CFrame.new(point(middle + STEP / 4, radius)) * CFrame.new(0, 0, -0.35), Color3.fromRGB(255, 244, 205), Enum.Material.Neon, Enum.PartType.Ball)
		end
	end
	add("Part", Vector3.new(0.8, radius * 0.3, radius * 0.3), CFrame.Angles(0, math.rad(90), 0), GOLD, Enum.Material.Metal, Enum.PartType.Cylinder)
	model.WorldPivot = CFrame.identity
	return model
end

-- 칸마다 이름을 적습니다. 글도 판과 함께 기울어집니다
local function labels(parent: Instance)
	for i, prize in PRIZES do
		local a = math.rad((i - 1) * STEP)
		text(parent, {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + math.sin(a) * 0.33, 0.5 - math.cos(a) * 0.33), Size = UDim2.fromScale(0.21, 0.13),
			Rotation = (i - 1) * STEP, Text = prize.Short or prize.Name, TextScaled = true, TextWrapped = true, Font = Enum.Font.GothamBlack, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.5,
		})
	end
end

---------------------------------------------------------------- 대기실 한가운데에 세워 둔 판 (앞뒤로 하나씩, 천천히 돕니다)
local stands: { { model: Model, at: CFrame, bulbs: { BasePart } } } = {}
local sign, signTitle, signNote, sparkle, light
task.spawn(function()
	local spot = Workspace:WaitForChild("Lobby"):WaitForChild("WheelSpot") :: BasePart
	for side = 0, 1 do
		local bulbs = {}
		local model = disc(5.8, bulbs)
		local face = make("Part", { Size = Vector3.new(11.6, 11.6, 0.05), CFrame = CFrame.new(0, 0, -0.3), Transparency = 1, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false }, model)
		labels(make("SurfaceGui", { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, Brightness = 1.2, MaxDistance = 140 }, face))
		local at = spot.CFrame * CFrame.Angles(0, math.pi * side, 0) * CFrame.new(0, 0, -1)
		model:PivotTo(at)
		model.Parent = Workspace
		stands[side + 1] = { model = model, at = at, bulbs = bulbs }
	end
	-- 판 위의 커다란 간판
	local board = make("BillboardGui", { Adornee = spot, Size = UDim2.fromScale(20, 6), StudsOffsetWorldSpace = Vector3.new(0, 11.2, 0), MaxDistance = 190, LightInfluence = 0, ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
	signTitle = text(board, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.33), Size = UDim2.fromScale(0.9, 0.58), TextScaled = true, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0 })
	signNote = text(board, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromScale(0.9, 0.3), TextScaled = true, Font = Enum.Font.GothamBlack, TextStrokeTransparency = 0.2 })
	sparkle = make("ParticleEmitter", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(GOLD, PINK), LightEmission = 1, Rate = 28, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.9, 0), Rotation = NumberRange.new(0, 360), Enabled = false,
	}, spot)
	light = make("PointLight", { Color = GOLD, Range = 26, Brightness = 0 }, spot)
	sign = board
end)

-- 오늘 무료로 돌릴 수 있으면 간판과 전구가 반짝이고, 이미 돌렸으면 조용해집니다
local WARM, CYAN = Color3.fromRGB(255, 244, 205), Color3.fromRGB(70, 215, 255)
local lastBeat, wasFree = -1, nil
local function shine()
	local today = os.time() // 86400
	local free = (player:GetAttribute("SpinDay") or today) < today
	for _, stand in stands do
		stand.model:PivotTo(stand.at * CFrame.Angles(0, 0, os.clock() * (if free then 0.7 else 0.25)))
	end
	if not sign then
		return
	end
	if free ~= wasFree then
		wasFree = free
		signTitle.Text = Ui.t(if free then "하루 1번 무료!" else "행운 돌림판")
		signNote.Text = Ui.t(if free then "지금 바로 돌려 보세요" else "내일 또 무료로 돌릴 수 있어요")
		signNote.TextColor3 = if free then Color3.new(1, 1, 1) else Color3.fromRGB(205, 210, 225)
		signTitle.TextColor3 = Color3.new(1, 1, 1)
		sparkle.Enabled = free
	end
	local wave = math.sin(os.clock() * 5) * 0.5 + 0.5
	if free then
		signTitle.TextColor3 = GOLD:Lerp(PINK, wave)
		signTitle.Size = UDim2.fromScale(0.82 + wave * 0.18, 0.53 + wave * 0.12)
	end
	light.Brightness = if free then 1 + wave * 2 else 0.6
	local beat = math.floor(os.clock() * 5)
	if beat ~= lastBeat then
		lastBeat = beat
		for _, stand in stands do
			for i, bulb in stand.bulbs do
				bulb.Color = if not free then WARM elseif (i + beat) % 3 == 0 then PINK elseif (i + beat) % 3 == 1 then GOLD else CYAN
			end
		end
	end
end

---------------------------------------------------------------- 화면
local gui = Ui.screen("Wheel", 6)
local frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(840, 474), BackgroundColor3 = INK, BackgroundTransparency = 0.03, BorderSizePixel = 0, Visible = false, Active = true }, gui)
round(frame, 14)
Ui.panel(frame)
text(frame, { Position = UDim2.fromOffset(446, 16), Size = UDim2.fromOffset(260, 36), Text = "행운 돌림판", TextSize = 26, Font = Enum.Font.GothamBlack, TextColor3 = GOLD, TextXAlignment = LEFT })
button(frame, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 16), Size = UDim2.fromOffset(84, 36), Text = "닫기", TextSize = 16, BackgroundColor3 = LINE, TextColor3 = PAPER }, function()
	Wheel.close()
end)

local view = Shop.viewport(frame, { Position = UDim2.fromOffset(20, 48), Size = UDim2.fromOffset(406, 406), BackgroundTransparency = 1 })
local picture = disc(5, {})
picture.Parent = view
do
	local camera = view.CurrentCamera :: Camera
	camera.FieldOfView = 20
	camera.CFrame = CFrame.lookAt(Vector3.new(0, 0, -5.4 / math.tan(math.rad(10))), Vector3.zero)
end
-- 글 상자의 크기를 그림 속 판의 지름(10칸)에 맞춥니다
local names = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(5 / 5.4, 5 / 5.4), BackgroundTransparency = 1 }, view)
labels(names)
text(frame, { Position = UDim2.fromOffset(193, 24), Size = UDim2.fromOffset(60, 46), Text = "▼", TextSize = 44, TextColor3 = PINK, TextStrokeTransparency = 0 })

-- 스킨이 나오면 판 한가운데에 크게 보여 줍니다
local prizeCard = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(223, 251), Size = UDim2.fromOffset(210, 210), BackgroundColor3 = CARD, BorderSizePixel = 0, Visible = false }, frame)
round(prizeCard, 14)
make("UIStroke", { Color = GOLD, Thickness = 3 }, prizeCard)
local prizeView = Shop.viewport(prizeCard, { Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(190, 148) })
local prizeName = text(prizeCard, { Position = UDim2.fromOffset(8, 162), Size = UDim2.fromOffset(194, 42), TextSize = 17, TextWrapped = true })

text(frame, { Position = UDim2.fromOffset(446, 58), Size = UDim2.fromOffset(370, 22), Text = "나올 수 있는 것과 확률", TextSize = 15, TextColor3 = MUTED, TextXAlignment = LEFT })
for i, prize in PRIZES do
	local y = 84 + (i - 1) * 24
	round(make("Frame", { Position = UDim2.fromOffset(446, y + 5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = prize.Color, BorderSizePixel = 0 }, frame), 4)
	text(frame, { Position = UDim2.fromOffset(470, y), Size = UDim2.fromOffset(270, 24), Text = prize.Name, TextSize = 16, TextXAlignment = LEFT })
	text(frame, { Position = UDim2.fromOffset(736, y), Size = UDim2.fromOffset(80, 24), Text = prize.Chance .. "%", TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right })
end
local note = text(frame, { Position = UDim2.fromOffset(446, 282), Size = UDim2.fromOffset(370, 44), TextSize = 15, TextWrapped = true, TextColor3 = MUTED, TextXAlignment = LEFT })
local NOTE = "이미 가진 스킨이 나오면 참치는 보석 300개, 나머지는 골드로 바꿔 드려요"

local waitUntil = 0
local turning: { at: number, from: number, to: number, result: any }? = nil
local angle = 0
local function ready(): (boolean, number)
	return (player:GetAttribute("SpinDay") or 0) < os.time() // 86400, player:GetAttribute("Spins") or 0
end
local spin = button(frame, { Position = UDim2.fromOffset(446, 334), Size = UDim2.fromOffset(370, 54), TextSize = 21 }, function()
	local free, tickets = ready()
	if turning or os.clock() < waitUntil or not (free or tickets > 0) then
		return
	end
	waitUntil = os.clock() + 2 -- 답을 기다리는 동안 두 번 눌리지 않게
	Remote:FireServer("Spin")
end)
local buys = {}
for i, pack in Items.Spins do
	buys[i] = button(frame, {
		Position = UDim2.fromOffset(446 + (i - 1) * 190, 398), Size = UDim2.fromOffset(180, 54), TextSize = 16, BackgroundColor3 = PINK, TextColor3 = Color3.new(1, 1, 1),
		Text = "이용권 " .. pack.Spins .. "장\n" .. Shop.robux(pack.Robux) .. (if pack.Product == 0 and not RunService:IsStudio() then " (준비 중)" else ""),
	}, function()
		Remote:FireServer("Gems", pack.Id)
	end)
end
local limited = text(frame, { Position = UDim2.fromOffset(446, 398), Size = UDim2.fromOffset(370, 54), TextSize = 15, TextWrapped = true, TextColor3 = MUTED, Text = "돌림판은 날마다 한 번 무료로 돌릴 수 있어요" })

---------------------------------------------------------------- 돌리기
-- 서버가 정한 칸(result.index)이 맨 위 화살표에 오도록 돌립니다
function Wheel.spun(result: any)
	local from = angle % 360
	local goal = (1 - result.index) * STEP + (math.random() - 0.5) * STEP * 0.7
	turning = { at = os.clock(), from = from, to = from + TURNS * 360 + (goal - from) % 360, result = result }
	prizeCard.Visible = false
end

local function reveal(result: any)
	local prize = PRIZES[result.index]
	local item = result.id and Items.ById[result.id]
	local back = if result.gems then "보석 " .. result.gems .. "개" elseif result.gold then "골드 " .. result.gold else nil
	note.TextColor3 = GOLD
	if item then
		note.Text = Ui.t(if back then "이미 가진 스킨이라 대신 받았어요: " .. back else "축하해요! 새 스킨을 얻었어요. 옷장에서 입어 보세요")
		Shop.thumbnail(prizeView, item)
		prizeName.Text = Ui.t(item.Name)
		prizeCard.Visible = true
	else
		note.Text = Ui.t("축하해요! 받은 선물: " .. prize.Name)
	end
end

function Wheel.update(open: boolean, inMatch: boolean)
	if sign then
		sign.Enabled = not inMatch and not open
	end
	if not inMatch then
		shine()
	end
	if open and not frame.Visible then
		prizeCard.Visible = false
		note.Text, note.TextColor3 = Ui.t(NOTE), MUTED
	end
	frame.Visible = open
	local now = turning
	if now then
		local t = math.min((os.clock() - now.at) / SPIN_TIME, 1)
		angle = now.from + (now.to - now.from) * (1 - (1 - t) ^ 4)
		if t == 1 then
			turning = nil
			reveal(now.result)
		end
	end
	if not open then
		return
	end
	picture:PivotTo(CFrame.Angles(0, 0, math.rad(angle)))
	names.Rotation = angle
	local free, tickets = ready()
	local can = not turning and (free or tickets > 0)
	spin.Text = Ui.t(if turning then "두근두근..." elseif free then "오늘의 무료 돌리기!" elseif tickets > 0 then "이용권으로 돌리기 (" .. tickets .. "장)" else "내일 또 무료로 돌릴 수 있어요")
	spin.BackgroundColor3, spin.TextColor3 = if can then GOLD else LINE, if can then INK else MUTED
	local blocked = player:GetAttribute("DrawLimited") ~= false
	for _, buy in buys do
		buy.Visible = not blocked
	end
	limited.Visible = blocked
end

return Wheel

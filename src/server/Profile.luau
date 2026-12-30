-- 골드, 산 물건, 게임패스 확인. 화면에는 플레이어 속성(Attribute)으로 전달합니다
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Items = require(ReplicatedStorage.Shared.Items)

local Profile = {}
local profiles: { [Player]: any } = {}
Profile.changed = nil :: ((player: Player) -> ())? -- 장착이 바뀌었을 때

-- 게시하지 않은 게임에서는 저장소를 쓸 수 없어 이번 접속 동안만 유지됩니다
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("ClassArena_v1")
end)

local function key(player: Player): string
	return "player_" .. player.UserId
end

local function owns(profile, item): boolean
	return item.Gold == 0 or profile.passes[item.Id] == true or table.find(profile.data.owned, item.Id) ~= nil
end

-- 가지고 있는 것만 골라낸 장착 상태
local function worn(profile): { [string]: string }
	local result = {}
	for key, id in profile.data.equipped do
		local item = Items.ById[id]
		if item and Items.key(item) == key and owns(profile, item) then
			result[key] = id
		end
	end
	return result
end

local function publish(player: Player, profile)
	local list = table.clone(profile.data.owned)
	for id in profile.passes do
		table.insert(list, id)
	end
	player:SetAttribute("Gold", profile.data.gold)
	player:SetAttribute("GiftDay", profile.data.giftDay)
	player:SetAttribute("Owned", HttpService:JSONEncode(list))
	player:SetAttribute("Worn", HttpService:JSONEncode(worn(profile)))
end

-- 게임패스는 저장소가 아니라 로블록스 구매 기록으로 확인합니다
local function checkPasses(player: Player, profile)
	local found = false
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 then
			local ok, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.Pass)
			end)
			if ok and has then
				profile.passes[item.Id] = true
				found = true
			end
		end
	end
	if found and profiles[player] == profile then
		publish(player, profile)
		if Profile.changed then
			Profile.changed(player)
		end
	end
end

function Profile.load(player: Player)
	local data = { gold = Config.Economy.StartGold, giftDay = 0, owned = {}, equipped = {} }
	local canSave = false
	if store then
		for attempt = 1, 3 do
			local ok, saved = pcall(function()
				return (store :: DataStore):GetAsync(key(player))
			end)
			if ok then
				canSave = true
				if type(saved) == "table" then
					data.gold = tonumber(saved.gold) or data.gold
					data.giftDay = tonumber(saved.giftDay) or 0
					data.owned = if type(saved.owned) == "table" then saved.owned else {}
					data.equipped = if type(saved.equipped) == "table" then saved.equipped else {}
				end
				break
			elseif attempt < 3 then
				task.wait(1)
			end
		end
	end
	if player.Parent ~= Players then
		return
	end
	local profile = { data = data, passes = {}, canSave = canSave, dirty = false }
	profiles[player] = profile
	player:SetAttribute("SaveOn", canSave)
	publish(player, profile)
	task.spawn(checkPasses, player, profile)
end

function Profile.save(player: Player)
	local profile = profiles[player]
	-- 불러오기에 실패했으면 기존 기록을 덮어쓰지 않도록 저장하지 않습니다
	if not profile or not profile.canSave or not profile.dirty or not store then
		return
	end
	profile.dirty = false
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(key(player), profile.data)
	end)
	if not ok then
		profile.dirty = true
		warn("저장 실패:", player.Name, err)
	end
end

function Profile.release(player: Player)
	Profile.save(player)
	profiles[player] = nil
end

local function change(player: Player, profile)
	profile.dirty = true
	publish(player, profile)
end

function Profile.addGold(player: Player, amount: number)
	local profile = profiles[player]
	if profile and amount > 0 then
		profile.data.gold += amount
		change(player, profile)
	end
end

local function wear(profile, item)
	profile.data.equipped[Items.key(item)] = item.Id
end

function Profile.buy(player: Player, id: any): (boolean, string?)
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item then
		return false, "잠시 후 다시 시도해 주세요"
	elseif owns(profile, item) then
		return false, "이미 가지고 있어요"
	end
	if item.Pass then
		if item.Pass > 0 then
			MarketplaceService:PromptGamePassPurchase(player, item.Pass)
			return false, nil -- 결과는 구매 창이 닫힌 뒤에 처리
		elseif RunService:IsStudio() then
			profile.passes[item.Id] = true
			wear(profile, item)
			change(player, profile)
			return true, "[스튜디오 시험용] " .. item.Name .. " 지급"
		end
		return false, "아직 판매 준비 중이에요"
	end
	if profile.data.gold < item.Gold then
		return false, "골드가 " .. (item.Gold - profile.data.gold) .. " 모자라요"
	end
	profile.data.gold -= item.Gold
	table.insert(profile.data.owned, item.Id)
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 구매 완료!"
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	local profile = profiles[player]
	if not purchased or not profile then
		return
	end
	for _, item in Items.List do
		if item.Pass and item.Pass > 0 and item.Pass == passId then
			profile.passes[item.Id] = true
			wear(profile, item)
			change(player, profile)
			if Profile.changed then
				Profile.changed(player)
			end
			ReplicatedStorage.Remotes.Lobby:FireClient(player, "Toast", item.Name .. " 구매 완료! 고마워요")
		end
	end
end)

-- 이미 장착한 것을 다시 누르면 벗습니다 (무기는 항상 하나를 듭니다)
function Profile.equip(player: Player, id: any): (boolean, string?)
	local profile = profiles[player]
	local item = type(id) == "string" and Items.ById[id]
	if not profile or not item or not owns(profile, item) then
		return false, "가지고 있지 않아요"
	end
	local key = Items.key(item)
	if profile.data.equipped[key] == item.Id and item.Slot ~= "Weapon" then
		profile.data.equipped[key] = nil
		change(player, profile)
		return true, item.Name .. " 해제"
	end
	wear(profile, item)
	change(player, profile)
	return true, item.Name .. " 장착!"
end

function Profile.gift(player: Player): (boolean, string)
	local profile = profiles[player]
	local today = os.time() // 86400
	if not profile then
		return false, "잠시 후 다시 시도해 주세요"
	elseif profile.data.giftDay >= today then
		return false, "오늘 선물은 이미 받았어요"
	end
	profile.data.giftDay = today
	profile.data.gold += Config.Economy.DailyGift
	change(player, profile)
	return true, "무료 선물 " .. Config.Economy.DailyGift .. "골드를 받았어요!"
end

function Profile.look(player: Player, class: string)
	local profile = profiles[player]
	return Items.look(if profile then worn(profile) else {}, class)
end

task.spawn(function()
	while true do
		task.wait(120)
		for player in table.clone(profiles) do
			Profile.save(player)
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for player in table.clone(profiles) do
		left += 1
		task.spawn(function()
			Profile.save(player)
			left -= 1
		end)
	end
	local deadline = os.clock() + 20
	while left > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Profile

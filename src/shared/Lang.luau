-- 언어 바꾸기. 게임의 원래 글은 모두 한국어이고, 화면에 보이기 직전에 플레이어의 로블록스 언어로 바꿉니다
--
-- 새 언어 더하기: Languages 폴더의 en.luau를 복사해 언어 코드 이름(ja, es, pt, zh-cn 등)으로 저장하고 오른쪽 글만 번역하면 됩니다.
-- 왼쪽(한국어)에서 #은 숫자, {}는 아무 글이고, 오른쪽의 {1}, {2}는 그것들을 나온 순서대로 가리킵니다.
-- 번역이 없는 언어는 영어로, 번역이 빠진 글은 한국어 그대로 보입니다
local LocalizationService = game:GetService("LocalizationService")
local RunService = game:GetService("RunService")
local Languages = script.Parent.Languages

local Lang = {}

local function choose(): { [string]: string }?
	if RunService:IsServer() then
		return nil -- 서버는 사람마다 언어가 달라서 바꾸지 않습니다
	end
	local locale = LocalizationService.RobloxLocaleId:lower()
	local short = locale:match("^%a+") or "en"
	if short == "ko" then
		return nil
	end
	return require((Languages:FindFirstChild(locale) or Languages:FindFirstChild(short) or Languages.en) :: ModuleScript) :: any
end
local words = choose()
Lang.on = words ~= nil -- 번역해서 보여 주는 중인지

-- {}가 들어간 글은 Lua 패턴으로 바꿔 둡니다. 자세한 것부터 맞춰 봅니다
local patterns: { { pattern: string, value: string, weight: number } } = {}
if words then
	for key, value in words do
		if key:find("{}", 1, true) then
			local pattern = key:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("{}", "(.-)"):gsub("#", "(%%d[%%d%%.]*)")
			table.insert(patterns, { pattern = "^" .. pattern .. "$", value = value, weight = #key:gsub("[{}#]", "") })
		end
	end
	table.sort(patterns, function(a, b)
		return if a.weight == b.weight then a.pattern < b.pattern else a.weight > b.weight
	end)
end

local translate

-- text를 separator(패턴)로 나눠 조각마다 번역하고 다시 잇습니다
local function pieces(text: string, separator: string): string?
	local out, at = {}, 1
	while true do
		local from, to = text:find(separator, at)
		if not from or not to then
			break
		end
		table.insert(out, translate(text:sub(at, from - 1)))
		table.insert(out, text:sub(from, to))
		at = to + 1
	end
	if at == 1 then
		return nil
	end
	table.insert(out, translate(text:sub(at)))
	return table.concat(out)
end

local function fill(value: string, parts: { string }): string
	return (value:gsub("{(%d)}", function(i)
		return parts[tonumber(i) :: number] or ""
	end))
end

local cache: { [string]: string } = {}
local cached = 0

local function work(text: string): string
	local dictionary = words :: { [string]: string }
	if dictionary[text] then
		return dictionary[text]
	end
	-- 숫자를 #으로 바꿔 찾기
	local numbers = {}
	local plain = text:gsub("%d[%d%.]*", function(n)
		local dots = n:match("%.+$") or ""
		table.insert(numbers, n:sub(1, #n - #dots))
		return "#" .. dots
	end)
	if #numbers > 0 and dictionary[plain] then
		return fill(dictionary[plain], numbers)
	end
	-- 여러 줄이거나 두 칸 넘게 띄운 글은 조각마다
	local split = pieces(text, "\n") or pieces(text, "  +")
	if split then
		return split
	end
	for _, item in patterns do
		local found = { text:match(item.pattern) }
		if found[1] then
			for i, part in found do
				found[i] = translate(part)
			end
			return fill(item.value, found)
		end
	end
	return text
end

function translate(text: string): string
	if not text:find("[\234-\237]") then
		return text -- 한글이 없음
	end
	local known = cache[text]
	if known then
		return known
	end
	local result = work(text)
	if cached > 3000 then -- 남은 시간처럼 계속 바뀌는 글이 쌓이지 않게
		table.clear(cache)
		cached = 0
	end
	cache[text] = result
	cached += 1
	return result
end

function Lang.t(text: any): any
	return if words and type(text) == "string" then translate(text) else text
end

return Lang

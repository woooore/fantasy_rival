-- 기술 설명. Config의 수치로 글을 만들기 때문에 밸런스를 고치면 설명도 저절로 바뀝니다
local SkillText = {}
SkillText.KEYS = { Primary = "왼쪽 클릭", Secondary = "오른쪽 클릭", Skill1 = "Q", Skill2 = "E" }

-- 1.0 -> "1", 0.95 -> "0.95"
local function n(value: number): string
	return (string.format("%.2f", value):gsub("0+$", ""):gsub("%.$", ""))
end
local function every(seconds: number): string
	return n(seconds) .. "초마다 1번"
end
local function wait(slot): string
	return "대기 " .. n(slot.Cooldown) .. "초"
end

local WRITE = {
	Sword = function(s)
		local total = 0
		for _, seconds in s.Interval do
			total += seconds
		end
		return "피해 " .. table.concat(s.Damage, ", ") .. "\n" .. n(total) .. "초에 " .. #s.Damage .. "번 베기"
	end,
	Shield = function(s)
		return "정면 피해 " .. n(s.Reduction * 100) .. "% 막음\n" .. s.MaxGuard .. "만큼 받으면 깨져 " .. n(s.BreakTime) .. "초 못 씀"
	end,
	Charge = function(s)
		return "피해 " .. s.Damage .. ", " .. n(s.Stun) .. "초 기절\n" .. wait(s)
	end,
	Slam = function(s)
		return "주변 피해 " .. s.Damage .. ", " .. n(s.SlowTime) .. "초 느려짐\n" .. wait(s)
	end,
	Bow = function(s)
		return "피해 " .. s.MinDamage .. "~" .. s.MaxDamage .. ", 머리 " .. n(s.HeadMul) .. "배\n" .. n(s.DrawTime) .. "초 당기면 최대"
	end,
	Bash = function(s)
		return "피해 " .. s.Damage .. "\n" .. every(s.Cooldown)
	end,
	SuperJump = function(s)
		return "아주 높이 점프\n" .. wait(s)
	end,
	FrostArrow = function(s)
		return "피해 " .. s.Damage .. ", " .. n(s.SlowTime) .. "초 느려짐\n" .. wait(s)
	end,
	Throw = function(s)
		return "피해 " .. s.Damage .. ", 머리 " .. n(s.HeadMul) .. "배" .. (if s.BackMul then ", 등 " .. n(s.BackMul) .. "배" else "") .. "\n" .. every(s.Cooldown)
	end,
	Climb = function(s)
		return n(s.Duration) .. "초 동안 속도 " .. n(s.SpeedMul) .. "배, 벽 타기\n" .. wait(s)
	end,
	Fan = function(s)
		local daggers = s.Count // 2
		return "표창 " .. (s.Count - daggers) .. "개 (피해 " .. s.Damage.Shuriken .. ")\n단검 " .. daggers .. "개 (피해 " .. s.Damage.Dagger .. ")\n" .. wait(s)
	end,
	Fireball = function(s)
		return "피해 " .. s.Damage .. ", 주변 폭발 " .. s.Splash .. "\n" .. every(s.Cooldown)
	end,
	Vanish = function(s)
		return n(s.Duration) .. "초 동안 투명\n" .. wait(s)
	end,
	Blink = function(s)
		return "가는 방향으로 순간이동\n" .. wait(s)
	end,
	Gun = function(s)
		return "피해 " .. s.Damage .. ", 머리 " .. n(s.HeadMul) .. "배\n" .. s.Mag .. "발 쏘면 " .. n(s.Reload) .. "초 장전"
	end,
	Cutlass = function(s)
		return "피해 " .. s.Damage .. "\n" .. every(s.Cooldown)
	end,
	Rope = function(s)
		return "걸린 곳으로 날아가기\n점프해서 높은 곳에 걸면 하늘로!\n" .. wait(s)
	end,
	Hook = function(s)
		return "피해 " .. s.Damage .. ", 맞으면 끌어옴\n" .. wait(s)
	end,
	IceBall = function(s)
		return "피해 " .. s.Damage .. ", " .. n(s.SlowTime) .. "초 느려짐\n" .. wait(s)
	end,
}

function SkillText.of(slot): string
	local write = WRITE[slot.Kind]
	return if write then write(slot) else ""
end

return SkillText

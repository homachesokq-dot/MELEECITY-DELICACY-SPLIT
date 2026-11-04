local MODE = MODE

MODE.name = "plague"

local FADE_TIME = 1

function MODE:HUDPaint()
	local sw, sh = ScrW(), ScrH()
	local endtime = (zb.ROUND_START or 0) + (MODE.start_time or 5) - FADE_TIME

	if CurTime() >= endtime then return end

	draw.SimpleText("Plague", "ZB_HomicideMediumLarge", sw * 0.5, sh * 0.12, Color(140, 205, 110), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText("Stay off the growth", "ZB_HomicideMedium", sw * 0.5, sh * 0.185, Color(205, 220, 195), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

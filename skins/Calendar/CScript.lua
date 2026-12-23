function Initialize()
	-- لا نحتاج لشيء هنا
end

function Update()
	-- جلب السنة والشهر
	local y = tonumber(os.date('%Y'))
	local m = tonumber(os.date('%m'))

	local daysInMonth = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
	
	-- سنة كبيسة
	if (y % 4 == 0 and y % 100 ~= 0) or (y % 400 == 0) then
		daysInMonth[2] = 29
	end

	-- تحديد يوم البداية
	local firstDayTimestamp = os.time{year=y, month=m, day=1}
	local firstDayInfo = os.date('*t', firstDayTimestamp)
	local startOffset = firstDayInfo.wday - 1 

	-- تصفير جميع الخانات الـ 42 (6 صفوف * 7 أيام)
	for i = 1, 42 do
		SKIN:Bang('!SetVariable', 'Day'..i, ' ')
	end

	-- ملء الأيام
	for d = 1, daysInMonth[m] do
		local slot = d + startOffset
		SKIN:Bang('!SetVariable', 'Day'..slot, d)
		if d == tonumber(os.date('%d')) then
			SKIN:Bang('!SetVariable', 'TodayIndex', slot)
		end
	end
    
    return "Done"
end
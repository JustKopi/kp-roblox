local Format = {}

local suffixes = { "", "K", "M", "B", "T" }

function Format.Money(n: number): string
	n = math.floor(n or 0)
	if n < 1000 then
		return tostring(n)
	end
	local i = 1
	local v = n
	while v >= 1000 and i < #suffixes do
		v = v / 1000
		i += 1
	end
	local s = string.format(v < 10 and "%.2f" or (v < 100 and "%.1f" or "%.0f"), v)
	if s:find("%.") then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return s .. suffixes[i]
end

function Format.Full(n: number): string
	local s = tostring(math.floor(n or 0))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function Format.Time(sec: number): string
	sec = math.max(0, math.ceil(sec or 0))
	if sec >= 60 then
		return string.format("%d:%02d", sec // 60, sec % 60)
	end
	return tostring(sec) .. "s"
end

function Format.Sub(template: string, args: { [string]: any }?): string
	if not args then
		return template
	end
	return (template:gsub("{(%w+)}", function(k)
		local v = args[k]
		return v ~= nil and tostring(v) or ("{" .. k .. "}")
	end))
end

return Format

--!strict
-- Steal The XMas v2 – number/time/string formatting shared by server and client.
local Format = {}

local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi" }

function Format.Money(n: number?): string
	local v = math.floor(n or 0)
	if math.abs(v) < 1000 then
		return tostring(v)
	end
	local i = 1
	local x: number = v
	while math.abs(x) >= 1000 and i < #suffixes do
		x /= 1000
		i += 1
	end
	local s = string.format(math.abs(x) < 10 and "%.2f" or (math.abs(x) < 100 and "%.1f" or "%.0f"), x)
	if s:find("%.") then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return s .. suffixes[i]
end

function Format.Stable(n: number?, decimals: number?): string
	local v = n or 0
	if math.abs(v) < 1000 then
		if (decimals or 0) > 0 then
			return string.format("%.1f", math.floor(v * 10) / 10)
		end
		return tostring(math.floor(v))
	end
	local i = 1
	local x: number = v
	while math.abs(x) >= 1000 and i < #suffixes do
		x /= 1000
		i += 1
	end
	local fmt = math.abs(x) < 10 and "%.2f" or (math.abs(x) < 100 and "%.1f" or "%.0f")
	return string.format(fmt, math.floor(x * 100) / 100) .. suffixes[i]
end

function Format.Rate(n: number?): string
	local v = n or 0
	if v < 10 and v ~= math.floor(v) then
		return string.format("%.1f", v)
	end
	return Format.Money(v)
end

function Format.Time(sec: number?): string
	local s = math.max(0, math.ceil(sec or 0))
	if s >= 3600 then
		return string.format("%d:%02d:%02d", s // 3600, (s % 3600) // 60, s % 60)
	elseif s >= 60 then
		return string.format("%d:%02d", s // 60, s % 60)
	end
	return tostring(s) .. "s"
end

function Format.Sub(template: string, args: { [string]: any }?): string
	if not args then
		return template
	end
	return (template:gsub("{(%w+)}", function(k)
		local v = (args :: any)[k]
		return v ~= nil and tostring(v) or ("{" .. k .. "}")
	end))
end

return Format

-- a stand-in for Roblox's data stores: slow, can fail, and only keeps what real ones can keep
STORE = {data = {}, fail = 0, wait = 0.2, writes = 0, reads = 0, err = "502: API Services rejected request with error. Error message: Internal error. API: UpdateAsync, Data Store: PlayerSaves"}
local function plain(v, where)
	local t = type(v)
	if t == "number" then assert(v == v and math.abs(v) < 1e300, "bad number at " .. where) return v end
	if t == "string" or t == "boolean" or t == "nil" then return v end
	assert(t == "table" and getmetatable(v) == nil, "can't store " .. t .. " at " .. where)
	local n, words, r = 0, 0, {}
	for k in pairs(v) do if type(k) == "string" then words = words + 1 else n = n + 1 end end
	assert(n == 0 or words == 0, "names and numbers mixed at " .. where)
	assert(n == #v, "holes in the list at " .. where)
	for k, x in pairs(v) do r[k] = plain(x, where .. "." .. tostring(k)) end
	return r
end
PLAIN = plain
function STORE.UpdateAsync(_, key, f)
	STORE.reads = STORE.reads + 1
	task.wait(STORE.wait)
	if STORE.fail > 0 then STORE.fail = STORE.fail - 1 error(STORE.err, 0) end
	local running = coroutine.running()
	local new, ids = f(plain(STORE.data[key], key))
	assert(coroutine.running() == running)
	if new == nil then return nil end
	assert(type(ids) == "table" and ids[1] and "User_" .. ids[1] == key, "user id missing")
	STORE.data[key] = plain(new, key)
	STORE.writes = STORE.writes + 1
	return plain(new, key)
end
local clock0 = os.clock
os.time = function() return 1766400000 + math.floor(os.clock()) end
-- write a save as text, the same way every time
function SHOW(v)
	if type(v) ~= "table" then return type(v) == "number" and ("%g"):format(v) or tostring(v) end
	local k, o = {}, {}
	for q in pairs(v) do k[#k + 1] = q end
	table.sort(k, function(a, b) return tostring(a) < tostring(b) end)
	for _, q in ipairs(k) do if q ~= "lock" then o[#o + 1] = (type(q) == "number" and "" or q .. "=") .. SHOW(v[q]) end end
	return "{" .. table.concat(o, " ") .. "}"
end

local math3d = require "math3d"

local check = {
	passed = 0,
	failed = 0,
	failures = {},
}

local function record(ok, msg)
	if ok then
		check.passed = check.passed + 1
	else
		check.failed = check.failed + 1
		local text = msg or "check failed"
		check.failures[#check.failures + 1] = text
		print("[FAIL] " .. text)
	end
	return ok
end

function check.ok(cond, msg)
	return record(cond and true or false, msg)
end

function check.near(a, b, eps, msg)
	eps = eps or 1e-5
	local ok = type(a) == "number" and type(b) == "number" and math.abs(a - b) <= eps
	return record(ok, ("%s (got %s, want %s, eps %g)"):format(msg or "not near", tostring(a), tostring(b), eps))
end

-- read n numeric components from a vec4/quat id
function check.components(id, n)
	n = n or 4
	local args = {}
	for i = 1, n do args[i] = i end
	local r = table.pack(pcall(math3d.index, id, table.unpack(args, 1, n)))
	if not r[1] then
		return nil, r[2]
	end
	local out = {}
	for i = 1, n do out[i] = r[i + 1] end
	return out
end

local function compare_components(got, want, eps, msg)
	if not got then
		return record(false, ("%s (not a readable value: %s)"):format(msg or "", tostring(want)))
	end
	for i = 1, #want do
		local diff = got[i] - want[i]
		if diff ~= diff or math.abs(diff) > eps then
			return record(false, ("%s (component %d: got %.7g, want %.7g, eps %g)"):format(msg or "", i, got[i], want[i], eps))
		end
	end
	return record(true)
end

function check.vec(id, x, y, z, eps, msg)
	eps = eps or 1e-5
	local got, err = check.components(id, 3)
	if not got then return record(false, ("%s (%s)"):format(msg or "", tostring(err))) end
	return compare_components(got, { x, y, z }, eps, msg)
end

function check.vec4(id, x, y, z, w, eps, msg)
	eps = eps or 1e-5
	local got, err = check.components(id, 4)
	if not got then return record(false, ("%s (%s)"):format(msg or "", tostring(err))) end
	return compare_components(got, { x, y, z, w }, eps, msg)
end

-- q and -q represent the same rotation
function check.quat(id, x, y, z, w, eps, msg)
	eps = eps or 1e-5
	local got, err = check.components(id, 4)
	if not got then return record(false, ("%s (%s)"):format(msg or "", tostring(err))) end
	local dot = got[1] * x + got[2] * y + got[3] * z + got[4] * w
	if dot < 0 then
		x, y, z, w = -x, -y, -z, -w
	end
	return compare_components(got, { x, y, z, w }, eps, msg)
end

-- flat 16 float table, column-major (glm/math3d layout)
function check.mat(id, want, eps, msg)
	eps = eps or 1e-5
	local ok, t = pcall(math3d.totable, id)
	if not ok or type(t) ~= "table" or t.type ~= "mat" then
		return record(false, ("%s (not a matrix: %s)"):format(msg or "", tostring(t)))
	end
	return compare_components({ t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9], t[10], t[11], t[12], t[13], t[14], t[15], t[16] }, want, eps, msg)
end

function check.identity_mat(id, eps, msg)
	return check.mat(id, {
		1, 0, 0, 0,
		0, 1, 0, 0,
		0, 0, 1, 0,
		0, 0, 0, 1,
	}, eps, msg)
end

function check.isequal(a, b, eps, msg)
	local ok, res = pcall(math3d.isequal, a, b, nil, eps)
	return record(ok and res == true, msg or "values are not equal")
end

function check.isnull(id, msg)
	local ok, text = pcall(math3d.tostring, id)
	return record(ok and text == "NULL", ("%s (expected NULL, got %s)"):format(msg or "", tostring(ok and text or id)))
end

function check.throws(fn, msg)
	local ok, err = pcall(fn)
	return record(not ok, ("%s (expected an error, got %s)"):format(msg or "", tostring(err)))
end

function check.nothrow(fn, msg)
	local ok, err = pcall(fn)
	return record(ok, ("%s (unexpected error: %s)"):format(msg or "", tostring(err)))
end

function check.finish()
	print(("=== math3d checks: %d passed, %d failed ==="):format(check.passed, check.failed))
	if check.failed > 0 then
		for i, f in ipairs(check.failures) do
			print(("%3d. %s"):format(i, f))
		end
		error(("%d math3d checks failed out of %d"):format(check.failed, check.failed + check.passed), 0)
	end
end

return check

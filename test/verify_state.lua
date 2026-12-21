local math3d = require "math3d"
local check = require "test.check"

print "=== verify state / arrays / api ==="

-- ---------------------------------------------------------------- mark / live / frames
do
	local v = math3d.vector(1, 2, 3, 4)
	local m = math3d.mark(v)
	math3d.reset()
	check.vec4(m, 1, 2, 3, 4, 0, "marked value survives reset")
	local live = math3d.live(v)
	math3d.reset()
	check.vec4(live, 1, 2, 3, 4, 0, "live() copies last-frame value")
	-- constant identity mark returns the constant
	check.isequal(math3d.mark(math3d.constant "mat"), math3d.constant "mat", 0, "marking constant returns same id")
	local cval = math3d.constant("v4", { 1, 2, 3, 4 })
	check.isequal(math3d.mark_clone(cval), cval, 0, "mark_clone of constant returns constant")
	math3d.unmark(m)

	local c = math3d.mark_clone(math3d.vector(5, 6, 7, 8))
	math3d.reset()
	check.vec4(c, 5, 6, 7, 8, 0, "mark_clone survives reset")
	math3d.unmark(c)
	math3d.reset()

	-- validity across frames
	local cur = math3d.vector(9, 9, 9, 9)
	check.ok(math3d.isvalid(cur) == true, "fresh transient id is valid")
	math3d.reset()
	check.ok(math3d.isvalid(cur) == true, "last frame transient id is still valid")
	math3d.reset()
	local ok, res = pcall(math3d.isvalid, cur)
	check.ok(ok and res == false, "isvalid(stale id) returns false without raising an error")

	-- marked constructors
	local mv = math3d.marked_vector(1, 2, 3, 4)
	math3d.reset()
	check.vec4(mv, 1, 2, 3, 4, 0, "marked_vector survives reset")
	math3d.unmark(mv)
	local mm = math3d.marked_matrix { s = 2 }
	math3d.reset()
	check.mat(mm, { 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 1 }, 0, "marked_matrix survives reset")
	math3d.unmark(mm)
	local mq = math3d.marked_quat { 0, 0, 0, 1 }
	math3d.reset()
	check.quat(mq, 0, 0, 0, 1, 0, "marked_quat survives reset")
	math3d.unmark(mq)
	local ma = math3d.marked_aabb(math3d.vector(-1, -1, -1, 0), math3d.vector(1, 1, 1, 0))
	math3d.reset()
	check.ok(math3d.aabb_isvalid(ma) == true, "marked_aabb survives reset")
	math3d.unmark(ma)
	math3d.reset()

	-- checkpoint / recover
	local cp = math3d.checkpoint()
	local before = math3d.info "transient"
	math3d.vector(1, 2, 3, 4)
	math3d.vector(5, 6, 7, 8)
	check.ok(math3d.info "transient" > before, "transient usage grows")
	math3d.recover(cp)
	check.ok(math3d.checkpoint() == cp, "recover restores checkpoint")
	check.ok(math3d.info "transient" == before, "recover restores transient usage")
	math3d.reset()

	-- info
	check.ok(type(math3d.info "slot") == "number", "info slot")
	check.ok(type(math3d.info "ref") == "number", "info ref")
	check.ok(type(math3d.info "marked") == "number", "info marked")
	check.ok(type(math3d.info "constant") == "number", "info constant")
	check.ok(type(math3d.info "frame") == "number", "info frame")
	check.ok(type(math3d.info "transient") == "number", "info transient")
	check.ok(type(math3d.info "last") == "number", "info last")
	check.ok(type(math3d.info "maxpage") == "number", "info maxpage")
	check.ok(type(math3d.marked_list()) == "table", "marked_list returns table")
	check.ok(type(math3d.stacksize()) == "number" and math3d.stacksize() > 0, "stacksize returns memory size")
	check.throws(function() math3d.info "no_such_field" end, "info rejects unknown field")

	-- tostring / value_ptr / totable
	local fresh = math3d.vector(1, 2, 3, 4)
	check.ok(type(math3d.tostring(fresh)) == "string", "tostring vector")
	check.ok(type(math3d.tostring(math3d.constant "null")) == "string", "tostring null")
	check.isnull(math3d.constant "null", "constant null is null value")
	local ptr = math3d.value_ptr(fresh)
	check.ok(type(ptr) == "userdata", "value_ptr returns pointer")
	check.throws(function() math3d.value_ptr(math3d.constant "null") end, "value_ptr rejects null")
end

-- ---------------------------------------------------------------- ref
do
	local r = math3d.ref()
	check.ok(type(r) == "userdata", "ref returns userdata")
	check.ok(math3d.tostring(r) == "NULL", "empty ref is null")

	r.m = { s = 2, t = { 1, 2, 3 } }
	check.ok(math3d.aabb_isvalid ~= nil and type(math3d.tostring(r)) == "string", "ref matrix set")
	local rid = r.i
	check.ok(rid ~= nil, "ref.i returns math id")
	local mtab = math3d.totable(rid)
	check.ok(mtab.type == "mat" and mtab[1] == 2 and mtab[13] == 1 and mtab[14] == 2 and mtab[15] == 3, "ref matrix values")

	local rs = r.s
	check.vec(rs, 2, 2, 2, 1e-5, "ref.s decomposed scale")
	local rt = r.t
	check.vec(rt, 1, 2, 3, 1e-5, "ref.t translation")
	local rr = r.r
	check.quat(rr, 0, 0, 0, 1, 1e-5, "ref.r decomposed rotation")

	r.m = { s = { -1, 1, 1 } }
	check.vec(r.s, -1, -1, -1, 1e-5, "ref.s negative determinant negates all scales")
	check.quat(r.r, 1, 0, 0, 0, 1e-5, "ref.r negative determinant rotation is 180 around X")

	r.v = math3d.vector(1, 2, 3, 4)
	check.ok(type(r.v) == "table" and r.v.type == "v4" and r.v[1] == 1 and r.v[4] == 4, "ref.v returns value table")
	check.near(r[1], 1, 0, "ref numeric index read")
	r[2] = 9
	check.near(r[2], 9, 0, "ref numeric index write")
	r[3] = 8
	check.near(r[3], 8, 0, "ref numeric index write second")
	check.vec4(r.i, 1, 9, 8, 4, 0, "ref vector after writes")

	r.q = math3d.quaternion(0, 0, 0, 1)
	check.quat(r.i, 0, 0, 0, 1, 0, "ref quat assignment")
	local okp, p = pcall(function() return r.p end)
	check.ok(okp and type(p) == "userdata", "ref.p returns pointer for marked value")
	local cref = math3d.ref(math3d.constant "mat")
	check.throws(function() return cref.p end, "ref.p rejects constant ref")
	local iref = math3d.ref(math3d.vector())
	check.throws(function() return iref.p end, "ref.p rejects identity ref")
	local eref = math3d.ref()
	check.throws(function() return eref.p end, "ref.p rejects empty ref")

	local vref = math3d.ref(math3d.vector(4, 3, 2, 1))
	check.near(vref[1], 4, 0, "ref(vec) index 1")
	check.throws(function() vref.badkey = math3d.vector(1, 2, 3, 4) end, "ref rejects unknown set key")
	check.throws(function() vref[5] = 1 end, "ref index out of range")
end

-- ---------------------------------------------------------------- arrays / constants
do
	local arr = math3d.array_vector {
		{ 1, 2, 3, 4 },
		math3d.vector(5, 6, 7, 8),
	}
	check.ok(math3d.array_size(arr) == 2, "array_vector size")
	check.vec4(math3d.array_index(arr, 1), 1, 2, 3, 4, 0, "array_vector element 1")
	check.vec4(math3d.array_index(arr, 2), 5, 6, 7, 8, 0, "array_vector element 2")
	check.throws(function() math3d.array_index(arr, 3) end, "array_index out of range")
	check.throws(function() math3d.array_vector { print } end, "array_vector rejects non vector element")
	check.throws(function() math3d.array_vector {} end, "array_vector rejects empty table")
	check.throws(function() math3d.array_matrix {} end, "array_matrix rejects empty table")
	check.throws(function() math3d.array_quat {} end, "array_quat rejects empty table")
	check.throws(function() math3d.array_vector "" end, "array_vector rejects empty string")
	check.throws(function() math3d.constant_array("v4", {}) end, "constant_array rejects empty table")
	check.throws(function() math3d.array_vector("abc") end, "array_vector rejects non-multiple string length")
	check.throws(function() math3d.array_vector(string.rep("\0", 20)) end, "array_vector rejects trailing partial element bytes")
	check.throws(function() math3d.array_matrix(string.rep("\0", 65)) end, "array_matrix rejects trailing partial element bytes")
	check.ok(math3d.array_size(math3d.array_matrix(string.rep("\0", 64))) == 1, "array_matrix accepts exact single element string")

	local s = math3d.serialize(arr)
	check.ok(#s == 32, "serialize vector array length")
	local arr_from_s = math3d.array_vector(s)
	check.ok(math3d.array_size(arr_from_s) == 2, "array_vector from serialized string size")
	check.vec4(math3d.array_index(arr_from_s, 2), 5, 6, 7, 8, 0, "array_vector from serialized string value")

	local mats = math3d.array_matrix {
		math3d.matrix { t = { 1, 0, 0 } },
		math3d.matrix { s = 2 },
	}
	check.ok(math3d.array_size(mats) == 2, "array_matrix size")
	check.vec(math3d.index(math3d.array_index(mats, 1), 4), 1, 0, 0, 0, "array_matrix element translation")
	local qs = math3d.array_quat {
		math3d.quaternion(),
		math3d.quaternion(0, 0, 0, 1),
	}
	check.ok(math3d.array_size(qs) == 2, "array_quat size")
	check.quat(math3d.array_index(qs, 2), 0, 0, 0, 1, 0, "array_quat element")

	-- output ref into existing array memory
	local dst = math3d.array_matrix {
		math3d.matrix { t = { 1, 0, 0 } },
		math3d.matrix { t = { 2, 0, 0 } },
	}
	local dst_ref = math3d.array_matrix_ref(math3d.value_ptr(dst), 2)
	check.ok(math3d.array_size(dst_ref) == 2, "array_matrix_ref size")
	check.isequal(math3d.array_index(dst_ref, 2), math3d.array_index(dst, 2), 0, "array_matrix_ref shares memory")
	local dst_ref2 = math3d.array_matrix_ref(math3d.value_ptr(dst), 1, 1)
	check.vec(math3d.index(math3d.array_index(dst_ref2, 1), 4), 2, 0, 0, 0, "array_matrix_ref offset")
	math3d.mul_array(math3d.matrix { s = 3 }, dst, dst_ref)
	check.vec(math3d.index(math3d.array_index(dst, 1), 4), 3, 0, 0, 0, "mul_array updates array_matrix_ref target")

	-- constants
	local ca = math3d.constant_array("v4", { { 1, 2, 3, 4 }, { 5, 6, 7, 8 } })
	check.ok(math3d.array_size(ca) == 2, "constant_array size")
	check.vec4(math3d.array_index(ca, 2), 5, 6, 7, 8, 0, "constant_array value")
	check.isequal(math3d.constant_array("v4", { { 1, 2, 3, 4 }, { 5, 6, 7, 8 } }), ca, 0, "equal constant arrays share id")
	local cm = math3d.constant_array("mat", { math3d.matrix(), math3d.matrix { s = 2 } })
	check.ok(math3d.array_size(cm) == 2, "constant_array mat size")
	check.throws(function() math3d.constant_array("bad", {}) end, "constant_array rejects unknown type")

	-- new instance
	local ok, other = pcall(math3d.new)
	check.ok(ok and type(other) == "table" and type(other.vector) == "function", "math3d.new creates another instance")
	if ok and other then
		local ov = other.vector(1, 2, 3, 4)
		local x, y, z = other.index(ov, 1, 2, 3)
		check.ok(x == 1 and y == 2 and z == 3, "new instance works")
	end
end

-- ---------------------------------------------------------------- isequal / errors
do
	local v = math3d.vector(1, 2, 3, 4)
	check.ok(math3d.isequal(v, v) == true, "isequal identical id")
	check.ok(math3d.isequal(math3d.vector(1, 2, 3, 4), math3d.vector(1, 2, 3, 4)) == true, "isequal equal vectors")
	check.ok(math3d.isequal(math3d.vector(1, 2, 3, 4), math3d.vector(1, 2, 4, 4)) == false, "isequal different vectors")
	check.ok(math3d.isequal(math3d.quaternion(), math3d.quaternion()) == true, "isequal equal quats")
	check.ok(math3d.isequal(math3d.matrix(), math3d.matrix { s = 2 }) == false, "isequal different matrices")
	check.ok(math3d.isequal(math3d.vector(1, 2, 3, 4), math3d.quaternion()) == false, "isequal different types")
	local a = math3d.vector(1, 0, 0, 0)
	local b = math3d.vector(1.001, 0, 0, 0)
	check.ok(math3d.isequal(a, b, nil, 1e-2) == true, "isequal respects threshold (loose)")
	check.ok(math3d.isequal(a, b, nil, 1e-4) == false, "isequal respects threshold (tight)")
	local arrA = math3d.array_vector { { 1, 2, 3, 4 }, { 1, 2, 3, 4 } }
	local arrB = math3d.array_vector { { 1, 2, 3, 4 }, { 9, 9, 9, 9 } }
	check.ok(math3d.isequal(arrA, arrB) == false, "isequal compares all array elements")
	local arrOne = math3d.array_vector { { 1, 2, 3, 4 } }
	check.ok(math3d.isequal(arrA, arrOne) == false, "isequal compares array size")
	local vw0 = math3d.vector(1, 2, 3, 4)
	local vw1 = math3d.vector(1, 2, 3, 5)
	check.ok(math3d.isequal(vw0, vw1) == true, "isequal default ignores vec4 w")
	check.ok(math3d.isequal(vw0, vw1, nil) == true, "isequal nil ignores vec4 w")
	check.ok(math3d.isequal(vw0, vw1, true) == false, "isequal true compares vec4 w")
	local abA = math3d.aabb(math3d.vector(0, 0, 0), math3d.vector(1, 1, 1))
	local abB = math3d.aabb(math3d.vector(0, 0, 0), math3d.vector(2, 2, 2))
	check.ok(math3d.isequal(abA, abB) == false, "isequal compares full aabb xyz")
	check.throws(function() math3d.isequal(vw0, vw1, 1e-4) end, "isequal rejects numeric third argument")
	check.throws(function() math3d.isequal(vw0, vw1, false) end, "isequal rejects false third argument")

	check.throws(function() math3d.normalize(math3d.matrix()) end, "normalize rejects matrix")
	check.throws(function() math3d.inverse(math3d.constant "null") end, "inverse rejects null")
	check.throws(function() math3d.dot(math3d.vector(1, 2, 3, 4), math3d.matrix()) end, "dot rejects matrix")
	check.ok(math3d.array_size(math3d.matrix()) == 1, "array_size of a single object is 1")
end

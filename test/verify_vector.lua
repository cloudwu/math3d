local math3d = require "math3d"
local check = require "test.check"

print "=== verify vector / matrix ==="

local function flat_mat(id)
	local t = math3d.totable(id)
	local out = {}
	for i = 1, 16 do out[i] = t[i] end
	return out
end

-- ---------------------------------------------------------------- vectors
do
	check.isequal(math3d.vector(), math3d.constant "v4", 0, "vector() is identity v4")
	check.isequal(math3d.vector(1, 2, 3, 4), math3d.constant("v4", { 1, 2, 3, 4 }), 0, "vector(x,y,z,w)")
	check.vec(math3d.vector(1, 2, 3), 1, 2, 3, 1e-6, "vector(x,y,z) values")

	local v = math3d.vector(1, 2, 3, 4)
	check.vec4(math3d.vector(v, 7), 1, 2, 3, 7, 0, "vector(vec, w) keeps xyz and replaces w")
	check.vec4(math3d.vector(v, 4), 1, 2, 3, 4, 0, "vector(vec, same w) returns equal value")

	-- serialize / deserialize constructors
	local s = math3d.serialize(v)
	check.ok(#s == 16, "serialize vector length is 16")
	check.vec4(math3d.vector(s), 1, 2, 3, 4, 0, "vector(serialized) roundtrip")
	local q = math3d.quaternion(0, 0.5, 0, 0.8660254)
	local qs = math3d.serialize(q)
	check.ok(#qs == 16, "serialize quat length is 16")
	check.quat(math3d.quaternion(qs), 0, 0.5, 0, 0.8660254, 1e-5, "quaternion(serialized) roundtrip")
	local m = math3d.matrix { s = 2 }
	local ms = math3d.serialize(m)
	check.ok(#ms == 64, "serialize matrix length is 64")
	check.mat(math3d.matrix(ms), flat_mat(m), 0, "matrix(serialized) roundtrip")

	-- constant
	check.isequal(math3d.constant("v4", { 0, 0, 0, 1 }), math3d.constant "v4", 0, "constant v4 matches identity")
	check.vec(math3d.constant { type = "v4", 1, 2, 3, 4 }, 1, 2, 3, 1e-6, "constant table v4")
	check.throws(function() math3d.constant "unknown_type" end, "constant rejects unknown type")
end

-- arithmetic
do
	local a = math3d.vector(1, 2, 3, 4)
	local b = math3d.vector(4, 3, 2, 1)

	check.vec4(math3d.add(a, b), 5, 5, 5, 5, 0, "add(vec, vec)")
	check.vec4(math3d.add(1, a, 2), 4, 5, 6, 7, 0, "add(number, vec, number)")
	check.vec4(math3d.sub(a, b), -3, -1, 1, 3, 0, "sub(vec, vec)")
	check.vec4(math3d.sub(1, math3d.vector(2, 2, 2, 2)), -1, -1, -1, -1, 0, "sub(number, vec)")
	check.vec4(math3d.mul(a, b), 4, 6, 6, 4, 0, "mul(vec, vec) componentwise")
	check.vec4(math3d.mul(a, 2), 2, 4, 6, 8, 0, "mul(vec, number)")
	check.vec4(math3d.mul(2, a), 2, 4, 6, 8, 0, "mul(number, vec)")
	check.vec4(math3d.muladd(a, b, math3d.vector(1, 1, 1, 1)), 5, 7, 7, 5, 0, "muladd(vec, vec, vec)")
	check.vec4(math3d.muladd(2, a, 1), 3, 5, 7, 9, 0, "muladd(number, vec, number)")
	check.throws(function() math3d.add(a) end, "add needs at least 2 arguments")

	check.near(math3d.length(math3d.vector(3, 4, 0, 0)), 5, 1e-5, "length(vec)")
	check.near(math3d.length(math3d.vector(0, 0, 0), math3d.vector(3, 4, 0)), 5, 1e-5, "length(v1, v2) is distance")

	check.near(math3d.dot(math3d.vector(1, 2, 3, 0), math3d.vector(4, 5, 6, 0)), 32, 1e-5, "dot ignores w")
	check.vec(math3d.cross(math3d.vector(1, 0, 0, 0), math3d.vector(0, 1, 0, 0)), 0, 0, 1, 1e-6, "X cross Y = Z")
	check.vec(math3d.cross(math3d.vector(0, 1, 0, 0), math3d.vector(0, 0, 1, 0)), 1, 0, 0, 1e-6, "Y cross Z = X")
	check.vec(math3d.cross(math3d.vector(0, 0, 1, 0), math3d.vector(1, 0, 0, 0)), 0, 1, 0, 1e-6, "Z cross X = Y")
	check.near(math3d.index(math3d.cross(math3d.vector(1, 0, 0, 0), math3d.vector(0, 1, 0, 0)), 4), 0, 0, "cross result w is 0")

	check.vec(math3d.normalize(math3d.vector(3, 4, 0, 0)), 0.6, 0.8, 0, 1e-6, "normalize vec")
	check.near(math3d.length(math3d.normalize(math3d.vector(1, 2, 3, 0))), 1, 1e-5, "normalized vec length is 1")
	check.vec4(math3d.normalize(math3d.vector(3, 4, 0, 9)), 0.6, 0.8, 0, 9, 1e-6, "normalize vec keeps w")
	check.quat(math3d.normalize(math3d.quaternion(0, 2, 0, 0)), 0, 1, 0, 0, 1e-6, "normalize quat")
	check.throws(function() math3d.normalize(math3d.matrix()) end, "normalize rejects matrix")

	check.vec4(math3d.floor(math3d.vector(-1.2, 1.2, -0.5, 2.9)), -2, 1, -1, 2, 0, "floor")
	check.vec4(math3d.ceil(math3d.vector(-1.2, 1.2, -0.5, 2.9)), -1, 2, 0, 3, 0, "ceil")
	check.vec4(math3d.vec_abs(math3d.vector(-1, 2, -3, -4)), 1, 2, 3, 4, 0, "vec_abs")

	-- pow / log
	check.vec(math3d.pow(math3d.vector(0, 1, 2, 3)), 1, math.exp(1), math.exp(2), 1e-4, "pow(v) is exp")
	check.vec4(math3d.pow(math3d.vector(1, 2, 3, 4), 2), 2, 4, 8, 16, 1e-5, "pow(v, base)")
	local lg = math3d.log(math3d.vector(1, 2, 4, 8), 2)
	check.vec4(lg, 0, 1, 2, 3, 1e-5, "log(v, base)")
	check.near(math3d.index(math3d.log(math3d.vector(math.exp(1), 1, 1, 1)), 1), 1, 1e-5, "log(v) natural")

	check.vec4(math3d.reciprocal(math3d.vector(2, 4, 8, 3)), 0.5, 0.25, 0.125, 3, 1e-6, "reciprocal keeps w")

	-- component-wise min/max; default is 3D, true includes w
	local ma = math3d.vector(1, 5, 3, 5)
	local mb = math3d.vector(2, 2, 4, 4)
	check.vec4(math3d.min(ma, mb), 1, 2, 3, 0, 0, "min default operates on xyz")
	check.vec4(math3d.max(ma, mb), 2, 5, 4, 0, 0, "max default operates on xyz")
	check.vec4(math3d.min(ma, mb, true), 1, 2, 3, 4, 0, "min(v1, v2, true) includes w")
	check.vec4(math3d.max(ma, mb, true), 2, 5, 4, 5, 0, "max(v1, v2, true) includes w")

	check.near(math3d.vec_min(math3d.vector(1, 2, 3, 4)), 1, 0, "vec_min default xyz")
	check.near(math3d.vec_max(math3d.vector(1, 2, 3, 4)), 3, 0, "vec_max default xyz")
	check.near(math3d.vec_min(math3d.vector(1, 2, 3, -4), true), -4, 0, "vec_min with w")
	check.near(math3d.vec_max(math3d.vector(-1, -2, -3, -4), true), -1, 0, "vec_max of negative vector")

	local v0 = math3d.vector(0, 0, 0, 0)
	local v1 = math3d.vector(4, 8, 12, 16)
	check.vec4(math3d.lerp(v0, v1, 0.25), 1, 2, 3, 4, 1e-6, "lerp vector")
	check.throws(function() math3d.lerp(v0, math3d.quaternion(), 0.5) end, "lerp rejects mixed types")
end

-- ---------------------------------------------------------------- matrices
do
	local IDENTITY = {
		1, 0, 0, 0,
		0, 1, 0, 0,
		0, 0, 1, 0,
		0, 0, 0, 1,
	}
	local function trans(x, y, z)
		return math3d.matrix(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1)
	end

	check.identity_mat(math3d.matrix(), 0, "matrix() is identity")
	check.mat(math3d.matrix { s = 2 }, { 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 2, 0, 0, 0, 0, 1 }, 0, "matrix{s=2}")
	check.mat(math3d.matrix { t = { 1, 2, 3 } }, flat_mat(trans(1, 2, 3)), 0, "matrix{t=...}")
	check.identity_mat(math3d.matrix { s = { 1, 1, 1 } }, 0, "matrix with identity s is identity constant")
	check.isequal(math3d.matrix { s = 1, t = { 0, 0, 0 } }, math3d.constant "mat", 0, "identity table matrix equals identity")

	-- matrix from columns
	local c1 = math3d.vector(1, 2, 3, 4)
	local c2 = math3d.vector(5, 6, 7, 8)
	local c3 = math3d.vector(9, 10, 11, 12)
	local c4 = math3d.vector(13, 14, 15, 16)
	check.mat(math3d.matrix(c1, c2, c3, c4), { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }, 0, "matrix from 4 column vectors")
	check.isequal(math3d.matrix { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16 }, math3d.matrix(c1, c2, c3, c4), 0, "matrix table and matrix from cols agree")
	check.throws(function() math3d.matrix { 1, 2, 3 } end, "matrix table needs 16 or 0 fields")
	check.throws(function() math3d.matrix "bad" end, "matrix rejects malformed string")

	-- matrix from quaternion
	local qy = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }
	check.mat(math3d.matrix(qy), {
		0, 0, -1, 0,
		0, 1, 0, 0,
		1, 0, 0, 0,
		0, 0, 0, 1,
	}, 1e-5, "matrix(quat) rotates X to -Z")
	check.isequal(math3d.torotation(math3d.matrix(qy)), qy, 1e-5, "torotation(matrix(quat)) == quat")

	-- transpose / inverse
	local m = math3d.matrix(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16)
	check.mat(math3d.transpose(m), { 1, 5, 9, 13, 2, 6, 10, 14, 3, 7, 11, 15, 4, 8, 12, 16 }, 0, "transpose")
	check.isequal(math3d.transpose(math3d.transpose(m)), m, 0, "transpose twice is identity operation")

	local tr = trans(10, 20, 30)
	check.mat(math3d.inverse(tr), { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -10, -20, -30, 1 }, 1e-5, "inverse translation")
	local rot = math3d.matrix { s = { 2, 3, 4 }, r = qy, t = { 1, 2, 3 } }
	check.mat(math3d.mul(rot, math3d.inverse(rot)), IDENTITY, 1e-4, "inverse matrix product is identity")
	check.mat(math3d.mul(math3d.inverse(rot), rot), IDENTITY, 1e-4, "inverse matrix left product is identity")

	-- inverse_fast is for rigid transforms (rotation + translation)
	local rigid = math3d.matrix { r = qy, t = { 1, 2, 3 } }
	check.isequal(math3d.inverse_fast(rigid), math3d.inverse(rigid), 1e-4, "inverse_fast matches inverse on rigid transform")
	local look = math3d.lookat(math3d.vector(3, 4, 5, 1), math3d.vector(0, 0, 0, 1), math3d.vector(0, 1, 0, 0))
	check.isequal(math3d.inverse_fast(look), math3d.inverse(look), 1e-4, "inverse_fast matches inverse on lookat")

	-- multiplication
	check.isequal(math3d.mul(m, math3d.matrix()), m, 0, "mul by identity")
	check.isequal(math3d.mul(math3d.matrix(), m), m, 0, "identity mul")
	check.mat(math3d.mul(trans(1, 2, 3), trans(4, 5, 6)), flat_mat(trans(5, 7, 9)), 0, "translation matrices multiply")

	-- mul_array
	local arr = math3d.array_matrix {
		math3d.matrix { t = { 1, 0, 0 } },
		math3d.matrix { t = { 2, 0, 0 } },
		math3d.matrix { t = { 3, 0, 0 } },
	}
	local single = math3d.matrix { s = 2 }
	local mixed = math3d.mul_array(single, arr)
	check.ok(math3d.array_size(mixed) == 3, "mul_array result keeps array size")
	for i = 1, 3 do
		check.isequal(math3d.array_index(mixed, i), math3d.mul(single, math3d.array_index(arr, i)), 1e-5, "mul_array scalar*array element " .. i)
	end
	local rev = math3d.mul_array(arr, single)
	for i = 1, 3 do
		check.isequal(math3d.array_index(rev, i), math3d.mul(math3d.array_index(arr, i), single), 1e-5, "mul_array array*scalar element " .. i)
	end
	local arr2 = math3d.array_matrix {
		math3d.matrix { s = 2 },
		math3d.matrix { s = 3 },
		math3d.matrix { s = 4 },
	}
	local pair = math3d.mul_array(arr, arr2)
	for i = 1, 3 do
		check.isequal(math3d.array_index(pair, i), math3d.mul(math3d.array_index(arr, i), math3d.array_index(arr2, i)), 1e-5, "mul_array array*array element " .. i)
	end
	local ident_res = math3d.mul_array(math3d.matrix(), arr)
	for i = 1, 3 do
		check.isequal(math3d.array_index(ident_res, i), math3d.array_index(arr, i), 1e-5, "mul_array identity shortcut element " .. i)
	end

	local dst = math3d.array_matrix { math3d.matrix(), math3d.matrix() }
	local dst_ref = math3d.array_matrix_ref(math3d.value_ptr(dst), 2)
	local ret = math3d.mul_array(single, arr, dst_ref)
	check.ok(math3d.array_size(ret) == 2, "mul_array with output_ref is limited to output size")
	for i = 1, 2 do
		check.isequal(math3d.array_index(dst, i), math3d.mul(single, math3d.array_index(arr, i)), 1e-5, "mul_array writes output_ref element " .. i)
	end
	check.throws(function() math3d.mul_array(single, arr, math3d.matrix()) end, "mul_array output must be a matrix ref")

	-- srt / decomposition
	local q = math3d.quaternion { axis = math3d.normalize(math3d.vector(0.3, 0.5, 0.8, 0)), r = 1.2 }
	local srt = math3d.matrix { s = { 2, 3, 4 }, r = q, t = { 1, 2, 3 } }
	local s, r, t = math3d.srt(srt)
	check.isequal(math3d.matrix { s = s, r = r, t = t }, srt, 1e-4, "srt decomposition recomposes original matrix")
	check.vec(s, 2, 3, 4, 1e-4, "decompose scale")
	check.near(math3d.index(s, 4), 0, 0, "decomposed scale w is zero (not uninitialized)")
	local qx, qy, qz, qw = math3d.index(q, 1, 2, 3, 4)
	check.quat(r, qx, qy, qz, qw, 1e-4, "decompose rotation")
	check.vec(t, 1, 2, 3, 1e-4, "decompose translation")
	local tw = math3d.index(t, 4)
	check.ok(tw == 0 or tw == 1, "decomposed translation w is 0 or 1, got " .. tostring(tw))

	local neg = math3d.matrix { s = { -1, 1, 1 } }
	local sn, rn, tn = math3d.srt(neg)
	check.isequal(math3d.matrix { s = sn, r = rn, t = tn }, neg, 1e-5, "negative scale decomposition recomposes")
	check.near(math3d.index(sn, 4), 0, 0, "negative scale decomposition w is zero")
	check.ok(rn ~= nil, "negative scale decomposition returns quaternion")
	check.vec(sn, -1, -1, -1, 1e-5, "negative determinant decomposition negates all scales")
	check.quat(rn, 1, 0, 0, 0, 1e-5, "negative determinant decomposition rotation is 180 around X")

	local only_scale = math3d.matrix { s = { 2, 3, 4 } }
	local ss, rr, tt = math3d.srt(only_scale)
	check.vec(ss, 2, 3, 4, 1e-5, "scale-only decomposition scale")
	check.quat(rr, 0, 0, 0, 1, 1e-5, "scale-only decomposition rotation is identity")
	check.vec(tt, 0, 0, 0, 1e-5, "scale-only decomposition translation is zero")
	check.throws(function() math3d.srt(math3d.vector(1, 2, 3, 1)) end, "srt requires a matrix")

	-- set_index / set_columns / pack / totable
	check.mat(math3d.set_index(m, 2, math3d.vector(10, 20, 30, 40)),
		{ 1, 2, 3, 4, 10, 20, 30, 40, 9, 10, 11, 12, 13, 14, 15, 16 }, 0, "set_index matrix replaces column")
	check.vec4(math3d.set_index(math3d.vector(1, 2, 3, 4), 2, 9, 8), 1, 9, 8, 4, 0, "set_index vector replaces range")
	check.throws(function() math3d.set_index(math3d.vector(1, 2, 3, 4), 5, 1) end, "set_index out of range")

	local base = trans(1, 2, 3)
	check.mat(math3d.set_columns(base, math3d.vector(2, 0, 0, 0), nil, math3d.vector(0, 0, 5, 0)), {
		2, 0, 0, 0,
		0, 1, 0, 0,
		0, 0, 5, 0,
		1, 2, 3, 1,
	}, 0, "set_columns with nil keeps column")
	check.vec4(math3d.pack("dddd", 0x3f800000, 0x40000000, 0x40400000, 0x40800000), 1, 2, 3, 4, 0, "pack dddd")
	check.mat(math3d.pack("ffffffffffffffff", table.unpack(flat_mat(trans(1, 2, 3)))), flat_mat(trans(1, 2, 3)), 0, "pack 16 floats")
	check.throws(function() math3d.pack("fff", 1, 2, 3) end, "pack validates argument count")

	local tbl = math3d.totable(m)
	check.ok(tbl.type == "mat" and #tbl == 16 and tbl[1] == 1 and tbl[14] == 14, "totable matrix")
	local val = math3d.tovalue(m)
	check.ok(val.type == nil and val[1] == 1 and val[16] == 16, "tovalue omits type")
	check.ok(type(math3d.tostring(m)) == "string" and math3d.tostring(m):find("MAT", 1, true) ~= nil, "tostring matrix")
	local anyid = math3d.array_matrix { math3d.matrix(), math3d.matrix() }
	check.ok(tostring(math3d.tostring(anyid)):find("MAT%[2%]") ~= nil, "tostring matrix array contains size")
end

-- ---------------------------------------------------------------- transforms
do
	local qy = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }
	local tr = math3d.matrix { t = { 10, 0, 0 } }

	check.vec4(math3d.transform(tr, math3d.vector(1, 0, 0, 0), 0), 1, 0, 0, 0, 1e-6, "transform direction ignores translation")
	check.vec4(math3d.transform(tr, math3d.vector(1, 0, 0, 1), 1), 11, 0, 0, 1, 1e-6, "transform point applies translation")
	check.vec4(math3d.transform(tr, math3d.vector(1, 0, 0, 1), nil), 11, 0, 0, 1, 1e-6, "transform nil uses vector w")
	check.vec4(math3d.transform(qy, math3d.vector(1, 0, 0, 0), 0), 0, 0, -1, 0, 1e-5, "transform quat rotates vector")
	check.vec4(math3d.transform(math3d.matrix(qy), math3d.vector(1, 0, 0, 0), 0), 0, 0, -1, 0, 1e-5, "transform matrix rotates vector")
	check.throws(function() math3d.transform(tr, math3d.vector(1, 0, 0, 1)) end, "transform requires explicit w or nil")

	-- transformH: homogeneous divide by signed w
	check.vec4(math3d.transformH(tr, math3d.vector(1, 0, 0, 1)), 11, 0, 0, 1, 1e-6, "transformH translation")
	local negw = math3d.matrix(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, -1)
	check.vec4(math3d.transformH(negw, math3d.vector(2, 4, 6, 1)), -2, -4, -6, 1, 1e-6, "transformH divides by signed w")
	local posw = math3d.matrix(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 2)
	check.vec4(math3d.transformH(posw, math3d.vector(2, 4, 6, 1)), 1, 2, 3, 1, 1e-6, "transformH divides by w=2")

	-- lookat / lookto
	local eye = math3d.vector(1, 2, 3, 1)
	local dir = math3d.normalize(math3d.vector(1, -1, 1, 0))
	local up = math3d.vector(0, 1, 0, 0)
	local lookto = math3d.lookto(eye, dir, up)
	local lookat = math3d.lookat(eye, math3d.add(eye, dir), up)
	check.isequal(lookto, lookat, 1e-5, "lookat(eye, eye+dir) equals lookto(eye, dir)")
	check.vec4(math3d.transform(lookto, eye, 1), 0, 0, 0, 1, 1e-4, "lookto maps eye to origin")
	check.vec4(math3d.transform(lookto, math3d.add(eye, dir), 1), 0, 0, 1, 1, 1e-4, "lookto maps forward point to +Z")
	check.isequal(math3d.lookat(eye, math3d.add(eye, dir), nil), math3d.lookat(eye, math3d.add(eye, dir), up), 1e-5, "lookat nil up uses default up")

	-- direction helpers
	local vd = math3d.todirection(qy)
	check.vec(vd, 1, 0, 0, 1e-5, "todirection(quat) rotates +Z to +X")
	check.vec(math3d.todirection(math3d.matrix(qy)), 1, 0, 0, 1e-5, "todirection(mat) rotates +Z to +X")
	check.vec(math3d.forward_dir(math3d.matrix(qy)), 1, 0, 0, 1e-5, "forward_dir rotates +Z by matrix")
	local qr = math3d.torotation(vd)
	check.vec(math3d.transform(qr, math3d.vector(0, 0, 1, 0), 0), 1, 0, 0, 1e-5, "torotation(dir) maps +Z to dir")
	check.vec(math3d.todirection(qr), 1, 0, 0, 1e-5, "todirection(torotation(dir)) roundtrip")
	local target = math3d.normalize(math3d.vector(0.2, -0.4, 0.9, 0))
	local tx, ty, tz = math3d.index(target, 1, 2, 3)
	check.vec(math3d.transform(math3d.vectors_quat(math3d.vector(0, 0, 1, 0), target), math3d.vector(0, 0, 1, 0), 0),
		tx, ty, tz, 1e-4, "vectors_quat rotates first vector to second")
	check.isequal(math3d.vectors_quat(math3d.vector(0, 0, 1, 0), target), math3d.quaternion(math3d.vector(0, 0, 1, 0), target), 1e-5, "quaternion(a,b) equals vectors_quat")

	-- base_axes returns right then up, forming a right-handed-like LH basis: right x up = forward
	local fwd = math3d.normalize(math3d.vector(1, 1, 1, 0))
	local right, up2 = math3d.base_axes(fwd)
	check.vec(right, 0.70710678, 0, -0.70710678, 1e-4, "base_axes returns right first")
	check.vec(up2, -0.40824829, 0.81649658, -0.40824829, 1e-4, "base_axes returns up second")
	check.vec(math3d.cross(right, up2), 0.57735027, 0.57735027, 0.57735027, 1e-4, "base_axes right x up = forward")
	local rZ, uZ = math3d.base_axes(math3d.vector(0, 0, 1, 0))
	check.vec(rZ, 1, 0, 0, 1e-6, "base_axes(+Z) right is +X")
	check.vec(uZ, 0, 1, 0, 1e-6, "base_axes(+Z) up is +Y")
	local rY, uY = math3d.base_axes(math3d.vector { 0, 1, 0 })
	check.vec(rY, 1, 0, 0, 1e-6, "base_axes(+Y as table) right is +X")
	check.vec(uY, 0, 0, -1, 1e-6, "base_axes(+Y as table) up is -Z")
	local rY0, uY0 = math3d.base_axes(math3d.vector(0, 1, 0, 0))
	check.vec(rY0, 1, 0, 0, 1e-6, "base_axes(+Y w=0) right is +X")
	check.vec(uY0, 0, 0, -1, 1e-6, "base_axes(+Y w=0) up is -Z")
	local rNY, uNY = math3d.base_axes(math3d.vector(0, -1, 0, 0))
	check.vec(rNY, 1, 0, 0, 1e-6, "base_axes(-Y) right is +X")
	check.vec(uNY, 0, 0, 1, 1e-6, "base_axes(-Y) up is +Z")

	-- dir2radian
	local dirs = {
		{ 0, 0, 1 }, { 1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 },
		{ -1, 0, 0 }, { 0, 0, -1 }, { 0.3, -0.5, 0.8 },
	}
	for i, d in ipairs(dirs) do
		local dv = math3d.normalize(math3d.vector(d[1], d[2], d[3], 0))
		local rx, ry = math3d.dir2radian(dv)
		local qx = math3d.quaternion { axis = math3d.vector(1, 0, 0, 0), r = rx }
		local qy2 = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = ry }
		local rebuilt = math3d.transform(math3d.mul(qy2, qx), math3d.vector(0, 0, 1, 0), 0)
		local dx, dy, dz = math3d.index(dv, 1, 2, 3)
		check.vec(rebuilt, dx, dy, dz, 1e-4, "dir2radian reconstructs direction " .. i)
	end
end

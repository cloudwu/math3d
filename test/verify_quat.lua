local math3d = require "math3d"
local check = require "test.check"

print "=== verify quaternion ==="

local function qlength(id)
	local x, y, z, w = math3d.index(id, 1, 2, 3, 4)
	return math.sqrt(x * x + y * y + z * z + w * w)
end

local function rotate(q, x, y, z, w)
	return math3d.transform(q, math3d.vector(x, y, z, w or 0), 0)
end

local half = math.sin(math.pi / 4)

do
	-- constructors
	check.quat(math3d.quaternion(), 0, 0, 0, 1, 0, "quaternion() is identity")
	check.quat(math3d.quaternion(0, 0, 0, 1), 0, 0, 0, 1, 0, "quaternion(x,y,z,w)")
	check.quat(math3d.quaternion { 0, 0, 0, 1 }, 0, 0, 0, 1, 0, "quaternion table 4 values")
	check.isequal(math3d.quaternion(), math3d.constant "quat", 0, "quaternion() equals constant quat")

	check.quat(math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }, 0, half, 0, half, 1e-6, "quaternion from axis/angle")

	-- 3-element table and 3-vector are euler angles
	local euler = { 0.3, 0.4, 0.5 }
	local qtable = math3d.quaternion(euler)
	local qvec = math3d.quaternion(math3d.vector(euler[1], euler[2], euler[3], 0))
	check.isequal(qtable, qvec, 0, "quaternion{euler} equals quaternion(euler vector)")
	check.near(qlength(qtable), 1, 1e-5, "euler quaternion is unit length")

	-- from matrix
	local qy = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }
	local mat = math3d.matrix(qy)
	check.quat(math3d.quaternion(mat), 0, half, 0, half, 1e-5, "quaternion(matrix) roundtrip")

	-- from two vectors
	local a = math3d.vector(1, 0, 0, 0)
	local b = math3d.vector(0, 1, 0, 0)
	local qab = math3d.quaternion(a, b)
	check.vec(rotate(qab, 1, 0, 0), 0, 1, 0, 1e-5, "quaternion(a, b) rotates a to b")
	check.near(qlength(qab), 1, 1e-5, "quaternion(a, b) is unit")
	-- unnormalized inputs are handled
	check.vec(rotate(math3d.quaternion(math3d.vector(0, 0, 2, 0), math3d.vector(2, 0, 0, 0)), 0, 0, 1), 1, 0, 0, 1e-5, "quaternion(a,b) normalizes inputs")
	-- same direction
	local qsame = math3d.quaternion(math3d.vector(0, 0, 1, 0), math3d.vector(0, 0, 2, 0))
	check.vec(rotate(qsame, 0, 0, 1), 0, 0, 1, 1e-5, "quaternion(a,a) is identity rotation")
	-- opposite direction needs a valid 180 degree rotation
	local qopp = math3d.quaternion(math3d.vector(0, 0, 1, 0), math3d.vector(0, 0, -1, 0))
	check.near(qlength(qopp), 1, 1e-5, "antiparallel quaternion is unit")
	check.vec(rotate(qopp, 0, 0, 1), 0, 0, -1, 1e-5, "antiparallel quaternion maps a to -a")
	local qopp2 = math3d.quaternion(math3d.vector(1, 0, 0, 0), math3d.vector(-1, 0, 0, 0))
	check.vec(rotate(qopp2, 1, 0, 0), -1, 0, 0, 1e-5, "antiparallel quaternion (X) maps a to -a")
	check.throws(function()
		math3d.quaternion(math3d.matrix(), math3d.vector(1, 0, 0, 0))
	end, "quaternion(a,b) rejects matrix first argument")
	check.throws(function()
		math3d.quaternion(math3d.vector(1, 0, 0, 0), math3d.quaternion())
	end, "quaternion(a,b) rejects quaternion second argument")

	-- quaternion(vector) converts euler vector or quat; matrix converts to quat
	check.isequal(math3d.quaternion(qy), qy, 0, "quaternion(quat) returns quat")
	check.isequal(math3d.quaternion(math3d.vector(0.3, 0.4, 0.5, 0)), qtable, 0, "quaternion(euler vector)")
end

do
	-- arithmetic
	local qx = math3d.quaternion { axis = math3d.vector(1, 0, 0, 0), r = math.pi / 2 }
	local qy = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }

	check.isequal(math3d.mul(qx, math3d.quaternion()), qx, 0, "quat mul identity")
	check.isequal(math3d.mul(math3d.quaternion(), qx), qx, 0, "identity quat left mul")

	-- mul(q1, q2) applies q2 first, then q1
	local v = math3d.vector(1, 0, 0, 0)
	local combo = math3d.mul(qy, qx)
	check.vec(rotate(combo, 1, 0, 0), 0, 0, -1, 1e-5, "quat mul composition order")
	check.vec(math3d.transform(qy, math3d.transform(qx, v, 0), 0), 0, 0, -1, 1e-5, "nested transform matches mul")

	local inv = math3d.inverse(qy)
	check.quat(inv, 0, -half, 0, half, 1e-5, "inverse quat is conjugate")
	check.quat(math3d.mul(inv, qy), 0, 0, 0, 1, 1e-5, "quat * inverse(quat) is identity")
	check.quat(math3d.mul(qy, inv), 0, 0, 0, 1, 1e-5, "inverse(quat) * quat is identity")

	check.quat(math3d.normalize(math3d.quaternion(0, 3, 0, 4)), 0, 0.6, 0, 0.8, 1e-6, "normalize quat")

	-- transform quaternion preserves w
	check.vec4(math3d.transform(qy, math3d.vector(1, 0, 0, 0), 0), 0, 0, -1, 0, 1e-5, "quat transform direction")
	check.vec4(math3d.transform(qy, math3d.vector(1, 0, 0, 1), 1), 0, 0, -1, 1, 1e-5, "quat transform keeps w=1")
	check.vec4(math3d.transform(qy, math3d.vector(1, 0, 0, 1), nil), 0, 0, -1, 1, 1e-5, "quat transform nil keeps vector w")

	-- conversion
	local m = math3d.matrix(qy)
	check.mat(m, {
		0, 0, -1, 0,
		0, 1, 0, 0,
		1, 0, 0, 0,
		0, 0, 0, 1,
	}, 1e-5, "quat to matrix")
	check.quat(math3d.torotation(m), 0, half, 0, half, 1e-5, "matrix to quat")
	check.quat(math3d.torotation(m), 0, half, 0, half, 1e-5, "torotation(matrix)")
end

do
	-- interpolation
	local q0 = math3d.quaternion()
	local q90 = math3d.quaternion { axis = math3d.vector(0, 1, 0, 0), r = math.pi / 2 }

	check.quat(math3d.slerp(q0, q90, 0), 0, 0, 0, 1, 1e-5, "slerp at 0")
	check.quat(math3d.slerp(q0, q90, 1), 0, half, 0, half, 1e-5, "slerp at 1")
	check.quat(math3d.slerp(q0, q90, 0.5), 0, math.sin(math.pi / 8), 0, math.cos(math.pi / 8), 1e-5, "slerp midpoint")
	check.near(qlength(math3d.slerp(q0, q90, 0.3)), 1, 1e-5, "slerp result is unit")
	-- shortest path: negating endpoint gives same rotation and same slerp
	local q90n = math3d.quaternion(0, -half, 0, -half)
	check.quat(math3d.slerp(q0, q90n, 0.5), 0, math.sin(math.pi / 8), 0, math.cos(math.pi / 8), 1e-5, "slerp takes shortest path")
	-- identical endpoints
	check.quat(math3d.slerp(q90, q90, 0.5), 0, half, 0, half, 1e-5, "slerp with identical inputs")

	check.quat(math3d.lerp(q0, q90, 0.5), 0, half / 2, 0, 1 - (1 - half) / 2, 1e-5, "quat lerp is component wise")
	check.quat(math3d.lerp(q0, q90, 0), 0, 0, 0, 1, 1e-5, "quat lerp at 0")
	check.quat(math3d.lerp(q0, q90, 1), 0, half, 0, half, 1e-5, "quat lerp at 1")

	check.quat(math3d.nlerp(q0, q90, 0), 0, 0, 0, 1, 1e-5, "nlerp at 0")
	check.quat(math3d.nlerp(q0, q90, 1), 0, half, 0, half, 1e-5, "nlerp at 1")
	check.quat(math3d.nlerp(q0, q90, 0.5), 0, math.sin(math.pi / 8), 0, math.cos(math.pi / 8), 1e-5, "nlerp midpoint")
	check.near(qlength(math3d.nlerp(q0, q90, 0.3)), 1, 1e-5, "nlerp result is unit")
	check.quat(math3d.nlerp(q0, q90n, 0.5), 0, math.sin(math.pi / 8), 0, math.cos(math.pi / 8), 1e-5, "nlerp takes shortest path")
	check.quat(math3d.nlerp(q90, q90, 0.5), 0, half, 0, half, 1e-5, "nlerp with identical inputs")
end

do
	-- quat <-> euler roundtrip
	local cases = {
		{ 0.3, 0.4, 0.5 },
		{ -0.7, 0.2, 1.1 },
		{ 0.6, -1.0, -0.4 },
	}
	for i, e in ipairs(cases) do
		local q = math3d.quaternion(e)
		local out = math3d.quat2euler(q)
		local ex, ey, ez = math3d.index(out, 1, 2, 3)
		local back = math3d.quaternion { ex, ey, ez }
		check.isequal(back, q, 1e-4, "quat2euler roundtrip case " .. i)
	end
	check.near(math3d.index(math3d.quat2euler(math3d.quaternion { 0.3, 0.4, 0.5 }), 4), 0, 0, "quat2euler result w is 0")

	-- near gimbal lock precision: pitch 85 degrees must not snap to 90
	local pitch = math.rad(85)
	local q85 = math3d.quaternion { pitch, 0, 0 }
	local e85 = math3d.quat2euler(q85)
	local px, py, pz = math3d.index(e85, 1, 2, 3)
	check.near(math.deg(px), 85, 0.01, "quat2euler keeps 85 degree pitch")
	local q85b = math3d.quaternion { px, py, pz }
	check.isequal(q85b, q85, 1e-4, "quat2euler roundtrip at 85 degree pitch")

	-- exact gimbal lock (pitch 90 degrees) still roundtrips
	local q90g = math3d.quaternion { math.rad(90), 0, 0 }
	local e90 = math3d.quat2euler(q90g)
	local gx, gy, gz = math3d.index(e90, 1, 2, 3)
	local q90b = math3d.quaternion { gx, gy, gz }
	check.isequal(q90b, q90g, 1e-4, "quat2euler roundtrip at 90 degree pitch")
end

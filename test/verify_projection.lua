local math3d = require "math3d"
local check = require "test.check"

print "=== verify projection ==="

local function ndc(mat, x, y, z)
	local p = math3d.transform(mat, math3d.vector(x, y, z, 1), 1)
	local cx, cy, cz, cw = math3d.index(p, 1, 2, 3, 4)
	return cx / cw, cy / cw, cz / cw, cw
end

local function check_ndc(mat, x, y, z, ex, ey, ez, eps, msg)
	local nx, ny, nz = ndc(mat, x, y, z)
	check.near(nx, ex, eps, msg .. " ndc.x")
	check.near(ny, ey, eps, msg .. " ndc.y")
	check.near(nz, ez, eps, msg .. " ndc.z")
end

-- perspectiveLH, ZO (0..1) default
do
	local n, f = 1, 100
	local proj = math3d.projmat { fov = 90, aspect = 1, n = n, f = f }
	check_ndc(proj, 0, 0, n, 0, 0, 0, 1e-4, "perspective ZO near")
	check_ndc(proj, 0, 0, f, 0, 0, 1, 1e-4, "perspective ZO far")
	check_ndc(proj, n, n, n, 1, 1, 0, 1e-4, "perspective ZO corner at near")
	check_ndc(proj, f, f, f, 1, 1, 1, 1e-4, "perspective ZO corner at far")

	-- aspect ratio
	local proj2 = math3d.projmat { fov = 90, aspect = 2, n = n, f = f }
	check_ndc(proj2, 2 * n, n, n, 1, 1, 0, 1e-4, "perspective aspect scales x")

	-- invert z (reversed depth): near->1, far->0
	local inv = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, true)
	check_ndc(inv, 0, 0, n, 0, 0, 1, 1e-4, "perspective reversed Z near")
	check_ndc(inv, 0, 0, f, 0, 0, 0, 1e-4, "perspective reversed Z far")
	check_ndc(inv, n, n, n, 1, 1, 1, 1e-4, "perspective reversed Z corner")

	-- infinite far, ZO
	local inf_zo = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, false, true)
	check_ndc(inf_zo, 0, 0, n, 0, 0, 0, 1e-4, "perspective infinite far ZO near")
	check_ndc(inf_zo, 0, 0, 10, 0, 0, 1 - n / 10, 1e-4, "perspective infinite far ZO mid")
	check_ndc(inf_zo, 0, 0, 1000, 0, 0, 1 - n / 1000, 1e-4, "perspective infinite far ZO far")

	-- infinite far, ZO reversed
	local inf_zo_rev = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, true, true)
	check_ndc(inf_zo_rev, 0, 0, n, 0, 0, 1, 1e-3, "perspective infinite far ZO reversed near")
	check_ndc(inf_zo_rev, 0, 0, 10, 0, 0, n / 10, 1e-4, "perspective infinite far ZO reversed mid")

	-- infinite far, homogeneous depth (-1..1)
	math3d.set_homogeneous_depth(true)
	local inf_no = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, false, true)
	check_ndc(inf_no, 0, 0, n, 0, 0, -1, 1e-4, "perspective infinite far homogeneous near")
	check_ndc(inf_no, 0, 0, 10, 0, 0, 1 - 2 * n / 10, 1e-4, "perspective infinite far homogeneous mid")

	local inf_no_rev = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, true, true)
	check_ndc(inf_no_rev, 0, 0, n, 0, 0, 1, 1e-4, "perspective infinite far homogeneous reversed near")
	check_ndc(inf_no_rev, 0, 0, 10, 0, 0, -1 + 2 * n / 10, 1e-4, "perspective infinite far homogeneous reversed mid")
	math3d.set_homogeneous_depth(false)
end

-- perspectiveLH, homogeneous depth finite
do
	math3d.set_homogeneous_depth(true)
	local n, f = 1, 100
	local proj = math3d.projmat { fov = 90, aspect = 1, n = n, f = f }
	check_ndc(proj, 0, 0, n, 0, 0, -1, 1e-4, "perspective homogeneous near")
	check_ndc(proj, 0, 0, f, 0, 0, 1, 1e-4, "perspective homogeneous far")
	check_ndc(proj, n, n, n, 1, 1, -1, 1e-4, "perspective homogeneous near corner")

	local inv = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, true)
	check_ndc(inv, 0, 0, n, 0, 0, 1, 1e-4, "perspective homogeneous reversed near")
	check_ndc(inv, 0, 0, f, 0, 0, -1, 1e-4, "perspective homogeneous reversed far")
	math3d.set_homogeneous_depth(false)
end

-- frustumLH
do
	local n, f = 1, 100
	local fr = { l = -1, r = 1, b = -1, t = 1, n = n, f = f }
	local proj = math3d.projmat(fr)
	check_ndc(proj, 0, 0, n, 0, 0, 0, 1e-4, "frustum ZO near")
	check_ndc(proj, 0, 0, f, 0, 0, 1, 1e-4, "frustum ZO far")
	check_ndc(proj, 1, 1, n, 1, 1, 0, 1e-4, "frustum ZO near corner")
	check_ndc(proj, f, f, f, 1, 1, 1, 1e-4, "frustum ZO far corner")

	local inv = math3d.projmat(fr, true)
	check_ndc(inv, 0, 0, n, 0, 0, 1, 1e-4, "frustum reversed near")
	check_ndc(inv, 0, 0, f, 0, 0, 0, 1e-4, "frustum reversed far")
	check_ndc(inv, 1, 1, n, 1, 1, 1, 1e-4, "frustum reversed near corner")
	check_ndc(inv, f, f, f, 1, 1, 0, 1e-4, "frustum reversed far corner")

	-- off-center frustum
	local off = math3d.projmat { l = 2, r = 4, b = 1, t = 3, n = n, f = f }
	check_ndc(off, 2 * n, 1 * n, n, -1, -1, 0, 1e-4, "off-center frustum bottom-left")
	check_ndc(off, 4 * n, 3 * n, n, 1, 1, 0, 1e-4, "off-center frustum top-right")

	math3d.set_homogeneous_depth(true)
	local hom = math3d.projmat(fr)
	check_ndc(hom, 0, 0, n, 0, 0, -1, 1e-4, "frustum homogeneous near")
	check_ndc(hom, 0, 0, f, 0, 0, 1, 1e-4, "frustum homogeneous far")
	check_ndc(hom, n, n, n, 1, 1, -1, 1e-4, "frustum homogeneous near corner")
	math3d.set_homogeneous_depth(false)
end

-- orthoLH
do
	local n, f = 1, 100
	local o = { l = -1, r = 1, b = -1, t = 1, n = n, f = f, ortho = true }
	local proj = math3d.projmat(o)
	check_ndc(proj, 1, 1, n, 1, 1, 0, 1e-4, "ortho ZO near")
	check_ndc(proj, -1, -1, f, -1, -1, 1, 1e-4, "ortho ZO far")
	check_ndc(proj, 0, 0, (n + f) / 2, 0, 0, 0.5, 1e-4, "ortho ZO midpoint")

	local inv = math3d.projmat(o, true)
	check_ndc(inv, 1, 1, n, 1, 1, 1, 1e-4, "ortho reversed near")
	check_ndc(inv, -1, -1, f, -1, -1, 0, 1e-4, "ortho reversed far")

	math3d.set_homogeneous_depth(true)
	local hom = math3d.projmat(o)
	check_ndc(hom, 0, 0, n, 0, 0, -1, 1e-4, "ortho homogeneous near")
	check_ndc(hom, 0, 0, f, 0, 0, 1, 1e-4, "ortho homogeneous far")
	local hom_inv = math3d.projmat(o, true)
	check_ndc(hom_inv, 0, 0, n, 0, 0, 1, 1e-4, "ortho homogeneous reversed near")
	check_ndc(hom_inv, 0, 0, f, 0, 0, -1, 1e-4, "ortho homogeneous reversed far")
	math3d.set_homogeneous_depth(false)

	-- off-center ortho
	local off = math3d.projmat { l = 2, r = 4, b = -1, t = 3, n = 0, f = 2, ortho = true }
	check_ndc(off, 2, -1, 0, -1, -1, 0, 1e-4, "ortho off-center near corner")
	check_ndc(off, 4, 3, 2, 1, 1, 1, 1e-4, "ortho off-center far corner")
	check.throws(function() math3d.projmat(nil) end, "projmat requires a table")
end

-- frustum points / planes
do
	local n, f = 1, 100
	local proj = math3d.projmat { fov = 90, aspect = 1, n = n, f = f }
	local pts = math3d.frustum_points(proj)
	check.ok(math3d.array_size(pts) == 8, "frustum_points returns 8 points")
	for i = 1, 8 do
		local p = math3d.array_index(pts, i)
		local x, y, z = math3d.index(p, 1, 2, 3)
		local nx, ny, nz = ndc(proj, x, y, z)
		check.ok(math.abs(math.abs(nx) - 1) < 1e-4 and math.abs(math.abs(ny) - 1) < 1e-4, "frustum point " .. i .. " at ndc xy corner")
		check.ok(math.abs(nz) < 1e-4 or math.abs(nz - 1) < 1e-4, "frustum point " .. i .. " at near or far plane")
		check.near(math3d.index(p, 4), 1, 0, "frustum point " .. i .. " w is 1")
	end
	local aabb = math3d.minmax(pts)
	local minv = math3d.array_index(aabb, 1)
	local maxv = math3d.array_index(aabb, 2)
	check.vec(minv, -100, -100, 1, 1e-3, "frustum points bbox min")
	check.vec(maxv, 100, 100, 100, 1e-3, "frustum points bbox max")
	check.near(math3d.index(minv, 4), 0, 0, "frustum points bbox min w is 0")
	check.near(math3d.index(maxv, 4), 0, 0, "frustum points bbox max w is 0")

	-- homogeneous depth must describe the same physical frustum
	math3d.set_homogeneous_depth(true)
	local hproj = math3d.projmat { fov = 90, aspect = 1, n = n, f = f }
	local hpts = math3d.frustum_points(hproj)
	local haabb = math3d.minmax(hpts)
	check.vec(math3d.array_index(haabb, 1), -100, -100, 1, 1e-3, "homogeneous frustum points bbox min")
	check.vec(math3d.array_index(haabb, 2), 100, 100, 100, 1e-3, "homogeneous frustum points bbox max")

	-- planes must place the same points inside/on the frustum
	local hnf = math3d.frustum_points(hproj, -1, 1)
	for i = 1, 8 do
		check.isequal(math3d.array_index(hnf, i), math3d.array_index(hpts, i), 1e-4, "homogeneous frustum_points(m, -1, 1) point " .. i)
	end
	local planes = math3d.frustum_planes(hproj)
	check.ok(math3d.array_size(planes) == 6, "frustum_planes returns 6 planes")
	for i = 1, 8 do
		local p = math3d.array_index(hpts, i)
		check.ok(math3d.frustum_test_point(planes, p) >= 0, "homogeneous frustum corner " .. i .. " inside planes")
	end
	check.ok(math3d.frustum_test_point(planes, math3d.vector(0, 0, 10, 1)) > 0, "homogeneous point inside frustum")
	check.ok(math3d.frustum_test_point(planes, math3d.vector(0, 0, 0.5, 1)) < 0, "homogeneous point before near plane")
	check.ok(math3d.frustum_test_point(planes, math3d.vector(0, 0, 200, 1)) < 0, "homogeneous point beyond far plane")
	math3d.set_homogeneous_depth(false)

	-- default ZO planes
	local zplanes = math3d.frustum_planes(proj)
	check.ok(math3d.frustum_test_point(zplanes, math3d.vector(0, 0, 10, 1)) > 0, "ZO point inside frustum")
	check.ok(math3d.frustum_test_point(zplanes, math3d.vector(0, 0, 0.5, 1)) < 0, "ZO point before near plane")
	check.ok(math3d.frustum_test_point(zplanes, math3d.vector(0, 0, 200, 1)) < 0, "ZO point beyond far plane")
	check.ok(math3d.frustum_test_point(zplanes, math3d.vector(100, 0, 10, 1)) < 0, "ZO point outside side plane")
	check.ok(math3d.frustum_test_point(zplanes, math3d.vector(0, 0, n, 1)) == 0, "ZO point on near plane")
	local one_plane = math3d.plane(math3d.vector(0, 1, 0, 0), 0)
	local five_planes = math3d.array_vector { one_plane, one_plane, one_plane, one_plane, one_plane }
	local extra_plane = math3d.plane(math3d.vector(0, 1, 0, 0), 100)
	local seven_planes = math3d.array_vector {
		math3d.array_index(zplanes, 1), math3d.array_index(zplanes, 2), math3d.array_index(zplanes, 3),
		math3d.array_index(zplanes, 4), math3d.array_index(zplanes, 5), math3d.array_index(zplanes, 6),
		extra_plane,
	}
	local ptest = math3d.vector(0, 0, 10, 1)
	check.throws(function() math3d.frustum_test_point(five_planes, ptest) end,
		"frustum_test_point rejects fewer than 6 planes")
	check.ok(math3d.frustum_test_point(seven_planes, ptest) == math3d.frustum_test_point(zplanes, ptest),
		"frustum_test_point uses only first 6 planes")

	-- frustum_points(m, n, f) uses explicit ndc near/far
	local nf = math3d.frustum_points(proj, 0, 1)
	for i = 1, 8 do
		check.isequal(math3d.array_index(nf, i), math3d.array_index(pts, i), 1e-4, "frustum_points(m, 0, 1) point " .. i)
	end

	local inv = math3d.projmat({ fov = 90, aspect = 1, n = n, f = f }, true)
	local ipts = math3d.frustum_points(inv)
	local iaabb = math3d.minmax(ipts)
	check.vec(math3d.array_index(iaabb, 1), -100, -100, 1, 1e-3, "reversed-z frustum points bbox min")
	check.vec(math3d.array_index(iaabb, 2), 100, 100, 100, 1e-3, "reversed-z frustum points bbox max")
end

-- frustum vs aabb
do
	local proj = math3d.projmat { ortho = true, l = -1, r = 1, b = -1, t = 1, n = 0, f = 2 }
	local planes = math3d.frustum_planes(proj)
	local function box(x0, y0, z0, x1, y1, z1)
		return math3d.aabb(math3d.vector(x0, y0, z0), math3d.vector(x1, y1, z1))
	end
	check.ok(math3d.frustum_intersect_aabb(planes, box(-0.5, -0.5, 0.5, 0.5, 0.5, 1.5)) > 0, "aabb inside frustum")
	check.ok(math3d.frustum_intersect_aabb(planes, box(-0.5, -0.5, -1, 0.5, 0.5, 3)) == 0, "aabb straddles frustum")
	check.ok(math3d.frustum_intersect_aabb(planes, box(3, 3, 0, 4, 4, 1)) < 0, "aabb outside frustum")
	check.ok(math3d.frustum_intersect_aabb(planes, box(5, 5, 5, 6, 6, 6)) < 0, "aabb far away")

	local list = {
		box(-0.5, -0.5, 0.5, 0.5, 0.5, 1.5), -- visible
		box(5, 5, 5, 6, 6, 6), -- invisible
		box(-0.5, -0.5, -1, 0.5, 0.5, 3), -- visible (straddle)
		box(-5, -5, -5, -4, -4, -4), -- invisible
	}
	local visible = math3d.frustum_intersect_aabb_list(planes, list)
	check.ok(#visible == 2 and visible[1] == 1 and visible[2] == 3, "frustum_intersect_aabb_list visible indices")
	local hidden = math3d.frustum_intersect_aabb_list(planes, list, true)
	check.ok(#hidden == 2 and hidden[1] == 2 and hidden[2] == 4, "frustum_intersect_aabb_list not-visible indices")

	-- intersect points
	local inner = box(-0.5, -0.5, 0.5, 0.5, 0.5, 1.5)
	local ips = math3d.frustum_aabb_intersect_points(proj, inner)
	check.ok(math3d.array_size(ips) == 8, "aabb inside frustum returns 8 intersect points")
	for i = 1, math3d.array_size(ips) do
		local p = math3d.array_index(ips, i)
		check.ok(math3d.aabb_test_point(inner, p) >= 0, "aabb-inside point " .. i .. " is inside aabb")
		check.ok(math3d.frustum_test_point(planes, p) >= 0, "aabb-inside point " .. i .. " is inside frustum")
	end
	local disjoint = box(10, 10, 10, 11, 11, 11)
	check.isnull(math3d.frustum_aabb_intersect_points(proj, disjoint), "disjoint aabb has no intersect points")

	local partial = box(-0.5, -0.5, -0.5, 1.5, 1.5, 1.5)
	local ppts = math3d.frustum_aabb_intersect_points(proj, partial)
	local count = math3d.array_size(ppts)
	check.ok(count > 0, "partial aabb returns intersect points")
	for i = 1, count do
		local p = math3d.array_index(ppts, i)
		check.ok(math3d.aabb_test_point(partial, p) >= 0, "partial point " .. i .. " inside aabb")
		local in_plane = math3d.frustum_test_point(planes, p)
		check.ok(in_plane >= -1e-5, "partial point " .. i .. " inside frustum (got " .. in_plane .. ")")
	end
end

-- flags
do
	math3d.set_homogeneous_depth(true)
	check.ok(math3d.get_homogeneous_depth() == true, "set/get homogeneous depth")
	math3d.set_homogeneous_depth(false)
	check.ok(math3d.get_homogeneous_depth() == false, "clear homogeneous depth")
	math3d.set_origin_bottom_left(true)
	check.ok(math3d.get_origin_bottom_left() == true, "set/get origin bottom left")
	math3d.set_origin_bottom_left(false)
	check.ok(math3d.get_origin_bottom_left() == false, "clear origin bottom left")
end

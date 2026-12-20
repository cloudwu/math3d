local math3d = require "math3d"
local check = require "test.check"

print "=== verify aabb / ray / plane ==="

local function box(x0, y0, z0, x1, y1, z1)
	return math3d.aabb(math3d.vector(x0, y0, z0), math3d.vector(x1, y1, z1))
end

local function corner(aabb, i)
	return math3d.array_index(math3d.aabb_points(aabb), i)
end

local function w_at(id, i)
	return math3d.index(math3d.array_index(id, i), 4)
end

local function is_matrix_equal(a, b)
	local ok, res = pcall(math3d.isequal, a, b, nil, 1e-5)
	return ok and res == true
end

-- ---------------------------------------------------------------- aabb
do
	local empty = math3d.aabb()
	check.ok(math3d.aabb_isvalid(empty) == false, "empty aabb is invalid")

	local ab = box(-1, -2, -3, 4, 5, 6)
	check.ok(math3d.aabb_isvalid(ab) == true, "normal aabb is valid")
	check.vec(math3d.array_index(ab, 1), -1, -2, -3, 0, "aabb min corner")
	check.vec(math3d.array_index(ab, 2), 4, 5, 6, 0, "aabb max corner")
	check.throws(function() math3d.aabb(math3d.vector(2, 0, 0), math3d.vector(1, 0, 0)) end, "aabb requires min <= max")

	-- construct from point list
	local pts = {
		math3d.vector(1, 0, -1, 1),
		math3d.vector(1, 2, -1, 1),
		math3d.vector(1, 4, -5, 1),
		math3d.vector(-2, 0, -1, 1),
	}
	local from_points = math3d.aabb(pts)
	local mm = math3d.minmax(pts)
	check.vec(math3d.array_index(from_points, 1), -2, 0, -5, 0, "aabb(points) min")
	check.vec(math3d.array_index(from_points, 2), 1, 4, -1, 0, "aabb(points) max")
	check.vec(math3d.array_index(mm, 1), -2, 0, -5, 1e-5, "minmax(points) min")
	check.vec(math3d.array_index(mm, 2), 1, 4, -1, 1e-5, "minmax(points) max")
	check.near(w_at(mm, 1), 0, 0, "minmax min w is 0")
	check.near(w_at(mm, 2), 0, 0, "minmax max w is 0")
	check.near(w_at(from_points, 1), 0, 0, "aabb(points) min w is 0")
	check.near(w_at(from_points, 2), 0, 0, "aabb(points) max w is 0")

	-- minmax with transform
	local tpts = { math3d.vector(1, 0, 0, 1), math3d.vector(0, 2, 0, 1) }
	local tmm = math3d.minmax(tpts, math3d.matrix { s = 2, t = { 1, 0, 0 } })
	check.vec(math3d.array_index(tmm, 1), 1, 0, 0, 1e-5, "minmax(points, transform) min")
	check.vec(math3d.array_index(tmm, 2), 3, 4, 0, 1e-5, "minmax(points, transform) max")
	check.near(w_at(tmm, 1), 0, 0, "minmax(points, transform) min w is 0")
	check.near(w_at(tmm, 2), 0, 0, "minmax(points, transform) max w is 0")

	-- aabb table format in api arguments
	check.ok(math3d.aabb_test_point({ -1, -1, -1, 1, 1, 1 }, math3d.vector(0, 0, 0, 1)) == 1, "aabb table {min, max} accepted")

	-- points
	local points = math3d.aabb_points(ab)
	check.ok(math3d.array_size(points) == 8, "aabb_points returns 8 corners")
	check.vec(math3d.array_index(points, 1), -1, -2, -3, 0, "aabb point lbn")
	check.vec(math3d.array_index(points, 2), -1, 5, -3, 0, "aabb point ltn")
	check.vec(math3d.array_index(points, 3), 4, -2, -3, 0, "aabb point rbn")
	check.vec(math3d.array_index(points, 4), 4, 5, -3, 0, "aabb point rtn")
	check.vec(math3d.array_index(points, 5), -1, -2, 6, 0, "aabb point lbf")
	check.vec(math3d.array_index(points, 6), -1, 5, 6, 0, "aabb point ltf")
	check.vec(math3d.array_index(points, 7), 4, -2, 6, 0, "aabb point rbf")
	check.vec(math3d.array_index(points, 8), 4, 5, 6, 0, "aabb point rtf")
	for i = 1, 8 do
		check.near(w_at(points, i), 1, 0, "aabb point w is 1 [" .. i .. "]")
	end

	check.vec(math3d.points_center(points), 1.5, 1.5, 1.5, 1e-5, "points_center of aabb corners")
	local paabb = math3d.points_aabb(points)
	check.vec(math3d.array_index(paabb, 1), -1, -2, -3, 1e-5, "points_aabb min")
	check.vec(math3d.array_index(paabb, 2), 4, 5, 6, 1e-5, "points_aabb max")
	check.near(w_at(paabb, 1), 0, 0, "points_aabb min w is 0")
	check.near(w_at(paabb, 2), 0, 0, "points_aabb max w is 0")

	-- center / extents
	local center, ext = math3d.aabb_center_extents(ab)
	check.vec(center, 1.5, 1.5, 1.5, 1e-5, "aabb center")
	check.vec(ext, 2.5, 3.5, 4.5, 1e-5, "aabb extents")
	check.near(math3d.index(center, 4), 0, 0, "aabb center w is 0")
	check.near(math3d.index(ext, 4), 0, 0, "aabb extents w is 0")

	-- expand
	local ex = math3d.aabb_expand(ab, math3d.vector(1, 2, 3, 0))
	check.vec(math3d.array_index(ex, 1), -2, -4, -6, 0, "aabb_expand min")
	check.vec(math3d.array_index(ex, 2), 5, 7, 9, 0, "aabb_expand max")
	check.near(w_at(ex, 1), 0, 0, "aabb_expand min w is 0")
	check.near(w_at(ex, 2), 0, 0, "aabb_expand max w is 0")

	-- point test
	check.ok(math3d.aabb_test_point(ab, math3d.vector(0, 0, 0, 1)) == 1, "aabb_test_point inside")
	check.ok(math3d.aabb_test_point(ab, math3d.vector(-1, 0, 0, 1)) == 0, "aabb_test_point on face")
	check.ok(math3d.aabb_test_point(ab, math3d.vector(4, 5, 6, 1)) == 0, "aabb_test_point on corner")
	check.ok(math3d.aabb_test_point(ab, math3d.vector(5, 0, 0, 1)) == -1, "aabb_test_point outside")

	-- planes
	local planes = math3d.aabb_planes(ab)
	check.ok(math3d.array_size(planes) == 6, "aabb_planes returns 6 planes")
	for i = 1, 6 do
		local pl = math3d.array_index(planes, i)
		check.ok(math3d.point2plane(math3d.vector(1.5, 1.5, 1.5, 1), pl) > 0, "aabb center in front of plane " .. i)
		local outside = {
			math3d.vector(-2, 1.5, 1.5, 1),
			math3d.vector(5, 1.5, 1.5, 1),
			math3d.vector(1.5, -3, 1.5, 1),
			math3d.vector(1.5, 6, 1.5, 1),
			math3d.vector(1.5, 1.5, -4, 1),
			math3d.vector(1.5, 1.5, 7, 1),
		}
		check.ok(math3d.plane_test_point(pl, outside[i]) < 0, "outside point behind plane " .. i)
		local on = corner(ab, 1)
		local ok = true
		for j = 1, 6 do
			if math3d.plane_test_point(math3d.array_index(planes, j), on) < 0 then ok = false end
		end
		check.ok(ok, "aabb corner satisfies all planes")
	end

	-- merge
	local a = box(-1, 0, 0, 0, 2, 3)
	local b = box(-20, 31, 5, 1, 32, 36)
	local merged = math3d.aabb_merge(a, b)
	check.vec(math3d.array_index(merged, 1), -20, 0, 0, 1e-5, "aabb_merge min")
	check.vec(math3d.array_index(merged, 2), 1, 32, 36, 1e-5, "aabb_merge max")
	local merged2 = math3d.aabb_merge(b, a)
	check.vec(math3d.array_index(merged2, 1), -20, 0, 0, 1e-5, "aabb_merge is symmetric min")
	check.vec(math3d.array_index(merged2, 2), 1, 32, 36, 1e-5, "aabb_merge is symmetric max")
	local merged_empty = math3d.aabb_merge(math3d.aabb(), a)
	check.vec(math3d.array_index(merged_empty, 1), -1, 0, 0, 1e-5, "aabb_merge with invalid aabb min")
	check.vec(math3d.array_index(merged_empty, 2), 0, 2, 3, 1e-5, "aabb_merge with invalid aabb max")
	check.vec(math3d.array_index(math3d.aabb_merge(a, box(-5, -5, -5, -4, -4, -4)), 1), -5, -5, -5, 1e-5, "aabb_merge disjoint min")
	check.near(w_at(merged, 1), 0, 0, "aabb_merge min w is 0")
	check.near(w_at(merged, 2), 0, 0, "aabb_merge max w is 0")
	check.near(w_at(merged_empty, 1), 0, 0, "aabb_merge with empty min w is 0")
	check.near(w_at(merged_empty, 2), 0, 0, "aabb_merge with empty max w is 0")
	local dirty_aabb = math3d.array_vector { math3d.vector(0, 0, 0, 1), math3d.vector(2, 2, 2, 1) }
	local dirty_merged = math3d.aabb_merge(dirty_aabb, box(-1, -1, -1, 1, 1, 1))
	check.near(w_at(dirty_merged, 1), 0, 0, "aabb_merge normalizes min w to 0")
	check.near(w_at(dirty_merged, 2), 0, 0, "aabb_merge normalizes max w to 0")

	-- intersection
	local i1 = box(0, 0, 0, 2, 2, 2)
	local i2 = box(1, 1, 1, 3, 3, 3)
	local inter = math3d.aabb_intersection(i1, i2)
	check.ok(math3d.aabb_isvalid(inter), "overlapping aabb intersection is valid")
	check.vec(math3d.array_index(inter, 1), 1, 1, 1, 0, "aabb_intersection min")
	check.vec(math3d.array_index(inter, 2), 2, 2, 2, 0, "aabb_intersection max")
	check.near(w_at(inter, 1), 0, 0, "aabb_intersection min w is 0")
	check.near(w_at(inter, 2), 0, 0, "aabb_intersection max w is 0")
	local contained = math3d.aabb_intersection(i1, box(-5, -5, -5, 5, 5, 5))
	check.vec(math3d.array_index(contained, 1), 0, 0, 0, 0, "aabb_intersection contained min")
	check.vec(math3d.array_index(contained, 2), 2, 2, 2, 0, "aabb_intersection contained max")
	check.near(w_at(contained, 1), 0, 0, "aabb_intersection contained min w is 0")
	check.near(w_at(contained, 2), 0, 0, "aabb_intersection contained max w is 0")
	local dirty_inter = math3d.aabb_intersection(dirty_aabb, box(-1, -1, -1, 1, 1, 1))
	check.near(w_at(dirty_inter, 1), 0, 0, "aabb_intersection normalizes min w to 0")
	check.near(w_at(dirty_inter, 2), 0, 0, "aabb_intersection normalizes max w to 0")
	local disjoint_inter = math3d.aabb_intersection(i1, box(5, 5, 5, 6, 6, 6))
	check.ok(math3d.aabb_isvalid(disjoint_inter) == false, "disjoint aabb intersection is invalid")

	-- intersect plane
	local unit = box(-1, -1, -1, 1, 1, 1)
	check.ok(math3d.aabb_intersect_plane(unit, math3d.plane(math3d.vector(1, 0, 0, 0), 5)) == -1, "aabb behind plane")
	check.ok(math3d.aabb_intersect_plane(unit, math3d.plane(math3d.vector(1, 0, 0, 0), 0)) == 0, "aabb straddles plane")
	check.ok(math3d.aabb_intersect_plane(unit, math3d.plane(math3d.vector(1, 0, 0, 0), -5)) == 1, "aabb in front of plane")

	-- aabb_transform
	local mat = math3d.matrix { s = 2, t = { 1, 2, 3 } }
	local tb = math3d.aabb_transform(mat, box(0, 0, 0, 1, 1, 1))
	check.vec(math3d.array_index(tb, 1), 1, 2, 3, 1e-5, "aabb_transform min")
	check.vec(math3d.array_index(tb, 2), 3, 4, 5, 1e-5, "aabb_transform max")
	check.near(w_at(tb, 1), 0, 0, "aabb_transform min w is 0")
	check.near(w_at(tb, 2), 0, 0, "aabb_transform max w is 0")

	-- second return value: worldmat (combined with srt if provided)
	local worldmat = math3d.matrix { t = { 1, 2, 3 } }
	local srt = math3d.matrix { s = 2 }
	local out_aabb, out_mat = math3d.aabb_transform(worldmat, box(0, 0, 0, 1, 1, 1))
	check.ok(out_mat ~= nil and is_matrix_equal(out_mat, worldmat),
		"aabb_transform without srt returns worldmat")
	local out_aabb2, out_mat2 = math3d.aabb_transform(worldmat, box(0, 0, 0, 1, 1, 1), srt)
	check.ok(out_mat2 ~= nil and is_matrix_equal(out_mat2, math3d.mul(worldmat, srt)),
		"aabb_transform with srt returns combined worldmat")
	check.vec(math3d.array_index(out_aabb2, 1), 1, 2, 3, 1e-5, "aabb_transform with srt aabb min")
	check.near(w_at(out_aabb2, 1), 0, 0, "aabb_transform with srt min w is 0")
	check.near(w_at(out_aabb2, 2), 0, 0, "aabb_transform with srt max w is 0")

	-- aabb_append must return the merged aabb
	local appended = math3d.aabb_append(math3d.aabb(), pts)
	check.vec(math3d.array_index(appended, 1), -2, 0, -5, 1e-5, "aabb_append from empty min")
	check.vec(math3d.array_index(appended, 2), 1, 4, -1, 1e-5, "aabb_append from empty max")
	local appended2 = math3d.aabb_append(box(0, 0, 0, 1, 1, 1), pts)
	check.vec(math3d.array_index(appended2, 1), -2, 0, -5, 1e-5, "aabb_append grows existing min")
	check.vec(math3d.array_index(appended2, 2), 1, 4, 1, 1e-5, "aabb_append grows existing max")
	check.near(w_at(appended, 1), 0, 0, "aabb_append min w is 0")
	check.near(w_at(appended2, 2), 0, 0, "aabb_append max w is 0")
	check.throws(function() math3d.aabb_append(empty, pts, pts) end, "aabb_append rejects extra arguments")
end

-- ---------------------------------------------------------------- plane
do
	local yaxis = math3d.vector(0, 1, 0, 0)
	local p_point = math3d.plane(yaxis, math3d.vector(0, 3, 0, 1))
	local p_d = math3d.plane(yaxis, 3)
	local want = math3d.vector(0, 1, 0, -3)
	check.isequal(p_point, want, 0, "plane(normal, point)")
	check.isequal(p_d, want, 0, "plane(normal, d)")
	check.throws(function() math3d.plane(yaxis) end, "plane needs 2 arguments")

	check.near(math3d.point2plane(math3d.vector(0, 4, 0, 1), p_d), 1, 1e-5, "point2plane above")
	check.near(math3d.point2plane(math3d.vector(0, 2, 0, 1), p_d), -1, 1e-5, "point2plane below")
	check.near(math3d.point2plane(math3d.vector(0, 3, 0, 1), p_d), 0, 1e-5, "point2plane on plane")
	check.ok(math3d.plane_test_point(p_d, math3d.vector(0, 4, 0, 1)) > 0, "plane_test_point front")
	check.ok(math3d.plane_test_point(p_d, math3d.vector(0, 2, 0, 1)) < 0, "plane_test_point back")
	check.ok(math3d.plane_test_point(p_d, math3d.vector(0, 3, 0, 1)) == 0, "plane_test_point on plane")

	-- ray / plane
	local ro = math3d.vector(0, 10, 0, 1)
	local rd = math3d.vector(0, -3, 0, 0)
	local t, pt = math3d.plane_ray(ro, rd, p_d, true)
	check.near(t, (10 - 3) / 3, 1e-5, "plane_ray t")
	check.vec(pt, 0, 3, 0, 1e-4, "plane_ray hit point")
	check.near(math3d.point2plane(pt, p_d), 0, 1e-4, "plane_ray point lies on plane")
	check.near(math3d.plane_ray(ro, rd, p_d), t, 1e-5, "plane_ray without point still returns t")
	local n_hits = select("#", math3d.plane_ray(math3d.vector(0, 0, 0, 0), math3d.vector(1, 0, 0, 0), p_d))
	check.ok(n_hits == 0, "plane_ray parallel to plane returns nothing")
	local inter_pt = math3d.muladd(t, rd, ro)
	check.vec(inter_pt, 0, 3, 0, 1e-4, "plane_ray point equals o + d*t")
end

-- ---------------------------------------------------------------- ray / triangle
do
	local v0 = math3d.vector(-1, 0, 0, 1)
	local v1 = math3d.vector(0, 1, 0, 1)
	local v2 = math3d.vector(1, 0, 0, 1)
	local function triangle_ray(o, d, a, b, c)
		return math3d.triangle_ray(o, d, a, b, c)
	end

	local hit, t = triangle_ray(math3d.vector(0, 0.25, -2, 1), math3d.vector(0, 0, 1, 0), v0, v1, v2)
	check.ok(hit == true and math.abs(t - 2) < 1e-5, "triangle_ray center hit t=2")

	-- reverse winding is still a hit (two sided)
	local hit2, t2 = triangle_ray(math3d.vector(0, 0.25, -2, 1), math3d.vector(0, 0, 1, 0), v0, v2, v1)
	check.ok(hit2 == true and math.abs(t2 - t) < 1e-5, "triangle_ray back facing hit")

	-- miss
	local miss = triangle_ray(math3d.vector(2, 2, -2, 1), math3d.vector(0, 0, 1, 0), v0, v1, v2)
	check.ok(miss == false, "triangle_ray miss")

	-- parallel ray
	local parallel = triangle_ray(math3d.vector(0, 0, 0, 1), math3d.vector(1, 0, 0, 0), v0, v1, v2)
	check.ok(parallel == false, "triangle_ray parallel miss")

	-- hit on shared edge/vertex
	local hit_edge, t_edge = triangle_ray(math3d.vector(0, 1, -2, 1), math3d.vector(0, 0, 1, 0), v0, v1, v2)
	check.ok(hit_edge == true and math.abs(t_edge - 2) < 1e-5, "triangle_ray vertex hit")

	-- a ray pointing away from the triangle must not hit
	local behind_hit = triangle_ray(math3d.vector(0, 0.25, -2, 1), math3d.vector(0, 0, -1, 0), v0, v1, v2)
	check.ok(behind_hit == false, "triangle_ray rejects intersection behind origin")

	-- triangles_ray buffer
	local function tri_buffer(...)
		local t = {}
		for _, p in ipairs({ ... }) do
			t[#t + 1] = ("fff"):pack(p[1], p[2], p[3])
		end
		return table.concat(t)
	end
	local near_tri = tri_buffer({ -1, 0, -1 }, { 0, 1, -1 }, { 1, 0, -1 })
	local far_tri = tri_buffer({ -1, 0, -3 }, { 0, 1, -3 }, { 1, 0, -3 })
	local both = near_tri .. far_tri
	local origin = math3d.vector(0, 0.25, -5, 1)
	local dir = math3d.vector(0, 0, 1, 0)
	local tt, hpt = math3d.triangles_ray(origin, dir, both, 2, true)
	check.near(tt, 2, 1e-5, "triangles_ray returns nearest positive t")
	check.vec(hpt, 0, 0.25, -3, 1e-4, "triangles_ray hit point")
	check.near(math3d.triangles_ray(origin, dir, both, 2), 2, 1e-5, "triangles_ray without point")
	check.ok(math3d.triangles_ray(math3d.vector(0, 0.25, 0, 1), dir, both, 2) == nil, "triangles_ray ignores triangles behind ray")
	check.throws(function() math3d.triangles_ray(origin, dir, both, 0) end, "triangles_ray rejects zero triangles")
	check.throws(function() math3d.triangles_ray(origin, dir, {}, 1) end, "triangles_ray rejects non-string buffer")
	check.throws(function() math3d.triangles_ray(origin, dir, near_tri, 2) end, "triangles_ray rejects buffer shorter than numtri")
	check.throws(function() math3d.triangles_ray(origin, dir, near_tri .. "\0\0\0\0", 1) end, "triangles_ray rejects non-triangle-multiple buffer")
	check.near(math3d.triangles_ray(origin, dir, near_tri, 1), 4, 1e-5, "triangles_ray accepts exact single triangle buffer")
end

-- ---------------------------------------------------------------- ray / box
do
	local unit = box(0, 0, 0, 1, 1, 1)
	local abp = math3d.aabb_points(unit)

	local r1 = math3d.box_ray(math3d.vector(-1, 0.5, 0.5, 1), math3d.vector(2, 0, 0, 0), abp)
	check.ok(r1 ~= nil and math3d.array_size(r1) == 2, "box_ray crosses box twice")
	if r1 and math3d.array_size(r1) == 2 then
		check.vec(math3d.array_index(r1, 1), 0, 0.5, 0.5, 1e-4, "box_ray entry point")
		check.vec(math3d.array_index(r1, 2), 1, 0.5, 0.5, 1e-4, "box_ray exit point")
	end

	local r2 = math3d.box_ray(math3d.vector(0, 0, -1, 1), math3d.vector(0, 0, 3, 0), abp)
	check.ok(r2 ~= nil and math3d.array_size(r2) == 2, "box_ray along edge hits two corner points")
	if r2 and math3d.array_size(r2) == 2 then
		check.vec(math3d.array_index(r2, 1), 0, 0, 0, 1e-4, "box_ray edge entry")
		check.vec(math3d.array_index(r2, 2), 0, 0, 1, 1e-4, "box_ray edge exit")
	end

	local r3 = math3d.box_ray(math3d.vector(-1, 2, 0.5, 1), math3d.vector(2, 0, 0, 0), abp)
	check.isnull(r3, "box_ray miss returns NULL")

	local r4 = math3d.box_ray(math3d.vector(0.5, 0.5, 0.5, 1), math3d.vector(2, 0, 0, 0), abp)
	check.ok(r4 ~= nil and math3d.array_size(r4) == 1, "box_ray starting inside hits exit face once")
	if r4 and math3d.array_size(r4) == 1 then
		check.vec(math3d.array_index(r4, 1), 1, 0.5, 0.5, 1e-4, "box_ray inside exit point")
	end

	local r5 = math3d.box_ray(math3d.vector(-1, 0.5, 0.5, 1), math3d.vector(1.5, 0, 0, 0), abp)
	check.ok(r5 ~= nil and math3d.array_size(r5) == 1, "box_ray segment ending inside has one hit")
	if r5 and math3d.array_size(r5) == 1 then
		check.vec(math3d.array_index(r5, 1), 0, 0.5, 0.5, 1e-4, "box_ray segment entry")
	end

	check.throws(function() math3d.box_ray(math3d.vector(0, 0, -1, 1), math3d.vector(0, 0, 1, 0), math3d.vector(0, 0, 0, 1)) end,
		"box_ray requires 8 box points")
end

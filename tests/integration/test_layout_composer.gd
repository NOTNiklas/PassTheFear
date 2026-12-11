extends RefCounted
## VS-01c: the layout composer (tools/layout/layout_composer.gd), soft-edged ground patches and the
## service/shrine model override.

var runner


func _root() -> Node3D:
	var r := Node3D.new()
	r.name = "TestArea"
	return r


func test_composer_places_markers_deterministically() -> void:
	var counts: Array = []
	var first_pos: Array = []
	for run in 2:
		var root := _root()
		var c := LayoutComposer.new(root, 77)
		c.begin("Ring")
		var ring := c.chain_ring("Village_Palisade", Vector3.ZERO, 20.0, 0.0, 360.0, 4.1)
		runner.check(ring.size() == int(ceil(TAU * 20.0 / 4.1)), "chain ring module count (%d)" % ring.size())
		# neighbouring modules are chords of the circle: their centres sit 20*cos(step/2) from the centre
		var step := TAU / float(ring.size())
		runner.check(absf(ring[0].position.length() - 20.0 * cos(step * 0.5)) < 0.01, "modules on chords")
		# every module faces the centre (+Z inward)
		var inward := ring[3].global_basis.z.normalized().dot(-ring[3].position.normalized()) if ring[3].is_inside_tree() \
			else Basis(Vector3.UP, ring[3].rotation.y).z.dot(-ring[3].position.normalized())
		runner.check(inward > 0.99, "module faces the centre (%.3f)" % inward)
		c.begin("Dressing")
		c.occupy(Vector3.ZERO, 8.0)
		var placed := c.scatter(["Village_Barrel", "Village_Crate"], 12, Rect2(-15, -15, 30, 30), 2.0)
		runner.check(placed == 12, "scatter placed all (%d)" % placed)
		var inside := 0
		for m in root.get_node("Layout/Composed/Dressing").get_children():
			if (m as Node3D).position.length() < 8.0:
				inside += 1
			if run == 0 and first_pos.is_empty():
				first_pos.append((m as Node3D).position)
			elif run == 1 and first_pos.size() == 1:
				first_pos.append((m as Node3D).position)
		runner.check(inside == 0, "scatter keeps out of occupied ground")
		counts.append(c.count())
		root.free()
	runner.check(counts[0] == counts[1] and first_pos[0].is_equal_approx(first_pos[1]), "same seed, same layout")


func test_composer_markers_and_kit_colliders() -> void:
	var root := _root()
	var c := LayoutComposer.new(root, 3)
	var smithy := c.prop("Village_Smithy", Vector3(5, 0, 0), -45.0)
	runner.check(smithy.collider == LayoutProp.Collider.AUTO, "kit piece gets its KitCatalog collider")
	var rock := c.prop("Rock_A", Vector3.ZERO, 0.0, 1.0, {"r": 0.8, "h": 1.2})
	runner.check(rock.collider == LayoutProp.Collider.CYLINDER and is_equal_approx(rock.radius, 0.8), "explicit cylinder")
	var none := c.prop("Village_House_Burned", Vector3(40, 0, 0), 0.0, 1.0, {"none": true})
	runner.check(none.collider == LayoutProp.Collider.NONE, "outside dressing without collider")
	var front := LayoutComposer.at(Vector3(5, 0, 0), 90.0, Vector3(0, 0, 2))
	runner.check(front.is_equal_approx(Vector3(7, 0, 0)), "at(): offsets in the building's frame %s" % str(front))
	runner.check(is_equal_approx(LayoutComposer.face(Vector3.ZERO, Vector3(0, 0, 5)), 0.0), "face(): +Z is yaw 0")
	var sh := c.point(LayoutPoint.Kind.SHRINE, Vector3.ZERO, 0.0, {"model": "Village_Shrine_Altar"})
	runner.check(sh.model == "Village_Shrine_Altar", "point() sets exports")
	var g := c.path("road", Vector3.ZERO, Vector3(0, 0, 10), 4.0)
	runner.check(g.edge > 0.0 and is_equal_approx(g.size.y, 12.0), "path(): a soft-edged strip (%s)" % str(g.size))
	runner.check(root.get_node_or_null("Layout/Composed") != null and c.count() == 5, "markers under Layout/Composed (%d)" % c.count())
	# a second composer keeps hand-placed markers and replaces only Composed
	var manual := Node3D.new()
	manual.name = "Manual"
	c.layout.add_child(manual)
	var c2 := LayoutComposer.new(root, 3)
	runner.check(root.get_node_or_null("Layout/Manual") != null and c2.count() == 0, "re-compose keeps Manual, clears Composed")
	root.free()


func test_soft_edge_ground_material() -> void:
	var hard := GroundKit.patch_material("earth", Vector2(20, 20), 0.0)
	runner.check(hard == GroundKit.material("earth"), "no edge: the shared material")
	var soft := GroundKit.patch_material("road", Vector2(4, 30), 3.0)
	runner.check(soft.shader == GroundKit.EDGE_SHADER, "edge: the soft-edge shader")
	runner.check(is_equal_approx(float(soft.get_shader_parameter("edge_width")), 2.0), "edge clamped to half the short side")
	runner.check(GroundKit.patch_material("road", Vector2(4, 30), 3.0) == soft, "same patch, same material")
	runner.check(soft.get_shader_parameter("albedo_tex") == GroundKit.material("road").get_shader_parameter("albedo_tex"),
		"same textures as the plain material")
	for id in ["earth", "setts", "flagstone"]:
		runner.check(GroundKit.has(id) and ResourceLoader.exists(GroundKit.texture_path(id, "C")), "ground id " + id)

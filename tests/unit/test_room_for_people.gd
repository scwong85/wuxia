extends GutTest
## In no land that the rules lay out does a rock stand in a way out or where somebody waits.


func test_nothing_is_scattered_on_exits_and_people() -> void:
	for area: String in ["oldcamp", "reeds", "landing"]:
		var about: Dictionary = StyleData.world()["areas"][area]
		for ground: int in [3, 29, 78, 96, 115, 230]:
			var land: Terrain = Terrain.from_layout(Zone.from_name(Zone.place_name(about["zone"], ground)))
			var spots: Array = about["exits"].map(func(one: Dictionary) -> Array: return one["at"])
			for one: Dictionary in StyleData.world()["people"].values():
				if one["area"] == area:
					spots.append(one["at"])
			for spot: Array in spots:
				var stand: Vector3 = land.footing(Terrain.pair(spot), 0.6)
				assert_lt(Vector2(stand.x - spot[0], stand.z - spot[1]).length(), 0.8, "%s %d: %s" % [area, ground, spot])

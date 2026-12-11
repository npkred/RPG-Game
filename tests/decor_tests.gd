class_name DecorTests
extends HomeTests
## Game checks of furniture: Hearth & Home, the furniture shop in Sunhaven
## (src/world/interiors/house_08_furniture_top.tscn), Juniper's catalogue
## (src/ui/home/furniture_catalog.gd), the clothes rack there
## (src/ui/home/outfit_rack.gd), and decorating the hero's home at the
## planning desk (src/ui/home/decorate_mode.gd, src/entities/objects/
## home_decor.gd, src/core/decor.gd). tests/casino_tests.gd extends this
## script; this one extends tests/home_tests.gd.


## The door of Hearth & Home leads in and out; Juniper's catalogue sells
## furniture into the furniture bag.
func test_furniture_shop() -> void:
	await _start_game(SUNHAVEN, &"FurnitureShop")
	_hold(&"move_up", true)
	var inside := await _wait_until(_in_room.bind(FURNITURE_SHOP), 200)
	_hold(&"move_up", false)
	_check(inside, "the door of Hearth & Home in Sunhaven leads inside")
	if not inside:
		await _stop_game()
		return
	await _frames(4)
	var juniper := _find_actor("JuniperCarpenter") as CardDealer
	game.player.position = juniper.position + Vector2(0, 90)
	_hold(&"move_up", true)
	var near := await _wait_until(func() -> bool: return juniper.can_talk_with(game.player), 90)
	_hold(&"move_up", false)
	_check(near, "the hero can talk to Juniper across the counter")
	GameState.set_flag(&"juniper_met")
	GameState.coins = 200
	var opened := await _open("JuniperCarpenter")
	var catalog := opened as FurnitureCatalog
	_check(catalog != null and get_tree().paused, "Juniper's catalogue opens and the world waits")
	if catalog != null:
		_check(catalog.ids().size() > 20, "the FLOOR page shows the furniture that stands")
		catalog.choose(&"sofa")
		var bought := catalog.buy() and GameState.coins == 80
		_check(bought and Decor.count_owned(&"sofa") == 1, "a sofa costs 120 and goes in the bag")
		var again := catalog.buy()
		_check(not again and GameState.coins == 80, "without the coins nothing is bought")
		catalog.turn_page(1)
		_check(catalog.page == Decor.RUG and catalog.chosen() != &"", "the next page shows rugs")
		_check(await _leave(catalog), "Esc leaves the catalogue")
	_hold(&"move_down", true)
	var out := await _wait_until(_in_room.bind(SUNHAVEN), 200)
	_hold(&"move_down", false)
	_check(out, "the door of Hearth & Home leads back out to Sunhaven")
	await _stop_game()


## The cottage starts furnished; at the planning desk furniture goes down
## where it fits, is picked up, moved and put away, and the layout is saved.
func test_decorating() -> void:
	await _start_game(COTTAGE, &"Door")
	await _frames(4)
	var decor := get_tree().get_first_node_in_group(HomeDecor.GROUP) as HomeDecor
	var furnished := decor != null and not Decor.placed.is_empty()
	_check(
		furnished and decor.pieces().size() == Decor.placed.size(), "the cottage starts furnished"
	)
	if decor == null:
		await _stop_game()
		return
	_check(decor.piece_at(Vector2i(16, 2)) == &"stove", "the stove stands in its corner")
	Decor.owned[&"sofa"] = 1
	Decor.owned[&"sea_painting"] = 1
	Decor.owned[&"barrel"] = 1
	var opened := await _open("PlanDesk")
	var mode := opened as DecorateMode
	_check(mode != null and get_tree().paused, "the planning desk opens decorating")
	if mode == null:
		await _stop_game()
		return
	mode.selected = &"sofa"
	mode.move_cursor(Vector2i(4, 5))
	var down := mode.press() and Decor.count_owned(&"sofa") == 0
	var wide := (
		decor.piece_at(Vector2i(4, 5)) == &"sofa" and decor.piece_at(Vector2i(5, 5)) == &"sofa"
	)
	_check(down and wide, "the sofa goes down where it fits, two cells wide")
	var sofa := decor.pieces().back() as Furniture
	var solid := (
		sofa != null and not (sofa.get_node(^"CollisionShape2D") as CollisionShape2D).disabled
	)
	_check(solid, "the sofa is solid")
	_check_rules(decor)
	mode.selected = &"sea_painting"
	mode.move_cursor(Vector2i(4, 4))
	_check(not mode.press(), "a painting does not go on the floor")
	mode.move_cursor(Vector2i(16, 1))
	_check(
		mode.press() and decor.piece_at(Vector2i(16, 1)) == &"sea_painting", "it hangs on the wall"
	)
	mode.move_cursor(Vector2i(4, 5))
	var picked := mode.press() and mode.selected == &"sofa" and Decor.count_owned(&"sofa") == 1
	mode.move_cursor(Vector2i(4, 7))
	var moved := mode.press() and decor.piece_at(Vector2i(4, 7)) == &"sofa"
	_check(
		picked and moved and decor.piece_at(Vector2i(4, 5)) == &"", "a piece is picked up and moved"
	)
	mode.move_cursor(Vector2i(16, 1))
	var away := mode.put_away() and decor.piece_at(Vector2i(16, 1)) == &""
	_check(
		away and Decor.count_owned(&"sea_painting") == 1, "putting away sends a piece to the bag"
	)
	_check(await _leave(mode), "Esc ends decorating")
	var file := ConfigFile.new()
	Decor.save_into(file)
	Decor.reset()
	Decor.load_from(file)
	var kept := Decor.index_at(Vector2i(5, 7)) >= 0 and Decor.count_owned(&"sea_painting") == 1
	_check(kept, "the furniture of the cottage and the bag are saved")
	Decor.load_from(ConfigFile.new())
	_check(Decor.index_at(Vector2i(16, 2)) >= 0, "a game saved before furniture starts furnished")
	await _stop_game()


## The clothes rack at Hearth & Home sells outfits that dye Hydra's hair,
## suit and boots (src/core/outfits.gd, src/ui/home/outfit_rack.gd); more
## come in as the story goes on, and the one worn is saved.
func test_wardrobe() -> void:
	await _start_game(FURNITURE_SHOP, &"Door")
	await _frames(4)
	var material := game.player.get_node(^"Sprite").material as ShaderMaterial
	var plain := material != null and int(material.get_shader_parameter(&"dye_count")) == 0
	_check(plain and Outfits.worn == Outfits.DEFAULT, "a new game starts in Hydra's own colours")
	var rack_object := _find_actor("ClothesRack") as CardDealer
	if rack_object == null:
		_check(false, "Hearth & Home has a clothes rack")
		await _stop_game()
		return
	game.player.position = rack_object.position + Vector2(0, 70)
	_hold(&"move_up", true)
	var near := await _wait_until(func() -> bool: return rack_object.can_talk_with(game.player), 90)
	_hold(&"move_up", false)
	_check(near, "the hero can walk up to the clothes rack")
	GameState.coins = 130
	var rack := await _open("ClothesRack") as OutfitRack
	_check(rack != null and get_tree().paused, "the clothes rack opens and the world waits")
	if rack == null:
		await _stop_game()
		return
	var offered := rack.ids()
	_check(offered.has(&"tide") and not offered.has(&"storm"), "later outfits are not out yet")
	_check(not Outfits.wear(&"tide"), "an outfit not bought cannot be worn")
	rack.choose(&"ember")
	_check(not rack.use() and GameState.coins == 130, "without the coins nothing is bought")
	rack.choose(&"tide")
	var bought := rack.use() and GameState.coins == 10 and Outfits.owns(&"tide")
	_check(bought and Outfits.worn == &"tide", "TIDE TEAL costs 120 and is put on at once")
	var dyes := int(material.get_shader_parameter(&"dye_count"))
	_check(dyes == 17, "the hero in the world is dyed: hair, suit and boots")
	_check(rack.shown_text().contains("WEARING"), "the rack says which outfit is worn")
	var shown := rack.preview().material as ShaderMaterial
	var dyed := shown != null and int(shown.get_shader_parameter(&"dye_count")) == 17
	_check(dyed, "the picture on the rack shows Hydra in the chosen outfit")
	rack.choose(Outfits.DEFAULT)
	var own := rack.use() and int(material.get_shader_parameter(&"dye_count")) == 0
	_check(own and Outfits.worn == Outfits.DEFAULT, "Hydra's own colours go back on for free")
	rack.choose(&"tide")
	_check(rack.use() and GameState.coins == 10, "an outfit owned is put on again for free")
	_check(await _leave(rack), "Esc leaves the clothes rack")
	GameState.set_flag(&"thalassor")
	_check(Outfits.offered().has(&"storm"), "calming the storm brings STORM VIOLET to the rack")
	var file := ConfigFile.new()
	Outfits.save_into(file)
	Outfits.reset()
	Outfits.load_from(file)
	_check(Outfits.worn == &"tide", "the outfit worn is saved")
	file.set_value("hero", "outfit", "ember")
	Outfits.load_from(file)
	_check(Outfits.worn == Outfits.DEFAULT, "an outfit not owned is never loaded on")
	await _stop_game()


func _check_rules(decor: HomeDecor) -> void:
	_check(
		decor.check(&"barrel", Vector2i(5, 5)) == HomeDecor.IN_THE_WAY, "nothing stands on the sofa"
	)
	_check(
		decor.check(&"barrel", Vector2i(8, 9)) == HomeDecor.DOOR, "nothing stands in the doorway"
	)
	_check(decor.check(&"round_rug", Vector2i(8, 8)) == "", "a rug may lie in front of the door")
	_check(
		decor.check(&"barrel", Vector2i(0, 5)) == HomeDecor.NOT_FLOOR, "nothing stands in a wall"
	)
	var shuts := decor.check(&"barrel", Vector2i(15, 8)) == HomeDecor.BLOCKS
	_check(shuts, "a piece that would shut off a corner of the room cannot go there")


func _in_room(path: String) -> bool:
	return game.room.scene_file_path == path and not game.is_busy()


# Opens the screen of a dealer, machine, table or desk; null if it did not
# open.
func _open(actor: String) -> TableGame:
	var dealer := _find_actor(actor) as CardDealer
	if dealer == null:
		return null
	dealer.start_talking()
	await _frames(3)
	return dealer.get_game()


# Leaves a screen; true once it is closed and the world goes on.
func _leave(table: TableGame) -> bool:
	table.stop()
	return await _wait_until(func() -> bool: return not get_tree().paused, 60)

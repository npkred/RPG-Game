class_name ScrapPickup
extends CoinPickup
## A twisted shard of alien metal, left by a beaten alien (Scrap Chance in
## src/entities/enemies/enemy.gd). It glints and flies to the hero like a
## coin; touching it adds it to the hero's alien scrap, which Hedda the smith
## forges into mail (src/core/armor.gd). The first one says what it is for.

## Set when the first piece of scrap has been picked up.
const FOUND_FLAG := &"scrap_found"
const FIRST_MESSAGE := "ALIEN SCRAP! HEDDA THE SMITH IN\nTHE VILLAGE CAN FORGE THIS."


func _collect() -> void:
	GameState.scrap = mini(GameState.scrap + value, GameState.MAX_SCRAP)
	GameState.counters_changed.emit()
	Sound.play(&"scrap_pickup", 0.05)
	glint(self, global_position + Vector2(0, -8), GLINT_COLOR.lerp(Color(0.7, 0.5, 1.0), 0.7))
	if not GameState.has_flag(FOUND_FLAG):
		GameState.set_flag(FOUND_FLAG)
		GameState.show_message(FIRST_MESSAGE)

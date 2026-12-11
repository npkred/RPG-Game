class_name GrapplePost
extends StaticBody2D
## A stout mooring post with an iron ring near its top. The hero's corsair
## grapple (src/entities/player/hero_grapple.gd) catches on it and pulls the
## hero across to it, over deep water or lava.
##
## Stand posts in pairs, one on each side of the water, so the hero can get
## back again. The ground right next to the post must be ground the hero can
## stand on: the hero lands there. A post only the long chain reaches
## (HeroGrapple.LONG_REACH) has Long Chain on.

const GROUP := &"grapple_posts"
## Where the hook hangs once it has caught, from the post's feet.
const RING := Vector2(6, -28)
## How close (pixels, along the ground) the flying hook must pass by the
## post's feet to catch on it.
const CATCH_RADIUS := 18.0
## A post this close to the hero (pixels) is the one the hero stands by: the
## hook flies past it.
const BESIDE := 48.0

## On: only a grapple with the long chain reaches this post from the posts
## around it (the room checks in tests/room_checks.gd allow for it).
@export var long_chain: bool = false

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	add_to_group(GROUP)


## The post shudders as the hook catches on it.
func catch_hook() -> void:
	var tween := create_tween()
	tween.tween_property(_sprite, ^"position:x", 2.0, 0.04)
	tween.tween_property(_sprite, ^"position:x", -1.0, 0.05)
	tween.tween_property(_sprite, ^"position:x", 0.0, 0.05)


## The post nearest to a point on the ground that the hook catches on there,
## or null. A post closer than BESIDE to the hero (the one the hero stands
## by) is passed over: the rope would pull the hero nowhere.
static func catching_at(tree: SceneTree, point: Vector2, hero: Vector2) -> GrapplePost:
	var best: GrapplePost = null
	var best_distance := CATCH_RADIUS
	for node: Node in tree.get_nodes_in_group(GROUP):
		var post := node as GrapplePost
		if post == null or post.global_position.distance_to(hero) < BESIDE:
			continue
		var distance := point.distance_to(post.global_position)
		if distance <= best_distance:
			best = post
			best_distance = distance
	return best

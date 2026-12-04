extends Node2D

const Player = preload("res://actors/player/player.gd")

func _ready() -> void:
	call_deferred("_verify_scene")

func _verify_scene() -> void:
	var p := get_node_or_null("Player") as CharacterBody2D
	var ok := p != null and p.is_inside_tree()
	print("PLAYER_STATE_SCENE ok=", ok)
	get_tree().quit(0 if ok else 1)

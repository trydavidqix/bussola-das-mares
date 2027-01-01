extends "res://combat/beach.gd"
## A praia pintada com todo o elenco: godot --path . res://world/painted/live.tscn


func _init() -> void:
	cena = "res://world/painted/beach.tscn"; elenco = "res://world/painted/cast.gd"; centro = Vector2(59,-3)

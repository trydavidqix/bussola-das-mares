extends "interior.gd"

## A sala noturna usa a planta comum, sem mesa de aniversário.
func noite(ligada: bool) -> void:
	_iluminar(false,ligada)

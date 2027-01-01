extends Node
## Filho de s-rochas. Isola os veios e os olhos pela pintura do próprio modelo.
const FENDA = preload("res://characters/dreams/crevice.gdshader")
var _materiais: Array[ShaderMaterial] = []
@export_range(0.0,6.0,0.05) var brilho := 1.5:
    set(valor):
        brilho = clampf(valor,0.0,6.0)
        for material in _materiais: material.set_shader_parameter("brilho",brilho)

func _ready() -> void:
    for parte: MeshInstance3D in get_parent().find_children("*","MeshInstance3D",true,false):
        var base := parte.get_active_material(0) as BaseMaterial3D
        if not base: continue
        var mat := ShaderMaterial.new()
        mat.shader = FENDA
        mat.set_shader_parameter("pintura",base.albedo_texture)
        mat.set_shader_parameter("brilho",brilho)
        parte.material_override = mat
        _materiais.append(mat)

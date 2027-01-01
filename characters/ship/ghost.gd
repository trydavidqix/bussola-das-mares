extends Node3D
## Adicione como filho do GLB instanciado. O botão é opcional e pode controlar o grupo.
const PELE = preload("res://characters/ship/ghost.gdshader")
const NEVOA = preload("res://characters/ship/mist.gdshader")
var _roupas: Array[Dictionary] = []
var _bruma: MeshInstance3D
var _botao: BaseButton
@export var noite := false:
    set(valor):
        noite = valor
        if is_node_ready():
            _aplicar()

func _ready() -> void:
    var altura := 0.0
    for parte: MeshInstance3D in get_parent().find_children("*","MeshInstance3D",true,false):
        var original := parte.get_active_material(0) as BaseMaterial3D
        if not original: continue
        altura = maxf(altura,parte.mesh.get_aabb().size.y)
        var material := ShaderMaterial.new()
        material.shader = PELE
        material.set_shader_parameter("pintura",original.albedo_texture)
        material.set_shader_parameter("altura",altura)
        _roupas.append({"parte":parte,"dia":parte.material_override,"noite":material,"sombra":parte.cast_shadow})
    _bruma = MeshInstance3D.new()
    var plano := QuadMesh.new()
    plano.size = Vector2(altura*.84,altura*.29)
    _bruma.mesh = plano
    _bruma.position.y = altura*.079
    _bruma.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var vapor := ShaderMaterial.new()
    vapor.shader = NEVOA
    vapor.render_priority = 2
    _bruma.material_override = vapor
    add_child(_bruma)
    _aplicar()


func _aplicar() -> void:
    for item in _roupas:
        item.parte.material_override = item.noite if noite else item.dia
        item.parte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if noite else item.sombra
    _bruma.visible = noite
    if is_instance_valid(_botao): _botao.set_pressed_no_signal(noite)

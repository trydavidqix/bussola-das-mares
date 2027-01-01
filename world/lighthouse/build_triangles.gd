extends "res://world/village/painter.gd"

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n_guia: Vector3,
		na: Vector3, nb: Vector3, nc: Vector3,
		uva: Vector2, uvb: Vector2, uvc: Vector2) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-10:
		return
	var invertido: bool = (c - a).cross(b - a).dot(n_guia) < 0.0
	if invertido:
		st.set_normal(na); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(nc); st.set_uv(uvc); st.add_vertex(c)
		st.set_normal(nb); st.set_uv(uvb); st.add_vertex(b)
	else:
		st.set_normal(na); st.set_uv(uva); st.add_vertex(a)
		st.set_normal(nb); st.set_uv(uvb); st.add_vertex(b)
		st.set_normal(nc); st.set_uv(uvc); st.add_vertex(c)

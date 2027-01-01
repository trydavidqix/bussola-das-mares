extends RefCounted
# Esboço da cartógrafa. As marcas da maré e do duto se repetem no plano ao amanhecer.
const PAPEL = """<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="680" viewBox="0 0 1200 680">
<rect width="1200" height="680" fill="#efcb86"/>
<rect x="17" y="17" width="1166" height="646" fill="#f3da9c" stroke="#834732" stroke-width="5"/>
<rect x="27" y="27" width="1146" height="626" fill="none" stroke="#9e5537" stroke-width="2"/>
<path fill="#6ba6ae" stroke="#335475" stroke-width="6" d="M37 556L126 522 253 529 377 467 488 482 523 438 579 435 577 322 638 316 640 444 691 471 872 493 962 572 1160 544 1160 640 37 640Z"/>
<g fill="#83919b" stroke="#4a4150" stroke-width="8" stroke-linejoin="round">
<path d="M290 420V251L900 242V425L655 405V355Q611 286 557 358V418Z"/>
<path d="M267 450V218H378V430Z M834 438V214H937V459Z M527 271V139H673V273Z"/>
<path fill="#af4537" d="M240 220L324 122 402 218Z M805 215L882 111 962 215Z M494 144L604 42 710 144Z"/>
<path fill="#51414a" d="M588 235V181H613V235Z M309 325V272H338V325Z M866 328V267H892V328Z"/>
<path d="M420 300H514 M703 300H788 M420 338H514 M703 338H788"/>
</g>
<g fill="none" stroke="#593d32" stroke-width="4">
<circle cx="150" cy="144" r="77"/><circle cx="150" cy="144" r="65"/>
<path d="M150 40L165 129 244 144 165 159 150 245 135 159 56 144 135 129Z" fill="#bd6535"/>
<path d="M150 40V242M60 144H240"/>
<path d="M1000 118H1124 M1000 139H1094 M1000 160H1110 M92 345H219 M112 368H208 M120 391H194"/>
</g>
<path d="M160 582Q458 595 601 494L605 378 754 374 798 288 778 202" fill="none" stroke="#bd3529" stroke-width="17" stroke-dasharray="21 14"/>
<g fill="none" stroke="#c12b22" stroke-width="10">
<ellipse cx="607" cy="411" rx="72" ry="56"/><ellipse cx="781" cy="327" rx="59" ry="83"/>
<path d="M740 175L808 228M802 167L748 233"/>
</g>
<path d="M651 461l121 89h230M816 320l151 -108h142" fill="none" stroke="#48374a" stroke-width="4"/>
<g stroke="#d4ead4" stroke-width="5" fill="none">
<path d="M280 555l19 -6 22 6 22 -6 21 6 M830 594l19 -7 22 7 19 -7 24 7M453 495l21 -6 20 6 18 -6 27 6"/>
</g>
</svg>"""

static func criar():
	var img = Image.new()
	img.load_svg_from_string(PAPEL)
	img.generate_mipmaps()
	var papel = MeshInstance3D.new()
	papel.mesh = PlaneMesh.new()
	papel.mesh.size = Vector2(1.34,.759)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 1.
	papel.material_override = mat
	papel.position = Vector3(0,.761,.46)
	papel.rotation.y = -.055
	for data in [["CANAL DE MARÉ",.32,.204],["DUTO",.483,-.176]]:
		var nome = Label3D.new()
		nome.text = data[0]
		nome.pixel_size = .00105
		nome.font_size = 27
		nome.outline_size = 0
		nome.modulate = Color("392238")
		nome.position = Vector3(data[1],.001,data[2])
		nome.rotation.x = -PI*.5
		papel.add_child(nome)
	return papel

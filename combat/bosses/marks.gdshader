shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// Uma malha acompanha o chão. As coordenadas e os raios vêm da colisão do golpe.
uniform float limite;
uniform vec4 zona; // centro XZ, raio, progresso
uniform vec2 rumo;
uniform float abertura;
uniform vec3 presa; // XZ, intensidade
varying vec2 ponto;

void vertex() {
	ponto = (MODEL_MATRIX * vec4(VERTEX, 1.)).xz;
}

void fragment() {
	vec2 rel = ponto - zona.xy;
	float margem = abs(length(ponto - NODE_POSITION_WORLD.xz) - limite);
	float linha = 1. - smoothstep(.042, .068, margem);
	float tinta = 1. - smoothstep(.08, .11, margem);
	vec3 cor = mix(vec3(.12,.06,.03), vec3(1.,.79,.31), linha);
	float opacidade = tinta * .92;
	if (zona.z > 0.) {
		float r = length(rel);
		float borda = r - zona.z;
		if (abertura > 0.) {
			float lado = abs(dot(rel,vec2(-rumo.y,rumo.x)));
			borda = max(borda, lado*cos(abertura) - dot(rel,rumo)*sin(abertura));
		}
		float pulso = 1. - smoothstep(.022,.065,abs(r - zona.z*zona.w));
		float risco = 1. - smoothstep(.046,.089,abs(borda));
		float aro = 1. - smoothstep(.10,.145,abs(borda));
		if (borda < .145) {
			cor = mix(vec3(1.,.066,.018),vec3(.22,.024,.01),aro);
			cor = mix(cor,vec3(1.,.24,.025),risco);
			cor = mix(cor,vec3(1.,.83,.38),pulso);
			opacidade = max(opacidade,max(aro,pulso)*.98);
			if (borda<0.) opacidade = max(opacidade,.22+.22*zona.w);
		}
	}
	if (presa.z > 0.) {
		float aro = abs(length(ponto - presa.xy) - .68);
		float luz = 1. - smoothstep(.028,.08,aro);
		float a = 1. - smoothstep(.10,.14,aro);
		cor = mix(cor, mix(vec3(.02,.18,.2), vec3(.12,1.,.81), luz), a);
		opacidade = max(opacidade,a*presa.z);
	}
	ALBEDO = cor;
	ALPHA = opacidade;
}

// Folhas e madeiras que ficam entre a lente e quem se joga deixam de tapar.
// foco_lente: xyz = peito de quem se joga, w = 1 com a camera de jogo ligada (0 nas cenas e no menu).
// olho_lente: xyz = posicao da lente.
global uniform vec4 foco_lente;
global uniform vec4 olho_lente;

bool tapa_lente(vec3 mundo, vec2 ponto) {
	if (foco_lente.w < .5) return false;
	vec3 eixo = foco_lente.xyz - olho_lente.xyz;
	float longe = length(eixo);
	vec3 ate = mundo - olho_lente.xyz;
	float t = dot(ate, eixo) / max(longe, .01);
	float raio = 1.1;
	float cone = 1. - smoothstep(raio * .65, raio, length(ate - eixo / max(longe, .01) * t));
	cone *= step(-.3, t) * (1. - smoothstep(longe - .75, longe - .45, t));
	float some = max(cone, 1. - smoothstep(.55, .95, length(ate)));
	float grao = fract(52.9829189 * fract(dot(ponto, vec2(.06711056, .00583715))));
	return some > grao + .001;
}

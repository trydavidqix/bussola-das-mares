shader_type spatial;
render_mode unshaded, cull_back;

uniform float fria = 0.;
varying vec2 p;

float h2(vec2 q) {
	vec3 r = fract(vec3(q.xyx) * 0.1031);
	r += dot(r, r.yzx + 33.33);
	return fract((r.x + r.y) * r.z);
}

float n2(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x),
		mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

float fbm(vec2 q) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * n2(q);
		q = q * 2.1 + vec2(7.3, 11.7);
		a *= 0.48;
	}
	return v;
}

void vertex() {
	p = VERTEX.xz - vec2(3.836, .064);
}

void fragment() {
	float r = length(p);
	float w1 = fbm(p * 6.5 + vec2(TIME * 0.18, -TIME * 0.12));
	float w2 = fbm(p * 12.0 + vec2(-TIME * 0.14, TIME * 0.22));
	vec2 f = p + vec2(w1 - 0.5, w2 - 0.5) * 0.055;

	// Profundidade da água de têmpera: centro escuro e borda junto às aduelas com sombra úmida.
	vec3 centro = mix(vec3(.024, .122, .158), vec3(.018, .095, .148), fria);
	vec3 borda = mix(vec3(.009, .042, .072), vec3(.007, .035, .068), fria);
	vec3 fundo = mix(centro, borda, smoothstep(.20, .54, r));

	// Cáusticas / ondulações sutis submersas.
	float caust = smoothstep(.52, .84, w1 * 0.55 + w2 * 0.45) * (1.0 - smoothstep(.36, .54, r));
	fundo += mix(vec3(.028, .068, .075), vec3(.022, .052, .072), fria) * caust;

	// Reflexo quebrado da janela do cais sobre a superfície ondulada.
	float corte = smoothstep(.13, .16, abs(f.x)) * (1.0 - smoothstep(.39, .45, abs(f.y)));
	float luz = smoothstep(.025, .052, abs(f.y + .11)) * smoothstep(-.33, -.27, f.y) * corte;
	luz *= 0.72 + 0.45 * smoothstep(0.35, 0.75, w2);

	// Dois pequenos anéis suaves de gotejamento/tremor sem borda dura artificial.
	float fase1 = fract(TIME * .23);
	float fase2 = fract(TIME * .23 + .5);
	float anel1 = (1.0 - smoothstep(.004, .024, abs(length(f - vec2(-.02, .07)) - .46 * fase1))) * sin(fase1 * 3.14159);
	float anel2 = (1.0 - smoothstep(.004, .024, abs(length(f - vec2(.06, -.05)) - .38 * fase2))) * sin(fase2 * 3.14159);
	float toque = (anel1 * 0.55 + anel2 * 0.35) * (1.0 - smoothstep(.42, .53, r));

	// Menisco suave na borda encostada nas aduelas de madeira.
	float menisco = smoothstep(.46, .535, r) * (1.0 - smoothstep(.535, .56, r)) * (0.65 + 0.35 * w1);

	vec3 col = fundo;
	col += mix(vec3(.060, .102, .108), vec3(.052, .092, .125), fria) * luz;
	col += mix(vec3(.14, .21, .22), vec3(.13, .20, .26), fria) * toque;
	col += vec3(.045, .075, .085) * menisco;
	col += vec3(.185, .052, .013) * (1.0 - fria) * smoothstep(.28, .55, -p.x) * (0.75 + 0.25 * w1);
	ALBEDO = col;
}

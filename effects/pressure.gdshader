// Altura retirada, rebordo e compactação profunda. As coordenadas locais
// estão em metros. A malha de cada carimbo cobre só o seu retângulo.
shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float instante;
varying flat vec4 ficha;
varying vec2 plano;

void vertex() {
	ficha = INSTANCE_CUSTOM;
	plano = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
}

float grao(vec2 q) {
	vec3 a = fract(q.xyx * vec3(.1031,.1030,.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float mancha(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f*f*(3.-2.*f);
	return mix(mix(grao(i),grao(i+vec2(1.,0.)),f.x),
		mix(grao(i+vec2(0.,1.)),grao(i+vec2(1.)),f.x),f.y);
}

// Cano assimétrico, cintura e salto. +y aponta para os dedos.
float bota(vec2 p, float lado) {
	p.x += lado * (.08 * p.y - .043);
	float bico = length((p - vec2(.0,.270)) / vec2(.565,.444));
	float meio = length((p - vec2(-.025*lado,-.094)) / vec2(.412,.436));
	float salto = length((p - vec2(.012*lado,-.399)) / vec2(.396,.288));
	float cintura = max(0.,.39-abs(bico-meio));
	float d = min(bico, meio) - cintura*cintura*.64;
	return min(d,salto) - .56*pow(max(0.,.44-abs(d-salto)),2.);
}

float pata(vec2 p) {
	float d = length((p+vec2(0.,.216))/vec2(.457,.441));
	for (int i=0; i<4; i++) {
		float a = float(i)-1.5;
		d = min(d, length((p - vec2(a*.287,.452-.087*a*a))/vec2(.152,.216)));
	}
	return d;
}

void fragment() {
	float idade = max(0.,instante-ficha.x);
	float t = idade / ficha.y;
	int tipo = int(abs(ficha.z)+.5);
	float peso = ficha.w * (1.-smoothstep(.15,1.,t));
	vec2 p = (UV-.5)*vec2(2.,-2.);
	if (tipo>=6 && idade>.72 && dot(p,p)>.43) discard;
	float recorte = 0.;
	float rugas = 0.;
	if (tipo!=7) {
		recorte = mancha(plano*19.+13.)-.5;
		rugas = mancha(plano*8.6)-.5;
	}
	float erosao = .1*recorte + .12*rugas;
	vec3 marca = vec3(0.);
	if (tipo <= 3) {
		bool molhada = tipo==2;
		float d = tipo==3 ? pata(p) : bota(p,sign(ficha.z));
		d += erosao + .24*t*t;
		float fundo = 1.-smoothstep(.59,1.02,d);
		float borda = smoothstep(.83,1.06,d)*(1.-smoothstep(1.06,1.32,d));
		// Sulcos interrompidos da sola e quina esfarelada.
		float friso = abs(fract(4.2*p.y+.45*abs(p.x))-.5);
		if (tipo!=3) fundo *= 1.-.235*(1.-smoothstep(.065,.19,friso));
		marca = vec3(fundo,borda*(.26+.2*rugas+.1*recorte),molhada ? .117*fundo : 0.);
	} else if (tipo<=5) {
		float x = abs(p.x + rugas*.073);
		float d = length(vec2(x,max(abs(p.y)-.49,0.)*1.98)) + erosao*.61;
		float sulco = 1.-smoothstep(.42,.685,d);
		float crista = smoothstep(.54,.693,d)*(1.-smoothstep(.69,.925,d));
		float risco = .81 + .19*sin(27.*p.x+4.*rugas);
		marca = vec3(sulco*risco,crista*(.36+.19*rugas),0.);
	} else {
		// Uma cavidade persistente e uma frente que a abandona. Velocidade
		// independente do tempo de fecho da marca.
		bool pesado = tipo==7;
		float lascas;
		float d = length(p);
		if (pesado) {
			// A física das lascas usa a mesma crista em clods.gd, sem
			// bloquear o quadro para trazer o mapa de volta da placa.
			float a = sin(17.3*p.x + 2.4*sin(8.7*p.y));
			float b = sin(29.1*p.y + 13.4*p.x);
			float c = sin(44.3*p.x - 26.1*p.y);
			lascas = .5 + .21*a + .17*b + .12*c;
			d += .012*a - .008*b + .004*c;
		} else {
			lascas = mancha(plano*3.47);
			d += .028*rugas + .01*recorte + .052*(lascas-.5);
		}
		float miolo = 1.-smoothstep(pesado ? .352 : .237,pesado ? .462 : .418,d);
		float borda = pesado ? smoothstep(.405,.479,d)*(1.-smoothstep(.479,.59,d))
			: smoothstep(.334,.412,d)*(1.-smoothstep(.412,.510,d));
		float fase = clamp(idade/(pesado ? .72 : .38),0.,1.);
		float frente = mix(pesado ? .463 : .37,.91,1.-pow(1.-fase,1.53));
		float onda = (1.-smoothstep(.016,.087,abs(d-frente)))*(1.-smoothstep(.39,1.,fase));
		marca = vec3(miolo*.68, (.69*borda + .89*onda)*(.54+.83*lascas),
			miolo*(pesado ? .615 : .097));
	}
	COLOR = vec4(marca * peso, step(.00001,ficha.w));
}

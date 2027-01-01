extends RefCounted
## Regras compartilhadas por material. Um modelo novo precisa só de uma entrada em TIPOS.
## Peso em kg, atrito em m/s². Som vazio indica que falta o recurso no jogo.
const LIMITE := 40
const ALCANCE := .88
const VIDA := 20.0
const SUMIR := 3.0
const SUSTO := 20.0
const FRASES := ["Eita, a minha banca!", "Opa! Segura isso!", "Ai, que susto!"]
# Saída da bancada em m/s, atraso horizontal em segundos.
const SAIDA := {"velocidade":Vector2(1.75,2.22), "altura":Vector2(1.52,1.52)}
const LATERAL := {"velocidade":Vector2(.28,.28), "altura":Vector2(.02,.02), "lateral":true}
const BORDA := {"altura":Vector2(2.4,2.72), "atraso":.13}
const CONTEUDO := Vector2(1.43,1.7)
const MATERIAIS := {
	"madeira": {"golpes":2, "atrito":4.5, "quique":.11, "resto":"tabua", "cor":"b66a36", "som":""},
	"barro": {"cilindro":true, "golpes":1, "atrito":4.1, "quique":.17, "resto":"caco", "cor":"c56033", "som":""},
	"fruta": {"golpes":2, "atrito":1.45, "quique":.28, "resto":"polpa", "cor":"f7a828", "som":""},
	"peixe": {"golpes":0, "atrito":.92, "quique":.02, "cor":"8fa9b4", "som":""},
	"massa": {"golpes":0, "atrito":3.8, "quique":.13, "cor":"e2a452", "som":""},
	"pano": {"golpes":0, "atrito":5.2, "quique":.03, "cor":"c49f6c", "som":""},
	"ferro": {"golpes":0, "atrito":5.8, "quique":.04, "cor":"56526a", "som":""},
}
const TIPOS := {
	"banca": {"material":"madeira", "peso":32., "golpes":3, "pedacos":9, "solta":5, "corrida":2},
	"caixote": {"material":"madeira", "saida":LATERAL, "borda":BORDA, "treme":true, "giro":.4, "peso":1.65, "pedacos":6},
	"barril": {"material":"madeira", "cede":true, "cilindro":true, "treme":true, "aduela":{"raio":.73, "comprimento":Vector2(.72,.94), "giro":3.35}, "peso":4.1, "pedacos":7, "dentro":["fruta","fruta","fruta"], "forja":["carvao","carvao","carvao"]},
	"banco": {"material":"madeira", "peso":5., "pedacos":6},
	"cesto": {"material":"pano", "peso":.62, "tomba":true},
	"saco": {"material":"pano", "cede":true, "cilindro":true, "peso":2.1, "tomba":true},
	"rolo": {"material":"pano", "peso":.58, "tomba":true},
	"corda": {"material":"pano", "peso":.7},
	"fruta": {"material":"fruta", "peso":.21, "rola":true, "pedacos":1},
	"legume": {"material":"fruta", "peso":.26, "rola":true, "pedacos":1},
	"peixe": {"material":"peixe", "ajusta_pilha":true, "saida":{"velocidade":Vector2(2.48,2.48)}, "giro":.4, "peso":.38},
	"pao": {"material":"massa", "giro":.4, "peso":.33},
	"prato": {"material":"barro", "saida":LATERAL, "peso":.46, "pedacos":8, "cor":"e8d8ae"},
	"pote": {"material":"barro", "peso":.61, "pedacos":7},
	"vaso": {"material":"barro", "peso":.73, "pedacos":8, "solido_no_chao":true},
	"ferro": {"material":"ferro", "giro":.4, "peso":2.4, "salto":.08},
	"carvao": {"material":"ferro", "peso":.28, "cor":"342d3b"},
	"tabua": {"material":"madeira", "peso":.48, "golpes":0, "giro":.95, "escala":Vector2(.66,1.53)},
	"caco": {"material":"barro", "peso":.12, "golpes":0, "giro":.95, "escala":Vector2(.55,1.13)},
	"polpa": {"material":"fruta", "peso":.19, "golpes":0, "queda":.12},
}
const TONS := {
	"fruta":["e54320","f7a828","86ac36"], "legume":["73a33e","ed812e","713762"],
	"dorso":["3f7f94","8fa9b4","b5654e"], "barriga":["d9e6e2","eef0e8","f1d3b4"],
	"barro":["c56033","35698c","d99a45","e6d0a8","9e4429"],
	"grao":["f0b422","c9321e","e3751d","5c7d28","8f4522"],
	"panos":["c8302b","2a558c","e5a632","35754b","fff0c7","8a3868"],
	"madeira":["a15b32","c98749","874126"]
}

static func ficha(tipo: String) -> Dictionary:
	var item: Dictionary = TIPOS[tipo]
	var regra: Dictionary = MATERIAIS[item.material].duplicate()
	regra.merge(item, true)
	return regra

<div align="center">

<img src="docs/imagens/bussola-capa.webp" alt="O menino e o mico na vila do porto" width="100%">

# Bússola das Marés

**Aventura marítima 3D em terceira pessoa. Um menino e um mico-leão-dourado saem de uma vila de pescadores para seguir uma bússola antiga.**

[![Testes](https://github.com/trydavidqix/bussola-das-mares/actions/workflows/testes.yml/badge.svg)](https://github.com/trydavidqix/bussola-das-mares/actions/workflows/testes.yml)
![Godot](https://img.shields.io/badge/Godot-4.8-478cbf)
![PC](https://img.shields.io/badge/PC-em%20desenvolvimento-1f8a83)

[Rodar](#rodar) · [Controles](#controles) · [Contribuir](CONTRIBUTING.md) · [Licença](#licença) · [Créditos](CREDITOS.md)

</div>

> Projeto pessoal, em desenvolvimento. Ainda não há versão pronta para baixar: por enquanto o jogo roda pelo Godot.

**English:** *Tide Compass* is a 3D sailing adventure made with Godot 4.8. A boy and a golden lion tamarin leave a fishing village to follow an old compass. Contributors are welcome, and issues and pull requests in English are fine. Start with [CONTRIBUTING.md](CONTRIBUTING.md#english).

## O que já dá para fazer

- Andar pela vila do porto com o menino e o mico
- Escalar, planar, nadar e mergulhar
- Pescar cinco espécies e guardar os recordes no caderno
- Navegar com vento, vela e carta náutica
- Visitar a ilha do farol, o recife e a cidade portuária

<img src="docs/imagens/bussola-cidade.webp" alt="A cidade portuária" width="100%">

## Rodar

Precisa do [Godot 4.8](https://godotengine.org/download), a versão padrão, sem .NET.

```sh
git clone --depth 1 https://github.com/trydavidqix/bussola-das-mares.git
```

1. Abra o Godot e escolha **Importar**.
2. Selecione `project.godot`.
3. Espere a primeira importação e aperte <kbd>F5</kbd>.

## Controles

| Ação | Teclado e mouse | Controle |
|---|---|---|
| Andar | <kbd>W</kbd> <kbd>A</kbd> <kbd>S</kbd> <kbd>D</kbd> ou setas | Analógico esquerdo |
| Correr | <kbd>Shift</kbd> | B ou ○ |
| Pular | <kbd>Espaço</kbd> | A ou ✕ |
| Agir | <kbd>E</kbd> ou <kbd>F</kbd> | X ou □ |
| Câmera | Mouse | Analógico direito |
| Centralizar a câmera | <kbd>R</kbd> | Apertar o analógico direito |
| Pular uma cena | <kbd>Esc</kbd> | Start ou Options |

## Contribuir

Há tarefas pequenas de código, modelagem, tradução e acessibilidade, separadas com a etiqueta [`good first issue`](https://github.com/trydavidqix/bussola-das-mares/labels/good%20first%20issue). O [guia](CONTRIBUTING.md) explica como escolher uma, rodar os testes e enviar.

## Organização

| Pasta | O que tem |
|---|---|
| `jogador`, `companheiro`, `dupla` | Movimento, câmera, controles e troca entre o menino e o mico |
| `personagens` | Modelos, animação e rosto |
| `mundo`, `ambiente`, `ceu`, `arte` | Vila, ilhas, cidade, bichos, hora do dia e shaders |
| `barco`, `navegar` | Vento, vela, carta e bússola |
| `pesca`, `peixe`, `festa` | Pescaria e festa na taverna |
| `historia`, `livro`, `medalhao`, `oficina_pai`, `casa` | Cenas e enigmas |
| `testes` | Testes automáticos e scripts de foto |

Parte do código e da arte é feita com ajuda de IA, com revisão do autor.

## Licença

O **código** escrito para este projeto está sob a [licença MIT](LICENSE).

A MIT **não** cobre:

- **Personagens, história, falas e imagens do jogo:** todos os direitos reservados.
- **Modelos, texturas e sons:** cada um segue a licença indicada nos [créditos](CREDITOS.md). Sem licença indicada, todos os direitos reservados.

# Como contribuir

Obrigado pelo interesse na Bússola das Marés. [English below](#english).

## Começar

1. Escolha uma tarefa com a etiqueta [`good first issue`](https://github.com/trydavidqix/bussola-das-mares/labels/good%20first%20issue) ou [`help wanted`](https://github.com/trydavidqix/bussola-das-mares/labels/help%20wanted) e comente nela, para duas pessoas não fazerem a mesma coisa.
2. Tem outra ideia? Abra uma issue antes de começar.
3. Faça um fork, crie um ramo e mude só o necessário para a tarefa.
4. Rode o jogo e os testes.
5. Abra o pull request contra `main`. Em mudança visual, junte uma imagem de antes e outra de depois.

Para rodar, veja o [README](README.md#rodar).

## Testes

Com o Godot 4.8 no terminal, na raiz do repositório:

```sh
godot --headless --path . --import
godot --headless --path . --script res://testes/correr.gd
```

Cada `testes/correr_*.gd` testa uma parte do jogo: `correr_pesca.gd`, `correr_vila.gd` e assim por diante. Rode a da parte que você mudou. O GitHub roda todas no pull request.

## Código

- GDScript com tipos explícitos.
- Nomes em português, como no resto do projeto.
- Funcionalidade nova vem com teste.
- Pode usar IA, desde que você entenda, teste e saiba explicar o que enviou.

## Modelos e imagens

- Só trabalho seu ou de fonte com licença livre para uso comercial, como CC0 ou CC-BY.
- Informe autor, link e licença no pull request e acrescente a fonte em [CREDITOS.md](CREDITOS.md).
- Nada copiado ou extraído de outros jogos.
- Modelos em GLB, com escala em metros. Se puder, mande também o `.blend`.
- Estilo: formas grandes e curvas, poucos detalhes, cor pintada.

## O que fica de fora por enquanto

História, falas novas e aparência dos personagens principais são decididas pelo autor. Som e versões para celular ainda não recebem contribuições.

## Como as mudanças entram no jogo

A versão do autor é trabalhada à parte e enviada para cá de tempos em tempos, por isso alguns commits são grandes. O que for aceito aqui entra também nela, com o seu nome mantido no histórico deste repositório.

## Licença do que você envia

Código entra sob a [licença MIT](LICENSE). Modelos e imagens entram sob CC0 ou CC-BY, à sua escolha, indicada no pull request.

## Revisão

O projeto é mantido por uma pessoa, então a resposta pode levar alguns dias. Pull requests pequenos são revisados mais rápido. Envios em massa ou sem relação com uma tarefa são fechados.

---

## English

Thanks for your interest. Issues and pull requests in English are welcome.

1. Pick an issue labelled [`good first issue`](https://github.com/trydavidqix/bussola-das-mares/labels/good%20first%20issue) or [`help wanted`](https://github.com/trydavidqix/bussola-das-mares/labels/help%20wanted) and leave a comment. For any other idea, open an issue first.
2. Fork the repository and keep the change small. You need Godot 4.8.
3. Run the tests with the commands [above](#testes). Pick the `correr_*.gd` file for the part you changed.
4. Open a pull request against `main`. For visual changes, add before and after images.

- **Code:** typed GDScript, with a test for new features. Names are in Portuguese; if that is hard, use English and we will rename them in review. AI tools are fine if you understand and tested what you send.
- **Models and images:** your own work, or CC0/CC-BY sources with author, link and license. Nothing copied or extracted from other games.
- **Not open for now:** story, new dialogue, main character looks, sound and mobile versions.
- **License:** code is contributed under MIT. Models and images under CC0 or CC-BY, as stated in your pull request.

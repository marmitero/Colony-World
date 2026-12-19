# CS02 · Ofícios no piloto local

![Enxada, lenha, martelo e coleta baixa](cs02-crafting.gif)

Prévia de poses do Godot renderizadas no Blender. Da esquerda para a direita, primeiro preparo da terra e lenha, depois martelada e coleta baixa. Os quatro ciclos têm duração igual apenas nesta comparação.

## Origem e reprodução

[Human Crafting Animations FREE, Kevin Iglesias](https://kevdev.itch.io/human-villager-animations-free), versão 2.2 para Godot e Unreal. O ZIP verificado pelo script contém 84 FBX. Cada corpo tem 1 repouso, 3 movimentos agrícolas, 9 de pesca, 3 de coleta, 6 de martelo e 4 de mineração. Há ainda 10 poses mascaradas, 2 personagens, 10 ferramentas e 10 objetos de cenário. A edição gratuita oferece o objeto machado sem ciclo específico de lenhador.

O extrator lê 8 movimentos em cada corpo, combina as amostras e resume o esforço das mãos e o deslocamento do tronco em 17 pontos por canal. O cliente gera poses próprias no esqueleto Sidekick, com apoio das pernas e alcance adaptado aos cabos. Não há reprodução integral dos FBX. A enxada e o martelo são modelos novos. O pacote original fica fora do repositório. Consulte a licença no PDF do autor antes de reutilizar os arquivos de origem.

Para regenerar localmente a partir do ZIP original, na raiz do projeto com Blender 4.3.2:

```sh
blender -b -P tools/character/sample_crafting.py -- craft.zip client/craft_curves.gd
blender -b -P tools/character/build_craft_tools.py
```

## Ações

| Situação | Clipe e adaptação |
|---|---|
| Árvore e rocha | Chop e Mine usam o ritmo de mineração na parede e no solo na preparação e recuperação. Mantêm duas mãos, trajetória e contato da CS02 |
| Resina, ervas, fungos, fragmentos, trigo e fibra | Gather, Forage e Harvest usam Gathering 01 a 03 |
| Cesto de peixe e recolhimento na fazenda | Haul adapta FishingPullOut01. Não há pesca com vara no jogo |
| Plantio | Plant usa FarmingWithPlow e depois Sow adapta a coleta baixa se o jogador permanecer parado |
| Adubação, rega e alimentação | Gesto manual Sow compartilhado, sem regador ou simulação de água |
| Limpeza e adoção | Forage e Gather |
| Tábuas e carvão | Split usa o arco agrícola com machado e contato mais alto |
| Construção, edição, desmontagem, lingotes e quartzo | Hammer adapta HammeringGround. Outros refinos contínuos usam Gather |

A fazenda e a construção tocam uma ação após o sucesso do pedido. A coleta e o refino contínuos seguem o estado do servidor. Não há mudança de custo, recompensa ou prazo. Apenas Chop e Mine têm sincronização por impacto com som e partículas. Demais gestos não dirigem os eventos de jogo. A altura dos contatos é fixa, sem ajuste à superfície de bancadas e rampas. Avatares remotos não recebem os novos gestos.

## Validação

1. Execute validar_cs02.bat com o piloto configurado. Use Espaço para percorrer os 21 clipes, setas para girar, L para câmera lenta e P para capturar.
2. No jogo local, teste árvore, pedra, trigo, erva e cesto. Confira a troca de ferramenta e interrompa andando. Plante em um canteiro e observe a passagem da enxada para a semeadura.
3. Refine tábuas e depois lingotes. Verifique o encerramento do gesto ao terminar e a ausência de ferramentas ao entrar em combate ou embarcar.

Godot 4.8 headless em Linux passou nos testes de personagem original e piloto, contato dos 21 clipes a 120 Hz, golpes, estúdio e análise do script de tela do mundo. Desvio máximo de apoio nos oito novos ciclos abaixo de 0,045 mm em piso plano. A enxada penetra aproximadamente 1,9 cm no solo. Pendente validação do fluxo completo no Windows com Godot 4.7.2 e servidor.

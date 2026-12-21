# Residências · clareira de Bravamar

Paisagem da branch `residencia-paisagem` (72336ba) integrada à `main` sobre b59546f. Somente o cliente muda. Todos os lotes privados usam a mesma paisagem determinística. O terreno da residência mantém os 32 × 32 m planos e as margens originais para construção, movimentação e entrada. Nenhuma peça de decoração cria colisão ou recurso coletável. Casas, animais, fogo, banco e canteiros das imagens são exemplos de construções simuladas na captura. Nenhum item foi adicionado ao inventário ou colocado nos lotes salvos.

| Antes | Lote vazio atualizado |
|---|---|
| ![Antes](antes.jpg) | ![Depois](vazio.jpg) |
| ![Dia](dia.jpg) | ![Entardecer](entardecer.jpg) |
| ![Noite](noite.jpg) | ![Entrada](portao.jpg) |
| ![Vista superior](alto.jpg) | ![Leve](leve.jpg) |

## Integração

- O shader de chão do continente combina sedimento e rocha da Namaqualand com a textura de areia das trilhas. Uma máscara exclusiva do lote guia a estrada até a clareira e permite pegadas sem consultar as rotas do continente. O relevo começa fora do limite do terreno.
- A residência usa o mesmo céu, nuvens, atmosfera, ciclo solar e lunar, vento e referências de iluminação do mundo aberto. Não há HDRI externo adicional. Os postes de Bravamar acendem ao anoitecer. Janelas compatíveis e chamas usam emissão. Entre várias fogueiras só a mais próxima dentro do alcance recebe luz local.
- A grama e as flores usam MultiMesh. Pinheiros, jacarandás, arbustos, flores da Namaqualand, rochas e cercas reaproveitam modelos do projeto. O modo Leve usa tufos mais simples e reduz árvores secundárias e flores. As construções limpam a vegetação dentro da própria área, incluindo rotação e 24 cm de margem. Ela volta após a remoção.
- O material de madeira de Bravamar é aplicado a superfícies compatíveis, cercas, tábuas e molduras dos canteiros. Solo de cultivo e curral têm textura. A prévia de construção mantém os sinais de validade verde e vermelho.

## Validação

Na integração, os oito testes de paisagem e mundo listados abaixo passaram em Godot 4.8 Linux. A conferência gráfica do lote vazio em Compatibility e os testes do personagem original, piloto, golpes e aproximação da árvore também passaram.

Godot 4.8 Linux, Compatibility via Mesa para as capturas em 960 × 540. No diretório client, executar com godot --headless -s seguido de cada script.

- residence_landscape_smoke.gd verifica relevo, trilha, ausência de colisores decorativos, reconstrução da vegetação, plantio, troca de instância, luzes e modo Leve. A criação da paisagem em duas execuções headless levou 222 e 237 ms. O lote vazio tinha 5.012 instâncias de grama e flores na área interna. Esses números não medem FPS nem o custo de compilação de shaders.
- daylight_smoke.gd, outdoor_visual_smoke.gd, namaqualand_n6_smoke.gd e baixio_cells_smoke.gd verificam céu, iluminação e retorno ao continente. A contagem de progresso do Baixio inclui os quatro setores de vegetação que o carregador já executava.
- trail_smoke.gd, sudoeste_smoke.gd e world_biomes_smoke.gd cobrem trilhas, navegação e transições regionais.

Pendente teste com servidor real e Godot 4.7.2 no Windows. Use jogar.bat, entre na residência pelo menu R ou pela Sela, alterne a câmera com F5 e compare Normal e Leve. Mova, gire e desmonte uma peça, plante, saia e volte. Conferir persistência, desempenho em lote cheio e tempo de primeira entrada no Windows.

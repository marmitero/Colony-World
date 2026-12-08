# Roadmap — Complemento da coleção Namaqualand

**Planejado em 07/12/2026.** A [prévia atual](NAMAQUALAND.md) aplica 8 modelos, as 5 texturas da coleção e amostras de 2 HDRIs. Este plano destina os **30 itens que faltavam após a primeira prévia** do [catálogo](namaqualand-catalogo.csv): **22 modelos e 8 HDRIs**. A proposta complementa a ambientação existente e aproveita as células de 24 m e os perfis gráficos do projeto.

## Sequência de implementação

| Lote | Assets restantes | Aplicação proposta | Critério de aceite |
|---|---|---|---|
| **[N1 — Flores e suculentas](NAMAQUALAND_N1.md)** · 5 modelos · aprovada | Flower Empodium, Flower Heliophila, Flower Stinkkruid, Crystalline Iceplant, Leipoldtia Schultzei | Flores em manchas entre a grama do Baixio e da Encosta. Suculentas em bancos secos e terraços ensolarados da Costa Cortante e das Falésias, acima da arrebentação. | Flores legíveis na câmera de jogo, pés das plantas no terreno e caminhos, margens e coleta acessíveis. |
| **[N2 — Arbustos e árvores](NAMAQUALAND_N2.md)** · 5 modelos · aprovada | Didelta Spinosa, Othonna Cerarioides, Searsia Burchellii, Searsia Lucida, Quiver Tree 02 | Arbustos entre maciços do Baixio e da Encosta e nas encostas protegidas da Escarpa. Quiver Tree 02 como árvore ocasional nas áreas secas continentais, com raízes bem assentadas. | Copas e ramos respondem ao vento conforme o porte. Os exemplares maiores têm volumes de colisão proporcionais e o caminho funciona a pé e por clique. |
| **[N3 — Rochas e afloramentos](NAMAQUALAND_N3.md)** · 7 modelos · aprovada | Namaqualand Boulder 03, 04, 05 e 06, Namaqualand Boulders 01, Namaqualand Cliff 02, Namaqualand Stones 01 | Boulders escalonados nas encostas da Muralha e no Vale. Cliff 02 em faces da Escarpa e das Falésias. Pedras menores nas bases dos afloramentos e junto aos caminhos de terra. | Silhuetas coerentes com o relevo, sem fendas indevidas ou pedras suspensas. Verificar colisões dos volumes grandes, passagem na borda, atracação e arrebentação. As pedras reaproveitam os materiais geológicos atuais quando adequado. |
| **[N4 — Madeira seca e detritos naturais](NAMAQUALAND_N4.md)** · 5 modelos · aprovada | Bark Debris 01, Dead Quiver Branch 01 e 02, Dead Quiver Trunk, Dry Quiver Leaf | Casca e folhas na base das árvores, galhos em pequenas concentrações, troncos pontuais nas bordas da Encosta, Muralha e áreas secas da Ponta. | Detritos assentados no chão e distinguíveis de recursos coletáveis. Troncos de porte maior têm a passagem verificada e o perfil Leve reduz o volume de detritos pequenos. |
| **[N5 — Luz diurna e amanhecer](NAMAQUALAND_N5.md)** · 5 HDRIs · aprovada | Goegap, Goegap Road, Klippad Dawn 1, Klippad Sunrise 1 e 2 | Derivar cores de céu e horizonte. Usar Goegap para céu aberto, Goegap Road para ambiente seco e os Klippad para a transição do amanhecer, mantendo a contribuição atual de Klippad Dawn 2. | Comparar antes, durante e depois do nascer do sol. O céu, a névoa e o reflexo da água evoluem juntos, com o sol, as nuvens e o vento do ciclo atual. |
| **[N6 — Céu encoberto e noite](NAMAQUALAND_N6.md)** · 3 HDRIs · em validação | Rogland Overcast, Rogland Clear Night, Rogland Moonlit Night | Derivar a cor difusa do céu nublado e os extremos de luz noturna. Misturar conforme a cobertura de nuvens e a contribuição da lua no ciclo atual. | Conferir legibilidade do terreno, da água e dos personagens ao anoitecer, sob a lua e ao amanhecer. A iluminação de Rogland Sunset segue como referência do poente. |
| **N7 — Aceite conjunto** | Revisão dos 30 itens | Percorrer Baixio → Encosta → Muralha e Costa Cortante → Escarpa → Falésias → Vale → Ponta. Incluir ida por clique, volta a pé, aproximação de barco e mudança de horário. | Comparar os mesmos pontos em Normal e Leve. Registrar posicionamento, colisões, carregamento, custo de quadro e memória. Conferir o ciclo completo e encaminhar os gargalos à O1. |

Com a N6 em validação, os 30 itens do complemento estão integrados. A N7 é a próxima revisão conjunta.

## Conversão e validação por lote

- **Modelos.** Usar as variantes apropriadas de cada asset com pivô na base, escala em metros e paleta compatível com a arte do jogo. Registrar origem, licença, SHA-256, triângulos, mapas e dimensões. Usar LOD em árvores e afloramentos maiores, e agrupar decoração repetida por célula.
- **Distribuição.** Reaproveitar as exclusões de trilhas, margens, água e estruturas. Posicionar decoração pequena fora da faixa de circulação. Testar colliders das peças que funcionem como obstáculos e preservar as entradas existentes. Verificar ida, volta e recarga de célula para confirmar a estabilidade da distribuição.
- **Iluminação.** Derivar amostras ou curvas compactas dos panoramas. Ligar a contribuição ao ciclo existente e fazer o mesmo horizonte alimentar céu, névoa e reflexão. Conferir proporção, cor e movimento do sol e da lua em ambas as configurações gráficas.
- **Desempenho.** Comparar com a versão de partida nas mesmas rotas, câmera, resolução e horário. Registrar p95 e p99 de tempo de quadro, pico de memória e pausas ao entrar em células, separando primeira carga de percurso repetido. Priorizar o perfil Leve a 720p no i7-4770 com vídeo integrado quando a máquina estiver disponível. Quando um lote trouxer regressão relevante, reduzir densidade, distância ou custo dos materiais e repetir a medição antes do aceite.

## Encaixe no roadmap do jogo

A sequência proposta é **N3 a N6 → N7 junto com a E08 → O1 a O5**. Se a E08 ocorrer antes do fim desses lotes, N7 repete os percursos afetados sobre a versão final da integração. Cada lote pode ser validado em prévia própria, com capturas no mesmo enquadramento para mostrar o impacto sobre a ambientação existente.

[Roadmap de embelezamento](../ROADMAP_EMBELEZAMENTO.md) · [Roadmap de otimização](../ROADMAP_OTIMIZACAO.md) · [Coleção Poly Haven](https://polyhaven.com/collections/namaqualand)

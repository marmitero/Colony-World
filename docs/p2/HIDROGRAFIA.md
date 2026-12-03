# P2.4.2 — Rios, margens e litoral

Validada e aprovada pelo usuário em 03/12/2026. O Baixio da Ferraria é o primeiro percurso de referência. A linguagem visual combina margens de terra úmida, juncos em grupos e superfícies de água que acompanham o relevo.

| Ambiente | Comportamento | Onde conferir |
|---|---|---|
| Rio | Leito escavado, largura variável, corrente seguindo o curso, estrias de brilho e pequenos trechos de espuma. As bordas mostram o sedimento e a cor escurece à medida que o fundo desce. | Baixio da Ferraria, Várzea e canal do Charco |
| Lagoa | Água mais parada, com pequenas ondulações e um centro mais escuro. | Charco |
| Mar | Ondas deslocam a malha da água. Junto da costa, as cristas perdem altura e a espuma aparece em pulsos sobre a faixa rasa. | Bravamar, Porto Junco e Costa das Marés |

![Rio do Baixio da Ferraria e mar em Porto Junco renderizados no Godot](hidrografia.jpg)

O chão acompanha a margem e a altura dos pés usa os mesmos triângulos desenhados na cena. As rampas das pontes mantêm a aproximação suave. Cliente e servidor usam as mesmas seções para bloquear água e permitir as travessias existentes. Juncos e grama são agrupados e carregados por célula. O perfil leve reduz a densidade e simplifica o material da água. A percepção do fundo vem da profundidade do leito gravada na malha e do sombreado. A correnteza e as ondas atuam na parte visual.

## Validação

- No Baixio, siga o rio até a nascente e atravesse uma das pontes, a pé e com clique no chão. O personagem deve acompanhar a altura da encosta e do tabuleiro.
- Na Várzea e no Charco, confira a direção da corrente e a diferença entre canal e lagoa.
- Em Porto Junco, observe a rebentação a partir do cais. Na Costa das Marés, confira de perto e de longe o contorno costeiro no terreno e no mapa.
- O teste `hydrology_smoke.gd` verifica profundidade, correnteza, ondas, colisão e contorno do mapa. Os testes de células, polimento externo e sudoeste cobrem a integração com o mundo existente.

## Impacto medido

Percurso de 326 m do Baixio, Godot 4.7.2 em Compatibility, 960 × 540, Linux com Mesa llvmpipe. Uma execução de 85 amostras por perfil, incluindo a primeira renderização da travessia.

| Perfil | Tempo mediano | p95 | Pico de memória estática do Godot | Pico de chamadas de desenho |
|---|---:|---:|---:|---:|
| Padrão | 30,3 ms | 49,9 ms | 243 MB | 194 |
| Leve | 24,8 ms | 51,2 ms | 245 MB | 109 |

A amostra ainda teve picos de primeira carga e a memória estática cresceu em relação ao [lote anterior](POLIMENTO_CONTINENTAL.md#impacto-medido). Falta medir no Windows com vídeo integrado. O roteiro e os parâmetros do ensaio estão na [documentação do polimento continental](POLIMENTO_CONTINENTAL.md#verificação-reproduzível).

## Próximas etapas

O [piloto costeiro P3.1](../p3/P3.1.md) usa este acabamento como referência para água, relevo e vegetação. O mar aberto e o arquipélago ficam para a P3.2. O [roadmap de otimização](../ROADMAP_OTIMIZACAO.md) segue após o polimento e a P3.

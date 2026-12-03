# Baixio da Ferraria — piloto de carregamento por células

**Primeiro lote técnico aprovado em 03/12/2026.** O cliente divide o piso, a superfície do riacho e a decoração do Baixio em células de 24 m. Ao se aproximar, prepara as células a até 44 m, solicita os GLBs decorativos em segundo plano e monta os nós mais próximos primeiro. A montagem normal trabalha com uma janela de 2 ms por quadro e cede após a operação corrente. As células são descartadas acima de 62 m, evitando remontagem repetida na borda. Na entrada direta com um personagem salvo no Baixio, a área próxima é montada antes da câmera inicial.

O piso e o riacho agrupam os triângulos existentes pelo centro de cada face, preservando seus vértices e encaixes. Estrada, pontes, itens interativos, criaturas e colisões continuam disponíveis pela estrutura atual. Os GLBs decorativos compartilhados podem ser reutilizados durante a sessão. O piloto foi aprovado no Baixio de 50 × 136 m. A expansão aplica o carregamento visual ao novo setor de 400 × 500 m de extensão máxima. O interesse espacial da rede fica para um lote posterior.

## Sombras e partículas

Em **Esc → Sombras e partículas**, Padrão conserva sombras até 85 m e habilita um emissor leve de poeira durante a caminhada no Baixio. Baixo limita sombras a 35 m e desativa o emissor. A preferência é salva no cliente. Capim e flores decorativos das células deixam de projetar sombras em ambos os perfis.

## Validação

O teste headless `godot --headless --path client --script res://baixio_cells_smoke.gd` verifica carregamento inicial, antecipação da margem, retenção na borda, descarregamento ao se afastar, recarga progressiva, conservação dos colisores e do NPC da região e troca de perfil.

No Windows, percorrer Corredor → Baixio → Forjaponte e voltar, incluindo as duas pontes laterais. Repetir nas três câmeras, com Padrão e Baixo. Comparar p95/p99 do tempo de quadro, picos nas divisas e memória em duas janelas. Após obter a linha de base com o cenário atual, repetir em uma célula com arte representativa conforme o [roadmap visual](../ROADMAP_POLIMENTO_VISUAL.md).

## Expansão do Baixio

**Entregue para validação.** O núcleo de 50 × 136 m continua com as coordenadas antigas. O setor norte amplia os extremos a 400 × 500 m. A silhueta tem um acesso estreito e patamares largos, com cerca de 0,130 km² de terreno. Os IDs do núcleo, os pontos de interação e o acesso a Forjaponte e ao Corredor foram preservados. As duas trilhas novas partem da margem do lado do Corredor e se dividem depois do marco Trilhas do Baixio. A rota oeste passa pela Pedreira Alta e a leste pelo Posto dos Mineiros. As duas avançam em direção ao Marco da Nascente, com recursos de pedra e grupos de salteadores.

A classificação de região e os limites de movimento usam os mesmos dados no Godot e no Go. O terreno e as trilhas novas entram nas células existentes. A versão atual mantém a arte base e a validação de FPS no Windows segue pendente.

## Transição do horizonte

**Ajuste visual aprovado em 03/12/2026.** Este é o padrão de referência para as próximas regiões com carregamento por células. [Critérios de aplicação](../ROADMAP_POLIMENTO_VISUAL.md#horizonte-em-regiões-com-células)

O chão e o riacho do Baixio mantêm uma malha simplificada de dois triângulos por trecho retangular abaixo da geometria detalhada. A malha fica visível enquanto as células estão fora de alcance ou aguardam montagem. O mundo aberto usa neblina de profundidade na mesma cor do céu para suavizar o limite distante. A residência continua com a visibilidade interna habitual. A solução funciona com o mesmo raio de carregamento e não inclui árvores, objetos ou colisores na malha distante.

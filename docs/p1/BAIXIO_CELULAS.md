# Baixio da Ferraria — piloto de carregamento por células

**Primeiro lote técnico para validação.** O cliente divide o piso, a superfície do riacho e a decoração do Baixio em células de 24 m. Ao se aproximar, prepara as células a até 44 m, solicita os GLBs decorativos em segundo plano e monta os nós mais próximos primeiro. A montagem normal trabalha com uma janela de 2 ms por quadro e cede após a operação corrente. As células são descartadas acima de 62 m, evitando remontagem repetida na borda. Na entrada direta com um personagem salvo no Baixio, a área próxima é montada antes da câmera inicial.

O piso e o riacho agrupam os triângulos existentes pelo centro de cada face, preservando seus vértices e encaixes. Estrada, pontes, itens interativos, criaturas e colisões continuam disponíveis pela estrutura atual. Os GLBs decorativos compartilhados podem ser reutilizados durante a sessão. O piloto aplica o carregamento visual ao Baixio nas dimensões atuais de 50 × 136 m. A ampliação para 400 × 500 m e o interesse espacial da rede ficam para os lotes seguintes.

## Sombras e partículas

Em **Esc → Sombras e partículas**, Padrão conserva sombras até 85 m e habilita um emissor leve de poeira durante a caminhada no Baixio. Baixo limita sombras a 35 m e desativa o emissor. A preferência é salva no cliente. Capim e flores decorativos das células deixam de projetar sombras em ambos os perfis.

## Validação

O teste headless `godot --headless --path client --script res://baixio_cells_smoke.gd` verifica carregamento inicial, antecipação da margem, retenção na borda, descarregamento ao se afastar, recarga progressiva, conservação dos colisores e do NPC da região e troca de perfil.

No Windows, percorrer Corredor → Baixio → Forjaponte e voltar, incluindo as duas pontes laterais. Repetir nas três câmeras, com Padrão e Baixo. Comparar p95/p99 do tempo de quadro, picos nas divisas e memória em duas janelas. Após obter a linha de base com o cenário atual, repetir em uma célula com arte representativa conforme o [roadmap visual](../ROADMAP_POLIMENTO_VISUAL.md).

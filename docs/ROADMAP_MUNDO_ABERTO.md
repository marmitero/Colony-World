# Roadmap proposto — mundo aberto de Colony World

**Status** · P1.11 aprovada em 02/12/2026. P1.12 aprovada em 02/12/2026. O mapa enviado orienta a topologia. O [atlas](ATLAS_MUNDO_ABERTO.md) identifica todos os blocos e propõe conteúdo por região.

## Decisão sobre a P1.11

**Sim, Forjaponte continua sendo a próxima cidade.** Bravamar, Bosque do Orvalho e Prado das Cercas já formam o começo da rota segura do noroeste. Forjaponte conclui uma viagem a pé entre cidades e dá destino comercial aos materiais dessa rota. O desenho acrescenta dois blocos azuis entre o Prado e a cidade. A P1.11 deve entregar **o corredor inteiro**, com dois trechos de tamanho inicial controlado e uma cidade funcional.

A rota leste entregue na P2.1 conecta Bravamar, Recanto do Cobre e Desfiladeiro Ferrugem. O Recanto ocupa a primeira posição e a migração de posição preserva os personagens e IDs do Desfiladeiro. [Rota e migração](p2/P2.1.md)

A P1.9 permanece aprovada. A P1.10 permanece entregue com aceite formal em aberto no roadmap. A aprovação posterior da revisão arquitetônica está registrada separadamente.

### Escopo mínimo e checkpoints da P1.11

| Lote | Entrega | Critério de aceite |
|---|---|---|
| P1.11.1 · Cartografia e travessia | Introduzir regiões declarativas em X/Z com IDs estáveis, conexões e prioridade de borda. Preservar os limites e as posições persistidas das áreas atuais. Abrir a estrada do Prado, seguir o desvio desenhado para o noroeste e ligar B03 e B04 a C2 | Caminhar Bravamar → Bosque → Prado → B03 → B04 → Forjaponte e voltar. Cliente e servidor concordam na divisa. Nenhuma transição altera a posição, cancela a sessão ou usa portal |
| P1.11.2 · Identidade da rota | B03 com estrada entre cercas e posto de caravanas. B04 com ponte, pedreira e acesso à ferraria. Cada trecho ganha ao menos um grupo de criaturas, coleta, ponto de interesse e objetivo local | Caminho civil contínuo e identificado, alternativas laterais de caça, nós alcançáveis e criatura sem invadir a passagem principal |
| P1.11.3 · Cidade funcional | Centro de Forjaponte com praça, ponte, estação metalúrgica, corretor, curandeira, guarda, cartógrafo e mestra metalúrgica. Reutilizar fluxos de mercado, estações e missões existentes | Estações ao alcance, NPCs acessíveis a pé, Zona Segura no HUD, serviços testados com duas contas e rota civil sem combate obrigatório |
| P1.11.4 · Missões e regressão | Reconhecimento da estrada, entrega de provisões e introdução ao refino. Discovery e retorno local conforme o ponto de respawn aprovado. Polir colisões, fachadas e leitura das placas | Caminhada nos dois sentidos, prova de missão e estação, desconexão e reconexão na divisa, derrota com retorno seguro, regressão de Bravamar e teste no PC do usuário |

Ficam para lotes posteriores a Encosta das Brasas, as três zonas PvP do noroeste, o trecho leste novo e o mar. Na P1.11, as futuras saídas podem ser indicadas por marcos físicos na borda do terreno jogável.

### Trabalho técnico que a nova topologia exige

Hoje, servidor e cliente classificam regiões majoritariamente por limiares do eixo X, e o cliente compõe os mapas atuais numa cena contínua. Isso funciona para Bravamar e seus vizinhos imediatos. A rota curva, as bifurcações e a ilha exigem um mapa em duas dimensões.

1. **P1.11.1:** adotar um manifesto de regiões que carregue ID, contorno em X/Z, origem, vizinhos e política de PvP. Usar a mesma geometria de referência no Go e no Godot. O servidor valida movimento, colisão, disputa PvP e acesso de rede. Incluir fixtures de NPC, spawn, recurso e trânsito de borda. Para casos ambíguos, escolher uma política única e testada, com proteção na borda das cidades.
2. **P1.13 e P2.0:** medir a cena expandida em máquina de referência, registrar tempo de travessia, picos de frame e memória. Preparar carregamento assíncrono de células vizinhas e descarregamento do que ficar longe, com margem para colisões e terreno antes de o jogador chegar. O servidor mantém o movimento contínuo e limita a replicação ao interesse local. Testar duas janelas do launcher, salvamento, respawn e atualização de versão.
3. **Antes do PvP continental:** validar zona dos dois jogadores, ataque na borda, perseguição, reconexão, consequências da derrota e retorno seguro. Usar arena como referência técnica. Limitar o primeiro lote vermelho a uma zona piloto. O lançamento de outras regiões vermelhas depende do aceite das regras de risco.
4. **Antes do mar avançado:** implementar superfície navegável, embarque, desembarque, barco e passageiros persistidos por sessão, colisão de costa, limites de navegação e recuperação de falhas. Testar primeiro perto da costa. Só então liberar a rota oceânica com prova de nível, missões e embarcação.

## Ordem de implementação

A numeração após P1 é proposta de sequência geográfica. Antes de aprovar P2, conciliar estes lotes com os demais sistemas já previstos no GDD, como guildas, raids e veículos. O mínimo de cada lote de mapa é a ficha completa de conteúdo definida no [atlas](ATLAS_MUNDO_ABERTO.md).

| Ordem | Entrega |
|---|---|
| **P1.11** | Rota segura Prado → B03 → B04 → Forjaponte, com cidade, NPCs, missão, comércio e estações. |
| **[P1.12](p1/P1.12.md)** | Tutorial econômico entre Bravamar e Forjaponte, especializações e receitas T1/T2 que consumam fibra, argila e trigo de forma recorrente. Tarifas, pesos e taxas só entram após teste econômico. |
| **[P1.13](p1/P1.13.md)** | Auditoria da P1, simulação econômica, regressão e demonstração validadas pelo usuário. |
| **[P2.0](p2/P2.0.md)** | Carregamento contínuo por células, interesse de rede por proximidade, validação de fronteiras e verificação de cópias dos dados. Aprovada. |
| **[P2.1](p2/P2.1.md)** | Recanto do Cobre B09, reposicionamento do Desfiladeiro Ferrugem B10, migração, minimapa, navegação por clique e login memorizado. Concluída e aprovada em 03/12/2026. |
| **[P2.2](p2/P2.2.md)** | Primeiro lote aprovado em 03/12/2026. Encosta das Brasas B05 e piloto da Muralha Rubra R01 validados em jogo. Bosque da Cinza R02 e Pedreira Contestada R03 permanecem no planejamento do noroeste. |
| **[P2.3](p2/P2.3.md)** | Rota segura do sudoeste e navegação por clique em trajetos longos validadas e aprovadas em 03/12/2026. Brejo da Bandeira R04 e Restinga Partida R05 entram em lote posterior. |
| **[P2.4](p2/P2.4.md)** | Rota segura do sudeste validada e aprovada em 03/12/2026. Inclui Mata do Sal B11, Vigília Alta C4 e Passagem dos Cedros B12. Regiões PvP R06–R11 permanecem para lotes posteriores. |
| **[Polimento visual continental](p2/POLIMENTO_CONTINENTAL.md)** | Entregue para validação. Relevo, água, materiais, vegetação, céu e perfis gráficos formam a referência para dimensionar a expansão naval. |
| **[P2.4.2](p2/HIDROGRAFIA.md)** | Rios, margens e litoral aprovados em 03/12/2026. Referência visual para os próximos mapas e etapas navais. |
| **[P3.1](p3/P3.1.md)** | Piloto de Porto Junco validado e aprovado em 03/12/2026. Navegação costeira, tripulação, permissões, carga, manutenção e recuperação. |
| **[P3.2 · primeiro lote](p3/P3.2.md)** | Carta de Alto-Mar, travessia pelo oceano e primeiro porto seguro C5, Farol da Vigília. Navegação livre aprovada em 04/12/2026. |
| **[I01 · Ancoradouro da Névoa](p3/I01.md)** | Saída oeste do Farol, primeira região PvP da ilha, com destroços, coleta e resgate. Aprovada e publicada em 05/12/2026. |
| **[I02 · Costa Cortante](p3/I02.md)** | Aprovada e publicada em 05/12/2026. Trilha pelas falésias, caça costeira, sal cristalino e missão da vigia. |
| **[I03 · Escarpa do Vento](p3/I03.md)** | Aprovada e publicada em 05/12/2026. Travessia pelas encostas, harpias e felinos, coleta de fibra e subida à Torre Caída. |
| **[I04 · Coroa da Ilha](p3/I04.md)** | Aprovada e publicada em 05/12/2026. Cume, guardiões de pedra, minério raro e trilha sul preparada para a conexão com I05. |
| **[I05 · Ruínas da Vigia](p3/I05.md)** | Aprovada e publicada em 05/12/2026. Saída norte do Farol, ruínas sobre o cais, arqueologia e ligação a pé até a Coroa. |
| **[I06 · Jardim de Coral](p3/I06.md)** | Aprovada e publicada em 05/12/2026. Terraços de maré, canal navegável, coleta de coral fossilizado e missão da naturalista. |
| **[I07 · Falésias do Trovão](p3/I07.md)** | Aprovada e publicada em 05/12/2026. Prateleiras rochosas, arcos atravessáveis, aves, golems e lapidação de quartzo carregado. |
| **[I08 · Vale do Abismo](p3/I08.md)** | Aprovada em 05/12/2026 e publicada na main. Descida à caldeira, rotas laterais, obsidiana profunda e Rota das Sondas. |
| **[I09 · Ponta da Tempestade](p3/I09.md)** | Aprovada em 06/12/2026 e publicada na main. Farol Quebrado, elite com descarga evitável e encerramento da cadeia insular. |
| **[Embelezamento do mundo](ROADMAP_EMBELEZAMENTO.md)** | E01–E07 aprovadas. A E08 fecha o ciclo com o aceite integrado. A rodada O1–O5 vem na sequência. |
| **[Otimização após a P3](ROADMAP_OTIMIZACAO.md)** | Após o polimento e a expansão naval, medir o mundo completo e aplicar as melhorias priorizadas por dados. |

## Decisões a confirmar

Nomes e identidade das três cidades sem nome único, níveis finais, dimensões físicas e duração das rotas, modelo de penalidade do PvP continental e requisitos exatos da expedição marítima. A P1.11 pode ser aprovada independentemente dessas decisões, com o trecho seguro, a conexão e os serviços descritos acima.

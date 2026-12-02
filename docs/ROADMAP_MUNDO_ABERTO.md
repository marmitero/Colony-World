# Roadmap proposto — mundo aberto de Colony World

**Status** · planejamento para aprovação, 02/12/2026. O mapa enviado orienta a topologia. O [atlas](ATLAS_MUNDO_ABERTO.md) identifica todos os blocos e propõe conteúdo por região. Nenhuma implementação da P1.11 foi iniciada nesta revisão de planejamento.

## Decisão sobre a P1.11

**Sim, Forjaponte continua sendo a próxima cidade.** Bravamar, Bosque do Orvalho e Prado das Cercas já formam o começo da rota segura do noroeste. Forjaponte conclui uma viagem a pé entre cidades e dá destino comercial aos materiais dessa rota. O desenho acrescenta dois blocos azuis entre o Prado e a cidade. A P1.11 deve entregar **o corredor inteiro**, com dois trechos de tamanho inicial controlado e uma cidade funcional.

A saída leste existente leva ao Desfiladeiro Ferrugem. O novo desenho coloca **Recanto do Cobre** na primeira posição a leste de Bravamar. A P1.11 preserva a saída atual. Em P2.1, inserir o Recanto e reassentar o Desfiladeiro como segundo bloco azul, com migração explícita de posição de personagens e compatibilidade de IDs de recursos e missões. O atalho Desfiladeiro → Forjaponte previsto no GDD anterior sai da rota principal do novo desenho. Qualquer ligação adicional será decidida após a travessia do protótipo.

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

## Ordem proposta de implementação

A numeração após P1 é proposta de sequência geográfica. Antes de aprovar P2, conciliar estes lotes com os demais sistemas já previstos no GDD, como guildas, raids e veículos. O mínimo de cada lote de mapa é a ficha completa de conteúdo definida no [atlas](ATLAS_MUNDO_ABERTO.md).

| Ordem | Entrega |
|---|---|
| **P1.11** | Rota segura Prado → B03 → B04 → Forjaponte, com cidade, NPCs, missão, comércio e estações. |
| **P1.12** | Tutorial econômico entre Bravamar e Forjaponte, especializações e receitas T1/T2 que consumam fibra, argila e trigo de forma recorrente. Tarifas, pesos e taxas só entram após teste econômico. |
| **P1.13** | Auditoria da P1, simulação econômica, regressão, demonstração e perfil de desempenho no PC alvo. |
| **P2.0** | Carregamento contínuo em células, persistência e validação de fronteiras. Preparar servidor e armazenamento de produção antes de testes públicos. |
| **P2.1** | Leste seguro inicial. Recanto do Cobre B09, reposicionamento do Desfiladeiro Ferrugem B10 e mapa de migração. |
| **P2.2** | Noroeste expandido. Encosta das Brasas B05, zona vermelha piloto R01 e, após seu aceite, R02–R03. |
| **P2.3** | Sudoeste seguro. Várzea B06, Charco B07, Cidade Sudoeste C3 e Costa B08. Abrir R04–R05 em lote posterior após garantir a rota civil. |
| **P2.4** | Sudeste seguro. Mata do Sal B11, Cidade Sudeste C4 e Passagem dos Cedros B12. Abrir R06–R11 por trechos após validação da fronteira e da economia. |
| **P3.1** | Navegação costeira. Cais, barcos, permissões, carga, manutenção, reconexão e testes locais de embarque/desembarque. |
| **P3.2 · última expansão geográfica** | Arquipélago avançado. Missões de habilitação naval, rota longa, Cidade da Ilha C5 e as nove zonas vermelhas I01–I09. Primeiro provar viagem e chegada na cidade. Depois abrir as regiões avançadas em lotes. |

## Decisões a confirmar

Nomes e identidade das três cidades sem nome único, níveis finais, dimensões físicas e duração das rotas, modelo de penalidade do PvP continental e requisitos exatos da expedição marítima. A P1.11 pode ser aprovada independentemente dessas decisões, com o trecho seguro, a conexão e os serviços descritos acima.

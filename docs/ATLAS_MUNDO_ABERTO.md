# Atlas do mundo aberto — Colony World

**Status** · proposta de planejamento de 02/12/2026, baseada no mapa enviado pelo usuário. Nomes, faixas de nível e conteúdo de áreas sem rótulo são propostas. O desenho indica vizinhança e ramificações, com escala física a definir no protótipo. O atlas atualiza a proposta de geografia do GDD quando aprovado.

## Leitura do mapa

| Cor | Regra planejada |
|---|---|
| Verde | Cidade segura, com serviços, missões e retorno local. A arena delimitada de Bravamar mantém sua regra própria. |
| Azul | Zona de caça e coleta sem PvP. Criaturas hostis continuam possíveis. |
| Vermelho | Zona de caça e coleta com PvP ativo. A borda precisa ser reconhecível no terreno e no HUD. |

O Porto de Bravamar é um distrito da cidade central. A segunda caixa verde escrita **Bravamar**, no sudeste, é **C4 — Vigília Alta**, nome usado na P2.4. A caixa verde do sudoeste é **C3 — Porto Junco**, nome usado na P2.3. A cidade da ilha é **C5 — Farol da Vigília**, primeiro porto seguro da expansão insular. Assim, o desenho tem cinco núcleos urbanos, incluindo Bravamar e Forjaponte, mais o distrito portuário.

Contagem de trabalho da imagem: **5 cidades, 12 zonas azuis e 20 vermelhas**, incluindo 9 vermelhas no arquipélago. Contato de canto entre blocos é tratado como intenção de proximidade. As rotas abaixo propõem como ligar esses blocos no terreno. Novos atalhos precisam preservar a progressão e o acesso marítimo.

### Rotas continentais

```mermaid
flowchart TD
    C1["Bravamar"] --- B01["Bosque do Orvalho"]
    B01 --- B02["Prado das Cercas"]
    B02 --- B03["Corredor do Prado"]
    B03 --- B04["Baixio da Ferraria"]
    B04 --- C2["Forjaponte"]
    C2 --- B05["Encosta das Brasas"]
```

- **Noroeste.** A Encosta leva à Muralha Rubra. O plano prevê duas estradas laterais do Baixio para Bosque da Cinza e Pedreira Contestada, após o aceite da Muralha. A rota civil de Bravamar até Forjaponte é inteiramente segura contra PvP.
- **Sudoeste.** A rota da P2.3 liga Bosque do Orvalho → Várzea dos Salgueiros → Charco das Lanternas → Porto Junco → Costa das Marés. Brejo da Bandeira e Restinga Partida são a extensão futura.
- **Leste.** Bravamar → Recanto do Cobre → Desfiladeiro Ferrugem → Mata do Sal → Vigília Alta → Passagem dos Cedros. As extensões futuras vão do Desfiladeiro ao Planalto Rubro, Serra Sangrenta, Dunas de Vidro e Fenda Leste, e dos Cedros ao Bosque Obsidiano e Fenda do Ouro.
- **Mar.** Porto de Bravamar → corredor de navegação em mar aberto → cais da Cidade da Ilha. O desembarque fica em área verde. As saídas da cidade levam ao Ancoradouro da Névoa e às Ruínas da Vigia. São duas rotas avançadas que se conectam no alto da ilha e seguem para o leste.

### Cidades e serviços

| Local | Função e identidade | NPCs e conteúdo |
|---|---|---|
| C1 Bravamar · início | Vila inicial, economia básica e arena. Porto como distrito | Tutorial, mercado, contratos, ofícios iniciais e capitã do porto para missões futuras |
| C2 Forjaponte · acesso sugerido 8–12 | Centro metalúrgico e ponte comercial do noroeste | Mestra metalúrgica, cartógrafo, guarda, corretor e curandeira. Missões de entrega e reconhecimento |
| C3 Porto Junco · cidade segura | Pesca, fitoterapia, alimentos e comércio | Intendente Celina, boticária Ione, corretor Baltasar, cozinheiro Lauro e estaleira Mélia |
| C4 Vigília Alta · cidade segura | Lapidação, comércio e expedições | Lapidária Ester, intendente Lídia, chefe de expedições Rui, corretor Heitor e instrutora Tessa |
| C5 Cidade da Ilha · 45–50 | Pouso seguro, reparo naval e preparação para expedições avançadas | Mestre de cais, cartógrafa naval, curandeiro, intendente e cadeia de missões da ilha |

### Regiões azuis

| ID · região | Nível sugerido | Nicho · criaturas · recurso · ponto de interesse / NPC |
|---|---|---|
| B01 Bosque do Orvalho | 1–5 | Primeiros combates e coleta · gosmas e fauna atual · pinho/cobre/ervas · moinho e marco do guarda-florestal |
| B02 Prado das Cercas | 5–9 | Agricultura e busca de provisões · porcos ferais, abelhas e bandidos atuais · trigo/fibra/argila · fazenda abandonada |
| B03 Corredor do Prado | 7–10 | Estrada de caravanas · cães ferais e saqueadores · madeira e fibra · posto de manutenção e capataz |
| B04 Baixio da Ferraria | 8–12 | Aproximação de Forjaponte · javalis e sentinelas da pedreira · carvão/pedra · ponte, batedor e cesta de entrega |
| B05 Encosta das Brasas | 12–16 | Trilha de mineração civil · morcegos e caranguejos · ferro e pedra da fornalha · forno desativado, inspetora Sabela e guarda Narael |
| B06 Várzea dos Salgueiros | 8–14 | Coleta ao longo do rio · javalis e caranguejos · pinho, ervas e peixe · ponte e barqueiro Elias |
| B07 Charco das Lanternas | 14–21 | Bioma úmido · lodos e morcegos · fibra, cogumelo e argila · Santuário das Lanternas e boticária Líria |
| B08 Costa das Marés | 20–28 | Cadeia costeira civil · caranguejos e salteadores · sal-gema, fibra e peixe · Farol das Marés e guia Délia |
| B09 Recanto do Cobre | 5–9 | Segunda rota segura para coleta e combate leve · caranguejos e salteadores · cobre/argila · Mina Rasa, Barreiro e prospectora Iria |
| B10 Desfiladeiro Ferrugem | 10–15 | Mineração pesada · criaturas atuais da mina · ferro/pedra/sal · mina e posto avançado |
| B11 Mata do Sal | 17–26 | Patrulha e reflorestamento · caranguejos e salteadores · resina, pinho e sal · estação de carga e guarda Dario |
| B12 Passagem dos Cedros | 30–38 | Insumos por rota segura · cervos e sentinelas de quartzo · cedro, quartzo e ervas · observatório e pesquisadora Íris |

### Regiões vermelhas continentais

| ID · região | Nível sugerido | Nicho · criaturas · recurso · ponto de interesse / NPC |
|---|---|---|
| R01 Muralha Rubra | 15–20 | Extração em fortificações · salteadores e caranguejos · ferro concentrado · posto abandonado, sentinela Ivara e aviso de risco no portão |
| R02 Bosque da Cinza | 12–18 | Madeira em corredores estreitos · feras e dríades · carvalho/resina · torre de vigia |
| R03 Pedreira Contestada | 14–20 | Disputa por veios · golems e mineiros renegados · ferro/pedra · guindaste e trilhas laterais |
| R04 Brejo da Bandeira | 22–28 | Coleta rápida em terreno aberto · crocodilos e saqueadores · estanho/juncos · passarela |
| R05 Restinga Partida | 26–32 | Caça em recifes · piratas e enguias · sal/pérolas · naufrágio |
| R06 Planalto Rubro | 18–24 | Mineração sob disputa · lagartos e golems · basalto/prata · fronteira fortificada |
| R07 Serra Sangrenta | 24–30 | Rotas altas e baixas · lobos e elementais · prata/cedro · posto soterrado |
| R08 Dunas de Vidro | 30–38 | Exploração desértica · escorpiões e sentinelas · quartzo/aloé · obelisco |
| R09 Fenda Leste | 38–45 | Desfiladeiro profundo · bestas cristalinas · minério aurífero · ponte natural |
| R10 Bosque Obsidiano | 35–42 | Colheita sob emboscada · dríades hostis · resina escura/obsidiana · ruínas de extração |
| R11 Fenda do Ouro | 42–48 | Mineração avançada · escaravelhos e guardiões · ouro/cristais · fornalha em ruínas |

### Regiões vermelhas da ilha

Faixa proposta para o conjunto **45–50**. Criaturas comuns e elites são planejadas por função de combate. A validação de assets e o balanceamento definem quais entram na versão final.

| ID · região | Função · criaturas · recurso · referência |
|---|---|
| I01 Ancoradouro da Névoa | Primeira saída oeste · saqueadores e caranguejos · madeira de naufrágio · balsas encalhadas |
| [I02 Costa Cortante](p3/I02.md) | Níveis 47–48 · saída norte do Ancoradouro · siris e gaivotas · sal cristalino · Vigia do Vento |
| [I03 Escarpa do Vento](p3/I03.md) | Níveis 49–50 · saída norte da Costa Cortante · harpias e felinos · fibra de escarpa · Torre Caída |
| [I04 Coroa da Ilha](p3/I04.md) | Nível 50 · acesso pela Escarpa · guardiões de pedra · minério da Coroa · Marco do Cume · ligação sul com I05 |
| [I05 Ruínas da Vigia](p3/I05.md) | Níveis 46–47 · saída norte do Farol e ligação à Coroa · sentinelas e espectros · fragmentos antigos · Pátio do Sino Partido |
| [I06 Jardim de Coral](p3/I06.md) | Níveis 48–49 · acesso pela Coroa · crustáceos e elementais · coral fossilizado · terraços de maré |
| [I07 Falésias do Trovão](p3/I07.md) | Níveis 49–50 · acesso pelo Jardim de Coral · aves e golems · quartzo carregado · arcos expostos |
| [I08 Vale do Abismo](p3/I08.md) | Nível 50 · acesso pelas Falésias · feras e sentinelas · obsidiana profunda · caldeira vulcânica e sondagem |
| [I09 Ponta da Tempestade](p3/I09.md) | Nível 50 · saída oeste do Vale · Regente da Tempestade · Assinatura da Tempestade · Farol Quebrado |

### Presença local nas áreas vermelhas

Cada zona vermelha tem ao menos um personagem com papel local. Na sequência R01–R11: sentinela desertora, lenhadora exilada, mestre de guincho, piloteira do brejo, náufrago, inspetora mineira, guia serrano, astrônoma, cartógrafo de pontes, coletora de resina e metalúrgico foragido. Na sequência I01–I09: resgatador de carga, vigia de falésia, montanhista, guardiã do marco, arqueóloga, naturalista, reparadora de arcos, guia de campo e expedição desaparecida com sobrevivente. Encontrá-los pode abrir diálogo, pistas ou missões. A presença de NPCs não altera a política PvP dessas zonas.

## Regras de continuidade e risco

- Estradas, pontes, cais e mar usam coordenadas contínuas. O cliente carrega terreno e modelos antecipadamente. Entrar em uma região altera nome, política de PvP e conteúdo visível, enquanto o personagem segue na mesma posição e direção. Ausência de uma região no cliente nunca autoriza o servidor a deixá-lo andar em terreno inválido.
- Nos limites vermelhos, o servidor usa a posição real dos participantes para autorizar PvP. Placas, terreno e HUD mostram o risco antes da entrada. Preservar saída livre e proteção bilateral da arena como ponto de partida. Regras de perda, recompensa e combate naval exigem decisão separada. A proposta inicial é manter recursos indispensáveis disponíveis por cadeias azuis.
- Ilha acessível apenas por embarcação habilitada, a partir de rota náutica em coordenadas do mundo. Proposta inicial de teste é nível 45, barco oceânico sob controle de capitão habilitado e sequência de missões concluída. Cada passageiro também precisa cumprir os requisitos pessoais. O servidor verifica elegibilidade no embarque e no corredor, com retorno seguro em caso de desconexão, recusa ou falha. O porto tem acesso público. A autorização delimita a rota oceânica avançada. Porto e mar são espaços físicos.
- Cidades têm NPCs e serviços. Nas áreas de caça, distribuir guias, postos, personagens itinerantes e objetivos ambientais conforme a função de cada local. A ficha de produção de cada região precisa definir silhueta e bioma, inimigos e comportamento, recurso e consumidor, pontos de interesse, NPCs e missões, rotas, bordas e teste de travessia.

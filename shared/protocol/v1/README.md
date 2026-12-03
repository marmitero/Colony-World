# Protocol v1 / P0.3
Local HTTP JSON; server only listens on loopback. Browser-originated requests rejected. Never expose this dev service on public network.
- GET /healthz: service, status, phase, protocol_version, database="local_file"; not PostgreSQL.
- GET /v1/hello: hello.schema.json.
- POST /v1/auth/register: email/password, 201 account {id,email,created_at}.
- POST /v1/auth/login: email/password, 200 {account,token,expires_at}. Token stays in client memory.
- GET /v1/auth/me: Authorization: Bearer token, 200 account or 401.
- POST /v1/auth/logout: Authorization header, 204, invalidate session.
Request body JSON <=4096 bytes. Email normalized/validated; password 12–128 UTF-8 bytes (schema length is informational Unicode character count; backend bytes authoritative). Errors: invalid_request 400, invalid_credentials 400, account_unavailable 409, session_expired 401, rate_limited 429, invalid_content_type 415, internal_error 500, forbidden_origin 403. Login failure remains generic. API records no credentials or session tokens in logs. Sessions expire after 12h or 30min inactivity; one session per account. No session after restart.
Local store is development-only; PostgreSQL and TLS/public auth verification/recovery are production gates. No gameplay commands yet; character endpoints below.

## P0.3 — personagens
GET /v1/characters retorna {"slots":[null,... cinco posições],"selected_id":""} para a conta autenticada. POST /v1/characters recebe slot integer 1–5, name, appearance {body: standard|sturdy,outfit: earth|forest|ocean}; 201 retorna roster atualizado. POST /v1/characters/{id}/select, /delete, /cancel_delete retornam roster atualizado (200). Todos exigem Bearer válido e propriedade; 401 sessão; 400 invalid_character; 409 slot_occupied, name_taken ou deletion_pending; 404 character_missing. Delete agenda 72 h, sem remoção imediata. O servidor cria os itens iniciais, nunca confia no cliente. GET /v1/hello agora phase P0.3 e mode character_selection; health P0.3 local_file. Porta 3000 preservada.

## P0.4 — world preview
Health/hello phase P0.4, hello mode world_preview. No new gameplay commands. Bravamar is art-only client-side inspection after authenticated character selection. Port 3000 preserved. Server authoritative movement, combat and zone enforcement are future phases.


## P0.5 — local movement
Health/hello phase P0.5, hello mode=movement, gameplay=true (movement only). GET /v1/world/state requires an authenticated selected character. POST /v1/world/move accepts {dx,dz,run}; no position from client. Direction norm <=1.01; server time delta capped 0.16s, speed 4.5m/s walking or 6m/s running; shared 126 OBB collision footprints + shoreline and pier limits. State {x,z,zone,character_id}, session-selected ID only, position in process memory (not restart durable yet). POST /v1/characters/{id}/appearance accepts body/outfit/face/skin/hair/hair_color, verifies ownership and deletion status; updates only appearance. P0.3 missing fields are supported. Port 3000 retained.


## P0.6 — diálogos e tutorial
Health/hello phase=P0.6, mode=tutorial. GET /v1/world/quests returns {progress,title,objective,targets,completed,total} for the selected character. POST /v1/world/interact accepts {npc_id,action}; action=talk,accept,complete,pause,resume. Response {npc,quest,text,choices}. Server checks selected character and actual distance <=2.8m. npc_missing 404; npc_too_far and invalid_tutorial_action 409. Progress lives in local character roster, independent per character and durable on restart. No rewards in gold/XP/items yet; eligibility to future land deed only. Port 3000 retained.


## P0.7 — exploração
Health/hello phase=P0.7, mode=exploration. Estado e movimento incluem map=bravamar|bosque. POST /v1/world/travel accepts {destination}; server validates selected character, current map, proximity <=3m to fixed portal, and returns authoritative position/map; portal_unavailable 409. Only the west exit is enabled. Forest is non-PvP; NPC interaction only in Bravamar. Map/position are process memory until P0.13.


### Complemento P0.7 — mundo contínuo
Coordinates in /v1/world/state and /v1/world/move are global and continuous. Bravamar retains its original coordinates; forest local positions are translated by (-95,-3). Region changes at global x=-47.5 only, with no relocation, no scene reload. The legacy /v1/world/travel route now returns HTTP 410 walk_between_regions. The server selects collision geometry from the global coordinate, not from a client-provided region. Region configuration in client/world/regions.json and server/internal/world/regions.json is identical.


## P0.8 — combate PvE
Health/hello phase=P0.8, mode=combat. State and move return previous global position fields plus combat snapshot (level, xp, xp_next, points, attributes, hp/max_hp, mana, energy, attack, armor, crit, dead, event counters, cooldowns and 19 private encounter mobs). POST /v1/world/attack {target,kind:basic|cut}; POST /v1/world/attributes {attribute:strength|agility|intelligence|vitality|spirit}; POST /v1/world/respawn {}. Server owns range, line of sight, cooldown, damage, XP, attribute costs, state and respawn. 409 combat_unavailable or attribute_unavailable; attack rejection includes fresh state. No client-provided harm or reward values. Only forest PvE; no PvP or loot. XP and stats saved atomically in characters-v1.json; encounters/health/position in memory until P0.13. Per-character monsters until multiplayer P0.12. Legacy travel remains 410. Migration 006 prepared.

### P0.8 — rotina de combate
Mob snapshot adds heading radians (world +Z forward) and state=patrol. Client auto-approach uses existing movement directions and issues ordinary attack requests only when in range and cooldown ready. No new command accepting position, damage or rewards. Server mob patrol uses bounded accessible goals and independently validates attacks. Slime interval 1467ms.


## P0.9 — inventário
Health/hello phase=P0.9, mode=inventory. Position/combat snapshots add inventory {items,equipment,gold,weight_g,max_weight_g,slots,max_slots,move_factor,potion_cd_ms}; combat adds loot, loot_gold, loot_lost, heal_event, heal. POST /v1/world/equipment {slot,item} (empty item unequips); POST /v1/world/potion {}; POST /v1/world/buy {npc,item} (one unit, server price and proximity). 409 inventory_unavailable / potion_unavailable. Starter accounts unchanged; absent equipment maps to starter kit if owned. Server owns caps, requirements, stock offers, XP/loot and durable cooldown, atomic roster update. No selling, player market or trading. Migration 007 prepared.


## P0.10 — coleta
Health/hello fase P0.10, mode=gathering. Snapshot world includes gather {nodes,active,continuous,remaining_ms,level,xp,xp_next,event,item,quantity,reward_xp,notice}. POST /v1/world/gather {node,continuous}; POST /v1/world/gather_stop {}. Server confirms node, equipped tool, proximity, region, capacity, HP, and reservation. Heartbeat movement executes one load after 6s with durable inventory+collector XP; no offline catchup. Shared reservations/charges in process memory; lease 2s and limit 15min. Movement/damage/death/combat/logout/character selection stop session. 409 gather_unavailable with state on invalid start. No direct item or XP input. Migration 008 prepared.

## P0.11 — Desfiladeiro Ferrugem
Health/hello fase P0.11, mode=gathering. Estado/movimento com map=bravamar|bosque|ferrugem; x=47.5 delimita a região leste, sem portal; coordenadas da região local traduzidas por (+95,-3). zone=pvp_future em x>=123 é somente sinalização de uma área futura, sem combate entre jogadores. Monstros e nós de ambas as regiões são enviados; servidor valida região, colisão, alcance, tier e ferramenta. T2 exige Coletor 10 e pickaxe T2; 7s base/carga, potência 1.1, XP 16/12, respawn 180s. Protocolo v1 e armazenamento existente permanecem compatíveis. Nenhum novo endpoint.

## P0.12 — multiplayer local
Health/hello fase P0.12, mode=multiplayer. Snapshot adiciona peers (array sempre presente em respostas de estado): character_id, name, appearance, level, x, z, heading, motion=idle|walk|run, dead, attack_event. Exclui o próprio personagem, raio 65m (inclusive entre fronteiras de região); expiração de presença após 3s sem heartbeat. POST /v1/world/leave encerra presença e coleta do personagem selecionado, 204; logout e mudança de personagem fazem o mesmo. O cliente usa o movimento autoritativo a 10Hz para receber snapshots e interpola avatares remotos. Não são enviados dados de conta, inventário ou saldo de terceiros. Monstros são uma única população por processo, um alvo por criatura, seleção do mais próximo em alcance, último atacante assume aggro; último golpe recebe XP/loot uma vez, sem grupos. Nós já eram únicos. Simulação avança em chamadas de estado/movimento/ação com delta global, não multiplicado pelo número de clientes. Sem servidor público ou PvP; loopback 3000 e contas locais mantidos.

## P0.13 — persistência e recuperação
Hello phase=P0.13, mode=persistence. Estado mantém protocolo v1 e formato de P0.12. GET /v1/world/state é o resync autenticado (interrompe coleta anterior); cliente congela previsão, limpa fila e tenta após 1/2/4/8s, sem reenviar ações. HTTP 401/404 retorna ao login. Hash SHA-256 da sessão, proprietário e datas persistem em sessions-v1.json (12h absolutos, 30min inativos; último uso gravado até uma vez por minuto). Nunca salva bearer ou senha. characters-v1.json mantém versão 1 e novo campo opcional world, versão 1 do checkpoint. Recompensa PvE, carga de coleta e poção usam uma substituição única do arquivo, incluindo progresso/inventário/estado resultante; falha de gravação reverte mutação em memória. Checkpoints gerais ~2s no movimento e imediatos em ações/saída. Sem retomada de reservas, aggro, patrulha ou ataques em curso; respawns vencidos resolvidos conforme relógio. Protocolo não aceita posição/HP/recompensa do cliente. Servidor local continua 127.0.0.1:3000.

## P0.14 — polimento
Hello phase=P0.14, mode=persistence. Nenhum campo novo, endpoint, alteração de balanceamento, armazenamento ou autoridade. Cliente deriva feedback visual e sonoro dos contadores existentes (attack_event, hurt_event, kill_event, heal_event, gather.event) e da mudança de região; resync redefine baseline e não reproduz eventos antigos. Histórico de atividade local limitado a 16 entradas, não é chat multiplayer.

## P0.15 — fechamento do vertical slice
Hello phase=P0.15, mode=persistence. Protocolo v1, armazenamento local e todas as mecânicas aprovadas preservados; não há alterações de schema ou parâmetros. Manifesto de demonstração release-p015.json (fora do runtime de rede) registra fase, plataforma, versão Godot e SHA-256 de pack e servidor. Launcher verifica integridade antes de executar, usa loopback 3000; modo fonte permanece disponível. Não é assinatura de distribuição.

## P1.1 — carreiras e preparo
Hello phase=P1.1, mode=persistence, protocol 1. Snapshot acrescenta careers (hunter, collector, preparer, builder, merchant, farmer => level,xp) e craft_cd_ms. POST /v1/world/craft {"recipe":"health_potion_t1"}; servidor valida NPC Nilo, distância, vida, nível e cooldown; 409 recipe_unavailable. Consumo, saída, XP Preparador e cooldown gravados juntos. Saves antigos sem careers usam nível 1/0 XP. Outros três percursos civis permanecem inativos, sem endpoint genérico de XP.

## P1.2 — refino e estações
Hello phase=P1.2, mode=persistence. Catálogo stations.json vincula estação, NPC, profissão e tier. POST /v1/world/craft permanece ID de receita; Preparador P1.1 conclui imediato/cooldown 4s, Coletor inicia lote temporizado. Snapshot acrescenta refine {active,remaining_ms,event,item,quantity,xp,notice}. Heartbeat move estacionário autenticado conclui após prazo se vida, estação, sessão, alcance, requisitos e capacidade ainda válidos; lease 2s, um lote por personagem, sem produção offline. POST /v1/world/refine_stop cancela sem consumo. Logout, troca de personagem, resync, movimento/dano, ação incompatível ou fechamento de diálogo cancelam. Insumos/saída/XP são registrados atomicamente em roster no fim; nenhuma nova migração.

## P1.2.1 — comunicação compacta e reconciliação

Health/hello fase P1.2.1. POST /v1/world/move aceita opcionalmente steps (lista de {dx,dz,run,ms}, até 32 amostras e 400 ms totais) e compact (boolean). O servidor limita o deslocamento por tempo e colisões; entradas legadas continuam aceitas. Em resposta compact=true, combat.mobs pode ser omitido ou conter apenas monstros a até 70 m, inventory e gather.nodes podem ser omitidos; o cliente mantém o cache até atualização. Progresso individual, peers e carreiras permanecem presentes. Ações e GET /v1/world/state retornam snapshot completo. Consulte docs/p1/P1.2.1.md.

## P1.3 — Residências
Health/hello fase P1.3, protocol_version=1. POST /v1/world/residence {op,name}: inspect, buy, enter, exit, request, invite, approve, deny, revoke. name é nome exato de personagem para gestão ou visita; vazio em enter indica propriedade própria. buy exige elegibilidade do tutorial, Sela próxima, vivo, 10.000 G e ausência de escritura. enter exige Sela, vivo e acesso registrado. Permissões persistentes por personagem. Resposta 200 é snapshot completo com residence {price,gold,eligible,owned,guests,requests,access}; 409 inclui error e residence para atualizar interface. Snapshots de residência incluem map=residence, instance (ID do dono), coordenadas locais representadas em x=1000±15,65, z=±15,65, zone=safe; pares só da mesma instância. Ao desconectar voluntariamente/reiniciar servidor retorna ao ponto público de entrada. Mundo público não recebe jogadores de residência; revogação retira presença e próximo heartbeat retorna visitante à cidade.

## P1.4 — Construção

Health/hello fase P1.4. Comando de teste residencial restaurado apenas no modo local opt-in. POST /v1/world/building {op,building}: place exige recipe,x,z,rotation (grid 1 m, rotação 0/90/180/270, coordenadas relativas ao centro); dismantle usa building.id. Servidor seleciona o dono autenticado dentro da propriedade, valida HP, nível, insumos, limite de 64, perímetro, corredor, colisão com estruturas e presença. Saldo de materiais, XP e lista de estruturas gravados juntos. Snapshots de residência incluem buildings (array, inclusive vazio); em compact, enviado na cadência de detalhes de 500 ms ou em resposta completa; ausência significa cache inalterado. Fragmentos não informam propriedade alheia. Visitas mantêm colisão autoritativa e visualização.

### Auxiliar temporário local
POST /v1/world/dev/residence {}: habilitado somente com CW_RESIDENCE_TEST=1; personagem autenticado selecionado e vivo. Completa saldo até 10.000 G e elegibilidade se sem escritura, leva à Sela, retorna snapshot completo. Não altera estruturas ou materiais, desativado por padrão.


POST /v1/world/dev/creative {} alterna modo por sessão/personagem autenticado, somente com flag de desenvolvimento local. Snapshot completo/compacto inclui creative (bool). Build usa modo determinado pelo servidor; peças gratuitas marcadas creative=true, sem XP/insumos/refund. Família connection=fence/floor permite contato, floor não bloqueia nem ocupa camada sólida.

P1.4.1: health/hello phase=P1.4.1, protocolo v1. Cliente/launcher recusam fase anterior; comando de teste não suportado informa erro sem encerrar sessão.

P1.4.2: POST /v1/world/building op=edit aceita building.id,x,z,rotation. Receita e origem criativa são obtidas do registro existente, edição não concede XP nem modifica inventário; proprietário no próprio terreno e posição válida, desconsiderando o próprio footprint. Snapshot e persistência permanecem iguais. Health/hello phase=P1.4.2.

## P1.5 — Fazenda
Health/hello phase=P1.5. POST /v1/world/farm {op,product,building_id}; owner selected in own residence. Plant wheat/pumpkin, water, fertilize, harvest, adopt pig, feed, collect, clear. Snapshot farm array of FarmView (building_id,kind,product,status,started_at,ready_at,fertilized,creative,remaining_ms,stage) when in residence, compact at details cadence. Farm state bound to stable building ID; editing preserves crops/animals; dismantle occupied rejected. Atomic inventory/XP and state, server clock. Creative cycles 5 s, no outputs/XP.

## P1.6 — Preparador e consumíveis
Health/hello phase=P1.6. POST /v1/world/craft mantém receita e validação de estação/proximidade/nível. POST /v1/world/consume {item} consome uma refeição/bebida e substitui buff do grupo meal/drink. CombatView.buffs sempre inclui array dos ativos (item,group,remaining_ms), efeitos aplicados no servidor e expiração persistente em timestamp. POST /v1/world/potion aceita opcional item=potion_health ou potion_health_t2; {} permanece T1. Recarga compartilhada 45 s, cura limitada a HP máximo.

## P1.7 — Mercado
Health/hello phase=P1.7. POST /v1/world/market {op,side,item,price,quantity,order_id}; inspect, place, cancel, claim; requer personagem vivo próximo a Oren, somente conta selecionada. place reserva gold/itens e taxa, cruza preço/tempo (contas distintas), liquida a preço da ordem existente. cancel devolve saldo à custódia; claim item=gold ou ID de item até capacidade. Snapshot completo com market {orders:[id,side,item,price,remaining,mine],wallet:{gold,items,history,xp_day,xp_today}}; somente o próprio saldo/histórico; nenhuma informação de conta de terceiros. 409 operação indisponível. Atomicidade no mesmo characters-v1.json.

P1.8: health/hello phase=P1.8. POST /v1/world/market op=take, order_id,item,price,quantity; compra imediata de ordem de venda exata, sem anúncio, com taxa de venda existente. Rejeita oferta alterada/removida ou quantidade insuficiente sem cobrar. place ainda oferece ordem futura de compra/venda.

### P1.8 — Contratos
POST /v1/world/contracts com op inspect, create (item, quantity, reward, hours, request_id), accept/deliver/cancel/abandon (id). Exige personagem selecionado, vivo, próximo de Oren. Retorna snapshot + contracts (entries, catalog, now, wallet); recusa 409 contract_unavailable. IDs de contas não são expostos. Custódia comum ao mercado, saque pelo endpoint de mercado.

### P1.9 — Arena PvP

Health e hello anunciam `phase=P1.9`. A posição usa `zone=arena` no círculo de Bravamar. `POST /v1/world/attack` aceita `target=player:<character_id>` e os tipos existentes `basic` e `cut`. O servidor valida o alvo e a fronteira e retorna `409 combat_unavailable` quando a tentativa é inválida. Os snapshots expõem `combat.arena_exit_ms` durante o saída livre. Entre jogadores no círculo, a lista `peers` inclui `arena`, `hp` e `max_hp`, com HP zero representado por ausência do campo e `dead=true`.

### P1.10 — Prado das Cercas

Health e hello anunciam `phase=P1.10`. Snapshots usam `map=prado` e `zone=safe` na região a oeste do Bosque. O fluxo de movimento, coleta e combate permanece no protocolo v1.

### P1.11 — Forjaponte

Health e hello informam `phase=P1.11`. Os IDs de região novos são `corredor`, `baixio` e `forjaponte`. O diálogo usa `forge_deliver` com Caio para a entrega de trigo. O diário expõe `forge_objective` quando a missão regional está ativa ou concluída.

### P1.12 — Ofícios da Estrada

Health e hello informam `phase=P1.12`. O diário pode retornar `economy_objective` e `economy_focus`, com `economy_step` e o identificador da especialização em `progress`. Bruna apresenta as ações `economy_focus_bread` e `economy_focus_infusion` após a Estrada da Ferraria. As rotas existentes de produção e consumo registram o avanço no mesmo salvamento da transação.


## P2.0 — Interesse por proximidade

O campo `phase` de `/healthz` e `/v1/hello` passa a `P2.0`. O formato de persistência e a versão 1 do protocolo continuam válidos. Nas projeções de mundo, `combat.mobs_complete` e `gather.nodes_complete` indicam que as respectivas listas representam todo o conjunto próximo, mesmo quando a lista vazia é omitida no JSON. Em uma resposta compacta sem o indicador, o cliente conserva a última lista recebida. Uma mudança de região ou instância força o envio dos dois conjuntos atuais. A residência recebe conjuntos externos vazios.

## P2.1 — Recanto do Cobre

A fase anunciada é `P2.1`. A região usa o identificador `recanto`. O diário pode incluir `recanto_objective`, e o diálogo com Iria usa as ações `recanto_survey_accept` e `recanto_survey_show`.

## P2.2 — PvP continental piloto

Health e hello anunciam `phase=P2.2`. A Encosta usa `map=encosta` e `zone=safe`. A Muralha usa `map=muralha` e `zone=pvp`. A lista `peers` inclui `pvp=true` e os campos de vida entre participantes na mesma área de PvP, inclusive na Arena, que mantém `arena=true`. O servidor valida o alcance, a colisão e a divisa ao processar `target=player:<character_id>`. O diário pode incluir `ash_objective`. A missão usa `encosta_route_accept` com Sabela e `encosta_route_report` com Narael.

## P2.3 — Rota sudoeste

Health e hello anunciam `phase=P2.3`. A rota usa `map=varzea`, `charco`, `porto_junco` e `costa_mares`, todos com `zone=safe`. O diário pode incluir `coast_objective`. As ações da missão são `coast_supplies_accept` com Elias e `coast_supplies_show` com Lauro. A ação `porto_register` com Celina grava `progress.porto_discovered` e habilita o retorno ao porto após derrota no sudoeste. O mercado, a coleta de `tide_fish`, a compra e o preparo de `fish_broth` usam os respectivos endpoints existentes e as mesmas validações de alcance no servidor.

## P2.4 — Rota sudeste

Health e hello anunciam `phase=P2.4`. Os mapas novos são `mata_sal`, `vigilia_alta` e `passagem_cedros`, com `zone=safe`. O diário pode incluir `cedar_objective`. As ações da missão são `cedar_survey_accept` com Dario, `cedar_survey_observe` com Íris e `cedar_survey_report` com Rui. A ação `vigilia_register` com Lídia grava `progress.vigilia_discovered` e habilita o retorno à praça após derrota em um dos três novos mapas. O mercado, o lote `polished_quartz_t2` e a peça `quartz_floor` usam as operações atuais.

## P2.4.1 — Polimento visual continental

Health e hello anunciam `phase=P2.4.1`. As posições de rede e os saves continuam em X/Z. O cliente usa a altura da superfície visível para desenhar personagens, criaturas, câmera e cursor. O servidor continua autorizando travessia e combate no plano e usa as mesmas colisões de troncos das cenas do cliente. A fase sincroniza os catálogos de colisão sem migrar posições.

## P2.4.2 — Hidrografia

Health e hello anunciam `phase=P2.4.2`. Os catálogos de colisão passam a compartilhar perfis de rios, lagoas e costa entre cliente e servidor, com janelas de passagem nas pontes e no cais. As posições de rede e os saves continuam em X/Z. A correnteza e as ondas são efeitos visuais.

## P3.1 — Navegação costeira

Health e hello anunciam `phase=P3.1`. `POST /v1/world/naval` recebe `op` e, para carga, `item` e `quantity`. O servidor define o barco, a vaga, as permissões, os assentos e os limites da água. Estado completo e movimento compacto incluem `boat_id`, `boat_seat` e `naval` por proximidade. A carga no bloco `naval` pertence apenas ao personagem autenticado.

## P3.2 — Expedição ao Farol da Vigília

Health e hello anunciam `phase=P3.2`. O estado naval recebe licença, cais próximo, disponibilidade de atracação e o último cais do barco. `POST /v1/world/naval` aceita `op=outfit` no estaleiro continental com licença válida. Embarque na expedição valida as missões e o nível também para passageiros. Cais e carta partilham `voyage.json` no cliente e no servidor.

A revisão costeira anuncia `phase=P3.2.1`. A faixa caminhável da enseada usa o contorno compartilhado em `regions.json`, aplicado à posição e à colisão em ambos os lados.

A revisão `phase=P3.2.2` compartilha `shore_access.json` em Go e Godot para validar a areia costeira. O movimento terrestre e a navegação consultam o contorno seco. Rios e lagoas mantêm seus perfis compartilhados de colisão.

# Catálogo e balanceamento implementados — P0.15

Gerado de catálogos cliente/servidor e fórmulas Go vigentes. Valores teóricos, não medição de tempo de jogo. O GDD permanece alvo de todo o jogo; esta auditoria restringe-se à P0.

## Inventário de conteúdo

| Conteúdo | Quantidade |
| --- | --- |
| Regiões | 3 |
| NPCs | 12 |
| Inimigos | 38 |
| Espécies | 8 |
| Nós | 62 |
| Colocações | 929 |
| Colisores | 395 |
| GLBs runtime (inclui duplicações entre menus/mundo) | 66 |
| Ícones de itens | 28 |
| Arquivos OGG do mundo | 13 |
| tool | 3 |
| weapon | 3 |
| consumable | 1 |
| armor | 2 |
| material | 19 |

## Catálogo completo

Materiais ocupam bolsa e são obtidos; utilidades descritas são receitas futuras, **não** crafting já implementado. Equipamentos/poções têm uso atual. Durabilidade, venda e comércio entre jogadores ficam futuros.

| ID | Nome | Tier | Peso (g) | Pilha | Origem atual | Uso |
| --- | --- | --- | --- | --- | --- | --- |
| tool_wood_pickaxe | Picareta de madeira | 1 | 0 | 1 | Kit inicial | Ferramenta inicial vinculada; mineração e pedras. |
| tool_wood_axe | Machado de madeira | 1 | 0 | 1 | Kit inicial | Ferramenta inicial vinculada; corte de madeira. |
| weapon_wood_sword | Espada de madeira | 1 | 0 | 1 | Kit inicial | Arma inicial vinculada. Ataque físico + escala FOR. |
| potion_health | Poção de vida | 1 | 300 | 20 | Kit inicial ×2, nilo (4 G) | Cura 20% da vida máxima + 20. Recarga 45s. |
| weapon_iron_sword | Espada de ferro reforçada | 1 | 2500 | 1 | tovan (8 G) | Espada T1 incomum, +3% de dano base. Requer FOR 12 e AGI 10. |
| armor_leather | Colete de couro | 1 | 2000 | 1 | elara (6 G) | Torso leve T1: proteção física e resistência; +2% mana. |
| armor_metal | Peitoral de metal | 1 | 5000 | 1 | elara (10 G) | Torso médio T1: proteção física e resistência; +1 energia. |
| slime_essence | Lodo de gosma | 1 | 500 | 99 | Gosma | Insumo para poções, runas e manutenção de estações. |
| hide | Couro bruto | 1 | 1000 | 99 | Cervo | Couro tratado, bolsas, armaduras e selas. |
| meat | Carne crua | 1 | 500 | 99 | Porco selvagem | Refeições, conservas e ração. |
| honey | Mel silvestre | 1 | 250 | 99 | Abelha do bosque | Bebidas, poções e refeições. |
| wax | Cera de abelha | 1 | 250 | 99 | Abelha do bosque | Velas, acabamento, compostos e preparação. |
| bone | Osso | 1 | 500 | 99 | Cervo, Morcego da mina, Porco selvagem, Salteador ferrugem | Adubo, cola, cabos e catalisadores. |
| essence | Essência natural | 1 | 250 | 99 | PvE (15%) | Alquimia, runas e manutenção de estações. |
| resin | Resina | 1 | 500 | 99 | Gosma | Cola, acabamento e catalisador. |
| pine_log | Tronco de pinho | 1 | 1000 | 99 | Pinho | Pranchas, carvão, ferramentas e estruturas. |
| copper_ore | Minério de cobre | 1 | 1500 | 99 | Veio de cobre | Lingotes, ferramentas, ferragens e joias. |
| dew_herb | Erva do orvalho | 1 | 250 | 99 | Erva do orvalho | Poções, chás, refeições e tônicos. |
| wild_mushroom | Cogumelo silvestre | 1 | 250 | 99 | Cogumelo silvestre | Refeições, alquimia e adubo. |
| tool_iron_pickaxe | Picareta de ferro | 2 | 2600 | 1 | tovan (12 G) | Coleta T2; requer Coletor 10. Potência 1,10. |
| weapon_steel_sword | Espada de aço T2 | 2 | 3000 | 1 | tovan (30 G) | Dano base T2 24. Requer FOR22 AGI14. |
| iron_ore | Minério de ferro | 2 | 1500 | 99 | Veio de ferro, Ciclope das pedras | Lingotes, ferragens, ferramentas. |
| rust_stone | Pedra ferruginosa | 2 | 1500 | 99 | Pedra ferruginosa, Caranguejo rochoso | Construção, catalisadores e abrasivos. |
| rock_salt | Sal de rocha | 2 | 250 | 99 | Sal de rocha | Conservas, refeições, ração. |
| rust_scrap | Fragmento ferrugento | 2 | 500 | 99 | Salteador ferrugem | Reciclagem, ferragens e reparos. |
| bat_wing | Asa de morcego | 2 | 500 | 99 | Morcego da mina | Tecidos, alquimia e cola. |
| rock_shell | Carapaça de pedra | 2 | 1000 | 99 | Caranguejo rochoso | Armaduras, abrasivos e construção. |
| stone_core | Núcleo pétreo | 2 | 1000 | 99 | Ciclope das pedras | Runas, catalisadores e reparo. |

## Lojas e atributos

| Item | Preço G | Poder | Armadura | Requisitos |
| --- | --- | --- | --- | --- |
| Poção de vida | 4 | 0 | 0 | — |
| Espada de ferro reforçada | 8 | 10.3 | 0 | strength 12, agility 10 |
| Colete de couro | 6 | 0 | 3.9 | vitality 10, agility 10 |
| Peitoral de metal | 10 | 0 | 6.5 | vitality 12, strength 10 |
| Picareta de ferro | 12 | 0 | 0 | — |
| Espada de aço T2 | 30 | 24 | 0 | strength 22, agility 14 |

Bolsa 40 slots/80 kg; a partir de 64 kg, velocidade ×0,85. Kit inicial vinculado (espada, machado, picareta sem peso), 2 poções de 300 g. Ouro inicial zero. Poção: +20% HP máximo +20 a cada 45s, limitada à vida máxima. Sem perda de itens/XP ao morrer.

## Progressão de Caçador e Coletor

Curva de XP compartilhada, experiências independentes. XP necessário = round((90×L^1,43+110)×k), k=0,35 (1–9), 0,50 (10–19), 0,75 (20–34), 1 (35–49). Teto 50; +5 pontos de Caçador por nível, atributos 10–120. Coletor não concede pontos de combate.

| Nível | XP próximo | XP acumulada para alcançar |
| --- | --- | --- |
| 1 | 70 | 0 |
| 2 | 123 | 70 |
| 3 | 190 | 193 |
| 4 | 267 | 383 |
| 5 | 353 | 650 |
| 6 | 447 | 1003 |
| 7 | 548 | 1450 |
| 8 | 655 | 1998 |
| 9 | 768 | 2653 |
| 10 | 1266 | 3421 |
| 11 | 1443 | 4687 |
| 12 | 1627 | 6130 |
| 13 | 1818 | 7757 |
| 14 | 2015 | 9575 |
| 15 | 2218 | 11590 |
| 16 | 2427 | 13808 |
| 17 | 2642 | 16235 |
| 18 | 2862 | 18877 |
| 19 | 3088 | 21739 |
| 20 | 4978 | 24827 |
| 21 | 5332 | 29805 |
| 22 | 5693 | 35137 |
| 23 | 6061 | 40830 |
| 24 | 6436 | 46891 |
| 25 | 6818 | 53327 |
| 26 | 7206 | 60145 |
| 27 | 7601 | 67351 |
| 28 | 8003 | 74952 |
| 29 | 8410 | 82955 |
| 30 | 8824 | 91365 |
| 31 | 9244 | 100189 |
| 32 | 9669 | 109433 |
| 33 | 10100 | 119102 |
| 34 | 10537 | 129202 |
| 35 | 14640 | 139739 |
| 36 | 15237 | 154379 |
| 37 | 15842 | 169616 |
| 38 | 16453 | 185458 |
| 39 | 17072 | 201911 |
| 40 | 17697 | 218983 |
| 41 | 18329 | 236680 |
| 42 | 18968 | 255009 |
| 43 | 19613 | 273977 |
| 44 | 20265 | 293590 |
| 45 | 20923 | 313855 |
| 46 | 21588 | 334778 |
| 47 | 22258 | 356366 |
| 48 | 22935 | 378624 |
| 49 | 23618 | 401559 |
| 50 | 0 | 425177 |

Base nível 1: 200 HP, 100 mana, 100 energia, ataque 26 com espada de madeira, defesa 8, crítico 5%. Espada: poder base +1,6×FOR. Mitigação = min(0,65, DEF/(DEF+100+4×nível atacante)); dano mínimo 1, crítico ×1,5, variação 0,95–1,05. Básico CD 0,9s; Corte ×1,5, 5s, 12 energia. Energia +12/s; regeneração de HP 1%/s após 8s fora de combate. Mana e resistência mágica ainda sem magia funcional.

## Inimigos

| Espécie | Nível | Quantidade | HP | Ataque bruto | CD (s) | XP base no tier/nível | Drop principal | Respawn (s) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Cervo | 1 | 4 | 147 | 12.2 | 2.2 | 24 | hide | 35 |
| Gosma | 1 | 6 | 147 | 12.2 | 1.467 | 24 | slime_essence | 35 |
| Porco selvagem | 3 | 4 | 315 | 14.11 | 2.2 | 24 | meat | 45 |
| Abelha do bosque | 4 | 5 | 161 | 15.04 | 1.65 | 24 | honey | 50 |
| Salteador ferrugem | 10 | 5 | 540 | 32.0 | 2.2 | 48 | rust_scrap | 80 |
| Morcego da mina | 11 | 5 | 390 | 27.36 | 1.65 | 48 | bat_wing | 85 |
| Caranguejo rochoso | 12 | 5 | 665 | 36.4 | 2.2 | 48 | rock_shell | 90 |
| Ciclope das pedras | 15 | 4 | 1316 | 36.55 | 2.2 | 48 | stone_core | 105 |

XP de PvE reduzida por diferença de nível e tier (fatores 1−0,08×diferença e 1−0,22×diferença, pisos 0,1). Drop principal 1 unidade +35% chance de segunda; 15% essência, 5% secundário, 70% chance de ouro (round(1+0,1×nível), penalidade se diferença ≥15). Recompensa última batida, sem grupo. Ataque passivo de algumas famílias apenas após provocação; AI, respawn e colisões autoritativos.

## Coleta

| Material | Tier | Nós | Capacidade | Intervalo base | Respawn | Ferramenta |
| --- | --- | --- | --- | --- | --- | --- |
| Minério de cobre | 1 | 8 | 6 | 6.0s | 120.0s | pickaxe |
| Erva do orvalho | 1 | 12 | 6 | 6.0s | 120.0s | hand |
| Minério de ferro | 2 | 10 | 6 | 7.0s | 180.0s | pickaxe |
| Tronco de pinho | 1 | 12 | 6 | 6.0s | 120.0s | axe |
| Sal de rocha | 2 | 6 | 6 | 7.0s | 180.0s | pickaxe |
| Pedra ferruginosa | 2 | 8 | 6 | 7.0s | 180.0s | pickaxe |
| Cogumelo silvestre | 1 | 6 | 6 | 6.0s | 120.0s | hand |

T1 8 XP manual/6 contínua; T2 16/12, 1–2 unidades por carga, redução com tier inferior ao nível de profissão. Requisito T2 Coletor 10 + picareta de ferro (potência 1,1; ~6,36 s/carga). Reserva exclusiva, alcance 2,8m, sem recompensa offline. Limite 15min por sessão contínua e lease 2s. Não há venda nem crafting no P0.

Estimativa teórica para Coletor 10: 3421 XP acumulados, cerca de 428 cargas manuais ou 571 contínuas, sem bônus e sem considerar caminhada/respawn. Essa progressão pertence à validação de economia futura; não alterada sem aprovação.

**Conclusão:** 19 materiais possuem origem atual e destino projetado, mas nenhum sistema de consumo em receitas nesta fase. Não declarar ecossistema econômico completo. Balanceamento base congelado; ajustar tempo de progressão e utilidade real durante P1, com dados de jogo.

> Histórico congelado em P0.15 (commit 31b796d3ddf4505b74181b264f3c06c5e6d8aacd); P1 mantém o baseline e expande catálogo/receitas por etapa.

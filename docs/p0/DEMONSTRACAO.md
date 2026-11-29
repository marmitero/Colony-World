# Colony World P0.15 — demonstração Windows x64

Este pacote contém cliente pré-importado e servidor Go pré-compilado. Não exige Go, PostgreSQL, Docker nem importação de assets. Requer Godot Engine **4.7.2 Windows x64** (executável oficial fornecido separadamente, em tools/godot/GODOT_EXE.exe, na raiz ou no PATH). A alternativa pelo código-fonte mantém o launcher habitual e exige Go 1.24+.

## Como iniciar
1. Extraia o ZIP em uma nova pasta. Inclua o Godot 4.7.2 conforme acima.
2. Execute `jogar.bat`. A integridade do pack e servidor será conferida. O serviço escuta somente 127.0.0.1:3000.
3. Faça login ou registre uma conta de teste (senha de pelo menos 12 caracteres). Os dados continuam em %LOCALAPPDATA%/ColonyWorld/dev. Contas já criadas no mesmo computador permanecem compatíveis; não apague os dados.

## Roteiro da demonstração
| Ordem | Ação | Resultado |
|---|---|---|
| 1 | Criar conta e personagem; testar os até cinco slots e personalização | Salão animado, aparência persistente |
| 2 | Entrar em Bravamar, F5, WASD, Shift, clique | Três câmeras, cidade explorável, HUD compacta |
| 3 | Conversar com NPC próximo usando E; J para missões | Tutorial e serviços apresentados |
| 4 | Saída oeste, Bosque do Orvalho; Tab/clique, F, 1 | Alvo, aproximação automática, XP, loot e level-up |
| 5 | B equipar ferramentas/armas; H poção; C atributos | Inventário, combate e progressão persistentes |
| 6 | Pinho/veio/planta, T e G, Esc/movimento para cancelar | Coleta manual/contínua; XP de Coletor e materiais |
| 7 | Voltar à cidade e seguir a leste a Ferrugem | Mundo contínuo; inimigos nível 10–15 e nós T2 |
| 8 | Menu, F8, ajustes de áudio | Histórico local, música regional, HUD |
| 9 | Abrir jogar.bat outra vez, usar conta B | Dois personagens próximos sincronizados; mobs e recursos únicos |
| 10 | Fechar segunda janela primeiro, fechar primeira e reabrir | Estado persistido; reconexão automática se servidor reiniciar com cliente aberto |

T2 exige Coletor nível 10 + picareta de ferro, portanto não espere obter ferro imediatamente em um personagem novo. A demonstração não inclui contas de teste prontas, alteração de níveis ou recompensas gratuitas. Recompensas, economia e progressão continuam autoritativas.

## Limites
Vertical slice local; não é ainda o MMORPG completo ou serviço público. PvP, grupos, chat, guildas, viagens /city, residência, preparação, construção, mercadoria entre jogadores, fazenda, raids, PostgreSQL em produção e conteúdo de lançamento pertencem às fases posteriores. O primeiro launcher é responsável pelo servidor: mantenha-o aberto quando estiver usando duas janelas.

## Logs
build/server.err.log, build/server.out.log, build/godot-game.<PID>.log. Nenhuma configuração de sistema é modificada; não exponha a porta local à internet. O pacote contém créditos dos assets CC0 usados. Preserve a pasta de dados antes de qualquer recuperação manual.

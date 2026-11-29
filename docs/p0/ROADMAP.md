# Roadmap P0 — Vertical Slice

P00 aprovada em 27/11/2026. Cada etapa exige código, teste, registro e aprovação antes da próxima. A P0.1 é a fundação técnica; não antecipar mecânicas das próximas etapas.

| Etapa | Entrega e critério |
|---|---|
| P0.1 ✅ aprovada | Fundação cliente/servidor/schema, conexão local e jogar.bat; smoke test |
| P0.2 ✅ aprovada | Tela inicial, autenticação e criação de conta; validação e sessão |
| P0.3 ✅ aprovada | Seleção/criação de até 5 personagens; limites persistentes |
| P0.4 ✅ aprovada | Vila Bravamar: direção artística original, NPCs e arena delimitada |
| P0.5 ✅ aprovada | Avatar, câmera e movimento; validação de estado |
| P0.6 ✅ aprovada | NPCs, diálogo e tutorial |
| P0.7 ✅ aprovada | Bosque do Orvalho; mundo contínuo, novos inimigos e recursos |
| P0.8 ✅ aprovada | Combate, XP e atributos; regras autoritativas |
| P0.9 ✅ aprovada | Inventário, equipamentos e consumíveis |
| P0.10 ✅ aprovada | Coleta, ferramentas iniciais, nós e respawn |
| P0.11 ✅ aprovada | Desfiladeiro Ferrugem |
| P0.12 ✅ aprovada | Sincronização multiplayer e dois clientes |
| P0.13 ✅ aprovada | Persistência, transações e reconexão |
| P0.14 ✅ aprovada | HUD, som e polimento |
| P0.15 ⏳ entregue | Auditoria, regresso, build e demonstração completa |

O cliente Godot e o serviço Go permanecem separados. PostgreSQL é o alvo de produção; P0.13 consolida persistência transacional em arquivo local para o vertical slice. Não afirmar que há MMO até a conexão e persistência completas. Atualizar jogar.bat conforme cada fase.






P0.15 encerra tecnicamente o vertical slice; aceite final pendente do usuário. A P1 (seis profissões T1–T2, terreno/construção, mercado, contratos, arena e expansão de mapas) exige autorização posterior. [Auditoria final](P0.15.md) · [Balanceamento vigente](BALANCE_P0.md) · [Inventário runtime](ASSETS_RUNTIME.md) · [Demonstração](DEMONSTRACAO.md).

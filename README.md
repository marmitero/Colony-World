# Colony World

MMORPG 3D de fantasia medieval orientado à economia, profissões e cooperação. Projeto em pré-produção; Aurevia é o nome provisório do GDD.

## Documentação

- [Character System · piloto CS01 aprovado, inventário, testes e roadmap](docs/character/README.md)
- [CS02 · empunhadura, coleta e transições](docs/character/CS02.md)
- [Catálogo de animações do personagem · 25 GIFs em jogo](docs/character/ANIMACOES.md)
- [Combate · instalação e índice de 197 animações e poses](docs/character/COMBATE.md)
- [GDD, inventário de assets e balanceamento](docs/MMORPG_GDD_Assets_Balanceamento.md)
- [Atlas do mundo aberto](docs/ATLAS_MUNDO_ABERTO.md) e [roadmap proposto](docs/ROADMAP_MUNDO_ABERTO.md)
- [Aquisição e arquitetura de assets](assets/README.md)
- [Manifesto de pacotes](assets/manifest.csv)

A implementação começará pelo vertical slice P0. Os números de balanceamento são propostas a validar. Assets candidatos só entram no runtime após verificação de licença, importação e aprovação visual.

## Status dos assets

33 arquivos originais publicados na pasta `assets/source/` (576 MB decimais), todos verificados. Consulte o manifesto antes de importar. O runtime está reservado para modelos e áudio convertidos e homologados.

## P00 — Homologação técnica e direção artística

P00 aprovada pelo usuário em 27/11/2026. Foram auditados os 33 originais e 1.028 candidatos de modelos, com 21 GLBs normalizados em uma cena-piloto Godot. A fase não implementa gameplay.

- [Relatório P00 e evidências](docs/p00/README.md)
- [Matriz de cobertura e lacunas](docs/p00/COVERAGE.md)
- [Arquitetura técnica](docs/p00/ARCHITECTURE.md)
- [Projeto-piloto Godot](prototypes/p00/README.md)
- [Padrões para agentes](AGENTS.md)

P0 iniciada após aprovação da P00.

## P0.1 — Fundação técnica

- [Roadmap da P0](docs/p0/ROADMAP.md)
- [Relatório P0.1 e testes](docs/p0/P0.1.md)

**P0.1 aprovada pelo usuário:** execução real Windows confirmada.

### Testar no Windows

1. Baixe e extraia o repositório.
2. Instale **Go 1.24+** uma vez e disponibilize **Godot 4.7.2** (executável na raiz, em tools/godot/GODOT_EXE.exe, no PATH ou variável GODOT_EXE).
3. Dê duplo clique em `jogar.bat`. Ele compila e inicia o servidor local, importa o projeto Godot, abre o cliente e encerra apenas o servidor que iniciou ao fechar.
4. Na P1.2, após login e seleção do personagem, use Entrar em Bravamar para controlar seu avatar. PostgreSQL/Docker não são obrigatórios. Aproxime-se de Maia, pressione E para conversar e J para acompanhar as missões.

Não há downloads automáticos, scripts de instalação nem credenciais versionadas.

## P0.2 — Tela inicial e autenticação

- [Relatório P0.2](docs/p0/P0.2.md)
- [Contrato de autenticação](shared/protocol/v1/README.md)

Contas de teste persistentes em %LOCALAPPDATA%/ColonyWorld/dev; não usar credenciais reais. Sessão é local e termina no restart. P0.3 será seleção e criação de personagens.

**Porta local:** 3000 (127.0.0.1). O launcher não encerra processos de terceiros que estejam usando a porta.

## P0.3 — Criação e seleção de personagens

P0.2 aprovada pelo usuário; P0.3 entregue para validação. [Relatório P0.3](docs/p0/P0.3.md). Os personagens são persistidos no mesmo diretório de dados local da conta. A entrada no mundo ainda não está implementada.


## P0.4 — Vila Bravamar

P0.3 aprovada pelo usuário. P0.4 entrega o primeiro mapa 3D com visita de câmera, sem movimentação jogável. [Relatório](docs/p0/P0.4.md) · [Prévia da vila](docs/p0/bravamar-overview.png).

## P0.5 — Avatar e movimentação

P0.4 aprovada. P0.5 aprovada pelo usuário em 28/11/2026: [relatório](docs/p0/P0.5.md), [variantes](docs/p0/avatar-variants.jpg), [animações](docs/p0/avatar-movement.gif). WASD ou clique, Shift correr, Q/E câmera, rodinha zoom. Porta 3000 preservada.

**Perspectivas:** F5 alterna superior, terceira e primeira pessoa; menu Configurações salva a preferência. Botão direito + mouse para olhar nas perspectivas próximas.

## P0.6 — NPCs e tutorial

12 NPCs com identidades, diálogos e funções; três missões introdutórias opcionais e persistentes por personagem. E próximo ao NPC conversa; longe dele mantém a rotação de câmera. J abre o diário. [Relatório e roteiro de testes](docs/p0/P0.6.md). P0.6 aprovada pelo usuário em 28/11/2026.


## P0.7 — Bosque do Orvalho

Primeiro mapa de exploração non-PvP (níveis 1–5), conectado fisicamente a Bravamar por uma estrada a oeste: basta caminhar, sem portal, carregamento ou teletransporte. As duas regiões são carregadas juntas na entrada inicial no mundo. Quatro espécies, quatro famílias de recursos, moinho e trilhas. [Relatório e roteiro de testes](docs/p0/P0.7.md). Aprovada pelo usuário.


## P0.8 — Combate e progressão

Primeiro combate PvE autoritativo no Bosque do Orvalho. Tab/clique seleciona alvo, F aproxima e inicia ataques automáticos de espada, 1 usa Corte, Esc/WASD/clique no chão cancelam, C abre atributos. HP, energia, mana, XP, nível, pontos e alvos no HUD; derrota e renascimento em Bravamar. XP e atributos persistem por personagem. Mundo contínuo e três câmeras mantidos. [Relatório, balanceamento e roteiro](docs/p0/P0.8.md). Aprovada pelo usuário.


## P0.9 — Inventário, equipamentos e consumíveis

Bolsa B: 40 slots/80 kg, ícones, raridade, requisitos, equipar/desequipar, peso e materiais. H usa poção de vida T1 (45s). Derrotas geram XP, materiais e chance de ouro no servidor. Estoque inicial em Tovan, Elara e Nilo, sem mercado entre jogadores. [Relatório e balanceamento](docs/p0/P0.9.md). Aprovada pelo usuário.

### Diagnóstico de materiais
A atualização de P0.9 elimina overrides de materiais do avatar e mantém variantes em cache. O renderer Compatibility permanece habilitado. Teste opcional no Godot local: `GODOT_EXE.exe --path client --script res://material_smoke.gd` (após importar o projeto). Confira `build/godot-game.log` se o erro persistir.

**HUD provisória compacta:** vida/XP no canto esquerdo, região/menu no direito, atalhos embaixo. Menu contém câmera, rótulos, ajuda, missão e retorno ao salão. Ataques aparecem no bosque; alvo e interação são contextuais.


## P0.10 — Coleta
38 nós no Bosque do Orvalho (pinho, cobre, erva e cogumelo). Aproxime-se a 2,8m: T coleta uma carga; G inicia/para coleta contínua, Esc ou movimento cancela. Ferramentas equipadas pela bolsa B; até 6 cargas por nó, 6s por carga, 120s de respawn. Coletor evolui independentemente do Caçador; materiais e XP persistem. [Relatório e testes](docs/p0/P0.10.md). Aprovada pelo usuário em 28/11/2026.


## P0.11 — Desfiladeiro Ferrugem

Segunda saída de Bravamar, a leste: região contínua recomendada para níveis 10–15, com mina, paredões, quatro novas espécies de inimigos e 24 nós T2. Picareta de ferro na loja de Tovan; Coletor nível 10 para extrair ferro, pedra ferrugem e sal-gema. Setor remoto sinalizado para PvP futuro, sem PvP funcional nesta etapa. [Relatório, balanceamento e roteiro](docs/p0/P0.11.md). Aprovada pelo usuário em 28/11/2026.


## P0.12 — Multiplayer local

Dois clientes Godot podem entrar no mesmo servidor local (porta 3000), usando contas distintas. Avatares próximos são sincronizados com nome, aparência, nível, deslocamento e animação; monstros, HP, mortes e respawn são únicos no servidor, assim como reservas e cargas de recursos. Recompensa de PvE ao último golpe, uma única vez; não há grupos, PvP, chat ou conexão via internet nesta etapa. Abra jogar.bat duas vezes, mantenha a primeira janela aberta (ela controla o servidor) e entre com contas diferentes. [Relatório e teste](docs/p0/P0.12.md). Aprovada pelo usuário em 28/11/2026.


## P0.13 — Persistência, transações e reconexão

O serviço local salva posição, vida, energia, cooldowns, mortos até respawn e cargas de recursos. Recompensas/consumíveis e efeitos no mundo são confirmados na mesma gravação atômica. Sessões persistem como hashes com expiração; cliente reconecta automaticamente sem reenviar ações. Compatível com contas e personagens anteriores, porta 3000 e jogar.bat preservados. [Relatório e testes](docs/p0/P0.13.md). Aprovada pelo usuário em 29/11/2026.

### P0.13 — alternativa de inicialização sem importação
A correção histórica da P0.13 ofereceu pacote pré-importado; ele não é compatível com P0.15 e o launcher atual o ignora. Consulte [Diagnóstico e pacote P0.13](docs/p0/P0.13-IMPORT.md). Sem mudanças de gameplay; este ajuste não aprova nem avança a etapa.


## P0.14 — HUD, som e polimento

HUD compacta refinada com barras suaves, vida do alvo, recarga/quantidade de poções, avisos breves de região e nível e histórico local recolhível (F8). Três trilhas regionais com crossfade, efeitos de combate/coleta/loot e controles independentes de volume no menu; iluminação sutil por região e rótulos limitados por proximidade. Os dados, regras de gameplay e mundo contínuo permanecem intactos. [Relatório e roteiro](docs/p0/P0.14.md). Aprovada pelo usuário em 29/11/2026.


## P0.15 — Fechamento técnico do vertical slice

Auditoria, regressão, pacote de demonstração Windows x64 e documentação final. O launcher suporta código-fonte (Go + Godot 4.7.2) ou demonstração pré-compilada (apenas Godot 4.7.2 fornecido separadamente, sem importação). [Demonstração e comandos](docs/p0/DEMONSTRACAO.md) · [Auditoria](docs/p0/P0.15.md) · [Balanceamento implementado](docs/p0/BALANCE_P0.md) · [Inventário dos assets](docs/p0/ASSETS_RUNTIME.md). P0 finalizada e aprovada pelo usuário em 29/11/2026; demonstração P0.15 permanece congelada. P1 autorizada e iniciada.


## P1 — Fundação econômica

- [Roadmap da P1](docs/p1/ROADMAP.md)
- [P1.1 — Carreiras e primeira receita do Preparador](docs/p1/P1.1.md)

Seis carreiras independentes apresentadas no painel C, sem alterar Caçador ou Coletor existentes. Nilo oferece água e frasco vazio e preparo de duas poções de vida T1 por lote, consumindo insumos reais e concedendo 20 XP de Preparador. Os outros três percursos civis ficam no nível inicial até suas etapas. P1.1 aprovada pelo usuário em 29/11/2026. Para testar, baixe o código-fonte main e use jogar.bat com Go/Godot; o ZIP P0.15 é uma demonstração histórica, não inclui P1.


## P1.2 — Refino e estações públicas

Serraria pública de Dara e forja pública de Tovan, integradas às construções existentes em Bravamar. Refino gratuito durante o piloto, lotes temporizados e canceláveis, consumo/saída/XP de Coletor atômicos. Pranchas, carvão, cobre T1 e ferro T2 (Coletor 10), mais quatro ícones; catálogo 34 itens. Nilo permanece funcional. [Relatório e roteiro](docs/p1/P1.2.md). Aprovado.

## P1.2.1 — Estabilidade e otimização

Movimento reconciliado por entradas acumuladas, snapshots compactos, tolerância a respostas lentas e menor custo de HUD/animação/checkpoint. Compatível com contas existentes e mesmo `jogar.bat` na raiz. [Relatório e validação](docs/p1/P1.2.1.md). Aprovado em 29/11/2026.

## P1.3 — Residências privadas · aprovada

Conclua Chegada a Bravamar, procure Sela e adquira a escritura por **10.000 gold**. Terreno 32 × 32 m, acesso privado e permissões persistentes. R ou Menu → Terrenos. Aprovada em 29/11/2026 após correção da demonstração. O launcher separado permanece removido; o comando local temporário /residence foi restaurado na P1.4 para facilitar testes residenciais. Propriedades já adquiridas permanecem. [Documentação](docs/p1/P1.3.md).

## P1.4 — Construtor

Entre no próprio terreno por Sela e pressione **V** (ou Menu → Construção). Nove receitas de estruturas e decoração T1/T2, prévia 3D, grade de 1 m, rotação R de 90°, custo real de insumos e XP de Construtor. Desmontar devolve metade de cada insumo arredondada para baixo, sem XP. Visitantes podem observar, não construir. [Documentação e teste](docs/p1/P1.4.md). P1.4 e P1.4.2 aprovadas em 29/11/2026.

### Auxiliar de testes da P1.4
No jogo iniciado por `jogar.bat`, pressione Enter, digite `/residence` e confirme. Libera elegibilidade e completa o saldo até 10.000 G se ainda não possuir escritura, levando o personagem a Sela. Pressione R para comprar/entrar e V para construir. Insumos continuam exigidos. O campo é local, não chat multiplayer; servidor fora do launcher não habilita esse comando por padrão.


### Ajustes da construção
WASD/Shift continuam funcionando no painel V. Cercas conectam-se em linha e cantos, pisos de madeira encaixam sem espaços. Enter → /creative alterna teste local sem custo ou nível, sem XP/reembolso de peças gratuitas. /residence permanece.

### P1.4.1 — Correção de compatibilidade do /creative
Identificação de versão P1.4.1 evita cliente novo conectado a servidor P1.4 antigo. Respostas de comando indisponível não encerram a sessão. Feche launcher anterior e execute jogar.bat atualizado.

### P1.4.2 — Editor de residência
V abre construção. Clique na peça para selecioná-la (contorno dourado), M para mover, R para girar, Aplicar para confirmar e Del para desmontar após confirmação. Esc cancela a seleção/edição. Nova peça volta à colocação. Edição mantém ID, insumos e XP.

## P1.5 — Fazendeiro
Construa Canteiro cultivável ou Curral de porcos com V (abrigo reforçado também funciona). Pressione K · Fazenda, selecione instalação pelo clique/lista, plante e irrigue trigo T1 ou abóbora T2, colha após 60/120 s. Adote leitão, alimente com 2 trigo, recolha adubo/trufa após 90 s. Nara vende sementes e leitões; Nilo vende água. /creative permite testar ciclos de 5 s sem insumos, XP ou recursos reais. [Documentação](docs/p1/P1.5.md). Aprovada em 29/11/2026.

## P1.6 — Preparador ampliado
Botica de Nilo T1/T2: poções de vida, ensopados, chá e tônico; receitas consomem itens agrícolas e de caça/coleta. B · Bolsa seleciona e consome itens, H usa poção T1 (T2 se faltar T1). Refeições e bebidas têm dois espaços de efeitos temporários com contagem na HUD; substituição sem acumular dentro da categoria. [Documentação/balanceamento](docs/p1/P1.6.md). Aprovada em 30/11/2026.

## P1.7 — Mercador e mercado
Converse com Oren em Bravamar e abra Mercado. Escolha item, compra/venda, quantidade e preço unitário. Ordens compatíveis cruzam automaticamente por preço e antiguidade, inclusive quando outro jogador está offline. Taxa de anúncio 2%, de venda 5%, custódia de gold e itens, cancelamento e retirada. Mercador recebe XP de negócios entre contas distintas. [Documentação e balanceamento](docs/p1/P1.7.md). **Finalizada e aprovada em 01/12/2026**, incluindo P1.7.1–P1.7.6 e os ajustes de conexão e menu Esc.

### P1.7.1 — Mercado mais intuitivo
Comprar: ofertas ativas, busca, preço fixo, quantidade e confirmação. Vender: somente itens comerciáveis em bolsa. Minhas ordens e custódia. Encomendas preservadas como opção avançada; compra imediata não gera taxa de anúncio.

### Interface RPG (P1.7.3)
Mercado e bolsa lado a lado, sem alterar as regras econômicas. Tema medieval dourado/escuro com recursos de [RPG User Interface](https://opengameart.org/content/rpg-user-interface), KodiakGraphics, CC0. Substitui integralmente Moderna no cliente. [Auditoria](docs/p1/RPG_UI.md).

### P1.7.4 — HUD de combate com orbes
Vida à esquerda, mana à direita, XP acima das ações; identidade RPG preservada. [Documentação](docs/p1/ORB_HUD.md).

### P1.7.6 — Tipografia e barra de atalhos
BlackChancery para textos narrativos e Bebas Neue (OFL) para menus, números e HUD. Vida e mana em orbes; XP verde e energia roxa com valores centralizados. 1 autoataque, 2–0 configuráveis por clique direito ou arrastando itens da bolsa. B bolsa, C atributos, J diário. [Documentação](docs/p1/HOTBAR.md).

#### P1.7.6 — correção de conexão
Login revalida servidor offline automaticamente a cada 3 segundos e oferece botão Reconectar. Launcher verifica saúde após importar cliente. Logs: build/server.err.log e build/godot-game.*.log. Não apague dados em AppData.

#### P1.7.6 — Barra de localização e menu Esc
Região e zona lado a lado, centralizadas no canto superior direito. Esc abre/fecha menu quando livre; primeiro fecha janela ativa ou cancela ataque/coleta.

**Checkpoint P1.7:** polimento geral da estética da mochila e demais interfaces registrado para uma rodada futura, sem bloquear a etapa aprovada. Próxima entrega: P1.8 — contratos de serviços entre jogadores.

## P1.8 — Contratos de serviço
Fale com Oren (E) e abra Contratos. Publique encomendas com item, quantidade, recompensa e prazo; outro jogador aceita, entrega os itens e recebe pagamento em custódia. Gold reservado + taxa 1%, expiração, cancelamento e abandono. Retirada no Mercado / Custódia. [Documentação](docs/p1/P1.8.md). Entregue para aprovação.

## P1.9 — Arena PvP central

Entre no círculo central de Bravamar, selecione outro jogador com Tab ou clique e use o ataque básico ou o Corte. O PvP vale apenas entre jogadores dentro da arena. A borda pode ser cruzada em qualquer direção durante o combate. Ao cair, renasça na vila com vida e energia completas, sem perdas. [Regras e validação](docs/p1/P1.9.md). **Concluída e aprovada em 02/12/2026.**

## P1.10 — Prado das Cercas

Nova região segura contra PvP a oeste do Bosque do Orvalho, com nível recomendado 5–9. A travessia é contínua e leva a uma fazenda abandonada, pontos de coleta e grupos de criaturas. [Entrega e roteiro de validação](docs/p1/P1.10.md).

## P1.11 — Forjaponte

A estrada oeste do Prado segue pelo Corredor e pelo Baixio da Ferraria até Forjaponte. A cidade tem mercado compartilhado, refino de metais e uma missão que registra o retorno seguro. [Entrega e testes](docs/p1/P1.11.md).

## Launcher automático e visual V3.2
Baixe o [instalador V3.2](tools/launcher/Instalar-Launcher-V3.bat) e execute na pasta já extraída do Colony World. Abra `launcher.bat` para usar o portal gráfico de Bravamar; `jogar.bat` permanece como alternativa de terminal. O atualizador preserva Godot, build, artes originais, AppData e a instalação original; mantém duas versões em .cw-launcher. [Documentação e diagnóstico](tools/launcher/README.md). A V3.2 prepara o Godot e o servidor antes de habilitar **JOGAR**. A V3.1 foi aprovada no Windows em 01/12/2026. A abertura rápida da V3.2 aguarda aceite.

## P1.12 — Ofícios da Estrada

Após a Estrada da Ferraria, Bruna apresenta as especializações de Preparo e orienta a produção de pão de viagem. A oficina de Forjaponte usa fibra e argila do Prado, e a botica de Nilo em Bravamar transforma esses insumos em provisões T1/T2. [Entrega e roteiro de teste](docs/p1/P1.12.md).

## P1.13 — Auditoria e demonstração

[Simulação econômica, inventário de assets, regressão e roteiro de desempenho](docs/p1/P1.13.md). A execução foi validada pelo usuário no Windows.

## P2.0 — Base técnica do mundo aberto

[Carregamento por células, fronteiras, interesse de rede e validação de backups](docs/p2/P2.0.md).

## P2.1 — Recanto do Cobre

[Nova rota leste, conteúdo do Recanto e migração de Ferrugem](docs/p2/P2.1.md).

## P2.2 — Encosta das Brasas e Muralha Rubra

Piloto aprovado pelo usuário em 03/12/2026. [Travessia a pé por Forjaponte e primeira fronteira PvP continental](docs/p2/P2.2.md).

## P2.3 — Rota segura do sudoeste

Rota segura do sudoeste e otimização da navegação por clique validadas e aprovadas pelo usuário em 03/12/2026. [Documentação da P2.3](docs/p2/P2.3.md).

## P2.4 — Rota segura do sudeste

Rota segura do sudeste validada e aprovada pelo usuário em 03/12/2026. [Documentação da P2.4](docs/p2/P2.4.md).


## P3.2 — Carta de Alto-Mar e Farol da Vigília

Navegação livre aprovada pelo usuário em 04/12/2026. [Carta náutica, licença naval, Farol da Vigília e teste local](docs/p3/P3.2.md). [Margens caminháveis, litoral e Enseada dos Salgueiros](docs/p3/LITORAL.md).

### Polimento da água e da madeira

O Porto de Bravamar foi aprovado pelo usuário em 04/12/2026 e virou referência visual para estruturas de madeira e áreas com água. [Entrega e comparativo](docs/p3/LITORAL.md#água-e-madeiramento-do-porto-de-bravamar) · [Padrão de arte e aplicação por região](docs/ROADMAP_POLIMENTO_VISUAL.md#padrão-de-água-e-madeira).

### I01 — Ancoradouro da Névoa

Primeira zona PvP da ilha, acessível a pé pela saída oeste do Farol da Vigília. Aprovada pelo usuário em 05/12/2026. [Região, missão e roteiro](docs/p3/I01.md).

### I02 — Costa Cortante

Zona PvP de níveis 47–48 ao norte do Ancoradouro, com falésias, caça costeira, sal cristalino e a missão de Lídia. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I02.md).

### I03 — Escarpa do Vento

Zona PvP de níveis 49–50 ao norte da Costa Cortante, com harpias, felinos e a subida até a Torre Caída. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I03.md).

### I04 — Coroa da Ilha

Cume PvP de nível 50 no fim da rota oeste, com guardiões de pedra, minério raro e o Marco do Cume. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I04.md).

### I05 — Ruínas da Vigia

Saída norte do Farol da Vigília, com pátio em ruínas, sentinelas, espectros e ligação terrestre até a Coroa da Ilha. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I05.md).

### I06 — Jardim de Coral

Zona PvP de níveis 48–49 a leste da Coroa da Ilha, com terraços de maré, coral fossilizado, crustáceos e elementais. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I06.md).

### I07 — Falésias do Trovão

Zona PvP de níveis 49–50 ao norte do Jardim de Coral, com arcos de basalto, aves, golems e quartzo carregado. Aprovada pelo usuário em 05/12/2026. [Região e roteiro de validação](docs/p3/I07.md).

### I08 — Vale do Abismo

Zona PvP de nível 50 a oeste das Falésias do Trovão, com uma caldeira vulcânica, obsidiana profunda e a Rota das Sondas. Aprovada em 05/12/2026. [Região e documentação](docs/p3/I08.md).

### I09 — Ponta da Tempestade

Zona PvP de nível 50 a oeste do Vale do Abismo, com o Farol Quebrado, o Regente da Tempestade e a missão A Última Lanterna. Aprovada em 06/12/2026 e publicada na main. [Região e documentação](docs/p3/I09.md).

## P3.1 — Navegação costeira de Porto Junco

Piloto validado e aprovado pelo usuário em 03/12/2026. [Embarque, condução, passageiros, carga e recuperação](docs/p3/P3.1.md).

## P2.4.2 — Rios, margens e litoral

Validada e aprovada pelo usuário em 03/12/2026. [Prévia, critérios de validação e medições da hidrografia](docs/p2/HIDROGRAFIA.md).

## P2.4.1 — Polimento visual continental

[Relevo, água animada, vegetação, céu, perfis gráficos e medições do Baixio](docs/p2/POLIMENTO_CONTINENTAL.md). [Roadmap de otimização após a expansão naval](docs/ROADMAP_OTIMIZACAO.md).

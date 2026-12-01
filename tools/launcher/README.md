# Launcher automático — Colony World
## Instalação única (Windows)
Baixe `Colony-Launcher.zip` e extraia **na pasta atual do Colony World**, onde já está jogar.bat, aceitando substituir esse arquivo. O pacote contém somente o bootstrap e os fontes do atualizador (não contém o jogo, Godot ou dados de conta). Não apague a instalação anterior. Execute jogar.bat normalmente. Go 1.24+ e Godot 4.7.2 continuam sendo os pré-requisitos, já usados no projeto. Não requer Git, token, conta GitHub ou administrador.

## Fluxo
1. Na primeira vez, compila o atualizador localmente; nas próximas usa o executável versão 2 em build.
2. Consulta a branch pública main de marmitero/Colony-World; fixa o SHA do commit e obtém sua árvore recursiva. Se a árvore for incompleta, mantém a versão local.
3. Seleciona somente arquivos do runtime: client, server, shared, migrations e tools/launch.ps1. Não baixa os enormes assets originais, protótipos, docs ou históricos.
4. Compara tamanho e hash de blob Git dos arquivos já disponíveis, reaproveita os idênticos da versão atual, anterior ou instalação original, e baixa os faltantes do commit fixado. Cada arquivo é verificado por tamanho e hash, caminhos são validados e versões preparadas em uma pasta temporária.
5. Após verificar todos os arquivos, ativa a pasta de versão completa e inicia o launch.ps1 dela. O Godot importa o projeto da versão ativa; o servidor é compilado e iniciado como antes, e logs permanecem em build na instalação original.
6. Ao atualizar, mantém a versão atual e anterior verificadas. Só remove o cache mais antigo criado pelo atualizador, nunca a pasta original, assets do usuário, Godot ou AppData. O mutex Windows impede dois launchers simultâneos.

A main é o canal de desenvolvimento (não um canal de releases estáveis). A atualização é um snapshot fixo de commit, não mistura scripts e servidor de commits diferentes. Não modifica fontes da instalação original nem arquivos locais fora do cache. O bootstrap v2 é estável; se o atualizador em si for alterado futuramente, uma nova versão do pequeno pacote poderá ser instalada.

## Sem conexão e reparo
Se GitHub estiver indisponível, rate limited, ou um download falhar, preserva a versão ativa verificada; se nunca atualizou, usa a instalação original. Não rebaixa automaticamente para versão antiga se o cache ativo estiver perdido, pois o servidor antigo pode não compreender dados novos.
- `jogar.bat -offline`: pula consulta e inicia versão ativa.
- `jogar.bat -repair`: revalida os arquivos mesmo se SHA não mudou.
- `jogar.bat -update-only`: apenas atualiza, sem iniciar jogo.
- Feche o jogo e CMD anteriores antes de iniciar.
- Dados continuam em %LOCALAPPDATA%\ColonyWorld\dev e configurações Godot no diretório de usuário. **Não apague AppData.**
- O cache fica em .cw-launcher/versions e state.json. Não edite diretamente. Arquivos adicionados às pastas geradas não são persistentes após rotação.

## Testes
Go: reaproveitamento inicial, alteração de dois arquivos, remoção de arquivo do runtime sem remover original, integridade, erro de rede, fallback, colisões de caminhos e cache incompleto sem downgrade. Compilação Windows amd64. Teste real do GitHub a partir de P1.7.6 para P1.8: 347 arquivos necessários; 324 reaproveitados e 23 baixados (0,27 MB). Os volumes variam a cada atualização. Teste manual Windows ainda depende do computador do usuário.

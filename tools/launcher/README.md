# Launcher visual V3.4 — Colony World

**Aprovação da V3.1 em 01/12/2026.** O usuário confirmou o funcionamento do launcher V3.1 no Windows após a correção da falha de compilação silenciosa.

## Instalação única (Windows)

1. Baixe [Instalar-Launcher-V3.bat](Instalar-Launcher-V3.bat) pelo botão **Download raw file** no GitHub.
2. Coloque-o na pasta atual do Colony World, ao lado de `jogar.bat`, e execute uma vez com o jogo e launchers fechados. O instalador contém apenas os arquivos do launcher V3.2, sobrescreve os fontes/bootstrap antigos e não altera o runtime, Godot ou AppData.
3. Abra `launcher.bat`. A janela consulta automaticamente a main; clique **JOGAR** quando estiver pronta. O `jogar.bat` continua sendo a alternativa por terminal.
4. Go 1.24+ e Godot 4.7.2 continuam necessários. Não é necessário Git, conta, token ou administrador.

O pacote ZIP antigo é da V2 e não instala a interface gráfica. A atualização do launcher para V3.2 é manual; depois as atualizações do jogo continuam incrementais. A interface usa Windows PowerShell 5.1 e WinForms nativos, sem navegador, Electron ou dependências externas.

### Correção do caminho temporário no Windows

A edição atual do instalador V3.2 extrai em memória o pacote embutido para a pasta do jogo. A rotina anterior gravava arquivos em `%TEMP%` e a limpeza do ZIP podia ocultar o erro original quando o Windows fornecia um caminho abreviado ou inacessível. Após baixar novamente o mesmo instalador, mantenha-o ao lado de `jogar.bat`. Em caso de nova falha, copie a linha **Erro do instalador** exibida no terminal.

## V3.4 — Recuperação quando a consulta ao GitHub falha

Feche o jogo e o launcher, baixe o [instalador atualizado](Instalar-Launcher-V3.bat) e execute-o na instalação principal, ao lado de `jogar.bat`. Abra `launcher.bat`. Se a API do GitHub falhar, o launcher pode recuperar o snapshot validado da navegação livre, que inclui o comando local `/barco`. Versões de recuperação futuras podem ser obtidas pelo catálogo da branch `main`, com a cópia embutida como alternativa. Ele baixa apenas os arquivos faltantes pelo endereço de conteúdo do GitHub, verifica tamanho e hash e preserva tanto a versão anterior quanto os dados da conta.

A recuperação só substitui uma versão conhecida como anterior ao snapshot. A consulta normal à branch `main` tem prioridade em todas as verificações. Se a recuperação também falhar, o motivo aparece no arquivo de saída mais recente em `build/launcher-gui-*.out.log`, nas linhas **Consulta ou atualizacao pela API falhou** e **Recuperacao indisponivel**.

Para empacotar outra versão de recuperação já validada, execute `python tools/launcher/build_installer.py <commit>` na raiz. O manifesto inclui apenas o runtime e os hashes de versões ancestrais que podem avançar para aquele snapshot.

## Abertura rápida V3.2

Ao abrir o launcher, a atualização verifica os arquivos, compila o servidor local e importa o projeto Godot antes de habilitar **JOGAR**. O botão inicia o servidor local quando necessário e abre o cliente com os artefatos preparados. Cada versão baixada preserva o executável e os arquivos de importação para a próxima sessão. Alterar o executável do Godot, instalar uma nova versão ou reparar o cache exige nova preparação.

O modo local também prepara a versão disponível. Se essa versão for anterior à abertura rápida, a interface informa que a preparação ocorrerá ao clicar. Se a preparação tiver sido removida após habilitar **JOGAR**, use **Verificar** ou **Reparar**. Os logs de compilação e importação ficam em `build`.

A suíte Go passou. Em PowerShell com executáveis de teste, foram validados preparação inicial, reaproveitamento, início do cliente sem build ou importação, cache ausente, falha de importação e nova tentativa. A confirmação de tempo e abertura no Windows fica para o aceite.

## Travamento na importação do Godot

Quando o Godot encerra com `0xC0000005` no Windows, o launcher repete a importação uma vez usando o modo de execução anterior à V3.2. As duas chamadas executam dentro da pasta do cliente. O cache só é marcado como pronto depois que a importação retorna sucesso. Se o travamento persistir, os arquivos `build/godot-import.*.out.log` e `build/godot-import.*.err.log` registram a primeira tentativa, e os correspondentes `*.retry.*.log` registram a segunda.

## Correção V3.1 — falha de compilação silenciosa

A janela agora mantém o objeto .NET Process e seus streams até concluir a operação, em vez de depender de Start-Process -PassThru. Compilação bem-sucedida exige código zero e executável presente. O arquivo `build/launcher-diagnostic.log` registra comando, PID, caminho de stdout/stderr, código de saída e falhas, mesmo quando o filho não escreveu nada. Falhas apresentam uma janela com o diagnóstico. Reexecute o mesmo instalador para aplicar V3.1; não é preciso apagar cache ou recompilar se V3 já estiver compilada.

Foi incluído teste Windows de processos silenciosos com saídas 0/23 e de stdout/stderr com saída 7. A integridade do instalador foi conferida. O usuário confirmou o funcionamento da versão corrigida no Windows.

## Duas janelas para testes multiplayer

Com o primeiro cliente aberto, volte ao launcher e clique em **JOGAR (2a JANELA)**. Entre com outra conta e outro personagem. Os clientes compartilham o servidor local. O launcher permite até duas janelas e encerra o servidor que iniciou após o fechamento da última. **Verificar**, **Reparar** e **Modo local** ficam disponíveis novamente quando os dois clientes fecham.

Execute o instalador atualizado uma vez para habilitar o botão. O launcher também precisa baixar a revisão correspondente pelo GitHub. O limite e a ordem de fechamento foram testados com processos simulados em PowerShell.

## Interface

- Identidade medieval verde e dourada; imagem de Bravamar reutilizada de `docs/p0/bravamar-overview.png` quando disponível.
- Carrossel de três destaques e comunicados locais P1.7/P1.8; link para notas reais da main no GitHub.
- Commit ativo e commit remoto quando a consulta é bem-sucedida; a instalação original não tem SHA confirmado.
- Barra de arquivo ocupa o modo indeterminado durante transferência; barra total mede arquivos verificados, incluindo reaproveitados. Não estima bytes inexistentes.
- Verificar atualiza; Reparar força revalidação; Modo local pula a consulta. Falha de rede mantém a versão local, sem indicar falsamente que está atualizada.
- JOGAR chama o atualizador em modo offline para iniciar a versão preparada. A janela permanece aberta durante o jogo para permitir a segunda instância. Os logs de cada operação estão em build/launcher-gui-*.log.
- Não fecha operações no meio. A janela tem proteção contra duplicidade, e o atualizador mantém seu mutex original durante cada operação.

## Fluxo do atualizador
1. Na primeira vez, compila o atualizador localmente; nas próximas usa o executável versão 4 em build.
2. Consulta a branch pública main de marmitero/Colony-World; fixa o SHA do commit e obtém sua árvore recursiva. Se a árvore for incompleta, mantém a versão local.
3. Seleciona somente arquivos do runtime: client, server, shared, migrations e tools/launch.ps1. Não baixa os enormes assets originais, protótipos, docs ou históricos.
4. Compara tamanho e hash de blob Git dos arquivos já disponíveis, reaproveita os idênticos da versão atual, anterior ou instalação original, e baixa os faltantes do commit fixado. Cada arquivo é verificado por tamanho e hash, caminhos são validados e versões preparadas em uma pasta temporária.
5. Após verificar os arquivos, ativa a pasta da versão. A interface gráfica chama o launch.ps1 para preparar os artefatos antes de iniciar o jogo. Os logs permanecem em build na instalação original.
6. Ao atualizar, mantém a versão atual e anterior verificadas. Só remove o cache mais antigo criado pelo atualizador, nunca a pasta original, assets do usuário, Godot ou AppData. O mutex Windows impede dois launchers simultâneos.

A main é o canal de desenvolvimento (não um canal de releases estáveis). A atualização é um snapshot fixo de commit, não mistura scripts e servidor de commits diferentes. Não modifica fontes da instalação original nem arquivos locais fora do cache. O bootstrap v4 acompanha a interface V3.2; se o atualizador em si for alterado futuramente, uma nova versão do pequeno pacote poderá ser instalada.

## Sem conexão e reparo
Se GitHub estiver indisponível, rate limited, ou um download falhar, preserva a versão ativa verificada; se nunca atualizou, usa a instalação original. Não rebaixa automaticamente para versão antiga se o cache ativo estiver perdido, pois o servidor antigo pode não compreender dados novos.
- `jogar.bat -offline`: pula consulta e inicia versão ativa.
- `jogar.bat -repair`: revalida os arquivos mesmo se SHA não mudou.
- `jogar.bat -update-only`: apenas atualiza, sem iniciar jogo.
- Feche o jogo e CMD anteriores antes de iniciar.
- Dados continuam em %LOCALAPPDATA%\ColonyWorld\dev e configurações Godot no diretório de usuário. **Não apague AppData.**
- O cache fica em .cw-launcher/versions e state.json. Não edite diretamente. Arquivos adicionados às pastas geradas não são persistentes após rotação.

## Testes históricos do atualizador V2
Go: reaproveitamento inicial, alteração de dois arquivos, remoção de arquivo do runtime sem remover original, integridade, erro de rede, fallback, colisões de caminhos e cache incompleto sem downgrade. Compilação Windows amd64. Teste real do GitHub a partir de P1.7.6 para P1.8: 347 arquivos necessários; 324 reaproveitados e 23 baixados (0,27 MB). Os volumes variam a cada atualização.


## Validação da V3.1

A integridade do pacote interno do instalador foi verificada por CRC. Em 01/12/2026, o usuário confirmou que o launcher V3.1 estava funcional no Windows e aprovou a entrega. Essa confirmação encerra a etapa do launcher.

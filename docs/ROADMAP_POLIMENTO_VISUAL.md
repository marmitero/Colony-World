# Colony World — Inventário e roadmap futuro de polimento visual

[Residências · clareira, iluminação e vegetação em validação](residencia/README.md)

**Revisão documental de 02/12/2026.** Este é um backlog independente. O trabalho ativo continua sendo a expansão mapa a mapa, com carregamento por células desde o piloto do Baixio da Ferraria. O polimento amplo entra depois que o carregamento e a travessia do piloto tiverem uma linha de base. Uma célula experimental com arte representativa pode então medir o custo real de materiais, vegetação, sombras e partículas antes de replicar o visual pelas regiões. A costa da ilha e a navegação pertencem às etapas próprias do mapa.

A sequência visual foi antecipada para antes da P3. A [entrega continental](p2/POLIMENTO_CONTINENTAL.md) registra os resultados, o perfil leve e a medição do piloto. O acabamento de [rios, margens e litoral](p2/HIDROGRAFIA.md) foi aprovado em 03/12/2026 e vira referência para as próximas etapas. O [piloto costeiro P3.1](p3/P3.1.md) é o primeiro a aplicá-lo. O [roadmap de otimização](ROADMAP_OTIMIZACAO.md) cobre a rodada posterior ao polimento e à expansão naval.

## Compatibilidade com o projeto

O alvo de validação é Godot 4.7.2, Windows, renderizador Compatibilidade e o caminho ANGLE já usado em máquinas mais antigas. O cliente atual usa GDScript, monta as regiões a partir de JSON, usa um sol com sombras, luz ambiente de cor fixa e um shader próprio para a água costeira. O Go é autoridade sobre limites, movimento, combate e recursos. Uma alteração visual que mude a altura ou a passagem exige uma representação correspondente na geometria compartilhada. Grama, poeira e espuma decorativas ficam no cliente. [Configuração do cliente](../client/project.godot) · [Cena atual](../client/world/bravamar.gd) · [Água atual](../client/water.gdshader) · [Roadmap de mundo aberto](ROADMAP_MUNDO_ABERTO.md)

As compatibilidades abaixo são documentais. A seleção final de versão e os resultados de importação, renderização e desempenho dependem de testes no piloto. Os catálogos do Poly Haven são dinâmicos. O inventário cobre as três classes de acervo, seus fluxos e amostras identificadas por página, sem congelar o catálogo de arquivos.

| Recurso | Licença | Recomendação para Colony World |
|---|---|---|
| Cyclops Level Builder | MIT | Usar no editor para prototipar interiores, muros, passagens e pontos de interesse |
| Terrain3D | MIT | Comparar em uma célula de terreno com o sistema atual antes de adotar |
| Poly Haven HDRIs | CC0 nos ativos | Testar um céu compartilhado, com alternativa leve |
| Poly Haven Textures | CC0 nos ativos | Selecionar e adaptar materiais ao estilo do jogo |
| Poly Haven Models | CC0 nos ativos | Usar props pontuais após revisão de malha, materiais e escala |
| ProtonScatter | MIT no plugin | Gerar decoração no editor e guardar o resultado por célula |
| waterways-net | MIT no repositório | Experimentar em projeto .NET separado e avaliar exportar a geometria do riacho |

## Padrão de água e madeira

O acabamento do [Porto de Bravamar](p3/LITORAL.md#água-e-madeiramento-do-porto-de-bravamar), aprovado em 04/12/2026, é a referência para áreas novas e para revisar trechos existentes. Preserve a identidade de cada região pela cor, pelo grau de desgaste e pela intensidade do movimento.

| Elemento | Direção de arte |
|---|---|
| Mar e litoral | Azul mais profundo longe da margem, sedimento visível nos rasos, ondas em mais de uma escala e espuma fina seguindo a praia. Nas enseadas abrigadas, reduzir o balanço e a espuma. |
| Rios, lagoas e brejos | Nos rios, alinhar ondulações e espuma à correnteza e ao traçado do leito. Em água parada, usar ondulações menores. Dar profundidade pela variação entre a borda rasa e o centro. |
| Reflexos | No Normal, usar reflexos locais de construções, barcos e estacas onde houver vista útil, com captura de baixa resolução e frequência limitada. No Leve, usar o panorama do céu. Conferir ambos em Compatibility. |
| Cais, pontes e deques | Tábuas com espessura e juntas desencontradas, veios no comprimento, nós e anéis no corte. Chanfrar bordas visíveis de vigas e estacas e escurecer a madeira molhada na linha d’água. Alinhar a altura do piso com o percurso e os acessos existentes. |
| Demais estruturas de madeira | Reutilizar cores, veios e variação de desgaste em vigas, cercas, passadiços e peças de construções. Orientar a textura conforme o corte de cada peça e concentrar os detalhes nas áreas próximas da câmera. |

Nas próximas revisões de região, inventariar águas e estruturas que ainda usam o acabamento antigo. Usar Bravamar para comparar o material e adaptar ao lugar antes de replicar. Priorizar primeiro cais, margens e pontes no percurso do jogador. Ao concluir cada lote, conferir a linha d’água, a câmera baixa, o piso caminhável e a passagem entre células nos dois perfis. Reutilizar o shader de água e o material de madeira do cliente onde a malha já der suporte.

## Inventário e aplicação

### 1. Cyclops Level Builder

- **O que é e para que serve.** Ferramenta de edição de blocos 3D dentro do Godot. Permite modelar volumes, ajustar encaixe, faces e materiais, realizar operações de união ou subtração e testar passagens com colisão. O projeto declara suporte ao Godot 4.7+ na versão 1.5.0. [Repositório](https://github.com/blackears/cyclopsLevelBuilder) · [Manual](https://github.com/blackears/cyclopsLevelBuilder/blob/master/doc/index.md) · [Versões](https://github.com/blackears/cyclopsLevelBuilder/releases)
- **Como usar.** Instalar o pacote da versão escolhida em um projeto de autoria, habilitar o plugin, trabalhar com grade de 1 m e volumes na escala dos personagens. Converter para malha e cena nativas ou exportar glTF, conforme o fluxo disponível na versão testada. Guardar a cena editável separada do resultado otimizado. [Manual](https://github.com/blackears/cyclopsLevelBuilder/blob/master/doc/index.md)
- **Onde aplicar.** Entrada da Pedreira, mezaninos e interiores da ferraria, escadas, cais e futuras construções acessíveis. Conferir portas e circulação com a cápsula do jogador. Para estruturas sólidas, extrair contornos simples para a colisão compartilhada entre Go e Godot. Medir materiais e chamadas de desenho por conjunto antes de reutilizar módulos em várias células.

### 2. Terrain3D

- **O que é e para que serve.** Editor e renderizador de terreno baseado em mapa de alturas, com malha de níveis de detalhe, pintura de materiais, regiões de terreno e colisão dinâmica. É uma GDExtension nativa em C++. A versão estável 1.1.0 declara suporte a Godot 4.5–4.8+. O suporte documentado a Compatibilidade começa com Terrain3D 1.0 e Godot 4.4. [Projeto](https://github.com/TokisanGames/Terrain3D) · [Versões](https://github.com/TokisanGames/Terrain3D/releases) · [Plataformas](https://github.com/TokisanGames/Terrain3D/blob/main/doc/docs/platforms.md)
- **Como usar.** Em um projeto separado, instalar o pacote da versão fixada, criar uma região, esculpir margens e pintar materiais. Para importar ou exportar alturas, usar a cena de ferramenta e registrar origem, espaçamento da amostra e escala vertical. O exportador interativo gera um retângulo que engloba as regiões ativas. Para exportação granular, avaliar a API que expõe os dados de cada região. [Instalação](https://github.com/TokisanGames/Terrain3D/blob/main/doc/docs/installation.md) · [Importação e exportação](https://terrain3d.readthedocs.io/en/1.1/docs/import_export.html)
- **Onde aplicar.** Margens do Baixio, taludes da Pedreira, trilhas do Bosque e do Prado e, futuramente, relevo costeiro. Comparar três resultados a partir do mesmo trecho: terreno atual, malhas de terreno produzidas fora do cliente e Terrain3D em tempo de execução. A terceira opção exige validar pacote nativo Windows/Linux, importação pelo launcher e ANGLE. A colisão dinâmica do plugin atende ao cliente. O servidor continua precisando de dados de altura, inclinação e passabilidade se o relevo alterar o movimento. As regiões internas do plugin têm granularidade própria. Células de carregamento, população e rede continuam a cargo do jogo. [Modos de colisão](https://github.com/TokisanGames/Terrain3D/blob/main/doc/docs/collision.md)

### 3. Poly Haven HDRIs

- **O que é e para que serve.** Panoramas de alta faixa dinâmica para céu, cor ambiente e reflexos. Céus puros são mais fáceis de combinar com a paisagem criada para Colony World porque seus horizontes têm menos elementos reconhecíveis. Candidato inicial: *Overcast Soil (Pure Sky)*. [Catálogo](https://polyhaven.com/hdris) · [Amostra](https://polyhaven.com/a/overcast_soil_puresky)
- **Como usar.** Testar um panorama equiretangular em HDR ou EXR a 1K, comparando 2K só quando houver ganho visível. Vincular a textura a um `PanoramaSkyMaterial`, a um `Sky` e ao ambiente compartilhado. Alinhar direção e cor do sol à imagem. Medir VRAM e possíveis picos causados pela troca do céu durante a travessia. [PanoramaSkyMaterial](https://docs.godotengine.org/en/stable/classes/class_panoramaskymaterial.html)
- **Onde aplicar.** Céu encoberto no Baixio e na ferraria, luz costeira em Bravamar e variações leves de cor por bioma. Manter um céu procedural ou fundo de cor como referência para o perfil Baixo. Reutilizar uma iluminação coerente entre células vizinhas.

### 4. Poly Haven Textures

- **O que é e para que serve.** Materiais PBR, com mapas disponíveis conforme o item. Cor, normal, rugosidade, oclusão e, em alguns casos, altura ou metalicidade servem a superfícies como pedra, chão e madeira. Candidatas: *Stony Dirt Path* e *Wood Stone Pathway*. [Catálogo](https://polyhaven.com/textures) · [Terra e pedra](https://polyhaven.com/a/stony_dirt_path) · [Madeira e pedra](https://polyhaven.com/a/wood_stone_pathway)
- **Como usar.** Selecionar 512 px ou 1K como ponto de partida para superfícies repetidas. Reservar 2K para superfícies próximas quando o ganho justificar o custo. Ajustar matiz, contraste, rugosidade e escala de repetição para combinar com o estilo do jogo. Conferir a orientação da normal e o empacotamento de canais com o material. Testar mipmaps e compressão em VRAM. Usar mapas de altura primeiro como fonte para detalhe em textura. [Padrões do acervo](https://docs.polyhaven.com/technical-standards/textures) · [Importação no Godot](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html)
- **Onde aplicar.** Estrada e pátio do Baixio, pedra da ferraria, terra da fazenda do Prado, madeira do porto de Bravamar. Compartilhar materiais entre objetos e células. Conferir repetição e cintilação com as três câmeras do jogo.

### 5. Poly Haven Models

- **O que é e para que serve.** Modelos de arquitetura, recipientes, móveis, ferramentas e vegetação, entre outras categorias. Aplicação inicial em objetos de cenário, com curadoria da silhueta e dos materiais. Candidato: *Wooden Barrels 01*, para porto, caravana e ferraria. [Catálogo](https://polyhaven.com/models) · [Amostra](https://polyhaven.com/a/wooden_barrels_01)
- **Como usar.** Importar em Blender ou via glTF conforme os formatos oferecidos. Ajustar tamanho em metros, pivô, aparência e número de materiais. Simplificar ou criar níveis de detalhe, revisar UVs e exportar GLB para o cliente. Usar uma colisão simples quando o prop precisar bloquear passagem. Conferir o resultado à distância e de perto no Godot. [Importação 3D](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html)
- **Onde aplicar.** Barris e caixotes no Porto de Bravamar e nas caravanas, utensílios na ferraria e marcos na Pedreira. Agrupar cópias decorativas por célula e material. Recursos coletáveis e objetos interativos continuam com IDs e posições do mundo. Para os três catálogos do Poly Haven, guardar URL, autor, versão ou data, CC0 e alterações feitas. Consultar os termos próprios caso a automação futura use a API. [Licença dos ativos](https://polyhaven.com/license) · [API](https://polyhaven.com/our-api)

### 6. HungryProton/Scatter — ProtonScatter

- **O que é e para que serve.** Plugin Godot 4 para distribuir cenas e props por regiões com regras de posição, modificadores e áreas de exclusão. O GitHub identifica o repositório como espelho do Codeberg. A versão exata a fixar para 4.7.2 fica para um teste de importação. A licença das texturas de demonstração pode variar. Usar os assets do jogo ou os aprovados individualmente. [Repositório e licença](https://github.com/HungryProton/scatter)
- **Como usar.** Em um projeto de autoria, habilitar `addons/proton_scatter`, criar um `ProtonScatter` com `ScatterItem` e delimitar a distribuição por `ScatterShape`. Usar semente fixa, projeção sobre a superfície e áreas negativas para trilhas, portas, pontes e recursos. Persistir os transforms gerados por célula, validando se a versão escolhida permite extrair o resultado diretamente. Agrupar a decoração em `MultiMeshInstance3D` por espécie, material e célula. [Fluxo do plugin](https://github.com/HungryProton/scatter#how-does-it-work) · [Instanciamento no Godot](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html)
- **Onde aplicar.** Capim próximo da água, seixos na Pedreira e vegetação do Bosque. Reservar a projeção por raios e a distribuição para a autoria. No jogo, carregar o resultado pronto com densidade visual por perfil. Manter clareiras e acesso aos recursos fixos para todos os perfis.

### 7. Tshmofen/waterways-net

- **O que é e para que serve.** Plugin C# para Godot 4/.NET 8. Gera uma malha de rio a partir de curvas Bézier e controla fluxo, transparência, refração e espuma no shader. O sistema opcional de flutuação consulta altura por colisão e direção a partir da curva. O README registra a remoção da gravação prévia de mapas de fluxo e altura na linha principal. [Repositório](https://github.com/Tshmofen/waterways-net) · [Licença](https://github.com/Tshmofen/waterways-net/blob/main/LICENSE) · [Histórico](https://github.com/Tshmofen/waterways-net/blob/main/CHANGELOG.md)
- **Como usar.** Em um projeto isolado com Godot .NET e SDK, instalar o addon, compilar e editar um `RiverManager`. Ajustar subdivisões longitudinais e transversais, largura, suavidade e material. Testar a conversão da malha para recurso estático ou GLB e preservar UVs, normais e tangentes. Essa conversão é uma hipótese de integração a validar. Aplicar primeiro o shader atual do jogo ou uma variação simples que possa ser executada em Compatibilidade. [Configuração do addon](https://github.com/Tshmofen/waterways-net#documentation) · [Requisitos C# do Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/c_sharp/c_sharp_basics.html)
- **Onde aplicar.** Um trecho do riacho do Baixio, com recorte de malha nos limites das células e fase de animação contínua entre elas. Manter margens e pontes coerentes com a travessia validada pelo Go. Refração e espuma transparente entram em testes separados de GPU. O cliente atual pode receber apenas a malha e o material. A adoção do plugin em tempo de execução dependeria de mudança explícita para Godot .NET e validação do launcher, exportação e shader. O mar e a navegação serão definidos no trabalho geográfico posterior.

## Plano visual de referência

| Lote | Trabalho | Evidência para aceitar |
|---|---|---|
| V0 — Cena de referência | Após a linha de base funcional do piloto, definir paleta, densidade e materiais de uma célula do Baixio. Registrar percurso, câmeras, perfis e computador-alvo | Benchmark repetível com arte atual, percurso fixo e dados registrados |
| V1 — Iluminação e materiais | Aplicar um HDRI, dois materiais do Poly Haven e props simplificados. Testar céu procedural no perfil Baixo | Mesma leitura de trilha, margens e recursos nas três câmeras, com custo de textura e luz medido |
| V2 — Vegetação, sombras e partículas | Gerar decoração com Scatter, instanciar por célula e testar efeitos gradualmente | Medições separadas de vegetação, sombras, partículas e combinação final |
| V3 — Relevo | Comparar terreno atual, malhas exportadas e Terrain3D na mesma seção, incluindo colisão e limites | Compatibilidade no equipamento alvo, custo do carregamento e paridade de passabilidade entre cliente e servidor |
| V4 — Construções e água | Prototipar uma entrada ou interior com Cyclops. Avaliar a malha de um trecho de rio criada no Waterways e o shader leve | Portas, pontes e colisões coerentes. Continuidade visual ao cruzar células. Importação e exportação aprovadas |
| V5 — Aplicação por região | Estender os resultados aprovados ao restante do Baixio e depois aos mapas em lotes. Compartilhar materiais, paleta e perfis por bioma | Comparação visual e de desempenho por região, sem regressões de travessia, interação, reconexão ou estabilidade |

## Protocolo para o piloto

- **Células.** Testar entrada fria, travessias repetidas nos dois sentidos e corrida sobre as divisas com duas janelas. Pré-carregar os recursos leves das células vizinhas, priorizar a colisão próxima e limitar montagens por quadro. Verificar memória depois de sair e voltar à área.
- **Sombras.** Começar com um sol. Testar distâncias de sombra e resolução menores no Baixo, sombras de personagens e estruturas próximas e vegetação miúda sem projeção. Comparar com sombras desligadas para isolar o custo.
- **Partículas.** Medir poeira, folhas e espuma com limites de emissores ativos, distância e quantidade. Parar emissores fora do raio útil e evitar grandes camadas transparentes sobrepostas. Preservar os sinais de combate e interação nos perfis leves.
- **Métricas.** Registrar tempo de quadro mediano, p95, p99, picos nas divisas, RAM, VRAM, chamadas de desenho, triângulos, tempo de montagem/importação e tamanho do pacote. Repetir com o mesmo trajeto, resolução e câmera. Usar 30 FPS (33,3 ms por quadro) como meta inicial do perfil Baixo no PC alvo e comparar com a linha de base. Uma cena de teste que passe no Linux ainda precisa ser conferida no Windows com o caminho gráfico real do launcher.
- **Reprodutibilidade.** Fixar versões e recursos, guardar origem e licenças dos ativos e comparar uma mudança por vez. Preservar a configuração anterior do piloto para permitir reversão de cada efeito.

## Horizonte em regiões com células

Padrão aprovado no Baixio da Ferraria em 03/12/2026. Quando o piso ou a água detalhados forem carregados por células, manter uma malha distante leve que acompanhe o contorno da região e apareça enquanto o detalhe é montado. Usar neblina gradual no mundo aberto com cor coerente com o céu. Ajustar a distância da transição à escala da região e às câmeras.

- Manter a malha distante abaixo da superfície detalhada, sem objetos, colisores ou sombras próprias.
- Preservar o raio de carregamento e descarregar a decoração distante conforme o orçamento do perfil.
- Conferir nas três câmeras a entrada na região, a travessia das divisas, a descarga de células e a volta de uma instância residencial. Verificar a continuidade do chão e da água e possíveis recortes no horizonte.

[Implementação de referência no Baixio](p1/BAIXIO_CELULAS.md#transição-do-horizonte).

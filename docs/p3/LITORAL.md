# Polimento do litoral

Revisão visual do continente e do Farol da Vigília, disponível para validação em jogo.

| Local | Revisão |
|---|---|
| Bravamar | O recorte do leito fica restrito ao terreno da cidade. A praia acompanha o cais, com areia escurecida na maré e barcos decorativos na altura do mar. |
| Várzea dos Salgueiros | O terreno deixa de herdar o recorte submarino de Bravamar. O rio conserva a correnteza e desemboca no mar pelas duas margens da região. |
| Bordas continentais | Praias, enseadas e pontas com curvas, taludes suaves e uma faixa de arrebentação. A malha de praia se sobrepõe discretamente ao terreno existente para cobrir frestas de renderização. |
| Porto Junco, Costa das Marés e Farol da Vigília | Mesmo nível de mar, com transição da água rasa para o oceano e continuidade da água durante a viagem. |
| Mapa e minimapa | As cores das regiões são recortadas pelo contorno da costa. Rios, lagoas e a rota naval continuam disponíveis. |

![Litoral de Bravamar, foz na Várzea, costa do Baixio e Farol da Vigília no Godot](litoral.jpg)

A superfície do mar acompanha a área visível do personagem. O jogo usa a mesma distância à costa para mesclar areia, água rasa, espuma e ondas. O leito da praia é dividido em trechos que podem ser descartados pelo enquadramento. As extensões de areia são acabamento visual e seguem as áreas de circulação, as colisões e os cais da P3.2.

## Validação

Execute o launcher atualizado e confira primeiro o cais de Bravamar, a costa leste da Várzea e a chegada ao Farol. Mude para a câmera em terceira pessoa para olhar a linha do horizonte. Abra **M** para conferir a mesma forma no mapa.

Passaram os testes de costa, hidrografia, células do Baixio, rotas do sudoeste, travessia, assentos e polimento externo no Godot, além da suíte Go e da conferência dos catálogos. A revisão visual foi renderizada em Godot 4.7.2 Compatibility no Linux. Uma amostra no percurso de 326 m do Baixio, em 960 × 540 com Mesa llvmpipe, registrou 30,6 ms de mediana e 58,1 ms no p95. O Windows com GPU integrada fica para validação no launcher.

Para regenerar os dados de costa após editar as regiões, execute `python tools/p1/build_shoreline.py` com Shapely 2.1+, SciPy, NumPy e Pillow. O cliente usa os dados gerados no repositório.

## P3.2.1 — Enseada dos Salgueiros

A borda sul da Várzea agora se curva em torno de uma piscina natural. A água tem ondulações mais suaves, transição rasa junto à areia e vegetação e rochas nas bordas. A enseada usa o nível do mar do restante do litoral.

A margem leste é caminhável e liga o campo aberto da Várzea ao lado norte do Charco das Lanternas. O mapa e o servidor compartilham o contorno da faixa de terra. O caminho por clique tem pontos de passagem ao redor da água. A faixa de areia da borda externa conserva a transição para o mar aberto.

![Trilha, minimapa e piscina natural da Enseada dos Salgueiros](enseada-salgueiros.jpg)

Para conferir no jogo, siga pela parte leste da Várzea até a margem sul e procure o banco marcado como **Enseada dos Salgueiros**. Contorne a água pela trilha e continue até o Charco. Abra **M** para conferir o contorno e testar o caminho por clique.

Os testes passaram para caminhada pelo servidor, rota por clique, acesso ao Charco, bloqueio em água e contorno da piscina no minimapa. A cena foi conferida no Godot 4.7.2 Compatibility. Para regenerar o trecho após editar seu traçado, execute `python tools/p1/build_varzea_cove.py` e depois `python tools/p1/build_shoreline.py`.

## P3.2.2 — Margens caminháveis

As praias do continente, a Enseada dos Salgueiros e o Farol da Vigília usam o mesmo contorno de terra seca para desenhar o litoral e permitir a caminhada. As faixas de areia junto ao mar agora dão acesso à linha d’água. O chão acompanha a inclinação da praia. Quando a faixa fica entre dois mapas, ela pertence à região contígua.

Os perfis dos rios e lagoas foram suavizados no Bosque do Orvalho, no Baixio, na Várzea e no Charco. As fozes da Várzea se alargam e curvam perto do mar. O lago do Bosque usa o contorno da própria água para validar os passos. As travessias por pontes, cais e barcos estão cobertas pelos testes. A atualização recupera para terra seca próxima as posições salvas atingidas pela mudança das margens de água doce.

![Porto de Bravamar, lago do Bosque do Orvalho, foz da Várzea e Farol da Vigília exibidos no Godot](margens-caminhaveis.jpg)

Verifique a caminhada e o clique na areia junto ao mar. Alguns pontos de validação são a faixa de areia ao lado do cais de Bravamar, a praia ao norte do Baixio, a foz da Várzea e a costa do Farol da Vigília. A água continua barrando o passo. Os testes automatizados verificam trechos de 17 regiões, além do mar, da piscina natural, de rios e de lagoas.

Em uma execução comparativa no Baixio com Godot Compatibility, 960 × 540 e Mesa llvmpipe, a mediana passou de 40,0 para 40,4 ms e o p95 de 66,5 para 72,4 ms. A validação com GPU integrada no Windows fica pendente.

Para reconstruir os contornos após alterar uma região, execute `python tools/p1/build_hydrology.py` e depois `python tools/p1/build_shoreline.py`. Os arquivos gerados passam pela auditoria de paridade entre cliente e servidor.

### Céu no modo Compatibility

O céu do mundo aberto usa uma textura panorâmica em uma cúpula que acompanha a câmera. A textura aparece também no perfil gráfico leve e a neblina continua aplicada ao terreno. Para regenerar o panorama, execute `python tools/p1/bake_day_sky.py` com NumPy e Pillow.

## Água e madeiramento do Porto de Bravamar

**Aprovado pelo usuário em 04/12/2026.** Bravamar é a referência do [padrão visual de água e madeira](../ROADMAP_POLIMENTO_VISUAL.md#padrão-de-água-e-madeira) para novas áreas e para o polimento dos mapas existentes.

![Porto de Bravamar antes e depois, com o novo piso em vista elevada e o perfil leve abaixo](porto-bravamar-polimento.jpg)

Na primeira linha, a vista ao nível da água mostra a versão anterior à esquerda e a nova à direita. Abaixo ficam a vista elevada do cais e a mesma vista baixa no perfil leve.

A água costeira mistura azul profundo, sedimento nos rasos, ondulações em escalas diferentes e uma faixa de espuma que acompanha a praia. A imagem das casas, dos barcos e do cais é espelhada por uma câmera de baixa resolução e ondulada pelo material. A captura é limitada a arredores com a água em vista, nos portos de Bravamar, Porto Junco e Farol da Vigília, e faz até 15 atualizações por segundo. O perfil leve usa o reflexo panorâmico do céu, sem renderizar outra vista do cenário. Nos rios, o detalhe das ondulações mantém a direção da correnteza.

O madeiramento de Bravamar segue a planta do cais e o piso de circulação existentes. A malha usa tábuas de espessura visível, juntas desencontradas, vigas e estacas chanfradas que descem abaixo da água. O material tem veios, nós, anéis de topo e escurecimento na altura da água. O mesmo material, em versão própria para superfícies contínuas, veste os outros deques e pontes feitos com piso de tábuas.

Para validar, caminhe pelas duas partes do cais de Bravamar, olhe para a água em primeira ou terceira pessoa e alterne os efeitos gráficos de normal para leve. Confira também as passagens de madeira no Baixio e o embarque em Porto Junco. Os testes automatizados cobrem o piso do cais, a desativação dos reflexos do cenário no perfil leve, hidrografia, margem e travessia.

A comparação em Godot 4.7.2 Compatibility no Linux usa o renderizador por software Mesa llvmpipe e uma vista estática ao nível da água em 913 × 540. No perfil normal, mediana e p95 foram de 139 e 161 ms antes e 147 e 267 ms depois. No leve, passaram de 117 e 138 ms para 126 e 132 ms. O custo dos quadros que atualizam a vista espelhada é maior. A aprovação visual do usuário encerra a etapa. A medição de desempenho em Windows fica pendente.

## Foz de maré da Várzea dos Salgueiros

**Aprovada pelo usuário em 04/12/2026.**

![Foz leste da Várzea antes e depois, vista de cima e da margem](varzea-foz-mare.jpg)

A água do canal baixou 22 cm até a cota do mar. O canal e o oceano usam a mesma superfície. Nas duas bocas, a ondulação marítima dá lugar gradualmente à corrente que entra pela foz. As cristas laterais avançam para as margens, espalham espuma ao quebrar e deixam uma ondulação menor no retorno.

O leito tem uma faixa rasa de sedimento de cada lado e um centro mais fundo. O minimapa usa a mesma cor do mar dentro do canal. A forma em planta, o bloqueio na água e a faixa atravessável da ponte seguem os contornos anteriores. A geometria e o material usam os perfis gerados por `python tools/p1/build_hydrology.py`.

Para conferir, siga a margem do canal até a costa leste da Várzea. Olhe da praia em terceira pessoa e, depois, de cima. Acompanhe a espuma ao longo das duas bordas e compare com a boca oeste, no outro extremo do mesmo canal. A água e a espuma animada aparecem nos perfis Normal e Leve. Os testes de hidrografia, costa e enseada passaram no Godot. As imagens foram renderizadas no modo Compatibility em Linux.

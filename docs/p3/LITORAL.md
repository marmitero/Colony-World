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

# Namaqualand no Colony World

**Integração inicial e N1 aprovadas em 07/12/2026.** A coleção do Poly Haven contém 45 assets CC0, sendo 30 modelos, cinco texturas e dez HDRIs. A referência da cena veio do render e do artigo oficiais. O arquivo Blender completo tem cerca de 1,15 GB e o mapa ilustrado usa a alternância entre corredores de areia, rocha exposta, arbustos baixos e manchas de flores.

| Fonte | Uso no jogo |
|---|---|
| Gazania, Ursinia, Cheiridopsis e Wild Rooibos | Manchas de flores e suculentas entre as touceiras e arbustos existentes |
| Boulder 02, Cliff 01 e Rocks 01 | Pedras e afloramentos pequenos nas encostas e terraços |
| Quiver Tree 01 | Espécimes jovens, espaçados nos trechos secos continentais |
| Gravelly Sand e Sandy Gravel 02 | Variação em manchas no solo fora das trilhas |
| Rock Face, Cliff Side e Tiger Rock | Textura, relevo por mapa de normais e rugosidade nos afloramentos |
| Klippad Dawn 2 e Rogland Sunset | Amostras de cor da faixa do céu acima do horizonte, misturadas ao amanhecer e ao poente pelo mesmo shader usado no céu e nos reflexos |

As composições foram aplicadas no Baixio, Encosta, Muralha, Costa Cortante, Escarpa, Falésias, Vale e Ponta. Vegetação, texturas e modelos novos compõem as áreas já construídas. Pedras e plantas são decoração baixa, verificadas contra posicionamentos, água, inclinações altas e a máscara dos caminhos. Os modelos estáticos foram reduzidos a 389–1.750 triângulos por peça, com mapas embutidos nos GLBs. As texturas de solo usam mapas de 384 × 384 e perdem influência junto às passagens, margens e à distância. O perfil Leve reduz as instâncias visíveis e usa o mapa de cor do solo. A operação aproveita as células visuais de 24 m e o agrupamento de instâncias existente.

O [roadmap complementar](ROADMAP_NAMAQUALAND.md) distribui os 22 modelos e 8 HDRIs do complemento em lotes por região. A [N1](NAMAQUALAND_N1.md) acrescenta cinco espécies floridas e suculentas à ambientação. A [N2](NAMAQUALAND_N2.md) complementa o Baixio, a Encosta e a Escarpa com cinco arbustos e árvores. A [N3](NAMAQUALAND_N3.md) acrescenta sete modelos de rochas e afloramentos na Muralha, na Escarpa do Vento, nas Falésias do Trovão e no Vale do Abismo. A [N4](NAMAQUALAND_N4.md) acrescenta cinco modelos de madeira seca e detritos naturais na Encosta das Brasas, na Muralha Rubra e na Ponta da Tempestade. A [N5](NAMAQUALAND_N5.md) integra cinco amostras de HDRI ao céu, à névoa e ao reflexo da água durante o amanhecer e o dia. A [N6](NAMAQUALAND_N6.md) completa as amostras atmosféricas com céu encoberto, noite aberta e luar.

O [catálogo por asset](namaqualand-catalogo.csv) registra os 45 itens e as escolhas desta aplicação. O [manifesto de origem](namaqualand-origem.csv) identifica cada arquivo utilizado, URL e SHA-256. A conversão usou Blender 4.3.2, com recorte das variações, pivô inferior em metros, redução de malha, ajuste de saturação e texturas embutidas. Para os HDRIs, foram extraídas as medianas RGB lineares de uma faixa acima do horizonte, com corte dos extremos de luminância.

![Comparação do mesmo trecho antes e depois, nos perfis Normal e Leve](namaqualand-comparacao.jpg)

A verificação inclui texturas carregadas no Godot, ancoragem no chão, preservação do caminho e distribuição determinística ao recarregar a célula. As capturas comparam o mesmo enquadramento nos perfis Normal e Leve com o Godot 4.7.2 em Compatibility. A medição de FPS em vídeo integrado do Windows continua na etapa de otimização.

A integração aprovada está disponível pelo launcher padrão da `main`.

- [Coleção](https://polyhaven.com/collections/namaqualand)
- [Cena e artigo do Poly Haven](https://blog.polyhaven.com/namaqualand/)
- [Licença CC0](https://polyhaven.com/license)

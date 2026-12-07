# Namaqualand N4 — Madeira seca e detritos naturais

**Aprovada e publicada na `main` em 07/12/2026.** A etapa acrescenta **66 peças decorativas** em 15 grupos na Encosta das Brasas, na Muralha Rubra e na Ponta da Tempestade. Cascas e folhas se acumulam no entorno de árvores e vestígios. Galhos secos e troncos caídos ocupam as clareiras e as bordas secas, fora dos caminhos e dos pontos de coleta.

| Modelo | Aplicação | Triângulos |
|---|---|---:|
| Bark Debris 01 | Casca em pequenos grupos ao pé das árvores | 480 |
| Dead Quiver Branch 01 | Galhos baixos nas clareiras | 840 |
| Dead Quiver Branch 02 | Galhos alongados alternados entre os grupos | 840 |
| Dead Quiver Trunk | Seis troncos caídos nas bordas secas | 1.699 |
| Dry Quiver Leaf | Folhas secas entre cascas e galhos | 339 |

Os cinco modelos CC0 da Poly Haven foram convertidos no Blender 4.3.2. Os GLBs ocupam cerca de **328 KB** e embutem mapas de cor, normal e ARM a partir das fontes de 1K. A cor da madeira foi ajustada para uma paleta mais quente, próxima dos solos das três regiões. O perfil Leve oculta 21 peças pequenas e mantém os seis troncos visíveis. Apenas os troncos projetam sombras e têm colisores compartilhados entre cliente e servidor. São objetos de cenário sem interação de coleta.

O teste no Godot verifica assentamento, materiais, visibilidade nos dois perfis, colisões e desvio por clique. O teste no servidor verifica o bloqueio no núcleo dos troncos e a passagem nas laterais. A medição de FPS no i7-4770 com vídeo integrado segue pendente.

![Madeira seca e detritos da N4 nos perfis Normal e Leve](namaqualand-n4-comparacao.jpg)

[Catálogo e dimensões](namaqualand-catalogo.csv) · [Manifesto de origem](namaqualand-origem.csv) · [Roadmap](ROADMAP_NAMAQUALAND.md)

# Namaqualand N3 — Rochas e afloramentos

**Implementada e disponível em prévia para validação.** A N3 acrescenta **49 formações rochosas** em quatro regiões. Os sete modelos CC0 da Poly Haven complementam as rochas existentes com blocos de tamanhos variados, faces de afloramento e conjuntos de pedras pequenas.

| Região | Peças | Colisores | Distribuição |
|---|---:|---:|---|
| Muralha | 16 | 12 | Blocos escalonados nas encostas e pedras menores junto às trilhas |
| Escarpa do Vento | 11 | 8 | Faces de rocha acompanhando as encostas e seus patamares |
| Falésias do Trovão | 11 | 8 | Afloramentos em terra firme e detritos aos pés dos blocos |
| Vale do Abismo | 11 | 8 | Blocos escuros assentados nas encostas e pedras menores nas bases |

As peças foram assentadas conforme a inclinação do terreno. Os 36 colisores, sincronizados entre cliente e servidor, cobrem o núcleo dos blocos maiores e deixam folga ao redor. As pedras pequenas são decoração sem colisão. O teste do cliente verifica assentamento, materiais e desvio por clique. O do servidor verifica os bloqueios em terra, o espaço lateral e quatro corredores de água.

A conversão preserva o relevo do material com mapas de cor, normal e ARM (oclusão, rugosidade e metalicidade). As sete variantes têm entre **590 e 1.975 triângulos** e somam cerca de **740 KB** em GLB. Elas usam o carregamento por células e os níveis de detalhe do importador. As capturas usam os perfis Normal e Leve. A medição de FPS no i7-4770 com vídeo integrado segue pendente.

![Rochas e afloramentos nos perfis Normal e Leve](namaqualand-n3-comparacao.jpg)

[Catálogo e dimensões](namaqualand-catalogo.csv) · [Manifesto de origem](namaqualand-origem.csv) · [Roadmap](ROADMAP_NAMAQUALAND.md)

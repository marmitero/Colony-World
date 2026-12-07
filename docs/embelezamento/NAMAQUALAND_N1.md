# Namaqualand N1 — Flores e suculentas

**Aprovada em 07/12/2026 e publicada na `main`, incluindo a floração ampliada.** A ornamentação é aditiva. As novas manchas usam uma semente por célula separada da distribuição original do Namaqualand.

| Asset | Distribuição no jogo | Triângulos por modelo |
|---|---|---:|
| Flower Empodium | Flores baixas nas clareiras do Baixio e da Encosta | 650 |
| Flower Heliophila | Acentos claros entre os tufos da mesma rota | 1.452 |
| Flower Stinkkruid | Flores altas na borda dos campos do Baixio e da Encosta | 1.680 |
| Crystalline Iceplant | Suculenta nos terraços secos da Costa Cortante e das Falésias | 938 |
| Leipoldtia Schultzei | Suculenta florida entre os afloramentos nas mesmas regiões costeiras | 1.479 |

As flores formam grupos de até quatro exemplares e as suculentas, de até três. Os pontos precisam ter terreno apoiado, inclinação compatível e folga das trilhas, do terreno inundado, de objetos e de outras plantas decorativas do Namaqualand. As suculentas costeiras ficam em chão com altura de pelo menos 0,30 m no sistema de coordenadas do mapa. Os grupos compartilham o carregamento por células de 24 m, com até 18 novas plantas por célula. O perfil Leve exibe uma fração das instâncias por grupo.

A conversão usou Blender 4.3.2, preservando variantes com flores, mapas de normais e, quando presentes, máscaras de recorte de folhas e pétalas. A origem, os hashes dos arquivos e as dimensões dos derivados estão no [catálogo](namaqualand-catalogo.csv) e no [manifesto](namaqualand-origem.csv).

![As espécies da N1 nos perfis Normal e Leve](namaqualand-n1-comparacao.jpg)

Os testes do Godot verificam texturas, o pivô dos modelos, presença de todas as espécies nas regiões previstas, espaço livre nas trilhas, apoio no terreno e repetibilidade após descarregar as células. As capturas foram feitas em Compatibility. A medição no Windows com vídeo integrado segue pendente.

[Roadmap Namaqualand](ROADMAP_NAMAQUALAND.md)

## Flores silvestres ao longo das rotas

A revisão estende as manchas de flores silvestres aos terrenos plantáveis do continente e da ilha. Bosques e áreas úmidas ganham lavanda, lilás e rosa. Os campos abertos recebem amarelos e laranjas, e as áreas costeiras misturam tons dourados, rosados e lilases. As manchas usam sementes separadas das da grama e dos modelos Namaqualand, com variação de cor e de altura dos caules. As flores seguem o vento e a reação à passagem do personagem.

Cada trecho de 12 m usa o mesmo grupo de instâncias de flores que já existia e pode ter até 52 tufos. O Leve exibe 55% das instâncias de cada grupo, arredondando para cima. A distribuição reaproveita o solo plantável e a máscara das trilhas. Pavimentos, água e terreno mineral mantêm suas áreas de exclusão.

![Floração no continente e na ilha nos perfis Normal e Leve](namaqualand-n1-floracao.jpg)

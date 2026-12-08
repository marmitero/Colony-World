# Namaqualand N5 — Luz diurna e amanhecer

**Aprovada e publicada na `main` em 08/12/2026.** A madrugada azul passa por um horizonte rosado e luz dourada ao nascer do sol. Durante o dia, o céu aberto é mais azul e a Encosta das Brasas e a Muralha Rubra recebem um tom mais seco. A cor regional se mistura gradualmente ao cruzar uma divisa.

| Panorama CC0 da Poly Haven | Contribuição |
|---|---|
| [Klippad Dawn 1](https://polyhaven.com/a/klippad_dawn_1) | Luz azul antes do nascer do sol |
| [Klippad Sunrise 1](https://polyhaven.com/a/klippad_sunrise_1) | Transição rosada no horizonte |
| [Klippad Sunrise 2](https://polyhaven.com/a/klippad_sunrise_2) | Luz dourada da manhã |
| [Goegap](https://polyhaven.com/a/goegap) | Azul do céu aberto durante o dia |
| [Goegap Road](https://polyhaven.com/a/goegap_road) | Variação diurna para a Encosta das Brasas e a Muralha Rubra |

A amostragem usa os originais HDR 1K em RGB linear. Foram medidas três faixas, entre 48° e 72° de elevação, entre 6° e 18° acima do horizonte e entre 3° e 11° no setor mais claro. A média aparada reduz o peso de extremos como o disco solar. O [manifesto](namaqualand-origem.csv) registra a origem e o SHA-256 dos arquivos.

O cliente interpola as cores em três faixas no ciclo existente e reutiliza a mesma curva no céu, na névoa distante e no reflexo da água. Os panoramas foram reduzidos a constantes RGB no código, sem novas texturas ou passes por quadro. A contribuição anterior de Klippad Dawn 2 e Rogland Sunset segue ativa. Sol, lua e vento continuam ligados ao relógio e às ferramentas de validação.

A comparação mostra o Porto de Bravamar antes, durante e após o nascer do sol e a Muralha Rubra ao meio-dia. O smoke test verifica a continuidade entre amostras, a transição entre regiões e a evolução da luz e da névoa. As capturas foram feitas em Godot Compatibility. O desempenho no i7‑4770 com vídeo integrado segue pendente.

![Amanhecer e luz diurna nos perfis Normal e Leve](namaqualand-n5-comparacao.jpg)

[Catálogo completo](namaqualand-catalogo.csv) · [Roadmap](ROADMAP_NAMAQUALAND.md)

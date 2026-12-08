# Namaqualand N6 — Céu encoberto e noite

**Aprovada e publicada na `main` em 08/12/2026.** Sob nuvens densas, a luz fica mais difusa, as sombras suavizam e o brilho direto na água diminui. Em uma noite aberta, o céu estrelado ganha um tom frio e o luar se intensifica conforme a lua sobe. A luz ambiente mantém o caminho legível durante a transição para a madrugada. A pele e a roupa do personagem foram corrigidas para receber essa luz difusa. O material importado as tratava como metal, deixando o personagem quase preto à noite.

| Panorama CC0 da Poly Haven | Contribuição |
|---|---|
| [Rogland Overcast](https://polyhaven.com/a/rogland_overcast) | Paleta cinza-azulada das nuvens e da luz difusa |
| [Rogland Clear Night](https://polyhaven.com/a/rogland_clear_night) | Céu profundo e cor baixa do horizonte na noite aberta |
| [Rogland Moonlit Night](https://polyhaven.com/a/rogland_moonlit_night) | Tom do luar, do halo e do reflexo na água |

As amostras usam HDR 1K em RGB linear, filtrado por luminância para reduzir valores extremos. A origem e os hashes constam no [manifesto](namaqualand-origem.csv). A cobertura varia gradualmente num período de 5.400 segundos derivado do relógio visual, enquanto o dia do jogo dura 3.600 segundos. O vento já existente continua conduzindo as nuvens. O mesmo valor de cobertura controla a densidade das nuvens, a projeção das sombras e a atenuação do sol e da lua. A elevação da lua modula a cor e a intensidade de sua contribuição.

Céu, névoa e água usam a mesma paleta atmosférica. A curva diurna N5 e a contribuição de Rogland Sunset ao poente continuam no ciclo. No perfil Leve, as sombras lunares são desativadas, com a cor e a iluminação difusa preservadas. As três fontes foram reduzidas a constantes RGB, sem novos panoramas ou passes de renderização.

A comparação em Godot Compatibility inclui manhã encoberta, poente, duas condições de luar na mesma hora em Bravamar, um personagem no Bosque e o amanhecer. Os testes verificam a atenuação da luz, as sombras nos dois perfis, a continuidade do ciclo e a transição para interiores. A medição de desempenho no i7-4770 com vídeo integrado segue pendente.

### Revisão do horizonte

As nuvens distantes se comprimem em perspectiva e perdem contraste na névoa conforme se aproximam do horizonte. A névoa do oceano e o reflexo usam a mesma projeção das nuvens do céu. A camada iluminada pela lua também se dissolve gradualmente perto do mar.

### Reproduzir a validação

Os testes N6, N5 e E04 passaram no Godot 4.7.2 em modo headless.

```sh
godot --headless --path client --script res://namaqualand_n6_smoke.gd
godot --headless --path client --script res://namaqualand_n5_smoke.gd
godot --headless --path client --script res://daylight_smoke.gd
```

Para gerar as capturas em Godot Compatibility com janela, execute `godot --path client --resolution 1152x648 --script res://namaqualand_n6_smoke.gd -- /caminho/capturas`.

Comparação original da N6, anterior à revisão do horizonte.

![Nuvens e luar nos perfis Normal e Leve](namaqualand-n6-comparacao.jpg)

[Catálogo completo](namaqualand-catalogo.csv) · [Roadmap](ROADMAP_NAMAQUALAND.md)

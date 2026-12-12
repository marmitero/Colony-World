# Revisão de vegetação, luz e sombras

**Aprovada pelo usuário em 07/12/2026 e publicada na `main`.** A referência visual orientou a altura da grama e a luz de contraluz. O plantio cobre os terrenos gramados em ambos os perfis. O cenário usa os modelos e a paleta do Colony World.

- A grama ganha lâminas estreitas, curvas e afiladas, com folhas baixas entre as altas, bases mais escuras e pontas verdes ou cor de palha. As manchas variam a altura e o tom. Entre os tufos altos, lâminas baixas cobrem o solo. O padrão do terreno acompanha a transição até o horizonte.
- Samambaias baixas aparecem próximas às copas e flores silvestres surgem em pequenas manchas. Trilhas, pontes, água e colisões continuam orientando onde é possível plantar. As árvores existentes mantêm seus troncos e usam mais variação de tons e profundidade nas folhas.
- A grama recebe sombra das árvores. No Normal, até dois setores de grama próximos do jogador também projetam sombra. A contraluz aquece as pontas das lâminas e as bordas das copas perto do nascer e do pôr do sol. A passagem de jogadores e o vento continuam dobrando as lâminas.
- Cada setor de 12 × 12 m tem 576 pontos de plantio, com espaçamento de aproximadamente 0,5 m. Cada ponto válido recebe um tufo. Os setores são construídos separadamente durante o carregamento das células. O Normal desenha dez lâminas por tufo. O Leve desenha cinco lâminas nos mesmos pontos, com menos segmentos, alcance menor e sem sombras emitidas pela grama. Nos dois perfis, os tufos diminuem progressivamente à distância.

![Bosque no fim da tarde, Prado ao amanhecer, Várzea no Leve e Bosque à noite](vegetacao-revisao.jpg)

## Aplicação nos demais mapas

O padrão é compartilhado entre as 23 regiões com solo plantável do continente e do arquipélago. Forjaponte, Porto Junco e Vigília Alta passaram a usar a mesma cobertura nos terrenos livres. Células de vegetação também são registradas quando um triângulo de terreno atravessa a área sem criar ali uma célula de malha. Estradas, praças, água, praias e obstáculos seguem as exclusões do terreno. Desfiladeiro Ferrugem, Muralha Rubra, Vale do Abismo e Ponta da Tempestade mantêm o tratamento de solo mineral.

![Forjaponte, Porto Junco e Vigília Alta com o novo gramado](vegetacao-cidades.jpg)

## Validação

Abra o `jogar.bat` da versão publicada e compare as bordas dos caminhos, áreas abertas e trechos sob as copas com a câmera próxima do chão. Alterne entre Normal e Leve para conferir as diferenças de alcance.

O Godot 4.7.2 no modo Compatibility em Linux validou distribuição determinística, cobertura do solo gramado nos dois perfis, trilhas livres e sombras, vento e reação às passadas. Também passaram os testes de ciclo de luz, hidrologia, litoral, navegação e habitats. O desempenho no Windows ainda precisa ser medido.

Para reproduzir as capturas após importar o cliente, informe um diretório absoluto. Acrescente `cidades` após o diretório para capturar Forjaponte, Porto Junco e Vigília Alta.

```sh
godot --path client --resolution 960x540 --script res://meadow_preview.gd -- /caminho/capturas
```

## Jacarandá

A substituição da árvore de copa larga cobre o mapa e o cenário do menu. [Locais, modelo e validação](JACARANDA.md)

## Abeto

O abeto substitui o pinheiro anterior no mundo e nas residências. [Locais, modelo e validação](ABETO.md)

## Celandine

A celandine substitui o arbusto genérico nos 18 mapas em que ele aparece. [Locais, modelo e validação](CELANDINE.md)

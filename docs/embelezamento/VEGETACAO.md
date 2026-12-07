# Revisão de vegetação, luz e sombras

**Disponível para validação no ZIP da E06.** A referência visual orientou a altura da grama, a alternância de manchas e a luz de contraluz. O cenário usa os modelos e a paleta do Colony World.

- A grama ganha lâminas estreitas, curvas e afiladas, com folhas baixas entre as altas, bases mais escuras e pontas verdes ou cor de palha. O solo usa o mesmo padrão de manchas do plantio, com variação de cor e detalhes que continuam entre os tufos.
- Samambaias baixas aparecem próximas às copas e flores silvestres surgem em pequenas manchas. Trilhas, pontes, água e colisões continuam orientando onde é possível plantar. As árvores existentes mantêm seus troncos e usam mais variação de tons e profundidade nas folhas.
- A grama recebe sombra das árvores. No Normal, até dois setores de grama próximos do jogador também projetam sombra. A contraluz aquece as pontas das lâminas e as bordas das copas perto do nascer e do pôr do sol. A passagem de jogadores e o vento continuam dobrando as lâminas.
- Cada setor de 12 × 12 m tem até 400 candidatos de plantio. Os setores são construídos separadamente durante o carregamento das células. O Normal desenha a malha de dez lâminas. O Leve usa 55% dos tufos existentes, com seis lâminas e menos segmentos por lâmina, limite de distância menor e sem sombras emitidas pela grama. Nos dois perfis, os tufos diminuem progressivamente até desaparecer.

![Bosque no fim da tarde, Prado ao amanhecer, Várzea no Leve e Bosque à noite](vegetacao-revisao.jpg)

## Validação

Abra o `jogar.bat` do ZIP de validação. Passe pelo Bosque, Prado e Várzea com a câmera próxima do chão. Observe a cobertura dentro e fora das sombras, as bordas dos caminhos e as diferenças de alcance ao alternar entre Normal e Leve. O comando `/tools` facilita comparar a luz do amanhecer, do pôr do sol e da noite.

O Godot 4.7.2 no modo Compatibility em Linux validou distribuição determinística, grama fora da estrada, orçamento e sombras dos perfis, vento e reação às passadas. Também passaram os testes de ciclo de luz, hidrologia, litoral, navegação e habitats. O desempenho no Windows ainda precisa ser medido.

Para reproduzir as capturas após importar o cliente, informe um diretório absoluto.

```sh
godot --path client --resolution 960x540 --script res://meadow_preview.gd -- /caminho/capturas
```

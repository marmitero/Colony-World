# Trilhas de terra e areia

**Disponível para validação.** As trilhas existentes compartilham uma máscara em coordenadas do mundo. As bordas são arredondadas na geração e ganham irregularidades de largura no material. Desenhar a trilha sobre o terreno evita sobrepor tiras de areia nos cruzamentos. A vegetação lê a mesma máscara e surge da borda para fora.

## Ligações revisadas

- Bosque ↔ Prado, Prado ↔ Corredor e Corredor ↔ Baixio.
- Baixio ↔ Forjaponte e Forjaponte ↔ Encosta.
- Bosque ↔ Várzea e Coroa da Ilha ↔ Jardim de Coral.

As sete ligações têm uma curva comum entre os trechos de origem. A geração também unifica as demais trilhas já conectadas. Pontes de madeira, calçamento e praças mantêm seus materiais e superfícies próprias.

## Material e pegadas

A [Sand 03](https://polyhaven.com/a/sand_03), de Charlotte Baglioni, é distribuída sob [CC0 pelo Poly Haven](https://polyhaven.com/license). Os mapas de cor, normal, altura e rugosidade foram reduzidos a 384 × 384 e compactados em duas imagens. O material acompanha as inclinações do terreno. O perfil Normal usa altura aparente por paralaxe perto da câmera. Os dois perfis usam a textura e a iluminação do mapa de normais.

O personagem local deixa marcas alternadas conforme a distância dos passos. Na areia, o centro da pegada escurece e seu contorno recebe um pequeno ressalto de luz. A marca se desfaz gradualmente em até nove segundos. No Normal, correr na areia também levanta poeira. O relevo dos grãos e a deformação das pegadas são efeitos do material, com o piso de caminhada definido pelo terreno.

![Travessia entre Bosque e Prado, saída de Forjaponte e pegadas na areia](trilhas-areia.jpg)

## Validação

Abra o `jogar.bat` do ZIP da prévia e feche outras versões que estejam usando o servidor local. Caminhe entre o Bosque e o Prado com a câmera baixa. Observe a granulação sob luz lateral, atravesse o encontro das trilhas e confira as pegadas. Alterne entre Normal e Leve para comparar o relevo e a poeira.

Os testes no Godot Compatibility em Linux cobriram as sete ligações, a exclusão de grama, a alternância e expiração das pegadas e os percursos de litoral e navegação. O desempenho no Windows ainda precisa ser medido.

Para reproduzir o atlas após alterar caminhos, use `python tools/p1/bake_trails.py`. Os arquivos gerados já acompanham o jogo. Para reproduzir as capturas, informe um diretório absoluto.

```sh
godot --path client --resolution 960x540 --script res://trail_smoke.gd -- /caminho/capturas
```

### Proveniência das texturas

Os quatro originais vieram da [API do Poly Haven](https://api.polyhaven.com/files/sand_03), em JPG de 1K. O derivado `sand_color.webp` guarda cor e rugosidade no alfa. O derivado `sand_surface.webp` guarda os eixos X/Y da normal OpenGL e a altura no terceiro canal.

| Original | SHA-256 |
|---|---|
| `sand_03_diff_1k.jpg` | `e72144f9d7b81bdb7bbdb34222b53431738dcef79346dd89412d2abd541e4d30` |
| `sand_03_nor_gl_1k.jpg` | `1bde5f49ea78f94bcad73592696bf3949711c4ac197133b710c0c8521b6e996b` |
| `sand_03_disp_1k.jpg` | `be3274d2f723f50aa9c787203a44b58d42bc83ffbf31ed7e35ec9294b607e8d8` |
| `sand_03_rough_1k.jpg` | `5c9ead290a94913cfa2d0452a576ba527b50301fe208f2ffc4861e42a8fea45b` |

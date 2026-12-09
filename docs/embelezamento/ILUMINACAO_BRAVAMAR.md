# Iluminação pública de Bravamar

**Aprovada e publicada na `main`.**

Os 20 postes destacam entradas, cruzamentos e destinos usados durante a noite. A luz quente e moderada melhora a leitura do chão, das fachadas próximas e dos personagens. O luar continua iluminando o restante da cidade.

| Trecho | Postes | Função |
|---|---:|---|
| Entrada oeste, Botica e acesso ao moinho | 4 | Sinalizar a entrada e a subida a partir do lado do Bosque |
| Praça, Pousada e acesso norte às Guildas | 6 | Orientar os cruzamentos e a circulação nas bordas da praça |
| Forja, Casa de Viagens e entrada leste | 4 | Marcar a passagem pela oficina e a saída rumo a Ferrugem |
| Mercado, anel sul e acesso ao cais | 6 | Indicar as bancas e guiar a descida pela margem terrestre |

Os postes ficam nas bordas das superfícies de circulação, assentados com a altura final do terreno. A luz parte da lâmpada, a 3,26 m do chão, e se espalha pelo caminho e pelas fachadas em um raio de até 13 m. O vidro e a lâmpada também ficam mais luminosos. O circuito acende somente quando o sol está mais de 6° abaixo do horizonte e se apaga ao chegar a esse limite pela manhã. No perfil Leve, a intensidade e a distância de ativação são menores. A iluminação pública fica no mundo aberto.

No teste em terceira pessoa, o cone da primeira prévia deixava as superfícies verticais com pouca luz direta. O preenchimento azulado e a redução noturna de saturação acentuavam o aspecto opaco. Bravamar recebe agora um preenchimento noturno mais neutro e preserva a saturação das fachadas. A transição ocorre ao cruzar a divisa da cidade.

Bravamar é o piloto. A mesma montagem pode atender outras cidades e trechos de trilha que tenham cruzamentos, pontes ou entradas. Campos de caça e áreas de mato ficam fora dessa expansão.

## Origem do modelo

A [Street Lamp 01](https://polyhaven.com/a/street_lamp_01), de Josh Dean, tem licença CC0. O glTF 1K foi reduzido de 30.610 para 2.601 triângulos no Blender 4.3.2, com a forma e a altura de 3,87 m preservadas. O metal usa os mapas de cor e normal do original reduzidos para 512 × 512. O vidro e a lâmpada têm materiais separados para controlar a emissão no ciclo de luz. O Godot gera LODs na importação.

| Arquivo | SHA-256 |
|---|---|
| `street_lamp_01_1k.gltf` | `5d0358ede168b5e04547780b99d8e6d651cbe644e468e67cb505019047cbd5c8` |
| `street_lamp_01.bin` | `c283db9b6d95835d9e8fc1692829acadcb21a0623b2daaa7231cec1440488401` |
| `cw_street_lamp_01.glb` | `87ae598170ec5bc67af83e5d768f3dcbc82dd771d9b00fb23e046d7ed41cbff2` |

## Validação

A auditoria no Godot 4.7.2 conferiu a posição dos 20 postes, as rotas de entrada, o desligamento durante o dia e o crepúsculo, a diferença entre presets e a ocultação na residência. Os testes do ciclo de luz e da N7 passaram. As imagens comparam as duas versões às 21h30, com céu encoberto e a mesma câmera de terceira pessoa no Godot Compatibility. A renderização no computador do jogador ainda depende da conferência no Windows. O desempenho no i7‑4770 com vídeo integrado segue pendente.

![Iluminação em Bravamar, antes e depois, nos perfis Normal e Leve](bravamar-postes-noite.jpg)

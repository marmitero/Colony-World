# Jacarandá no cenário

**Aprovada e publicada na `main`.**

A jacarandá substitui a árvore de copa larga `CommonTree_1` nas **331 colocações do mapa** e nas **4 do cenário do menu**. O identificador `tree` preserva as posições, rotações, escalas e colisões de cada ocorrência. Pinheiros, árvores mortas e quiver trees continuam com seus próprios modelos.

| Região | Árvores |
|---|---:|
| Bravamar | 29 |
| Bosque do Orvalho | 55 |
| Recanto do Cobre | 70 |
| Prado | 18 |
| Corredor do Prado | 7 |
| Baixio da Ferraria | 22 |
| Forjaponte | 3 |
| Várzea dos Salgueiros | 63 |
| Porto Junco | 11 |
| Mata do Sal | 43 |
| Vigília Alta | 10 |

## Modelo e vento

A [Jacaranda Tree da Poly Haven](https://polyhaven.com/a/jacaranda_tree) é de Rico Cilliers, com orientação de Rob Tuytel, sob licença CC0. A versão glTF 1K baixada contém 3.863.832 triângulos. A adaptação usa tronco e galhos simplificados no Blender 4.3.2, com decimação e seleção dos ramos principais. A copa usa 1.400 planos recortados pelo alfa original, distribuídos a partir das posições da folhagem original.

O GLB tem 6.224 triângulos, pivô na base e altura de 5,58 m. O Godot gera LODs na importação. As texturas de cor e normal da madeira são de 512 × 512 e a folhagem usa uma textura de 512 × 256. O shader existente movimenta apenas a copa com as rajadas do mundo, com intensidade reduzida no perfil Leve. Tronco e galhos mantêm a posição.

| Arquivo | SHA-256 |
|---|---|
| `jacaranda_tree_1k.gltf` | `ba4aa8ab4c3e3741ce3699604d6ec1607cd6b126ae2d32abbcc0d98e8edb3be4` |
| `jacaranda_tree.bin` | `4310d1e25db8ac63d6d345afc8154a1df7e85b301dfad228be66d85d6c52bbfc` |
| `jacaranda_tree_leaves_alpha_1k.png` | `c708a7e928a2e4d26981b021a22deeefc0ebb0e467f60b53cfa636a7e24d68f7` |
| `cw_tree_jacaranda.glb` | `c02268400d3a25fddc5a4ea798004e9626ada8acc08dc0cecae2d3d4740d1837` |

## Validação

O Godot 4.7.2 carregou o cenário e confirmou os 331 destinos no mapa e os 4 do menu. A auditoria verificou a altura da base no terreno, o shader da copa e os materiais estáticos do tronco e dos galhos. A N7 passou com os dois perfis, incluindo rotas e recarga de células. As capturas em Compatibility mostram o Bosque do Orvalho com vento. O desempenho no PC Windows de referência segue para medição.

![Jacarandá no Bosque do Orvalho nos perfis Normal e Leve](jacaranda-normal-leve.jpg)

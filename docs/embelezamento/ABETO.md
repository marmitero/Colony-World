# Abeto no cenário

**Aprovada e publicada na `main`.**

O [Fir Tree 01 da Poly Haven](https://polyhaven.com/a/fir_tree_01) substitui o modelo `Pine_2` nas 471 colocações do mundo e nas 27 do cenário gerado em cada residência. O jogo conserva o identificador `pine`, as posições, rotações, escalas e colisões existentes. Os 28 pontos de coleta incluídos no total mantêm o toco, as cargas e a reposição.

| Região | Ocorrências no mapa |
|---|---:|
| Bosque do Orvalho | 77 |
| Várzea dos Salgueiros | 47 |
| Mata do Sal | 72 |
| Passagem dos Cedros | 110 |
| Baixio da Ferraria | 40 |
| Ancoradouro da Névoa | 21 |
| Farol da Vigília | 23 |
| Costa Cortante | 22 |
| Escarpa do Vento | 18 |
| Coroa da Ilha | 9 |
| Jardim de Coral | 15 |
| Falésias do Trovão | 8 |
| Ruínas da Vigia | 9 |

As contagens seguem a região retornada em jogo, inclusive nas divisas.

## Modelo e vento

O pacote CC0 tem modelagem de Rico Cilliers e fotografia de Rob Tuytel. A adaptação usa a variante alta A do glTF 1K. O tronco e os galhos principais foram reduzidos no Blender 4.3.2. A folhagem usa 1.100 planos posicionados a partir dos centros da folhagem original e recortados pela textura alfa das agulhas. O GLB tem 4.052 triângulos, 5,91 m de altura e pivô junto ao solo. As texturas da madeira são de 512 × 512 e a folhagem usa 256 × 256. O Godot gera LODs na importação.

O shader de folhagem existente movimenta a copa com as rajadas, mantendo tronco e galhos fixos. O perfil Leve usa 45% da amplitude do Normal. As residências usam o mesmo material de vento do mundo aberto.

| Arquivo | SHA-256 |
|---|---|
| `fir_tree_01_1k.gltf` | `72e49eefb4ed4db6a8ca5e17fb10980f8463dd300d94589ac774cde95ade7709` |
| `fir_tree_01.bin` | `ba2ef15a1061a84c73b0a74643e88c118f801ce1664ca7a25a6a79bcc2c63790` |
| `fir_tree_01_twig_alpha_1k.png` | `3f399629337e7ac3af27a01b08ffb9c0d60224a9dd374a1427761a5c2eea9d6e` |
| `client/world/forest_assets/pine.glb` | `b47a9c9df56d98338cf5e23f06e5244392692ee567c9e865d0963e1548501b77` |

## Validação

A auditoria em Godot 4.7.2 verificou o recurso carregado para todas as colocações, o material de vento nos dois perfis e a troca entre árvore e toco. O teste N7 passou. As capturas são do Bosque do Orvalho em Compatibility. A medição no Windows de referência segue pendente.

![Abeto no Bosque do Orvalho em Normal e Leve](abeto-normal-leve.jpg)

# Arbusto de celandine

**Aprovada e publicada na `main`.** A celandine substitui as 587 ocorrências do arbusto genérico `BushBerries_4`. O identificador `bush` mantém as posições, rotações, escalas e colisões existentes. O pivô permanece na base. As gramíneas procedurais deixam livre a área central dos arbustos.

| Região | Arbustos |
|---|---:|
| Bravamar | 56 |
| Bosque do Orvalho | 36 |
| Recanto do Cobre | 74 |
| Prado | 22 |
| Corredor do Prado | 9 |
| Baixio da Ferraria | 64 |
| Encosta | 45 |
| Muralha | 42 |
| Várzea dos Salgueiros | 61 |
| Charco | 36 |
| Porto Junco | 9 |
| Mata do Sal | 11 |
| Vigília Alta | 17 |
| Passagem dos Cedros | 27 |
| Ancoradouro da Névoa | 26 |
| Farol da Vigília | 15 |
| Costa Cortante | 20 |
| Jardim de Coral | 17 |

As contagens seguem a região retornada pelo jogo, inclusive nas divisas.

A [Celandine 01 da Poly Haven](https://polyhaven.com/a/celandine_01) tem modelagem de Rico Cilliers, fotografia de Rob Tuytel e licença CC0. A adaptação reúne as variantes A, B e E em uma copa arredondada, com as flores amarelas recortadas da textura original. O GLB tem 4.036 triângulos, 1,59 m de largura, 1,34 m de profundidade e 1,25 m de altura. As folhas receberam um verde mais escuro para se destacar na grama. As texturas são incorporadas em 512 × 512 e os LODs são gerados no Godot. A folhagem usa o vento existente, com a base fixa e 45% da intensidade do preset Normal no Leve.

| Arquivo | SHA-256 |
|---|---|
| `celandine_01_1k.gltf` | `ae54536f79b426e69c33449b75a89b86fb127f91342445c26cc4142c5f4220d5` |
| `celandine_01.bin` | `7d2c6d2cc44da3a0c08e0fea725af42becdcbb06635d968f42892a1a3dfae7d6` |
| `celandine_01_alpha_1k.png` | `60c2b1387a71376b118de49e6354fbb82762a6ada0c01e5a2205b1502a1bc76c` |
| `client/world/assets/bush.glb` | `db68edbe0bd0aa7987d83b96bfdc2da433dcd5f656f68188c5b7204c99feafa8` |

A auditoria do Godot 4.7.2 verificou as 587 colocações e o material de vento nos dois presets. A N7 passou. As capturas usam o Bosque do Orvalho no modo Compatibility. A medição de desempenho no PC Windows de referência segue pendente.

![Celandine no Bosque do Orvalho em Normal e Leve](celandine-normal-leve.jpg)

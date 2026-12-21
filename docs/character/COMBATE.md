# Combate do Sidekick · revisão para teste

[Catálogo com os movimentos em jogo](ANIMACOES.md)

| Estocada | Corte diagonal | Guarda | Reação |
|---|---|---|---|
| ![Estocada](animacoes/Attack.gif) | ![Diagonal](animacoes/Attack2.gif) | ![Guarda](animacoes/Idle_Attacking.gif) | ![Reação](animacoes/RecieveHit.gif) |

## Materiais e escolhas

| Pacote Godot/Unreal | Inventário extraído | Aplicação |
|---|---|---|
| [Human Melee Animations FREE](https://kevdev.itch.io/human-melee-animatons-free) | 94 FBX de movimento e poses, 2 corpos, 6 armas e escudos, 2 arquivos Blender | Attack1H01_R e Attack1H01_L orientam as duas entregas pela direita. CombatIdle1H01 e CombatDamage01 orientam a guarda e a reação. |
| [Human Throwing Animations FREE](https://kevdev.itch.io/human-throwing-animations-free) | 103 FBX de movimento e poses, 2 corpos, 5 objetos, 3 arquivos Blender | ThrowBall01_R, ThrowWeapon01_R, ThrowSpear01_R e ThrowBoomerang01_R alimentam os quatro ensaios no estúdio. |

Kevin Iglesias é o autor dos dois pacotes. Cada arquivo baixado traz também um PDF e uma imagem. Os arquivos originais ficam fora do repositório. Consulte o PDF do pacote para reutilizar as fontes.

As animações de corrida, deslocamento lateral e caminhada ficam reservadas para uma revisão de locomoção. Espadas de duas mãos, escudo, haste, saque e bainha exigem encaixes e estados próprios. A morte atual continua em uso. Os quatro lançamentos são gestos sem objetos ou dano. Antes de habilitá-los em partida, definir equipamentos, alcance, custo, colisão, retorno e validação no servidor.

## Adaptação

O extrator lê 16 FBX, um por corpo e movimento. Amostra 25 instantes por clipe e normaliza o avanço, altura e deslocamento lateral do punho, a rotação dos ombros e a altura do quadril. A média dos dois corpos orienta poses próprias do Sidekick. A espada continua na mão direita. A perna de apoio e a ponta do pé traseiro ficam fixas. O cliente gera as trilhas uma vez por biblioteca e compartilha o resultado. Para refazer as curvas com os ZIPs originais, na raiz do projeto, com Blender 4.3.2, execute

```sh
blender -b -P tools/character/sample_combat.py -- melee.zip throwing.zip client/combat_curves.gd
```

Os ataques alternam conforme o contador recebido do servidor. Duram 650 ms e têm alcance visual máximo a 467 e 442 ms. A reação dura 350 ms. Os pares remotos usam os mesmos clipes de ataque e dano se o cliente tiver o piloto ativo. A guarda temporária é local e visual, sem bloqueio de dano. O servidor já aplica o dano ao confirmar o ataque. Os instantes medidos descrevem a animação e não garantem sincronia entre dano de rede e contato visual.

## Validação

Godot 4.8 Linux Compatibility. Testes do personagem original e piloto, alcance, contato dos pés, árvore, estúdio e sintaxe da tela do mundo passaram. A captura usa o personagem na trilha do Bosque com câmera fixa. Não houve partida em rede nem medição de FPS no Windows.

1. Use a instalação CS02 com o piloto convertido e execute `validar_cs02.bat`. No estúdio, percorra com Espaço, gire com as setas e use L para câmera lenta. Os quatro arremessos estão no fim.
2. Entre no jogo local, equipe uma espada e ataque um inimigo. Compare os golpes alternados, a guarda entre ataques e a saída para caminhada. Receba um golpe e confira a reação.
3. Interrompa o combate e teste coleta, embarque e troca de equipamento. Confirme em dois clientes o movimento dos pares e avalie visualmente a latência antes de promover a revisão.

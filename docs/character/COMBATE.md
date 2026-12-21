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

Os movimentos laterais ficam reservados para uma revisão de locomoção. Espadas de duas mãos, escudo, haste, saque e bainha exigem encaixes e estados próprios. Os quatro lançamentos são gestos sem objetos ou dano. Antes de habilitá-los em partida, definir equipamentos, alcance, custo, colisão, retorno e validação no servidor.

## Instalação local

[Índice das 197 entradas por número e nome](INDICE_COMBATE.md)

1. Extraia a branch e coloque o executável do Godot em `tools/godot/godot.exe`. Use Blender instalado, ou defina BLENDER_EXE.
2. Com o piloto em `client/cw_sidekick_pilot.glb`, abra `validar_cs02.bat`. Se precisar criar o piloto, arraste o pacote Sidekick v1.0.4 sobre o BAT. Na primeira execução o instalador baixa os dois ZIPs gratuitos, confere os hashes e chama o Blender para convertê-los. As execuções seguintes reutilizam `client/cw_combat.bin`.
3. Se o download automático falhar, use os links acima, escolha Godot/Unreal e coloque os ZIPs intactos em `build/combat` com os nomes `melee-animatons.zip` e `throwing-animations.zip`. O primeiro nome segue a grafia do endereço do autor. Abra o BAT novamente.
4. Confira o contador de 222 entradas. Abra o seletor para ir direto a um clipe. Espaço avança, Backspace volta, as setas giram e L alterna a velocidade. Para entrar em partida com o piloto, feche o estúdio e escolha S. O avatar padrão continua disponível.

O arquivo convertido é local. Para repetir a conversão manualmente com os dois arquivos verificados, execute na raiz do projeto

```sh
blender -b -t 4 --python-exit-code 1 -P tools/character/full_combat.py -- melee.zip throwing.zip client/cw_combat.bin
```

## Adaptação ao esqueleto

O conversor lê todos os FBX de movimento, corrige eixos e unidades e amostra a pose a 60 Hz, incluindo os dois extremos de cada ação. Cada movimento tem dados próprios para 52 ossos. A animação usa a diferença entre a orientação global de cada junta e a pose de referência, aplicada à orientação de repouso do Sidekick. A altura da pelve considera a geometria das botas. Os dedos, a rotação dos pés e as poses de empunhadura acompanham os arquivos de origem. A diferença nas proporções das mãos e braços requer conferir o encaixe de cada arma futura.

A biblioteca contém 94 entradas Melee e 103 Throwing, incluindo 60 variantes RM com deslocamento da raiz. O estúdio carrega apenas a variante selecionada além das ações comuns. As versões M, F e as poses compartilhadas permanecem independentes. Poses de encaixe são mostradas isoladas. Não há mudança de corpo nem equipamento automático por gênero.

No jogo, o piloto usa os arquivos masculinos de repouso, corrida, caminhada, morte, guarda, reação e dois ataques. A caminhada e a corrida usam os clipes frontais sem deslocamento de raiz. O segundo ataque espelha o golpe esquerdo para a mão equipada. Os ataques duram 650 ms, com alcance máximo em 467 e 442 ms. A reação dura 350 ms. O seletor também oferece as versões originais com a duração e o lado de origem. A guarda local dura até 1,25 s depois do golpe. O servidor mantém as regras de dano e confirmações. Os testes de alcance visual não medem a latência entre o dano e a imagem em rede.

Os quatro gestos de arremesso usam as trilhas completas no estúdio. Os movimentos laterais, armas futuras, poses auxiliares e demais variações ficam disponíveis pelo identificador do índice. Não foram criados equipamentos, projéteis, colisões, habilidades ou regras de bloqueio. Sem a conversão local, o piloto reutiliza o conjunto de 25 entradas da revisão anterior.

## Testes

Blender 4.3.2 e Godot 4.8 Linux Compatibility. O teste `godot --headless --path client -s full_combat_smoke.gd -- --cs01` percorreu 197 clipes, 10.577 amostras de corpo inteiro, durações, rotações e deslocamento da raiz. O estúdio isolado abriu 222 entradas com a biblioteca e 25 sem ela. Os testes de alcance, contato, personagens com e sem piloto, aproximação da árvore e carregamento da tela do mundo passaram. Nos ataques com passos, o teste verifica a raiz fixa e a altura das botas. Para as ferramentas continuam valendo os testes de apoio fixo.

Pendências de validação no Windows com Godot 4.7.2 e Blender 5.3.1, duas sessões de rede e ajuste individual das empunhaduras com os equipamentos definitivos. Os GIFs são capturas controladas dos clipes no Bosque.

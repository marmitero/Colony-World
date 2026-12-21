# Colony World · Animações do personagem CS02

**25 clipes do personagem jogável** no Bosque do Orvalho. As quatro primeiras seções mostram ações do controlador. A última reúne seis movimentos disponíveis para demonstração no estúdio.

[Movimento](#movimento) · [Combate](#combate) · [Coleta](#coleta) · [Cultivo e ofícios](#cultivo-e-ofícios) · [Demonstração](#demonstração)

As capturas usam a cena do jogo com câmera fixa e o piloto Sidekick no Godot 4.8 Compatibility. Os clipes foram reproduzidos individualmente no AnimationPlayer, com deslocamento bloqueado para manter o personagem em quadro. As durações são as dos clipes, sem espera do servidor. A repetição dos GIFs facilita a comparação.


[Outras 197 entradas no estúdio · índice completo](INDICE_COMBATE.md)

## Movimento

| Prévia em jogo | Nome e duração | Função |
|---|---|---|
| ![Repouso](animacoes/Idle.gif) | **Repouso**<br>`Idle`<br>2,70 s | Mantém o personagem respirando enquanto aguarda uma ação. |
| ![Caminhada](animacoes/Walk.gif) | **Caminhada**<br>`Walk`<br>0,80 s | Deslocamento em passo normal. Ao começar a correr, o jogador mantém a fase da passada. |
| ![Corrida](animacoes/Run.gif) | **Corrida**<br>`Run`<br>0,60 s | Deslocamento rápido com maior amplitude de braços e pernas. |

## Combate

[Estudo dos pacotes de Kevin Iglesias e roteiro de teste](COMBATE.md)

| Prévia em jogo | Nome e duração | Função |
|---|---|---|
| ![Guarda](animacoes/Idle_Attacking.gif) | **Guarda**<br>`Idle_Attacking`<br>1,33 s | O personagem local permanece em guarda por até 1,25 s após um ataque ou reação a dano quando parado e armado. |
| ![Primeiro golpe](animacoes/Attack.gif) | **Primeiro golpe**<br>`Attack`<br>0,65 s | Executa uma estocada com a espada equipada nos eventos ímpares de ataque. A prévia usa a espada de madeira. |
| ![Segundo golpe](animacoes/Attack2.gif) | **Segundo golpe**<br>`Attack2`<br>0,65 s | Usa o ataque esquerdo espelhado para a mão direita nos eventos pares. A prévia usa a espada de ferro. A alternância independe do material. |
| ![Reação ao dano](animacoes/RecieveHit.gif) | **Reação ao dano**<br>`RecieveHit`<br>0,35 s | Interrompe a pose por um instante quando o jogador recebe um golpe. |
| ![Queda](animacoes/Death.gif) | **Queda**<br>`Death`<br>0,73 s | Derruba o personagem ao morrer. A repetição do GIF serve apenas para rever a queda. |

## Coleta

| Prévia em jogo | Nome e duração | Função |
|---|---|---|
| ![Corte de árvore](animacoes/Chop.gif) | **Corte de árvore**<br>`Chop`<br>1,40 s | Ergue o machado alinhado com o corpo e curva o gume até o tronco. O contato ocorre no quadro 26 a 30 fps, em 0,867 s. |
| ![Mineração](animacoes/Mine.gif) | **Mineração**<br>`Mine`<br>1,60 s | Desce a picareta com as duas mãos sobre a rocha. O contato ocorre no quadro 31 a 30 fps, em 1,033 s. |
| ![Recolhimento genérico](animacoes/PickUp.gif) | **Recolhimento genérico**<br>`PickUp`<br>0,83 s | Gesto de pegar um objeto. Serve de alternativa quando a coleta manual não tem uma ação específica. |
| ![Coleta à mão](animacoes/Gather.gif) | **Coleta à mão**<br>`Gather`<br>1,00 s | Recolhe resina. O jogo também usa o gesto na adoção de animais e em refinos sem ferramenta específica. |
| ![Coleta rasteira](animacoes/Forage.gif) | **Coleta rasteira**<br>`Forage`<br>1,15 s | Alcança ervas, cogumelos e fragmentos próximos do chão. Também representa a limpeza na fazenda. |
| ![Colheita](animacoes/Harvest.gif) | **Colheita**<br>`Harvest`<br>1,25 s | Colhe trigo, fibras do campo e cultivos da fazenda. |
| ![Recolhimento com esforço](animacoes/Haul.gif) | **Recolhimento com esforço**<br>`Haul`<br>1,60 s | Puxa o cesto de peixe ou recolhe produtos da fazenda. A prévia mostra o gesto sem cesto. |

## Cultivo e ofícios

| Prévia em jogo | Nome e duração | Função |
|---|---|---|
| ![Preparo da terra](animacoes/Plant.gif) | **Preparo da terra**<br>`Plant`<br>1,57 s | Abre a terra com a enxada no início do plantio. Se o jogador continuar parado, o gesto de semear vem a seguir. |
| ![Semeadura e cuidados](animacoes/Sow.gif) | **Semeadura e cuidados**<br>`Sow`<br>1,18 s | Distribui sementes com a mão. O mesmo gesto representa adubação, rega e alimentação dos animais. |
| ![Martelada](animacoes/Hammer.gif) | **Martelada**<br>`Hammer`<br>1,12 s | Usa o martelo na construção, edição e desmontagem de estruturas e no refino de lingotes e quartzo. |
| ![Preparo de lenha](animacoes/Split.gif) | **Preparo de lenha**<br>`Split`<br>1,45 s | Golpeia a madeira baixa com o machado para produzir tábuas ou carvão. |

## Demonstração

| Prévia em jogo | Nome e duração | Função |
|---|---|---|
| ![Rolamento](animacoes/Roll.gif) | **Rolamento**<br>`Roll`<br>0,97 s | Mostra uma esquiva com rotação do corpo. O controlador atual não oferece um comando de esquiva. |
| ![Pedra](animacoes/ThrowBall.gif) | **Pedra**<br>`ThrowBall`<br>1,50 s | Lançamento por cima do ombro. Apenas o gesto, sem projétil. |
| ![Arma pequena](animacoes/ThrowWeapon.gif) | **Arma pequena**<br>`ThrowWeapon`<br>1,57 s | Soltura rápida com a mão direita. Apenas o gesto, sem projétil. |
| ![Lança](animacoes/ThrowSpear.gif) | **Lança**<br>`ThrowSpear`<br>2,40 s | Recuo longo com avanço do tronco. Apenas o gesto, sem projétil. |
| ![Bumerangue](animacoes/ThrowBoomerang.gif) | **Bumerangue**<br>`ThrowBoomerang`<br>2,83 s | Saída lateral sem retorno ou captura. Apenas o gesto, sem projétil. |
| ![Dano em guarda](animacoes/RecieveHit_Attacking.gif) | **Dano em guarda**<br>`RecieveHit_Attacking`<br>0,35 s | Mostra a reação a um golpe em postura de combate. O jogador usa RecieveHit ao receber dano. |

## Como conferir no jogo

Com o piloto instalado, abra `validar_cs02.bat`. No estúdio, use **Espaço** para trocar de clipe, **← e →** para girar e **L** para ver em câmera lenta. No mundo, confira a interação com a árvore e a rocha no modo local. Os GIFs mostram o movimento e os objetos de referência. Eles não validam dano, som ou concessão de recursos pela rede.

Os identificadores preservam a grafia do arquivo de origem, inclusive `RecieveHit`. Consulte o [estúdio](../../client/character_studio.gd), o [controlador do jogador](../../client/world/player.gd), as [curvas de trabalho](../../client/work_motion.gd) e as [instruções de instalação](CS02.md).

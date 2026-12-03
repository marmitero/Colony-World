# Polimento visual continental

Entrega para validação em jogo, anterior à P3. Compatibilidade continua sendo o modo de renderização de referência. As alterações valem para os mapas continentais existentes, com o Baixio como percurso reproduzível de comparação.

## O que mudou

- **Relevo e contato com o chão.** Colinas, encostas suaves e vales moldados nas áreas de exploração. A altura dos avatares, criaturas e câmera acompanha a superfície renderizada. A projeção do clique usa a mesma altura, e pontes, pisos e cais conservam uma superfície transitável. Praças, construções e terrenos residenciais mantêm a escala anterior.
- **Água.** Mar, riacho, lago e margens recebem ondas, pequenas ondulações, brilho rasante e coloração por corpo d’água. O mar de Bravamar tem espuma junto à costa. O shader e as travessias existentes formam a referência visual da navegação costeira.
- **Vegetação e terreno.** Manchas de solo, variação de cor e detalhe de perto substituem o preenchimento uniforme. A grama cresce em tufos desenhados em grupos por célula, fora de estradas e água. Bosques de árvores existentes foram reforçados no Baixio, Recanto, Várzea, Mata do Sal e Cedros. O vento move a folhagem e a grama, com troncos ancorados.
- **Céu e atmosfera.** Céu procedural com nuvens, luz quente, neblina de horizonte e partículas leves perto do personagem nas áreas externas.
- **Perfil leve.** Distância de sombra menor, grama mais curta em alcance e densidade, menos detalhe de superfície e ondulação e ausência de partículas decorativas. A superfície e as colisões são compartilhadas pelos perfis.

O lote usa shaders do Godot e os modelos já aprovados. O relevo usa os triângulos do próprio mapa como referência de altura. O registro de licenças e as alternativas de editor permanecem no [roadmap visual](../ROADMAP_POLIMENTO_VISUAL.md).

## Prévia renderizada no Godot

Riacho do Baixio e estrada sobre a encosta norte.

![Riacho e encosta do Baixio com os novos materiais, céu e relevo](polimento-continental.jpg)

## Impacto medido

Godot 4.7.2, Compatibility, Linux, imagem de 960 × 540 e Mesa llvmpipe com renderização por software. Uma execução da versão anterior e duas por perfil na versão nova. O ensaio tem 85 amostras por execução e inclui a primeira renderização do percurso.

| Perfil | p50 de quadro | p95 de quadro | Pico de memória estática do Godot | Pico de chamadas de desenho |
|---|---:|---:|---:|---:|
| Antes do polimento | 22,3 ms | 41,3 ms | 119 MB | 297 |
| Polimento padrão | 28,3–29,7 ms | 52,7–57,2 ms | 180–186 MB | 228–255 |
| Polimento leve | 24,5–25,9 ms | 56,1–59,4 ms | 186 MB | 123–124 |

O polimento aumentou o custo medido da travessia e a memória usada. O perfil leve reduziu as chamadas de desenho e o tempo mediano em relação ao padrão. Os picos de quadro continuaram presentes nos dois perfis. A medição em software permite comparar o mesmo percurso neste ambiente. Faltam as medições no Windows com vídeo integrado, a separação entre primeira carga e travessia estável e a comparação com barco e tripulação durante a P3.

## Verificação reproduzível

Percurso de aproximadamente 326 m no Baixio, da entrada até o setor norte. Execute no Godot 4.7.2 com Compatibility e a mesma resolução em todos os perfis.

```text
GODOT_EXE.exe --path client --rendering-method gl_compatibility --resolution 960x540 --script baixio_profile.gd -- --qa
GODOT_EXE.exe --path client --rendering-method gl_compatibility --resolution 960x540 --script baixio_profile.gd -- --qa --low
```

O smoke test `outdoor_visual_smoke.gd` verifica a altura da malha, a caminhada em encosta, a reconciliação visual, a interpolação do avatar remoto, a projeção do clique e os perfis. Os testes de travessia e a auditoria conferem a consistência entre os catálogos de colisão do cliente e do servidor.

## Sequência após o aceite

A [P3.1](../p3/P3.1.md) aplica o acabamento costeiro aprovado na [P2.4.2](HIDROGRAFIA.md) ao piloto de cais e barcos. A **P3.2** fica para a travessia de mar aberto e o arquipélago, quando a navegação costeira estiver validada. A rodada de [otimização](../ROADMAP_OTIMIZACAO.md) usa o resultado das duas etapas navais e deste polimento como linha de base.

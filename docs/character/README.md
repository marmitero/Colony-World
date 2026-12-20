# Character System · CS01 aprovada
[CS02 · instalação, prévias e testes](CS02.md)

[Catálogo do personagem · 21 GIFs em jogo](ANIMACOES.md)

Em 12/12/2026 o usuário aprovou as animações e as correções do piloto da branch cs01-universal-animation (6b71ffd). O estúdio agora importa os avatares separadamente do mundo e dos áudios. Os testes de contato, estúdio e jogador com e sem piloto passaram no Godot 4.7.2 headless antes da publicação na main. O avatar atual continua padrão. A prova de conceito demonstra uma aparência fixa em movimento. A troca definitiva depende de aprovação.

![Frente, costas, corrida e ataque](pilot.jpg)

![Amostra de caminhada](walk.gif)

Imagens do GLB reimportado no Blender 4.3.2, Cycles, luz de estúdio, sem itens de ação. Caminhada em 20 amostras. A janela do Godot não abriu neste ambiente porque o Xorg não conseguiu criar o socket local. Cores, contato, sombras e enquadramento em jogo precisam de avaliação no Windows.

## Inventário e origem

[CSV completo](inventory.csv) com 262 entradas do pacote, incluindo 51 pastas. Cada arquivo tem caminho, GUID, bytes e SHA-256. Para FBX, a leitura individual no Blender registrou malhas, triângulos, ossos por armature, nomes de morphs, ações, materiais e vértices das malhas com pesos. A última coluna identifica os insumos do piloto. Metadados e previews internos do Unity não contam como recursos separados.

Synty Studios, [Sidekick Modular Characters Starter Pack](https://syntystore.com/products/sidekick-modular-characters-starter-pack), original fornecido pelo usuário, Unity 2021.3 v1.0.4. SHA-256 d29fb0d5ccf463f1f4b9153056c949376a6994db582d27c234c49f5c4eda0cb9. Licença de distribuição de derivados ainda a confirmar. Manter pacote fora do Git. O conversor verifica o hash e cria o GLB local. Nenhum script do fornecedor precisa rodar.

| Conteúdo | Resultado |
|---|---|
| 158 FBX | 99 humanos, 25 peças de cavaleiro, 32 civis futuristas, 1 acessório de horror e 1 layout estático com 25 malhas |
| 157 peças com pesos | 77.142 triângulos somados entre alternativas. 15 a 117 ossos, 103 peças com 88. Há ossos auxiliares, inclusive prop, face e pontos de encaixe. Não unir por índice |
| 128 FBX com morphs | 1.392 ocorrências, 88 nomes distintos. masculineFeminine em 126, defaultHeavy em 122, defaultBuff e defaultSkinny em 120 cada. Mandíbula e expressões variam por peça |
| Animação | Zero ações importadas dos FBX e nenhum .anim. Os oito avatars Unity não fornecem clipes |
| Superfícies | 8 materiais Unity e 8 mapas de cor PNG. O piloto usa T_Starter_01ColorMap de 32 × 32 com amostragem nearest. Os nomes Lambert no CSV vêm do FBX. Reflexo, emissão e opacidade dos presets não foram recriados |
| Montagem | 8 pares de prefab e receita .sk entre HumanSpecies e Starter. 17 .asset incluindo 8 avatars, 8 definições e configuração do criador. 1 cena .unity e 3 scripts C# de configuração, assistência e download |

## Conversão e custo

cw_sidekick_pilot usa 26 peças do Starter_01. Mantém rosto, barba, elmo, ombreiras e traje. Omite máscara e acessórios de costas, cintura, cotovelos e joelhos. O traje é cosmético fixo, independente do equipamento. A revisão UAL substitui o rig legado apenas no piloto. O conversor alinha ombros, cotovelos, punhos, joelhos, tornozelos e pontas dos pés à pose T de Quaternius. Mantém dedos articulados e recria Weapon.R na mão direita. A cadeia ombro–cotovelo–punho passa de 50,58 a 47,24 cm. Escala uniforme até 1,75 m contando a pluma. Mantém uma superfície, 14.040 triângulos, 66 juntas e até quatro influências por vértice. Continua acima do orçamento de 6 mil triângulos. Morphs ainda ausentes.

### Universal Animation Library Standard

Original fornecido em ZIP (SHA-256 cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724). Quaternius, [CC0 conforme licença do pacote](../../tools/character/UAL_LICENSE.txt). O derivado tools/character/ual.glb já inclui a seleção de Unreal-Godot/UAL1_Standard.glb sem root motion. Para regenerar esse insumo opcionalmente, usar Python com NumPy e executar `python tools/character/prepare_ual.py UAL1_Standard.glb tools/character/ual.glb`. Nenhum arquivo Synty foi versionado.

| Jogo | Origem entre os 43 clipes |
|---|---|
| Idle, Idle_Attacking | Idle_Loop, Sword_Idle |
| Walk, Run | Walk_Loop, Sprint_Loop |
| Attack, Attack2 | Sword_Attack em dois ritmos dentro da janela de 650 ms |
| RecieveHit, RecieveHit_Attacking | Hit_Chest, Hit_Head |
| PickUp, Roll, Death | PickUp_Table, Roll, Death01 |

A conversão compensa a altura da pelve quadro a quadro e entre chaves. Só altera a animação visual. Mantém as fases aéreas. O import local do GLB gerado usa 60 Hz e desativa a redução de chaves deste modelo. Sem essa configuração, a importação a 30 Hz deixou os pés até 28 mm abaixo do plano nos ataques.

Teste no Godot 4.7.2 com `godot --headless --path client -s character_contact.gd -- --cs01`. Reconstrução da posição de 996 vértices inferiores com os pesos, matrizes de repouso e poses do Skeleton3D a 120 amostras/s nos 11 clipes. Mínimos em piso plano de +2 mm em repouso e +1,5 mm em caminhada, corrida e ataques. Rolamento chegou a −0,054 mm. Antes, no Blender, Idle atingia −40 mm e Walk −136 mm. A pluma pode atravessar o piso em Death e Roll, pois a correção não usa a ponta flexível como suporte. Validar terreno inclinado, transições, coleta e ferramentas em sessão real. Attack2 compartilha o movimento do primeiro golpe. O pacote não traz ações específicas de mineração e corte de madeira.

## Como validar

1. Usar uma cópia separada da branch. Usar Blender e Godot 4.7.2. O atalho procura instalações versionadas do Blender e tools/godot/godot.exe. Aceita BLENDER_EXE e GODOT_EXE.
2. Mesmo que já exista um GLB do piloto anterior, reconverter uma vez. Arrastar o .unitypackage original sobre validar_cs01.bat na raiz. Na próxima vez basta abrir o BAT. Espaço troca o clipe, setas giram, P salva PNG em user://. A janela de estúdio repete as ações para revisão.
3. Fechar o estúdio e escolher S para o jogo com o servidor de desenvolvimento e Go 1.24+. Usar conta de teste. CW_CS01 vale só para os processos filhos desse atalho. O seletor e os jogadores locais e remotos que usam AvatarVisual mostram a mesma aparência. Evitar salvar edições de aparência durante esse teste, pois os campos antigos continuam ativos.
4. Conferir F5, câmera traseira, subida, pontes, corrida e parada. Revisar mãos durante coleta e ataques, esconder itens após ação e observar morte, retorno e assento no barco. Comparar duas instâncias na arena e reconectar. Reabrir normalmente sem a variável para voltar ao padrão.

Comandos individuais a partir da raiz, substituindo o caminho do pacote

```sh
blender -b -t 4 --python-exit-code 1 -P tools/character/build.py -- /path/to/original.unitypackage
godot --headless --path client --import
godot --headless --path client -s character_smoke.gd
godot --headless --path client -s character_smoke.gd -- --cs01 --expect-pilot
godot --path client --rendering-method gl_compatibility -s character_studio.gd -- --cs01
```

## Evidência de teste

Godot 4.7.2 headless. CS01 PASS com piloto, padrão e opção ligada após retirar o GLB deixando o cache. O estúdio percorreu onze ações sem janela. A rotina de teste usa o Player real com mundo mínimo, sem processamento de física, e RemoteAvatar com eventos sintéticos.

- 11 clipes iniciados e avançados até 45% da duração. Idle, Idle_Attacking, Walk, Run, Roll, Attack, Attack2, RecieveHit, RecieveHit_Attacking, Death e PickUp. Grafia original preservada.
- Cápsula 1,70 m × raio 0,32 m, encaixe criado, alternância de espadas, machado, picareta e coleta manual verificados. Sem aferição de dano ou contato visual.
- Remoto interpolou posição e executou Run, Attack, RecieveHit, Death e Idle. Servidor e protocolo intactos. Sem duas sessões reais. O comando go deste ambiente não fornece a ferramenta Go de compilação e rejeitou go test. BAT, GPU, FPS e integração de rede seguem pendentes.

## Roadmap proposto

| Etapa | Entrega e condição de aceite |
|---|---|
| CS01 | Aprovada em 12/12/2026. Animações UAL, proporções, contato dos pés e abertura do estúdio. Uso opcional |
| CS02 | [Implementada e aguardando validação](CS02.md). Empunhadura, coleta, transições, comparação dos golpes, F5 e barco |
| CS03 | Reduzir para até 6 mil triângulos no nível próximo, criar LODs e compartilhar malha e atlas. Comparar original e piloto com 1, 10, 25 e 50 avatares no i7-4770 sem GPU dedicada, perfis Leve e Normal, Compatibility e ANGLE. Medir p95 de frame, RAM e chamadas no mesmo trajeto antes de liberar |
| CS04 | Catalogar por IDs estáveis e combinações válidas. Testar dois rostos, dez cabelos, onze narizes, sobrancelhas, orelhas e barba. Resolver cabelo sob elmo e costuras. Aplicar morphs somente onde compatíveis e consolidar fora do loop de quadro |
| CS05 | Adaptar character_screen.gd e character_hall.gd para prévia giratória, paletas, desfazer e cancelar. Mapear body, outfit, face, skin, hair e hair_color atuais. Não prometer as seis roupas medievais e oito rostos do GDD com este pacote |
| CS06 | Versionar Appearance no serviço Go, validar combinações em validAppearance e UpdateAppearance, migrar sem perder slots antigos. Replicar apenas IDs e cores validados. Testar rejeição, persistência e retorno ao visual anterior |
| CS07 | Testar clientes mistos, reconexão, arena, morte e barco. Cache limitado por combinação, descarte por distância e substituto para ID desconhecido. Confirmar que equipamento nunca troca o traje |
| CS08 | Conferir licença e empacotamento, repetir regressão e medições, colher aprovação explícita antes de promover. Manter reversão por opção e clientes antigos até homologação |

A customização é viável por catálogo. O primeiro corte pode mapear as opções existentes sem mudar o protocolo. Variantes adicionais precisam de IDs novos e validação do servidor. Nem todo rosto tem todas as deformações. A conversão atual precisa preservar ou aplicar esses dados antes de consolidar as malhas.

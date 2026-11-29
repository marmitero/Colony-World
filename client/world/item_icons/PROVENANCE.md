# P0.9 — Ícones
Atlas PNG 640×384, 15 células 128×128 na ordem de client/world/items.json; Blender 4.3.2 e composição Pillow. Quaternius CC0, arquivos de origem e evidência em assets/source/quaternius; fontes preservadas.
- Picareta, machado, poção: derivados homologados P00 (Q12/Q03 conforme manifesto P00).
- Espadas: Q22 Sword.fbx, derivados madeira P0.8 e ferro P0.9, mesmo pivô de empunhadura.
- Q03: Armor_Leather, Armor_Metal, Potion4_Filled (lodo), Pouch (representação provisória de couro bruto), Gold_Ingots (derivado de cor cera), Bone, Crystal2 (essência), Crystal4 (resina).
- Q14: Steak (carne), Jar_Large (mel).
Tintas dos recursos ajustadas para iconografia; modelos fonte intactos, sem novos packs proprietários. Ícones não são novos meshes no mundo. Script tools/p09/render_icons.py e assemble_icons.py permitem reprodução.

Atlas SHA256 0e142aacb2644927e8d39e845da8ba563c63223c890c0c51b990aedafd1eb4ad

Iron sword GLB SHA256 c0bc5f80015eec99dd3dde63a90762a3396c694b925ea93e301f8c7f3b6e418f

## P0.10
Atlas ampliado para 640×512, 19 células, uma vazia. Quatro novas artes renderizadas dos modelos de coleta. Ver gather_assets/PROVENANCE.md. SHA256 atual fb941c3d5533f001ddcf47e7deb8b5598ea2ad8eec6dee5705264f17bec62d9b

## P0.11
Atlas ampliado para 640×768 (28 itens). Nove novos ícones a partir dos GLBs homologados e derivados; asa, carapaça, núcleo e sucata usam representações provisórias de morcego, caranguejo, pedra e ferro. SHA256 892020a9a33db18e8b317c422ef10dbfcf2647e8434474cb049917148347fd4e

## P1.1
Duas células antes vazias (índices 28–29) passam a representar água limpa e frasco vazio. Proxies de iconografia derivados por gradação de cor da célula de poção T1 original homologada; mesma forma, alpha e iluminação. Sem novo pacote externo e sem alterar as 28 células anteriores. Art final específica de recipiente e água pode ser refinada em P1.
SHA256 atlas P1.1: ee1a2cb391a04908da9bc65bb963b0cc90436523cb2b35fbbb44223aaf4e3194

## P1.2
Atlas expandido de 640×768 para 640×896, 34 células ocupadas. As primeiras 30 células são byte-idênticas no RGBA. Quatro novos renders Blender 4.3.2: prancha original modelada com bordas chanfradas e veios; carvão derivado do boulder Q11 com material carvão; lingotes de cobre e ferro derivados de Q03 Gold_Ingots.fbx com cores de cobre/ferro e material fosco. Originais imutáveis, nenhuma arte proprietária de terceiros. scripts tools/p1_2/render_icons.py e assemble_icons.py.
SHA256 atlas P1.2: 46394f8812c2d8dbf5d58976872d5c66ab74e8129154ebed4591f67e9e7b05e9

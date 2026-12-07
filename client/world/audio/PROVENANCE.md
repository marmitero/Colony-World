# P0.14 — Áudio de mundo

Fontes já adquiridas do OpenGameArt, CC0 conforme SOURCE.md e manifesto. M02 Town Theme RPG (cynicmusic), M04 The Field Of Dreams (pauliuw), M06 Cave Theme (haeldb); transcodificação para Ogg Vorbis 44.1kHz, qualidade 2, sem mudanças de composição. S02 80 CC0 RPG SFX (rubberduck), membros extraídos sem alteração. Ambiência florestal reaproveita M03; nenhum asset de jogos proprietários.

| Runtime | Fonte | SHA-256 |
|---|---|---|
| bravamar.ogg | M02 original.mp3 | a43530a247b1a45d1448fa8f57defa3d78ae34e8059361bc0e209d7bdbb477f9 |
| bosque.ogg | M04 original.mp3 | 5ef547b51044ffcbe133c07e3b7ae2ef2128c86f0cc56f19ae2b547b9491c977 |
| ferrugem.ogg | M06 original.ogg | 34d071fe6b826d089033aeff323a4790f8557eea8347391c73c1ae2677617f90 |
| swing.ogg | S02 blade_01.ogg | caf7a7cb9b25cda4bd487c1d12d18b74a34bb18c816fd67277cf3c8d7ef32a3a |
| cut.ogg | S02 blade_02.ogg | c770afec8f62f14d3d082d5437c5cec28e2751d393df645ddd938eabc2588abd |
| hit.ogg | S02 creature_hurt_01.ogg | 9948f9ce067e1aae7bd780e974d51ceae03f2611a52afffb0e092ba47e9dc8e1 |
| defeat.ogg | S02 creature_die_01.ogg | b34a816a401c5d80c77a61dabbedef7d1918a01320bbb67286c70f22db4acd43 |
| loot.ogg | S02 item_coins_01.ogg | 4e701b281a4f88768beccbe87af4574d13ac5a4bc5cab6c522f0e79823d6e428 |
| heal.ogg | S02 spell_01.ogg | 09821a53c418c5eeeac4fa25bada9d245e822fed302eeeae9ae4151522a45ae5 |
| wood.ogg | S02 wood_02.ogg | e64b95a1ec7675f28f8837ee4e4e81aa8e5b28e272159a0b3ed124fed037fc4f |
| stone.ogg | S02 stones_01.ogg | d11ce95031c2c36ae2a00979620fa95a7a3f5c6d6f2ac86962ed292aa556be8d |
| herb.ogg | S02 item_misc_02.ogg | d6061d8cb295d2d01d9519c09f96e3e31898f2f919a9ab564c30694dfc10a98e |
| level.ogg | S02 item_gem_02.ogg | a5f4b0b3ae0e272765619289ef6709513e0dfa0785d7559e8a223176a8bcf181 |

Pipeline: tools/p14/import_audio.py; transcodificação pode produzir diferenças binárias em OGG conforme versão do FFmpeg. Hashes acima correspondem aos arquivos efetivamente publicados.

## E05 — Mar e ondas

As três faixas são sínteses originais em Ogg Vorbis mono a 22.050 Hz, criadas para Colony World. O gerador `tools/p1/bake_surf_audio.py` usa ruído filtrado, envelopes e uma semente fixa.

| Arquivo | Uso | SHA-256 |
|---|---|---|
| sea_wash.ogg | Ambiência contínua de litoral e alto-mar | `5d38925ef5d2daab20661878998575d02605b27bc9fbdb90c520b0abda1de9a7` |
| wave_beach.ogg | Onda desmanchando na areia | `a2d0a2e1cbb4c466da4dc749726ee791def2f338fc0354a18ba98ab94c440cef` |
| wave_rock.ogg | Onda batendo em rocha ou estaca | `9c2b2926e53a507eade6dbf0a8758ec4ffbe1d4455e3061d3ba7b15b4d6e33e3` |

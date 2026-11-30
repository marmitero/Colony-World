# P1.7.3 — RPG User Interface (auditoria)

Origem: [OpenGameArt](https://opengameart.org/content/rpg-user-interface), KodiakGraphics, CC0. [ZIP original](https://opengameart.org/sites/default/files/free_mmorpg_gaming_hud_by_kodiakgraphics_dc4jfqk_0.zip).

PSD 1200 × 1700, 960 registros de camadas além da prévia composta; 53,324,826 bytes. SHA-256: `ccd95e4d6a2390b5a62764bace28f8153cb0583b21f163189459dc392587a4db`. O ZIP contém PSD e Read Me com referência à fonte Alegreya (não incluída no pacote); a fonte do jogo foi preservada para manter legibilidade e layout.

## Famílias de recursos e aplicação

| Família | Aplicação |
|---|---|
| Moldura dourada e painel escuro | Menus, HUD, janelas, inventário e NPCs |
| Botões azul/vermelho/roxo | Ações, primárias e abas; estados normal, hover e pressionado |
| Campos e slots | Autenticação, formulários e bolsa |
| Barras preenchidas e vazias | HP, XP, ações, controles deslizantes |
| Cursor e marcadores | Cursor e ícones adequados às mecânicas existentes |
| Pergaminho, ícone de habilidade, variantes | Galeria de recursos, não representam mecânicas inexistentes |
| Mini-mapas, retratos, textos, exemplos | Não importados como controles: exemplos com jogador fictício, mapa e textos incorporados |

Extração: recortes da composição final preservando aparência e efeitos de pintura, remoção dos textos demonstrativos com amostra limpa, cursor extraído de camada 845, normalização de bordas em nove fatias e novos estados de botões derivados por brilho. PNGs RGBA separados em client/ui/rpg_ui. O PSD original permanece disponível na fonte oficial. As camadas históricas do Moderna foram removidas do cliente, e a documentação anterior preservada apenas como histórico.

## Inventário de arquivos de runtime

| Arquivo | Dimensões |
|---|---|
| action_bar.png | 96 × 96 |
| bar_frame.png | 213 × 19 |
| button.png | 121 × 31 |
| button_hover.png | 121 × 31 |
| button_pressed.png | 121 × 31 |
| check_off.png | 17 × 18 |
| check_on.png | 17 × 18 |
| check_on_alt.png | 17 × 18 |
| coin_gold.png | 11 × 14 |
| cursor.png | 18 × 25 |
| disabled.png | 121 × 31 |
| gold.png | 205 × 13 |
| green.png | 205 × 15 |
| header.png | 107 × 27 |
| hp.png | 144 × 14 |
| icon_build.png | 16 × 27 |
| icon_craft.png | 22 × 28 |
| icon_house.png | 25 × 28 |
| icon_settings.png | 21 × 28 |
| input.png | 249 × 31 |
| mana.png | 205 × 14 |
| panel.png | 96 × 96 |
| paper.png | 140 × 80 |
| primary.png | 128 × 36 |
| primary_hover.png | 128 × 36 |
| primary_pressed.png | 128 × 36 |
| scroll_down.png | 30 × 30 |
| scroll_thumb.png | 18 × 34 |
| scroll_track.png | 21 × 60 |
| scroll_up.png | 30 × 30 |
| skill_sample.png | 39 × 39 |
| slot.png | 39 × 39 |
| tab.png | 107 × 27 |
| tab_hover.png | 107 × 27 |
| tab_pressed.png | 107 × 27 |
| xp.png | 205 × 5 |
| xp_track.png | 227 × 11 |

## Inventário integral das camadas originais

A lista registra cada elemento de edição; camadas de efeito, máscaras, textos de demonstração e duplicatas não são recursos independentes de gameplay.

```text
0 1200x1700 +0 +0 
1 1200x2000 +0 +0 BG
2 191x191 +450 +94 1px black border
3 191x191 +450 +94 ornament frame 1 copy
4 225x227 +429 +80 color
5 235x247 +427 +67 shine
6 211x210 +436 +88 OL Shadow
7 201x206 +445 +85 OL Shadow
8 199x214 +444 +83 Shadow
9 217x214 +437 +79 Shadow
10 224x228 +432 +79 multiplay
11 220x228 +433 +77 color
12 224x245 +427 +77 cd
13 271x257 +403 +59 star
14 151x110 +562 +140 CD
15 151x110 +469 +227 CD
16 151x110 +393 +145 CD
17 151x110 +480 +57 CD
18 179x186 +454 +104 SESWNENW
19 168x175 +454 +112 OL SHADOW
20 271x287 +409 +60 black
21 244x238 +428 +81 scratches
22 220x221 +438 +87 CD scratches
23 302x307 +394 +52 Light
24 196x199 +448 +89 dark
25 312x315 +404 +63 Soft Light
26 200x195 +447 +91 Shine
27 251x263 +424 +60 Scratches
28 186x186 +453 +97 border
29 184x184 +454 +98 border
30 54x57 +582 +202 frame
31 77x84 +586 +197 Layer 7
32 60x71 +583 +193 texture
33 43x50 +594 +211 texture
34 59x61 +574 +195 texture
35 50x52 +584 +205 border dark
36 48x50 +585 +206 border light
37 28x27 +605 +239 outer
38 24x24 +607 +241 gradient
39 163x182 +519 +190 adjustments
40 138x140 +540 +173 dark
41 24x24 +607 +241 Inner
42 111x111 +570 +211 silverish
43 130x78 +542 +205 texturing
44 20x20 +609 +243 Innershadow
45 10x2 +615 +252 -
46 39x38 +591 +229 shine
47 28x27 +619 +216 outer copy
48 24x24 +621 +218 gradient copy
49 163x182 +533 +167 adjustments copy
50 138x140 +554 +150 dark copy
51 24x24 +621 +218 Inner copy
52 111x111 +584 +188 silverish copy
53 130x78 +556 +182 texturing copy
54 20x20 +623 +220 Innershadow copy
55 13x10 +627 +225 +
56 39x38 +605 +206 shine copy
57 26x31 +532 +87 N
58 9x8 +541 +96 N
59 19x17 +537 +271 S
60 17x19 +448 +180 W
61 17x19 +627 +181 �
62 173x173 +459 +103 outer compass
63 347x319 +349 +7 gradient
64 427x355 +301 +23 adjustment
65 218x198 +445 +93 color
66 170x170 +461 +105 sh
67 767x597 +301 +16 scratches
68 239x206 +428 +85 border
69 245x196 +434 +103 SL
70 157x157 +467 +111 Dodge Border
71 157x157 +467 +111 Color Border
72 157x157 +467 +111 border enchance
73 159x159 +466 +110 border enchance copy
74 617x414 +301 +16 color
75 312x243 +406 +69 CD
76 543x314 +359 +43 lighter
77 165x169 +463 +105 ETCHINGS
78 159x159 +466 +110 ring
79 158x158 +466 +110 inner compass
80 155x155 +469 +112 map
81 218x217 +385 +31 shine
82 155x155 +468 +112 InnderShadow
83 185x185 +708 +95 Frame
84 267x268 +664 +52 texture
85 217x221 +699 +76 texture
86 307x302 +650 +58 texture copy
87 307x302 +650 +58 texture copy 2
88 228x234 +684 +71 black
89 303x277 +644 +50 black
90 282x277 +662 +59 shine?
91 170x170 +715 +103 outer compass
92 1014x498 +268 +12 scratches lighter
93 53x56 +835 +207 zoom frame
94 47x52 +838 +209 effects
95 45x50 +838 +210 border
96 45x50 +839 +210 border black
97 88x84 +825 +194 Overlay
98 93x78 +826 +198 Overlay
99 97x79 +821 +198 Scratches
100 96x128 +822 +201 shine
101 15x19 +883 +178 E
102 15x21 +879 +177 E
103 15x19 +702 +178 W
104 14x21 +706 +177 W
105 18x15 +791 +90 N
106 21x15 +789 +93 N
107 18x15 +791 +271 S
108 21x15 +789 +267 S
109 18x18 +733 +236 SW
110 18x18 +848 +120 NE
111 18x18 +734 +121 NW
112 28x27 +854 +241 outer
113 24x24 +856 +243 gradient
114 163x182 +768 +192 adjustments
115 138x140 +789 +175 dark
116 24x24 +856 +243 Inner
117 111x111 +819 +213 silverish
118 130x78 +791 +207 texturing
119 20x20 +858 +245 Innershadow
120 10x2 +864 +254 -
121 39x38 +840 +231 shine
122 28x27 +869 +222 outer copy
123 24x24 +871 +224 gradient copy
124 163x182 +783 +173 adjustments copy
125 138x140 +804 +156 dark copy
126 24x24 +871 +224 Inner copy
127 111x111 +834 +194 silverish copy
128 130x78 +806 +188 texturing copy
129 20x20 +873 +226 Innershadow copy
130 13x10 +877 +231 +
131 39x38 +855 +212 shine copy
132 173x173 +713 +101 outer compass
133 347x319 +603 +5 gradient
134 427x355 +555 +21 adjustment
135 218x198 +699 +91 color
136 170x170 +715 +103 sh
137 767x597 +555 +14 scratches
138 239x206 +682 +83 border
139 245x196 +688 +101 SL
140 157x157 +721 +109 Dodge Border
141 157x157 +721 +109 Color Border
142 157x157 +721 +109 border enchance
143 159x159 +720 +108 border enchance copy
144 617x414 +555 +14 color
145 312x243 +660 +67 CD
146 543x314 +613 +41 lighter
147 165x169 +717 +103 ETCHINGS
148 159x159 +720 +108 ring
149 158x158 +720 +108 inner compass
150 155x155 +723 +110 map
151 218x217 +639 +29 shine
152 155x155 +722 +110 InnderShadow
153 173x173 +941 +101 1px outer border
154 175x175 +940 +100 frame
155 217x221 +928 +77 texture
156 307x302 +879 +59 texture
157 307x302 +879 +59 texture
158 251x282 +866 +59 black
159 828x524 +488 +12 black
160 224x242 +909 +67 scratches
161 722x475 +528 +12 lightscratches
162 191x191 +932 +92 frame
163 217x221 +928 +77 texture
164 307x302 +879 +59 texture copy
165 307x302 +879 +59 texture copy 2
166 251x282 +866 +59 black
167 828x524 +488 +12 black
168 224x242 +909 +67 scratches
169 350x352 +856 +12 shine
170 319x332 +871 +19 CD
171 20x15 +1018 +261 S
172 15x21 +1101 +176 E
173 15x21 +940 +177 W
174 20x16 +1018 +100 N
175 30x30 +963 +222 SW
176 30x30 +1064 +224 SE
177 30x30 +963 +123 NW
178 30x30 +1063 +122 NE
179 28x27 +1094 +222 outer
180 24x24 +1096 +224 gradient
181 163x182 +1008 +173 adjustments
182 138x140 +1029 +156 dark
183 24x24 +1096 +224 Inner
184 111x111 +1059 +194 silverish
185 130x78 +1031 +188 texturing
186 20x20 +1098 +226 Innershadow
187 10x2 +1104 +235 -
188 39x38 +1080 +212 shine
189 28x27 +1104 +200 outer copy
190 24x24 +1106 +202 gradient copy
191 163x182 +1018 +151 adjustments copy
192 138x140 +1039 +134 dark copy
193 24x24 +1106 +202 Inner copy
194 111x111 +1069 +172 silverish copy
195 130x78 +1041 +166 texturing copy
196 20x20 +1108 +204 Innershadow copy
197 13x10 +1112 +209 +
198 39x38 +1090 +190 shine copy
199 162x162 +947 +107 outer compass
200 160x160 +949 +108 gradient
201 160x160 +948 +108 adjustment
202 160x160 +948 +108 color
203 160x160 +948 +108 sh
204 138x160 +970 +108 scratches
205 160x160 +948 +108 SL
206 155x155 +950 +110 Dodge Border
207 155x155 +950 +110 Color Border
208 155x155 +950 +110 border enchance
209 157x157 +949 +109 border enchanc�
210 97x154 +948 +111 color
211 160x160 +948 +108 CD
212 105x156 +948 +110 lighter
213 160x160 +948 +108 ETCHINGS
214 157x157 +949 +109 ring
215 151x151 +952 +112 inner compass
216 149x149 +954 +113 map
217 130x130 +953 +113 shine
218 149x149 +953 +113 InnderShadow
219 66x64 +57 +292 outer ring
220 77x77 +52 +284 mid ring 1
221 534x582 -398 +266 black
222 559x525 -431 -29 shine
223 71x71 +55 +287 mid ring 2
224 69x69 +56 +288 inner ring
225 85x85 +48 +280 IMAGE
226 67x67 +57 +289 inner shadow
227 40x43 +57 +289 shine
228 30x17 +76 +344 level
229 11x8 +85 +349 70
230 213x9 +132 +340 frame
231 209x5 +134 +342 xp
232 162x5 +134 +342 xp
233 215x19 +131 +320 frame
234 209x14 +134 +323 focus
235 209x14 +134 +323 focus
236 215x19 +131 +320 frame
237 209x14 +134 +323 empty
238 209x14 +134 +323 empty
239 215x19 +131 +320 frame
240 209x14 +134 +323 energy
241 209x14 +134 +323 energy
242 215x19 +131 +320 frame
243 209x14 +134 +323 rage
244 209x14 +134 +323 rage
245 215x19 +131 +300 frame
246 209x14 +134 +303 hp
247 209x14 +134 +303 hp
248 77x77 +52 +187 outer ring
249 733x707 +36 -33 black
250 93x100 +36 +174 shine
251 71x71 +55 +190 mid ring
252 69x69 +56 +191 inner ring
253 85x85 +48 +183 IMAGE
254 67x67 +57 +192 inner shadow
255 40x43 +57 +192 shine
256 30x17 +76 +247 level
257 11x8 +85 +252 70
258 213x9 +132 +243 frame
259 209x5 +134 +245 xp
260 162x5 +134 +245 xp
261 215x19 +131 +223 frame
262 209x14 +134 +226 focus
263 209x14 +134 +226 focus
264 215x19 +131 +223 frame
265 209x14 +134 +226 empty
266 209x14 +134 +226 empty
267 215x19 +131 +223 frame
268 209x14 +134 +226 energy
269 209x14 +134 +226 energy
270 215x19 +131 +223 frame
271 209x14 +134 +226 rage
272 209x14 +134 +226 rage
273 215x19 +131 +203 frame
274 209x14 +134 +206 hp
275 209x14 +134 +206 hp
276 77x77 +52 +94 outer ring
277 728x885 +41 -227 black
278 89x101 +41 +80 shine
279 103x103 +41 +80 scratches
280 71x71 +55 +97 mid ring
281 69x69 +56 +98 inner ring
282 85x85 +48 +90 IMAGE
283 67x67 +57 +99 inner shadow
284 40x43 +57 +99 shine
285 30x17 +76 +154 level
286 11x8 +85 +159 70
287 213x9 +132 +150 frame
288 209x5 +134 +152 xp
289 162x5 +134 +152 xp
290 215x19 +131 +130 frame
291 209x14 +134 +133 focus
292 209x14 +134 +133 focus
293 215x19 +131 +130 frame
294 209x14 +134 +133 empty
295 209x14 +134 +133 empty
296 215x19 +131 +130 frame
297 209x14 +134 +133 energy
298 209x14 +134 +133 energy
299 215x19 +131 +130 frame
300 209x14 +134 +133 rage
301 209x14 +134 +133 rage
302 215x19 +131 +130 frame
303 146x14 +134 +133 rage
304 146x14 +134 +133 rage
305 215x19 +131 +110 frame
306 209x14 +134 +113 hp
307 209x14 +134 +113 hp
308 24x24 +195 +385 frame part
309 24x24 +195 +394 frame part
310 24x24 +339 +389 frame part 
311 24x24 +53 +390 frame part
312 28x33 +125 +383 crescent frame
313 28x32 +125 +387 crescent frame
314 28x33 +259 +383 crescent frame
315 28x32 +259 +387 crescent frame
316 288x28 +63 +387 frame
317 283x24 +66 +389 empty
318 283x24 +66 +389 empty
319 283x24 +66 +389 FAILED
320 283x24 +66 +389 FAILED
321 61x9 +177 +397 Failed
322 283x24 +66 +389 Completed
323 283x24 +66 +389 Completed
324 79x12 +168 +397 Complete
325 283x24 +66 +389 100%
326 283x24 +66 +389 100%
327 42x12 +186 +397 Casting
328 203x24 +66 +389 casting purple
329 203x24 +66 +389 casting purple
330 203x24 +66 +389 casting cyanish
331 203x24 +66 +389 casting cyanish
332 203x24 +66 +389 casting blueish
333 203x24 +66 +389 casting blueish
334 42x12 +186 +397 Casting
335 17x34 +345 +384 Outer Frame
336 17x34 +54 +384 Outer Frame
337 469x120 +663 +301 Non Important Frame
338 71x12 +687 +310 Map Markers
339 12x12 +696 +343 Quests Complete
340 12x12 +681 +343 Quests
341 12x12 +711 +343 Quests Area Marker
342 15x15 +775 +342 Enemy Players
343 12x12 +776 +343 Enemy Players
344 15x15 +757 +342 Friendly Players
345 12x12 +758 +343 Friendly Players
346 15x15 +737 +342 Neutral Players
347 12x12 +738 +343 Neutral Players
348 6x6 +826 +349 waypoint
349 6x6 +836 +349 waypoint 
350 6x6 +846 +349 waypoint 
351 6x6 +856 +349 waypoint 
352 6x6 +866 +349 waypoint 
353 6x6 +876 +349 waypoint 
354 12x14 +884 +345 Arrow
355 9x12 +890 +346 Arrow
356 11x14 +812 +345 Arrow
357 10x12 +808 +346 Arrow
358 14x23 +915 +336 Flag
359 14x23 +935 +336 Flag
360 14x23 +954 +336 Flag
361 14x23 +974 +336 Flag
362 14x23 +993 +336 Flag
363 15x24 +682 +375 Tower
364 28x27 +705 +375 Stronghold
365 10x14 +740 +385 Town
366 16x21 +745 +378 Town
367 18x11 +824 +387 Blacksmith
368 16x7 +821 +379 Blacksmith
369 6x8 +831 +380 Blacksmith
370 18x19 +848 +379 Battleground
371 17x19 +846 +379 Battleground
372 9x12 +870 +385 Alchemist
373 11x16 +876 +381 Alchemist
374 11x9 +901 +387 Auction House
375 11x9 +901 +386 Auction House
376 11x9 +893 +387 Auction House
377 11x9 +893 +386 Auction House
378 13x10 +896 +383 Auction House
379 13x11 +896 +381 Auction House
380 22x22 +916 +378 Inn
381 10x5 +950 +384 Store
382 11x11 +949 +384 Store
383 7x6 +946 +381 Store
384 11x12 +944 +385 Store
385 6x4 +949 +384 Store
386 18x16 +963 +380 Shape 1
387 5x8 +969 +386 $
388 16x16 +986 +381 Prospector
389 16x16 +990 +381 Prospector
390 14x14 +1015 +383 Jaweler
391 13x14 +1010 +381 Jaweler
392 22x16 +1033 +382 Tailor
393 6x9 +1035 +378 Tailor
394 11x16 +1037 +378 Tailor
395 19x12 +1059 +385 Leatherworker
396 15x21 +1067 +379 Leatherworker
397 12x12 +1027 +341 Herbs
398 11x12 +1047 +341 Ore
399 9x10 +1066 +343 Wood
400 5x5 +1066 +348 Wood
401 10x9 +1068 +344 Wood
402 5x5 +1068 +348 Wood
403 9x9 +1071 +344 Wood
404 4x5 +1071 +348 Wood
405 9x10 +1068 +341 Wood
406 5x5 +1068 +346 Wood
407 9x10 +1070 +341 Wood
408 5x5 +1070 +346 Wood
409 9x9 +1069 +340 Wood
410 4x5 +1069 +344 Wood
411 12x12 +1086 +341 Leather or Orther Temperal Material
412 7x7 +1088 +343 Leather or Orther Temperal Material
413 13x12 +775 +381 You
414 12x12 +776 +387 You
415 10x9 +777 +388 You
416 185x50 +52 +459 BehindFrame
417 192x163 +46 +455 darker
418 42x65 +50 +445 LD Add
419 99x82 +17 +437 CD
420 185x50 +406 +459 BehindFrame
421 192x163 +405 +455 darker
422 42x65 +551 +445 LD Add
423 99x82 +527 +437 CD
424 523x46 +60 +462 Frame
425 45x44 +62 +463 1
426 39x38 +65 +466 1
427 36x36 +67 +467 Your Ability Icon Here
428 4x6 +94 +470 1
429 45x44 +105 +463 2
430 39x38 +108 +466 2
431 6x7 +136 +470 2
432 45x44 +148 +463 3
433 39x38 +151 +466 3
434 6x8 +180 +470 3
435 45x44 +191 +463 4
436 39x38 +194 +466 4
437 6x8 +223 +470 4
438 45x44 +234 +463 5
439 39x38 +237 +466 5
440 6x9 +265 +470 5
441 45x44 +277 +463 6
442 39x38 +280 +466 6
443 6x7 +308 +471 6
444 45x44 +320 +463 7
445 39x38 +323 +466 7
446 6x8 +352 +470 7
447 45x44 +363 +463 8
448 39x38 +366 +466 8
449 5x7 +395 +470 8
450 45x44 +406 +463 9
451 39x38 +409 +466 9
452 6x8 +438 +470 9
453 45x44 +449 +463 0
454 39x38 +452 +466 0
455 6x6 +480 +470 0
456 45x44 +492 +463 -
457 39x38 +495 +466 -
458 4x2 +525 +471 -
459 45x44 +535 +463 =
460 39x38 +538 +466 =
461 6x3 +567 +470 =
462 9x12 +145 +498 Pinned 
463 9x12 +188 +498 Pinned
464 9x12 +231 +498 Pinned 
465 9x12 +274 +498 Pinned 
466 9x12 +317 +498 Pinned 
467 9x12 +360 +498 Pinned 
468 9x12 +403 +498 Pinned
469 9x12 +446 +498 Pinned
470 9x12 +489 +498 Pinned
471 9x12 +532 +498 Pinned
472 9x12 +102 +498 Pinned
473 55x50 +588 +459 BehindFrame copy 2
474 192x163 +582 +455 darker copy
475 42x65 +586 +445 LD Add copy
476 99x82 +553 +437 CD copy
477 54x50 +836 +459 Frame
478 192x163 +704 +455 darker 
479 42x65 +850 +445 LD Add 
480 99x82 +826 +437 CD 
481 286x46 +596 +462 Frame
482 33x45 +599 +462 Slots
483 29x41 +601 +464 Use this as mask
484 33x45 +630 +462 Slots
485 29x41 +632 +464 Use this as mask
486 33x45 +661 +462 Slots
487 29x41 +663 +464 Use this as mask 
488 33x45 +692 +462 Slots
489 29x41 +694 +464 Use this as mask  copy
490 33x45 +723 +462 Slots
491 29x41 +725 +464 Use this as mask  copy 2
492 33x45 +754 +462 Slots
493 29x41 +756 +464 Use this as mask  copy 3
494 33x45 +785 +462 Slots
495 29x41 +787 +464 Use this as mask  copy 4
496 33x45 +816 +462 Slots
497 29x41 +818 +464 Use this as mask  copy 5
498 33x45 +847 +462 Slots
499 29x41 +849 +464 Use this as mask  copy 6
500 40x50 +881 +459 Frame
501 192x163 +878 +455 darker 
502 42x65 +874 +445 LD Add 
503 99x82 +841 +437 CD
504 192x163 +879 +455 darker
505 54x50 +1081 +459 Frame
506 192x163 +949 +455 darker 
507 42x65 +1095 +445 LD Add 
508 99x82 +1071 +437 CD 
509 235x46 +892 +462 Frame
510 45x42 +1077 +464 Bags
511 41x40 +1079 +465 Use this as mask
512 45x42 +1032 +464 Bags
513 41x40 +1034 +465 Use this as mask copy
514 45x42 +987 +464 Bags
515 41x40 +989 +465 Use this as mask copy 2
516 45x42 +942 +464 Bags
517 41x40 +944 +465 Use this as mask copy 3
518 45x42 +897 +464 Bags
519 41x40 +899 +465 Use this as mask copy 4
520 1080x14 +54 +445 frame
521 1080x10 +54 +447 xpbar empty
522 1080x10 +54 +447 xpbar empty
523 622x10 +54 +447 xpbar filling
524 622x10 +54 +447 xpbar filling
525 10x17 +1128 +444 Outer Frame
526 10x17 +51 +444 Outer Frame
527 3x12 +107 +446 Seperation
528 3x12 +161 +446 Seperation
529 3x12 +215 +446 Seperation
530 3x12 +270 +446 Seperation
531 3x12 +323 +446 Seperation
532 3x12 +378 +446 Seperation
533 3x12 +432 +446 Seperation
534 3x12 +486 +446 Seperation
535 3x12 +540 +446 Seperation
536 3x12 +594 +446 Seperation
537 3x12 +648 +446 Seperation
538 3x12 +702 +446 Seperation
539 3x12 +756 +446 Seperation
540 3x12 +810 +446 Seperation
541 3x12 +865 +446 Seperation
542 3x12 +919 +446 Seperation
543 3x12 +973 +446 Seperation
544 3x12 +1027 +446 Seperation
545 3x12 +1081 +446 Seperation
546 279x122 +512 +535 Tooltip
547 279x122 +512 +535 Tooltip
548 232x63 +533 +576 Text
549 156x14 +533 +548 Heading
550 333x122 +802 +535 Tooltip
551 333x122 +802 +535 Tooltip
552 264x66 +861 +575 Text
553 81x12 +860 +548 Heading
554 39x38 +813 +547 1
555 36x36 +815 +548 Your Ability Icon Here
556 243x406 +56 +534 main shape
557 243x406 +56 +534 border
558 196x4 +82 +838 border 
559 16x17 +74 +853 CheckBox 
560 166x66 +99 +856 Text
561 196x4 +82 +736 border
562 16x17 +74 +751 CheckBox
563 179x66 +99 +754 Text
564 196x4 +82 +636 border
565 16x17 +74 +651 CheckBox 
566 16x16 +75 +650 Check
567 176x63 +99 +654 Text
568 16x17 +74 +551 CheckBox
569 16x16 +75 +550 Check
570 183x63 +98 +554 Text
571 90x35 +327 +700 Frame
572 506x376 +209 +599 Brush
573 43x8 +356 +720 200,000
574 8x7 +340 +722 Money
575 8x7 +340 +721 Money
576 9x7 +334 +722 Money
577 9x7 +334 +721 Money
578 10x8 +336 +719 Money
579 10x9 +336 +717 Money
580 176x179 +327 +534 Frame
581 558x535 +231 +343 Brush
582 45x44 +329 +539 1
583 39x38 +332 +542 1
584 45x44 +371 +539 2
585 39x38 +374 +542 2
586 45x44 +413 +539 3
587 39x38 +416 +542 3
588 45x44 +455 +539 4
589 39x38 +458 +542 4
590 45x44 +329 +581 5
591 39x38 +332 +584 5
592 45x44 +371 +581 6
593 39x38 +374 +584 6
594 45x44 +413 +581 7
595 39x38 +416 +584 7
596 45x44 +455 +581 8
597 39x38 +458 +584 8
598 45x44 +329 +623 9
599 39x38 +332 +626 9
600 45x44 +371 +623 10
601 39x38 +374 +626 10
602 45x44 +413 +623 11
603 39x38 +416 +626 11
604 45x44 +455 +623 12
605 39x38 +458 +626 12
606 45x44 +329 +665 13
607 39x38 +332 +668 13
608 45x44 +371 +665 14
609 39x38 +374 +668 14
610 45x44 +413 +665 15
611 39x38 +416 +668 15
612 45x44 +455 +665 16
613 39x38 +458 +668 16
614 107x29 +997 +746 Frame
615 104x28 +999 +747 Inner Frame
616 365x233 +868 +654 Brush
617 285x137 +908 +734 Brush
618 343x174 +879 +654 Brush
619 229x111 +936 +707 Brush
620 173x4 +964 +750 Brush
621 173x4 +964 +769 Brush
622 50x12 +1026 +756 Log Out
623 107x29 +997 +746 Frame
624 104x28 +999 +747 inner frame
625 365x233 +868 +654 Brush
626 285x137 +908 +734 Brush
627 343x174 +879 +654 Brush
628 229x111 +936 +707 Brush
629 173x4 +964 +750 Brush
630 173x4 +964 +769 Brush
631 237x124 +935 +703 Brush
632 97x84 +1004 +700 Brush
633 50x12 +1026 +756 Log Out
634 107x29 +883 +746 Frame
635 104x28 +885 +747 Inner Frame
636 365x233 +754 +654 Brush
637 285x137 +794 +734 Brush
638 343x174 +765 +654 Brush
639 229x111 +822 +707 Brush
640 173x4 +850 +750 Brush
641 173x4 +850 +769 Brush
642 46x13 +913 +755 Sign In
643 107x29 +883 +746 Frame
644 104x28 +885 +747 inner frame
645 365x233 +754 +654 Brush
646 285x137 +794 +734 Brush
647 343x174 +765 +654 Brush
648 229x111 +822 +707 Brush
649 173x4 +850 +750 Brush
650 173x4 +850 +769 Brush
651 237x124 +821 +703 Brush
652 97x84 +890 +700 Brush
653 46x13 +913 +755 Sign In
654 252x33 +867 +701 Frame
655 242x27 +874 +704 Frame
656 242x27 +870 +704 Frame
657 242x27 +872 +704 Password
658 252x33 +867 +663 Frame
659 242x27 +870 +666 Frame
660 242x27 +874 +666 Frame
661 242x27 +872 +666 Account
662 132x10 +894 +675 Enter Account Name
663 156x12 +894 +712 Enter Account Password
664 124x32 +538 +681 Frame
665 120x31 +540 +682 Inner Frame
666 205x103 +490 +660 Brush
667 161x106 +514 +639 Brush
668 213x121 +491 +645 Brush
669 225x129 +478 +635 Brush
670 148x110 +514 +667 Brush
671 159x106 +508 +649 Brush
672 202x84 +495 +676 Brush
673 50x13 +575 +692 Options
674 124x32 +538 +681 Frame
675 120x31 +540 +682 Inner Frame
676 205x103 +490 +660 Brush
677 161x106 +514 +639 Brush
678 213x121 +491 +645 Brush
679 225x129 +478 +635 Brush
680 148x110 +514 +667 Brush
681 159x106 +508 +649 Brush
682 202x84 +495 +676 Brush
683 504x402 +381 +510 OL
684 50x13 +575 +692 Options
685 22x15 +794 +690 BehindFrame
686 22x15 +681 +690 BehindFrame
687 124x32 +686 +681 Frame
688 120x31 +688 +682 Inner Frame
689 205x103 +638 +660 Brush
690 161x106 +662 +639 Brush
691 213x121 +639 +645 Brush
692 225x129 +626 +635 Brush
693 148x110 +662 +667 Brush
694 159x106 +656 +649 Brush
695 202x84 +643 +676 Brush
696 20x38 +685 +679 TopFrame
697 20x38 +792 +679 TopFrame
698 58x12 +719 +691 Interface
699 22x15 +794 +690 BehindFrame
700 22x15 +681 +690 BehindFrame
701 124x32 +686 +681 Frame
702 120x31 +688 +682 Inner Frame
703 205x103 +638 +660 Brush
704 161x106 +662 +639 Brush
705 213x121 +639 +645 Brush
706 225x129 +626 +635 Brush
707 148x110 +662 +667 Brush
708 159x106 +656 +649 Brush
709 202x84 +643 +676 Brush
710 504x402 +529 +510 OL
711 20x38 +685 +679 TopFrame
712 20x38 +792 +679 TopFrame
713 58x12 +719 +691 Interface
714 30x30 +539 +726 Frame
715 28x28 +540 +727 Brush
716 28x28 +540 +727 Brush
717 22x28 +540 +727 Brush
718 28x28 +540 +727 Brush
719 27x28 +541 +727 Brush
720 28x28 +540 +727 Brush
721 28x28 +540 +727 Brush
722 17x12 +545 +735 v
723 14x10 +547 +736 Brush
724 30x30 +539 +726 OL
725 30x30 +570 +726 Frame
726 28x28 +571 +727 Brush
727 28x28 +571 +727 Brush
728 22x28 +571 +727 Brush
729 28x28 +571 +727 Brush
730 27x28 +572 +727 Brush
731 28x28 +571 +727 Brush
732 28x28 +571 +727 Brush
733 17x12 +576 +735 ^
734 14x10 +578 +736 Brush
735 30x30 +570 +726 OL
736 30x30 +601 +726 Frame
737 28x28 +602 +727 Brush
738 28x28 +602 +727 Brush
739 22x28 +602 +727 Brush
740 28x28 +602 +727 Brush
741 27x28 +603 +727 Brush
742 28x28 +602 +727 Brush
743 28x28 +602 +727 Brush
744 12x17 +610 +733 <
745 10x13 +611 +735 Brush
746 30x30 +601 +726 OL
747 30x30 +632 +726 Frame
748 28x28 +633 +727 Brush
749 28x28 +633 +727 Brush
750 22x28 +633 +727 Brush
751 28x28 +633 +727 Brush
752 27x28 +634 +727 Brush
753 28x28 +633 +727 Brush
754 28x28 +633 +727 Brush
755 12x17 +641 +732 >
756 10x13 +642 +735 Brush 
757 30x30 +632 +726 OL
758 608x601 +523 +779 Cover
759 1085x904 +289 +586 Brush
760 982x951 +360 +539 Brush
761 135x643 +761 +765 Brush
762 376x638 +657 +765 Brush
763 1194x765 +197 +656 Brush
764 598x589 +529 +785 Brush
765 325x600 +525 +795 Brush
766 893x746 +300 +699 Brush
767 89x92 +529 +1284 cover ornament
768 89x92 +1039 +1284 cover ornament
769 89x91 +530 +783 cover ornament
770 89x91 +1038 +783 cover ornament
771 571x568 +543 +796 Page
772 575x572 +541 +794 Page
773 573x570 +543 +795 Page
774 573x570 +543 +795 Page
775 564x561 +548 +796 Page
776 561x558 +548 +801 Canvas
777 561x558 +548 +801 Brush
778 561x558 +548 +801 Brush
779 12x549 +823 +810 Brush
780 2x549 +828 +810 Brush
781 11x549 +823 +810 Brush copy
782 561x558 +548 +801 Brush
783 41x550 +808 +809 Brush Important
784 177x552 +742 +807 Brush
785 216x552 +709 +807 Brush
786 20x549 +819 +810 Brush
787 3x549 +827 +810 Brush
788 561x558 +548 +801 Brush
789 561x558 +548 +801 Brush
790 158x17 +570 +1031 Quest: Joseph�s Ring
791 198x17 +570 +995 Quest: The Rope of Rahab
792 179x17 +570 +959 Quest: Battle of Jericho
793 224x17 +570 +923 Quest: Joshua the son of Nun
794 234x17 +571 +887 Quest: Saul, David, Solomon...
795 39x16 +850 +1292 Shape 4 copy 2
796 39x16 +1044 +1295 Shape 4 copy 3
797 164x5 +884 +1298 Shape 5 copy
798 39x16 +568 +853 Shape 4
799 39x16 +763 +856 Shape 4 copy
800 164x6 +602 +858 Shape 5
801 7x12 +558 +1033 Selected
802 105x14 +627 +831 Accepted Quests
803 39x7 +847 +803 Can't Leave the Ribbon now
804 238x300 +569 +1014 Text
805 167x18 +598 +979 Quest: Joseph�s Ring
806 239x174 +853 +979 Text copy
807 27x12 +562 +815 Map
808 60x14 +1034 +813 Objective
809 208x143 +588 +817 Drawing of the Map copy
810 207x141 +589 +818 Drawing of the Map copy 2
811 204x137 +591 +820 Drawing of the Map
812 204x137 +591 +820 Drawing of the Map copy 3
813 13x12 +735 +904 X marks the spot
814 40x8 +659 +910 Antioch
815 5x5 +611 +833 N
816 4x5 +626 +849 E
817 8x5 +593 +849 W
818 4x6 +612 +864 S
819 24x24 +602 +840 Shape 3
820 10x9 +673 +896 Town
821 126x82 +901 +846 Ring
822 38x134 +847 +803 Ribbon
823 36x131 +848 +804 Effect
824 128x56 +805 +768 Effect
825 60x18 +836 +804 Effect
826 101x197 +786 +774 Effect
827 38x15 +936 +1331 Back
828 38x15 +936 +1331 Back HOVER
829 17x25 +563 +1327 < Hover
830 17x25 +1078 +1327 >
831 94x82 +572 +339 NonImportant Frame
832 42x8 +597 +346 Cursors
833 22x32 +625 +371 Enemy
834 13x19 +625 +372 Brush
835 13x19 +625 +372 Brush
836 13x19 +625 +372 Brush
837 17x24 +624 +371 Brush
838 26x34 +624 +372 Brush
839 22x32 +625 +371 Enemy
840 13x19 +625 +372 Brush
841 13x19 +625 +372 Brush
842 13x19 +625 +372 Brush
843 17x24 +624 +371 Brush
844 26x34 +624 +372 Brush
845 18x25 +599 +375 Normal
846 18x25 +599 +375 Normal
847 386x557 +55 +975 Frame
848 384x555 +56 +976 Brush
849 631x767 +0 +904 Brush
850 702x928 +0 +760 Brush
851 383x552 +56 +977 Middle
852 380x549 +58 +979 Brush
853 380x272 +58 +979 Brush
854 371x2 +58 +1007 Brush
855 371x2 +58 +1036 Brush
856 380x20 +58 +1037 Brush
857 380x20 +58 +988 Brush
858 380x20 +58 +1037 Brush
859 380x117 +58 +981 Brush
860 380x134 +58 +979 Brush
861 380x549 +58 +979 Brush
862 404x31 +46 +1007 vallue tab
863 371x475 +62 +1048 Root Tab
864 513x620 +3 +970 Brush
865 633x436 +0 +953 Brush
866 671x760 +0 +907 Brush
867 199x113 +22 +994 Brush
868 115x1 +64 +1049 Brush
869 163x85 +41 +993 Brush
870 259x117 +24 +1035 Brush
871 361x434 +67 +1084 Branches Tab
872 699x764 +0 +924 Brush
873 650x760 +0 +928 Brush
874 253x122 +0 +1013 Brush
875 348x394 +74 +1117 Space For Skills
876 345x391 +76 +1119 FS Brush
877 345x391 +76 +1119 FS Brush
878 81x4 +170 +1234 Connected
879 84x4 +166 +1317 Connected
880 39x38 +226 +1459 1 copy 5
881 36x36 +228 +1460 Your Ability Icon Here copy 5
882 39x38 +200 +1382 1
883 36x36 +202 +1383 Your Ability Icon Here
884 39x38 +257 +1382 1 copy
885 36x36 +259 +1383 Your Ability Icon Here copy
886 39x38 +302 +1300 1 copy 2
887 36x36 +304 +1301 Your Ability Icon Here copy 2
888 39x38 +228 +1300 1 copy 3
889 36x36 +230 +1301 Your Ability Icon Here copy 3
890 39x38 +152 +1300 1 copy 4
891 36x36 +154 +1301 Your Ability Icon Here copy 4
892 39x38 +302 +1217 1 copy 2
893 36x36 +304 +1218 Your Ability Icon Here copy 2
894 39x38 +228 +1217 1 copy 3
895 36x36 +230 +1218 Your Ability Icon Here copy 3
896 39x38 +152 +1217 1 copy 4
897 36x36 +154 +1218 Your Ability Icon Here copy 4
898 39x38 +200 +1133 1
899 36x36 +202 +1134 Your Ability Icon Here
900 39x38 +257 +1133 1 copy
901 36x36 +259 +1134 Your Ability Icon Here copy
902 16x10 +210 +1176 5/5
903 17x10 +269 +1176 0/5
904 16x10 +210 +1428 5/5 copy
905 17x10 +269 +1428 0/5 copy
906 16x10 +162 +1263 3/3
907 17x9 +240 +1263 2/2
908 18x9 +314 +1263 0/2
909 16x10 +162 +1345 3/3 copy
910 17x9 +240 +1345 2/2 copy
911 18x9 +314 +1345 0/2 copy
912 43x12 +83 +1095 Archery
913 96x9 +200 +1093 Sword and Shield
914 61x9 +353 +1093 Dual Wield
915 49x12 +94 +1057 Combat
916 54x14 +199 +1056 Crafting
917 32x12 +298 +1057 Class
918 45x14 +368 +1057 Special
919 38x9 +351 +1018 200 CP
920 62x12 +219 +1017 Spy, Archer
921 30x9 +102 +1017 Caleb
922 37x10 +351 +989 Points
923 30x10 +235 +989 Class
924 96x11 +69 +989 Character Name
925 22x22 +391 +1478 Frame
926 20x20 +392 +1479 Brush
927 20x20 +392 +1479 Brush
928 16x20 +392 +1479 Brush
929 20x20 +392 +1479 Brush
930 19x20 +393 +1479 Brush
931 20x20 +392 +1479 Brush
932 20x20 +392 +1479 Brush
933 12x10 +396 +1484 v
934 10x8 +397 +1485 Brush
935 22x22 +391 +1478 OL
936 22x22 +391 +1134 Frame
937 20x20 +392 +1135 Brush
938 20x20 +392 +1135 Brush
939 15x20 +392 +1135 Brush
940 20x20 +392 +1135 Brush
941 19x20 +393 +1135 Brush
942 20x20 +392 +1135 Brush
943 20x20 +392 +1135 Brush
944 13x10 +395 +1140 ^
945 9x7 +397 +1142 Brush
946 22x22 +391 +1134 OL
947 23x305 +390 +1163 framed
948 23x305 +390 +1167 framed
949 23x305 +390 +1165 empty
950 19x36 +392 +1274 slide
951 588x40 +51 +23 MMORPG Game HUD
952 588x40 +51 +23 MMORPG Game HUD
953 588x40 +51 +23 Layer 8
954 692x71 +0 +0 Layer 9
955 10x14 +516 +211 Town
956 16x21 +521 +204 Town
957 13x12 +541 +185 You
958 12x12 +542 +191 You
959 10x9 +543 +192 You
960 14x23 +584 +189 Flag copy
```

# Escala arquitetônica

A referência de escala é o avatar nominal de 1,75 m. A meta para as portas decorativas menores é cerca de 2,10 m de altura e 0,90 m de largura. As medidas das aberturas são estimativas obtidas com vistas ortográficas dos modelos normalizados. A entrada da guilda já é mais alta e mantém a proporção de entrada principal.

A revisão alcança as edificações públicas de Bravamar, o moinho do Bosque, as construções do Prado e o arco da Mina Ferrugem. Coberturas separadas acompanham seus edifícios. Pavilhões, bancas, cercas e poços usam fatores próprios. Objetos de decoração e recursos conservam suas funções e escalas.

As colisões públicas foram recalculadas no cliente e no servidor. NPCs junto às fachadas foram reposicionados quando necessário. Nas residências, casas de madeira e reforçadas e pavilhões ganham altura. A área de ocupação da receita permanece a mesma, incluindo as construções existentes. A geometria externa serve como referência para interiores futuros. As portas ainda são decorativas e o volume do edifício continua sólido.

Quando um personagem de um checkpoint anterior foi salvo numa posição que passou a colidir com a nova fachada, o servidor procura chão livre próximo na mesma região. O estado de combate continua salvo.

## Validação

A suíte Go verificou os acessos aos NPCs, a restauração de posição em fachada ampliada e a travessia de Bravamar até o Prado. No Godot 4.7.2, a cena principal foi carregada em modo headless, com verificação da altura calculada de ambas as portas residenciais e dos seus volumes de colisão. A conferência visual em jogo fica para aceite.

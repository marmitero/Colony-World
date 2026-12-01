# P1.7.4 — HUD de combate

Layout próprio do Colony World: orbe de vida vermelho à esquerda, XP central acima dos atalhos, orbe de mana azul à direita, no centro inferior da tela. Nome, nível, gold, energia e buffs continuam em cartão compacto superior esquerdo. Menus e janelas permanecem no tema RPG da P1.7.3. Avisos e alvo são posicionados acima da nova HUD, evitando sobreposição. As ações existentes e atalhos de teclado permanecem; não foram introduzidas habilidades falsas.

## Recursos
- [Health Orb 1.1](https://opengameart.org/content/health-orb), itsmars, CC0. ZIPs original e 1.1: preenchimento, fundo, brilho, aro escuro e borda de slot.
- Derivados RGBA 96 × 96: empty, health, mana e rim; slot_rim 52 × 52. Composição e redução, tons vermelho/azul, aro metálico envelhecido e slot combinado com o pacote RPG. Não utiliza a imagem comercial enviada como textura.
- O tema de KodiakGraphics, CC0, continua em client/ui/rpg_ui.

Vida e experiência usam o estado recebido do servidor; o orbe de vida esvazia de cima para baixo e suaviza transições respeitando o modo movimento reduzido. Atualmente o servidor retorna mana máxima sem consumo (ataques usam energia); a interface exibe o valor real e informa essa condição no tooltip. Nenhuma mudança de economia, combate ou balanceamento.

## Validação
Testes automatizados verificam a ordem horizontal dos orbes, XP acima da ação, preenchimento vertical e limites da HUD, além das regressões de gameplay.

# P1.7.6 — HUD e atalhos
- Bebas Neue, Google Fonts / Dharmatype, SIL OFL 1.1. Arquivo e licença preservados em client/ui/fonts. BlackChancery permanece para NPCs e narrativa. Sem instalação externa.
- Nome e nível inteiro acima do personagem e em C. Cartão superior esquerdo removido. Gold continua disponível na bolsa e em C. Buffs, cancelamento e respawn aparecem no contexto quando necessários.
- XP verde e energia roxa, ambas com texto branco contornado centralizado sobre o medidor. Energia usa max_energy informado pelo servidor (inclusive armadura metálica); sem mudança de balanceamento.
- 10 atalhos numerados 1–0. 1 reservado a autoataque; 2 Corte, 3 poção de vida; demais vazios por padrão. Clique direito para atribuir Corte ou itens utilizáveis/equipáveis da bolsa, ou limpar. Arraste item da bolsa sobre um slot de 2 a 0; arraste entre slots para trocar. Quantidade e cooldown são exibidos. Itens não utilizáveis (recursos brutos) ficam na bolsa. Atalho de item usa a pilha real e solicita a ação ao servidor, sem conceder itens.
- Configuração persistida localmente por ID de personagem no settings.cfg. B, C, J continuam ativos, sem botões na HUD; Esc cancela ataque. Teclas F e H deixaram de ser atalhos fixos.
- Estado vazio, cheio, cidade e combate mantêm os dez slots visíveis. Textos de senha, login e chat continuam com fonte de entrada legível.

## Ajuste da barra superior direita
Região e zona na mesma linha, alinhadas ao centro com contorno escuro; botão Menu removido. Esc abre e fecha opções; janelas abertas e ações de combate/coleta têm prioridade. Estado de reconexão continua visível quando necessário.

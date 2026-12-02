# Escala arquitetônica

A referência é o avatar nominal de 1,75 m. A revisão aplica o mesmo fator aos três eixos de cada edifício público, preservando as proporções originais da fachada, incluindo a porta. Para as portas menores, a meta visual continua sendo aproximadamente 2,10 m de altura e 0,90 m de largura, com estimativas obtidas em vistas ortográficas dos modelos. Coberturas separadas conservam suas proporções de montagem.

Bravamar ganhou espaço ao norte para acomodar os volumes proporcionais. Algumas construções, decorações e NPCs foram reposicionados. As saídas leste e oeste, a arena e a linha de costa mantêm suas referências. O moinho do Bosque, a mina e as construções do Prado usam a mesma regra de escala uniforme. Colisões públicas e dados dos NPCs estão sincronizados entre cliente e servidor.

Casas e pavilhões em lotes particulares também usam escala uniforme dentro da área da receita, inclusive quando já construídos. Em lotes existentes, o espaço disponível pode deixar a porta menor que a meta das edificações públicas. As portas são decorativas e o volume continua sólido nesta fase.

Ao restaurar um checkpoint salvo antes da reorganização, o servidor procura chão livre perto da posição antiga se a posição passou a colidir com uma estrutura. A busca permanece na mesma região e conserva o estado de combate.

## Validação

A suíte Go passou incluindo travessia ao Prado, colisão junto à guilda, acesso aos NPCs, atalho de Sela e recuperação de posições antigas. O Godot 4.7.2 carregou a cena em modo headless e validou a escala uniforme e os volumes preservados das residências. A conferência visual no Windows fica para aceite.

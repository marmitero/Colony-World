# Escala arquitetônica

A referência é o avatar nominal de 1,75 m. A revisão aplica o mesmo fator aos três eixos de cada edifício público, preservando as proporções originais da fachada, incluindo a porta. Para as portas menores, a meta visual continua sendo aproximadamente 2,10 m de altura e 0,90 m de largura, com estimativas obtidas em vistas ortográficas dos modelos. Coberturas separadas conservam suas proporções de montagem.

Bravamar ganhou espaço ao norte para acomodar os volumes proporcionais. Algumas construções, decorações e NPCs foram reposicionados. As saídas leste e oeste, a arena e a linha de costa mantêm suas referências. O moinho do Bosque, a mina e as construções do Prado usam a mesma regra de escala uniforme. Colisões públicas e dados dos NPCs estão sincronizados entre cliente e servidor.

Casas e pavilhões em lotes particulares também usam escala uniforme dentro da área da receita, inclusive quando já construídos. Em lotes existentes, o espaço disponível pode deixar a porta menor que a meta das edificações públicas. As portas são decorativas e o volume continua sólido nesta fase.

Ao restaurar um checkpoint salvo antes da reorganização, o servidor procura chão livre perto da posição antiga se a posição passou a colidir com uma estrutura. A busca permanece na mesma região e conserva o estado de combate.

## Validação

A suíte Go passou incluindo travessia ao Prado, colisão junto à guilda, acesso aos NPCs, atalho de Sela e recuperação de posições antigas. O Godot 4.7.2 carregou a cena em modo headless e validou a escala uniforme e os volumes preservados das residências. A validação visual da revisão final foi aprovada pelo usuário em 02/12/2026.

## Revisão de circulação e assentamento

Os painéis triangulares sob os telhados são reconstruídos na posição, na rotação e na escala da fachada correspondente. A revisão ajusta a altura dos beirais e alinha as bordas do terreno nas transições de Bravamar ao Bosque e ao Desfiladeiro.

O posicionamento usa a largura completa dos modelos e uma margem de 2 m entre as estruturas reposicionadas. As bancas são organizadas antes das casas para preservar a área de circulação do mercado. Objetos que colidem com as construções ampliadas são reposicionados dentro da cidade. As passagens principais, a arena e o ponto inicial continuam reservados.

A colisão de caminhada usa perfis dos modelos no nível do avatar. Nos volumes fechados, os limites acompanham as paredes baixas. Em pavilhões, bancas, arcos e alpendres, o perfil marca pilares e elementos sólidos ao nível do chão. Os arquivos de colisão são espelhados no cliente e no servidor. O servidor reposiciona personagens de checkpoints anteriores quando uma nova estrutura passa a ocupar sua posição.

A renderização de Bravamar confirmou o reposicionamento dos painéis e o encaixe das coberturas. A suíte Go confirmou a rota desde o ponto inicial até todos os 12 NPCs, a passagem pelo pavilhão e pelo arco da mina e a travessia até o Prado. O usuário aprovou a revisão de circulação e assentamento em 02/12/2026.

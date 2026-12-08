# Namaqualand N7 — Aceite conjunto

**Aprovada e publicada na `main`.** A medição de desempenho no i7‑4770 com vídeo integrado e a revisão em movimento no Windows seguem no escopo da E08 e da O1.

O catálogo e o manifesto confirmam a origem CC0 dos 30 complementos. O teste verifica a presença dos 22 modelos convertidos e confere o registro dos oito HDRIs. Os testes N1 a N6 passaram no Godot 4.7.2, incluindo assentamento e exclusão de trilhas, colisores, detritos ocultos no Leve, iluminação e transições entre fases do dia. Também passaram os testes de trilhas, navegação continental, litoral, viagem, tripulação e ciclo diurno. A suíte Go passou em autenticação, transporte e mundo, incluindo navegação e travessias da ilha.

| Percurso | Verificação executada |
|---|---|
| Baixio → Encosta → Muralha | Caminho calculado por clique e verificação de colisão em ambos os sentidos. |
| Costa Cortante → Escarpa | Travessia entre regiões e controle de passagem no caminho. |
| Jardim de Coral → Falésias → Vale → Ponta | Travessias testadas por trechos. O teste naval existente cobre as ligações da ilha entre esses pontos. |
| Mar a leste das Falésias e Farol da Vigília | Três posições do casco em mar aberto, exclusão de acesso a pé e posição de atracação. As regras de navegação também passaram no servidor. |
| Normal e Leve | Oito células visitadas e recarregadas no sentido inverso, com a mesma altura e estrutura em cada perfil. Ciclo de 24 h amostrado a cada 5 s de relógio simulado, com verificação de luz, névoa e sombras lunares. |

## Carregamento medido

Godot Compatibility em modo headless no Linux. Os tempos medem cada chamada de carregamento incremental durante saltos entre estações, com execução em sequência na mesma sessão. O primeiro percurso é a ordem do roteiro e o segundo, a ordem inversa. A memória é a alocação estática reportada pelo Godot ao fim de cada percurso.

| Perfil | Percurso | Amostras | p95 | p99 | Memória |
|---|---|---:|---:|---:|---:|
| Normal | Ida | 51 | 25,48 ms | 91,28 ms | 536,3 MiB |
| Normal | Volta | 30 | 74,11 ms | 81,59 ms | 540,5 MiB |
| Leve | Ida | 30 | 73,11 ms | 82,77 ms | 540,2 MiB |
| Leve | Volta | 30 | 71,67 ms | 80,95 ms | 540,2 MiB |

O pico acumulado de memória estática foi de **543,2 MiB**. Com 30 a 51 amostras por percurso, o p99 coincide com o máximo observado. O Baixio teve a chamada mais longa em todos os percursos, inclusive na recarga. A O1 deve repetir a aproximação contínua da célula próxima a **X −308, Z −56**, separar primeira carga e repetição e medir o tempo de quadro no i7‑4770 com vídeo integrado. O resultado headless mede trabalho de carregamento na CPU. A medição de renderização, a memória da GPU e a comparação em movimento dependem da execução com janela. [Roadmap de otimização](../ROADMAP_OTIMIZACAO.md)

## Reproduzir a validação

Na raiz do repositório, execute os comandos abaixo com Godot 4.7.2. Substitua `godot` pelo caminho do executável se necessário.

```sh
godot --headless --path client --editor --import
godot --headless --path client --script res://namaqualand_n7_smoke.gd
godot --path client --resolution 1280x720 --script res://namaqualand_n7_smoke.gd -- /caminho/capturas
```

A execução com janela salva 16 capturas, com a mesma câmera e horário por estação nos dois perfis, e registra p95 e p99 dos quadros após o aquecimento. Use a prévia pelo `jogar.bat` para conferir a ida por clique e fazer a volta com WASD, aproximar-se da costa de barco e atracar no Farol. Repita em Normal e Leve. Em Bravamar ou no mar aberto, abra `/tools` e acelere o ciclo para observar céu, personagens, névoa e reflexo no poente, sob o luar e no amanhecer. A E08 completa a revisão em movimento com duas contas, reconexão e reinício do servidor.

A revisão visual da N7 reuniu 20 capturas renderizadas no Godot Compatibility, com o mesmo enquadramento e horário em Normal e Leve.

[Roteiro do Namaqualand](ROADMAP_NAMAQUALAND.md) · [Aceite do embelezamento E08](../ROADMAP_EMBELEZAMENTO.md)

# Changelog

## 1.3.8

- Online: com o mouse no nome da pessoa, aparecem os pacotes que ela usa e os seus que ela não tem. Ela também precisa da 1.3.8.

## 1.3.7

- O addon aparece no idioma do jogo: alemão, chinês (simplificado e tradicional), coreano, espanhol, francês, inglês, italiano, português e russo. As traduções são automáticas; se algo soar estranho, avise no GitHub.
- As notas da versão mostram os áudios novos de cada pacote atualizado, com um botão para ouvir. Só você ouve.
- A busca acha nomes em cirílico, coreano e chinês.

## 1.3.6

- Opção para os áudios tocarem com o jogo em segundo plano (Alt+Tab). Vem desligada: fica em Configurações, na parte Geral.
- O rodapé mostra a versão do addon e avisa quando há uma mais nova. Com o mouse em cima, mostra a versão de cada pacote.
- Botão com as notas da versão, entre o do soundpad e o de fechar.
- Fechar a janela principal fecha também a de quem está online e a das notas.

## 1.3.5

- Soundpad: uma busca no lugar do título acha qualquer áudio, de todos os pacotes, com os favoritos na frente.
- Soundpad: botão que abre as configurações dele, opacidade de 0% a 100% e cantos arredondados. Em 0%, ele aparece quando o mouse passa em cima.
- Corrigido: a busca usa o nome e o grupo que aparecem na tela, mesmo quando o áudio foi renomeado no pacote.

## 1.3.4

- Corrigido: com o "Som em segundo plano" do jogo desligado, o áudio ficava mudo ao sair da janela e voltar. Agora ele toca até o fim. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano; depois, a opção volta ao que você escolheu.
- O aviso de versão nova no chat cita também o GitHub.

## 1.3.3

- Com mais de um pacote instalado, uma coluna de ícones separa os áudios de cada um. O primeiro ícone junta todos.
- Botão direito em um ícone para trocá-lo ou renomear o pacote, só na sua tela. Arraste para mudar a ordem.
- A janela abre no pacote e no grupo em que você parou, mesmo depois de sair do jogo.
- Em todos os pacotes, quem está em mais de um aparece uma vez só na lista.
- Créditos no rodapé da janela.

## 1.3.2

- Soundpad: seletor de quem ouve (Só eu, Grupo ou Guilda), que acompanha o da janela.
- Trocar para Grupo ou Guilda agora pede confirmação, na janela e no soundpad.

## 1.3.1

- Corrigido: no soundpad, o nome dos favoritos sem tecla ficava abaixo do meio do botão.

## 1.3.0

- Soundpad: os seus favoritos numa janela pequena, para deixar na tela. O botão ao lado do fechar troca a janela pelo soundpad, e o soundpad tem um que faz o contrário. Arraste para mudar de lugar e puxe o canto para mudar o tamanho; os botões se ajustam. Ele lembra o lugar e, se estava aberto, volta na próxima vez que você entrar. Nas configurações, escolha a opacidade com o mouse fora e se ela vai a 100% com o mouse em cima.
- Até 40 favoritos, no lugar de 10, cada um com a sua tecla. Eles ficam só no soundpad: a linha de baixo da janela saiu. Para adicionar, clique com o botão direito em um áudio e marque Favorito.
- Sons automáticos (mana, nível, morte, top da luta e os outros) não cortam mais o áudio que outra pessoa mandou: esperam ele acabar.
- Corrigido: a mana baixa do healer não ia para o grupo quando ele foi montado sem definir as funções. Agora, sem função definida, vale para sacerdote, druida, paladino e xamã.
- Janela de novidades: aparece uma vez ao entrar no jogo depois de atualizar. Para ver de novo, `/ov novidades`.
- Quando a mana baixa toca só para você, a parte de baixo da janela diz o motivo.

## 1.2.2

- Sons automáticos: só a mana baixa do healer, em masmorra, ainda pode tocar para o grupo. Morte, nível, combate, convite e vida baixa tocam só para você, mesmo que "Para o grupo" estivesse marcado. As opções de fim da luta não mudaram.
- Áudio com eco de vez em quando: o anterior agora para antes de o novo começar, o que deve reduzir o problema.

## 1.2.1

- Ícone novo no minimapa, na lista de addons e no medalhão da janela.

## 1.2.0

- Barra de volume dos áudios na parte de baixo da janela, de 10% a 100%. Acima de 50%, dá para ouvir bem mesmo com o volume geral do jogo baixo. Durante um áudio, abaixar vale na hora; aumentar, e passar de 50% para baixo, vale por completo a partir do próximo. Vale só para você e não mexe nas opções de som do jogo. Precisa do pacote de áudios na versão nova (Contrato 1.1.0).
- Botão no minimapa: clique para abrir ou fechar a janela, arraste para mudar de lugar.
- O chat diz se você enviou o áudio para o grupo ou para a guilda.
- Saiu a opção "Usar o volume do jogo para": os áudios seguem o volume geral do jogo e a barra nova.

## 1.1.5

- Comando curto para abrir a janela: `/ov`.
- Os sons só tocam entre quem tem a 1.1.4 ou mais nova. Sons enviados por versões anteriores são ignorados, porque elas mandam avisos automáticos para a raid inteira. Peça para todos atualizarem.
- Corrigido: escolher um limite para "vida baixa" ligava o assistente de áudio de combate do jogo, que narrava a luta. O addon não mexe mais nessa opção e, ao entrar, desfaz o que tinha mudado. A vida baixa agora toca sempre em 35%, junto com o aviso vermelho.
- Fim da luta: um som para quando você for o top de dano e outro para o top de cura do grupo, com o nome de cada um no chat. Escolha entre só chefes ou todos os combates; nos chefes, dá para tocar também para o grupo ou a raid. Usa o medidor de dano do próprio jogo.
- Mana baixa: o grupo só ouve se você for o healer e estiver em masmorra. Em raid, toca só para você.
- Aviso de versão nova ao entrar no jogo e na janela, quando alguém da guilda ou do grupo já atualizou. Vale para o addon e para os pacotes de áudio.
- Disposição nova da janela, com abas para os sons e as configurações, e a quantidade de áudios de cada pessoa.
- Tamanho da janela ajustável: arraste o canto de baixo, à direita.
- Barra que mostra o áudio que está tocando, quem mandou e quanto falta.
- Mini janela ao receber um áudio, com quem mandou, quanto falta e um botão para parar só para você. Dá para mudar de lugar e desligar nas configurações.
- Botão Online: abre uma janela separada com quem do grupo e da guilda está com o addon ligado, e a versão de cada um. Mostra quem tem a 1.1.1 ou mais nova.
- "Só eu" ao lado de Grupo e Guilda, para ouvir sem mandar para ninguém.
- Configurações numa página só. Ao fechar, a janela volta à tela de sons.
- O nome do addon no chat não tem mais dois pontos.

## 1.0.0

- Mesa de som para o grupo e a guilda: clique em um áudio e quem tem o addon e o mesmo pacote de sons ouve também.
- Áudios separados por pessoa, com busca que ignora acentos. O que está tocando acende.
- 10 favoritos com tecla própria, definida direto na janela.
- Toca um áudio por vez, e o Parar interrompe também em quem recebeu o que você mandou.
- Sons automáticos: morte, nível, combate, convite, e mana ou vida abaixo do limite que você escolher.
- O chat mostra quem enviou cada áudio. Dá para silenciar pessoas e desligar o grupo ou a guilda.

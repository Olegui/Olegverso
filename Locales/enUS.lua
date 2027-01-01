-- Inglês: vale para todo idioma que não tiver a frase no arquivo dele. Carrega antes de tudo.
local _, ns = ...
-- As chaves são os textos em português, como estão no código: no cliente ptBR elas já são o que aparece na tela.
ns.L = setmetatable({}, { __index = function(_, text) return text end })
if GetLocale() == "ptBR" then return end
local L = ns.L

L["Quando eu morrer"] =
  "When I die"
L["Quando eu subir de nível"] =
  "When I level up"
L["Quando eu entrar em combate"] =
  "When I enter combat"
L["Quando me convidarem para um grupo"] =
  "When I am invited to a group"
L["Quando a mana ficar baixa"] =
  "When my mana gets low"
L["Quando a vida cair a 35%"] =
  "When my health drops to 35%"
L["Quando eu for o top de dano"] =
  "When I am top damage"
L["Quando eu for o top de cura"] =
  "When I am top healing"
L["Atualize o pacote %s para o volume valer nele."] =
  "Update the %s pack for the volume to work on it."
L["Volume em %s. Vale a partir do próximo áudio."] =
  "Volume at %s. It applies from the next sound on."
L["Volume em %s."] =
  "Volume at %s."
L["O jogo não tocou o áudio. Reinicie o jogo se o pacote for novo, ou confira o volume."] =
  "The game did not play the sound. Restart the game if the pack is new, or check the volume."
L["Você parou o som, só para você."] =
  "You stopped the sound, only for you."
L["Você parou o som, aqui e para quem recebeu."] =
  "You stopped the sound, here and for everyone who got it."
L["O jogo bloqueou o aviso agora: quem recebeu ouve o som até o fim."] =
  "The game blocked the message just now: those who got the sound will hear it to the end."
L["Só você ouviu %s."] =
  "Only you heard %s."
L["Sem guilda: só você ouviu %s."] =
  "No guild: only you heard %s."
L["Sem grupo: só você ouviu %s."] =
  "No group: only you heard %s."
L["Espere %d s para mandar outro som."] =
  "Wait %d s to send another sound."
L["Você enviou para a guilda: %s"] =
  "You sent to the guild: %s"
L["Você enviou para o grupo: %s"] =
  "You sent to the group: %s"
L["O jogo bloqueou o envio agora: só você ouviu %s."] =
  "The game blocked sending just now: only you heard %s."
L["Você tocou %s para a guilda."] =
  "You played %s for the guild."
L["Você tocou %s para o grupo."] =
  "You played %s for the group."
L["O favorito %d está vazio. Clique com o botão direito em um áudio e marque Favorito."] =
  "Favorite %d is empty. Right-click a sound and check Favorite."
L["pacote %s"] =
  "%s pack"
L["Versão nova: %s %s (a sua é %s). Atualize pelo CurseForge ou pelo GitHub (github.com/Olegui)."] =
  "New version: %s %s (yours is %s). Update on CurseForge or GitHub (github.com/Olegui)."
L["O jogo bloqueou a consulta agora."] =
  "The game blocked the check just now."
L["Você está sem grupo e sem guilda."] =
  "You have no group and no guild."
L["Você"] =
  "You"
L["%s parou o som."] =
  "%s stopped the sound."
L["%s enviou: %s (você não tem este áudio)"] =
  "%s sent: %s (you do not have this sound)"
L["%s tocou %s."] =
  "%s played %s."
L["%s enviou: %s"] =
  "%s sent: %s"
L["fora de masmorra"] =
  "not in a dungeon"
L["sua função no grupo não é de healer"] =
  "your group role is not healer"
L["sua classe não cura"] =
  "your class cannot heal"
L["ainda no intervalo entre sons"] =
  "still waiting between sounds"
L["Mana baixa: só você ouviu, %s."] =
  "Low mana: only you heard it, %s."
L["Olegverso: abrir a janela"] =
  "Olegverso: open the window"
L["Olegverso: mostrar o soundpad"] =
  "Olegverso: show the soundpad"
L["Olegverso: parar os sons"] =
  "Olegverso: stop the sounds"
L["Olegverso: favorito %d"] =
  "Olegverso: favorite %d"
L["Clique para abrir ou fechar. Arraste para mudar de lugar."] =
  "Click to open or close. Drag to move."
L["O assistente de áudio de combate do jogo, que uma versão anterior mexia, voltou ao que era antes."] =
  "The game's combat audio alerts, which an older version changed, are back to how they were."
L["não usada"] =
  "not used"
L["%d%% (exata)"] =
  "%d%% (exact)"
L["%d%% (estimada)"] =
  "%d%% (estimated)"
L["Mana: %s. Toca em %d%%, %s. Vida: toca em 35%%, pelo aviso vermelho do jogo."] =
  "Mana: %s. Plays at %d%%, %s. Health: plays at 35%%, from the game's red warning."
L["só para você (%s)"] =
  "only for you (%s)"
L["e o grupo pode ouvir"] =
  "and the group can hear it"
L["%s: %s (%s por segundo)"] =
  "%s: %s (%s per second)"
L["Top de dano"] =
  "Top damage"
L["Top de cura"] =
  "Top healing"
L["Top da última luta: o jogo não liberou os números agora."] =
  "Top of the last fight: the game did not release the numbers just now."
L["Top da última luta."] =
  "Top of the last fight."
L["Dano"] =
  "Damage"
L["Dano: ninguém"] =
  "Damage: nobody"
L["Cura"] =
  "Healing"
L["Cura: ninguém"] =
  "Healing: nobody"
L["Áudios novos nas notas"] =
  "New sounds in these notes"
L["Quando um pacote é atualizado, os áudios novos dele aparecem no alto destas notas, com um botão para ouvir. Só você ouve."] =
  "When a pack is updated, its new sounds show up at the top of these notes, with a button to listen. Only you hear it."
L["No idioma do seu jogo"] =
  "In your game's language"
L["O Olegverso agora aparece no idioma do jogo, em todos os idiomas do WoW. Os nomes dos áudios continuam como o autor do pacote escreveu."] =
  "Olegverso now uses the language of your game, in every language WoW has. Sound names stay as the pack's author wrote them."
L["Áudio com o jogo em segundo plano"] =
  "Sound with the game in the background"
L["Para ouvir os áudios mesmo em outra janela (Alt+Tab), marque \"Tocar com o jogo em segundo plano\" em Configurações, na parte Geral."] =
  "To hear the sounds even in another window (Alt+Tab), check \"Play with the game in the background\" in Settings, under General."
L["Versão e atualizações"] =
  "Version and updates"
L["O rodapé mostra a sua versão e avisa quando alguém do grupo ou da guilda já tem uma mais nova. O botão ao lado do fechar abre estas notas."] =
  "The footer shows your version and tells you when someone in your group or guild has a newer one. The button next to close opens these notes."
L["Busca no soundpad"] =
  "Search in the soundpad"
L["Digite para achar qualquer áudio, de todos os pacotes. Sem busca, ficam só os favoritos."] =
  "Type to find any sound, from every pack. With no search, only the favorites are shown."
L["Soundpad do seu jeito"] =
  "The soundpad your way"
L["A engrenagem abre as configurações dele. A opacidade vai de 0% a 100%: em 0%, ele aparece quando o mouse passa em cima."] =
  "The gear opens its settings. Opacity goes from 0% to 100%: at 0%, it shows up when the mouse is over it."
L["O áudio não some mais"] =
  "Sounds no longer go silent"
L["Sair da janela do jogo no meio de um áudio não deixa mais ele mudo. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano."] =
  "Leaving the game window in the middle of a sound no longer mutes it. While it plays, the other game sounds also play in the background."
L["Todos"] =
  "All"
L["Só eu"] =
  "Only me"
L["Grupo"] =
  "Group"
L["Guilda"] =
  "Guild"
L["Outros"] =
  "Others"
L["%s (não instalado)"] =
  "%s (not installed)"
L["favorito %d"] =
  "favorite %d"
L["O jogo não deixa mudar teclas em combate."] =
  "The game does not allow changing keys in combat."
L["O jogo não aceitou a tecla %s."] =
  "The game did not accept the key %s."
L["Tecla de %s: %s."] =
  "Key for %s: %s."
L["Sem tecla: %s."] =
  "No key: %s."
L["A tecla %s já é usada para \"%s\". Usar no Olegverso mesmo assim?"] =
  "The key %s is already used for \"%s\". Use it in Olegverso anyway?"
L["Usar"] =
  "Use"
L["Cancelar"] =
  "Cancel"
L["Nenhuma tecla mudou."] =
  "No key was changed."
L["A tecla %s já está em uso."] =
  "The key %s is already in use."
L["Aperte a tecla de %s. Pode usar Alt, Ctrl e Shift. Esc cancela."] =
  "Press the key for %s. You can use Alt, Ctrl and Shift. Esc cancels."
L["Definir tecla"] =
  "Set key"
L["Tirar a tecla"] =
  "Remove key"
L["Os %d favoritos já estão ocupados."] =
  "All %d favorites are taken."
L["Ouvir só eu"] =
  "Listen only me"
L["Tocar para o grupo"] =
  "Play for the group"
L["Tocar para a guilda"] =
  "Play for the guild"
L["Tirar dos favoritos"] =
  "Remove from favorites"
L["Favorito"] =
  "Favorite"
L["Tocar sozinho"] =
  "Play automatically"
L["%d s"] =
  "%d s"
L["Clique: só você ouve"] =
  "Click: only you hear it"
L["Clique: toca para a guilda"] =
  "Click: plays for the guild"
L["Clique: toca para o grupo"] =
  "Click: plays for the group"
L["Shift + clique: só você ouve"] =
  "Shift-click: only you hear it"
L["Botão direito: tecla, tirar dos favoritos e som automático"] =
  "Right-click: key, remove from favorites and automatic sound"
L["Botão direito: favoritos e som automático"] =
  "Right-click: favorites and automatic sound"
L["Os áudios que você tocar, por clique ou tecla, vão ser enviados para %s. Quer mesmo mudar?"] =
  "Every sound you play, by click or key, will be sent to %s. Are you sure you want to change?"
L["Mudar"] =
  "Change"
L["a guilda"] =
  "the guild"
L["o grupo"] =
  "the group"
L["Quem ouve quando você clica em um áudio"] =
  "Who hears it when you click a sound"
L["Mudar o tamanho"] =
  "Resize"
L["Parar"] =
  "Stop"
L["Fechar"] =
  "Close"
L["Voltar para a janela do Olegverso"] =
  "Back to the Olegverso window"
L["Configurar o soundpad"] =
  "Soundpad settings"
L["Buscar"] =
  "Search"
L["Nenhum áudio com esse nome."] =
  "No sound with that name."
L["Nenhum favorito. Busque um áudio, clique nele com o botão direito e marque Favorito."] =
  "No favorites. Search for a sound, right-click it and check Favorite."
L["Arraste para aumentar ou diminuir. Os botões se ajustam."] =
  "Drag to make it bigger or smaller. The buttons adapt."
L["Quem mandou"] =
  "Who sent it"
L["Buscar áudio"] =
  "Search sounds"
L["Quem ouve"] =
  "Who hears it"
L["Ícone: %s"] =
  "Icon: %s"
L["Novo nome de \"%s\". Só muda na sua tela; vazio volta ao original."] =
  "New name for \"%s\". It only changes on your screen; leave it empty for the original."
L["Salvar"] =
  "Save"
L["Todos os pacotes"] =
  "All packs"
L["Renomear"] =
  "Rename"
L["Voltar ao nome original"] =
  "Back to the original name"
L["Escolher ícone"] =
  "Choose icon"
L["Tirar o ícone"] =
  "Remove icon"
L["%d áudios"] =
  "%d sounds"
L["Arraste: mudar a ordem"] =
  "Drag: change the order"
L["Botão direito: renomear e trocar o ícone"] =
  "Right-click: rename and change the icon"
L["Botão direito: trocar o ícone"] =
  "Right-click: change the icon"
L["Nenhum pacote de áudios instalado."] =
  "No sound pack installed."
L["Nenhum áudio com esse nome neste pacote."] =
  "No sound with that name in this pack."
L["Nenhum"] =
  "None"
L["Grupo, se healer"] =
  "Group, if healer"
L["O grupo ouve só em masmorra e se você for o healer. Em grupo sem funções definidas, vale para sacerdote, druida, paladino e xamã. Em raid e nos outros casos, toca só para você."] =
  "The group hears it only in dungeons and if you are the healer. In a group with no roles set, it works for priests, druids, paladins and shamans. In raids and everywhere else, it plays only for you."
L["Automáticos"] =
  "Automatic"
L["Mana baixa é"] =
  "Low mana is"
L["%d%% ou menos"] =
  "%d%% or less"
L["Fim da luta"] =
  "End of the fight"
L["Tocar em chefes"] =
  "Play on bosses"
L["Tocar em todos os combates"] =
  "Play after every fight"
L["Nos chefes, tocar também para o grupo ou a raid"] =
  "On bosses, also play for the group or raid"
L["O som só toca se o top for você. Só vale em grupo, e lutas comuns de menos de 10 segundos não contam. Os números vêm do medidor de dano do próprio jogo, que precisa estar ligado nas opções dele."] =
  "The sound plays only if you are the top. It only counts in a group, and normal fights under 10 seconds are ignored. The numbers come from the game's own damage meter, which must be on in the game options."
L["Soundpad"] =
  "Soundpad"
L["Opacidade com o mouse fora"] =
  "Opacity with the mouse away"
L["Opacidade de 100% com o mouse em cima"] =
  "100% opacity with the mouse over it"
L["Desmarcado, o soundpad fica sempre na opacidade escolhida acima. Em 0%, ele aparece com o mouse em cima mesmo assim."] =
  "When unchecked, the soundpad always keeps the opacity chosen above. At 0%, it still shows up with the mouse over it."
L["Geral"] =
  "General"
L["Ouvir o grupo"] =
  "Hear the group"
L["Ouvir a guilda"] =
  "Hear the guild"
L["Mini janela ao receber um áudio"] =
  "Mini window for incoming sounds"
L["Mostra quem mandou, quanto falta e um botão para parar o som só para você."] =
  "Shows who sent it, how much is left and a button to stop the sound only for you."
L["Mudar a posição"] =
  "Change position"
L["Arraste a mini janela para o lugar que quiser. O Parar dela, ou fechar esta janela, termina."] =
  "Drag the mini window wherever you want. Its Stop button, or closing this window, ends it."
L["Tocar com o jogo em segundo plano"] =
  "Play with the game in the background"
L["Os áudios tocam mesmo com você em outra janela (Alt+Tab). Enquanto um toca, os outros sons do jogo também tocam."] =
  "Sounds play even while you are in another window (Alt+Tab). While one plays, the other game sounds also play."
L["Pessoas silenciadas"] =
  "Muted people"
L["Ninguém"] =
  "Nobody"
L["1 pessoa"] =
  "1 person"
L["%d pessoas"] =
  "%d people"
L["Quem tocar um som aparece aqui"] =
  "Whoever plays a sound shows up here"
L["Intervalo entre sons da mesma pessoa"] =
  "Wait between sounds from the same person"
L["%d segundos"] =
  "%d seconds"
L["Para dar uma tecla a um favorito, clique nele com o botão direito, no soundpad."] =
  "To give a favorite a key, right-click it in the soundpad."
L["Quem está online"] =
  "Who is online"
L["Procurando..."] =
  "Searching..."
L["Ninguém mais com o addon ligado."] =
  "Nobody else has the addon on."
L["%d pessoas com o addon ligado"] =
  "%d people have the addon on"
L["Sons"] =
  "Sounds"
L["Configurações"] =
  "Settings"
L["Online"] =
  "Online"
L["Quem do grupo e da guilda está com o Olegverso ligado"] =
  "Who in your group and guild has Olegverso on"
L["Abrir o soundpad"] =
  "Open the soundpad"
L["Fecha esta janela e deixa só os favoritos na tela."] =
  "Closes this window and keeps only the favorites on screen."
L["Notas da versão %s"] =
  "Version %s notes"
L["Para o som aqui. Se foi você que mandou, para também para quem recebeu."] =
  "Stops the sound here. If you sent it, it also stops for everyone who got it."
L["%s, enviado por %s"] =
  "%s, sent by %s"
L["Clique em um áudio para tocar"] =
  "Click a sound to play it"
L["Volume"] =
  "Volume"
L["Só dos áudios do Olegverso, e só para você."] =
  "Only for Olegverso sounds, and only for you."
L["Acima de 50%, compensa um volume geral do jogo baixo. Com o geral alto, quase não muda."] =
  "Above 50%, it makes up for a low game volume. With the game volume high, it barely changes."
L["Diminuir o volume"] =
  "Lower the volume"
L["Aumentar o volume"] =
  "Raise the volume"
L["Arraste para aumentar ou diminuir. Botão direito: tamanho normal."] =
  "Drag to make it bigger or smaller. Right-click: normal size."
L["Versões"] =
  "Versions"
L["%s: saiu a %s"] =
  "%s: %s is out"
L["Atualize pelo CurseForge ou pelo GitHub."] =
  "Update on CurseForge or GitHub."
L["Nenhuma versão mais nova encontrada. O aviso vem quando alguém do grupo ou da guilda já tem a nova."] =
  "No newer version found. The notice comes when someone in your group or guild already has it."
L["Atualize: %s"] =
  "Update: %s"
L["Desenvolvido por %s"] =
  "Made by %s"
L["Shift + clique toca só para você. O botão direito abre as opções e os favoritos."] =
  "Shift-click plays only for you. Right-click opens the options and favorites."
L["Novidades do Olegverso %s"] =
  "What's new in Olegverso %s"
L["Áudios novos: %s %s"] =
  "New sounds: %s %s"
L["Ouvir: só você ouve"] =
  "Listen: only you hear it"
L["Não dá para saber os pacotes: o addon desta pessoa é anterior à 1.3.8."] =
  "Cannot tell which packs: this person's addon is older than 1.3.8."
L["Usa: %s"] =
  "Uses: %s"
L["Não tem: %s"] =
  "Does not have: %s"
L["Quem usa cada pacote"] =
  "Who uses each pack"
L["Em Online, passe o mouse no nome da pessoa para ver os pacotes que ela usa e os seus que ela não tem. Ela também precisa da 1.3.8."] =
  "In Online, hover over a person's name to see the packs they use and which of yours they do not have. They need 1.3.8 too."

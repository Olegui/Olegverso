# Olegverso

**[English](#english)** · **[Português](#português)**

---

## English

A soundboard for **World of Warcraft: Forever**. Click a sound and everyone in your group or guild who has the addon and the same sound pack hears it too.

The addon has no sounds of its own: it needs a **sound pack**, which is a separate addon. The window is in Portuguese.

### Features

- **Group or guild:** choose who hears you. Shift-click plays a sound only for you.
- **By person:** sounds are listed by who is speaking, with a search that ignores accents. A playing sound lights up.
- **More than one sound pack:** a column of icons separates them. Right-click an icon to change it or rename the pack, only for you, and drag it to change the order. The window reopens where you left it.
- **One sound at a time:** a new sound cuts the previous one. Stop also ends, for those who received it, the sound you sent.
- **Automatic sounds:** death, level up, combat, group invite, mana below a limit you choose, and health below 35%.
- **Soundpad:** up to 40 favorites and a search for any sound, in a small window that you can move, resize and fade (0% to 100%) when the mouse leaves it. Open it with the arrow button at the top of the window. Right-click a favorite to give it a key.
- **When you receive a sound:** a small window shows who sent it, how long is left and a button to stop it only for you. Move it or turn it off in the settings.
- **Volume:** turn the sounds up or down in the window, only for you, without touching the game's sound options.
- **Online:** a separate window lists who in your group and guild has the addon running right now, and their version.
- **Your choice:** mute people, or turn off the group or the guild.
- **End of fight:** one sound for when you are the top damage and one for the top healing in your group, and the chat says who it was. Bosses only or every fight; on bosses it can also play for the group or raid.
- **What's new:** after an update, a window tells you what changed. To see it again, `/ov novidades`.
- **New version:** the chat and the window tell you when someone in your guild or group already has a newer one. Sounds only play between people on 1.1.4 or newer.

No audio travels through the game: only the name of the sound does, and each player hears their own copy of the file.

### Installation

Download the latest version from **Releases** (or CurseForge), extract the `Olegverso` folder into `World of Warcraft\_forever_\Interface\AddOns\`, do the same with a sound pack, and restart the game. Open the window with the minimap button, `/ov`, `/oleg` or `/olegverso`.

---

## Português

Uma mesa de som para o **World of Warcraft: Forever**. Clique em um áudio e quem está no seu grupo ou na sua guilda, com o addon e o mesmo pacote de áudios, ouve também.

O addon não traz nenhum áudio: ele precisa de um **pacote de áudios**, que é um addon à parte.

### Recursos

- **Grupo ou guilda:** escolha quem ouve. Shift + clique toca só para você.
- **Por pessoa:** os áudios são separados por quem fala, com busca que ignora acentos. O que está tocando acende.
- **Mais de um pacote de áudios:** uma coluna de ícones separa cada um. Clique com o botão direito para trocar o ícone ou renomear o pacote, só na sua tela, e arraste para mudar a ordem. A janela abre onde você parou.
- **Um áudio por vez:** o novo corta o anterior. O Parar também interrompe, em quem recebeu, o áudio que você mandou.
- **Sons automáticos:** morte, nível, combate, convite, e mana abaixo do limite que você escolher, ou vida abaixo de 35%.
- **Soundpad:** até 40 favoritos e uma busca de qualquer áudio, numa janela pequena, que você move, redimensiona e deixa mais transparente (de 0% a 100%) quando o mouse sai de cima. Abra pelo botão da seta, no alto da janela. Clique com o botão direito em um favorito para definir a tecla.
- **Ao receber um áudio:** uma mini janela mostra quem mandou, quanto falta e um botão para parar só para você. Mude o lugar dela ou desligue nas configurações.
- **Volume:** aumente ou abaixe os áudios na própria janela, só para você, sem mexer nas opções de som do jogo.
- **Online:** uma janela separada lista quem do grupo e da guilda está com o addon ligado agora, e a versão de cada um.
- **Você decide:** silencie pessoas ou desligue o grupo ou a guilda.
- **Fim da luta:** um som para quando você for o top de dano e outro para o top de cura do grupo, e o chat diz quem foi. Só em chefes ou em todos os combates; nos chefes, pode tocar também para o grupo ou a raid.
- **Novidades:** depois de atualizar, uma janela conta o que mudou. Para ver de novo, `/ov novidades`.
- **Versão nova:** o addon avisa no chat e na janela quando alguém da guilda ou do grupo já tem uma mais nova. Os sons só tocam entre quem tem a 1.1.4 ou mais nova.

O áudio não viaja pelo jogo: só vai o nome do som, e cada um ouve o arquivo que tem.

### Instalação

Baixe a versão mais recente em **Releases** (ou no CurseForge), extraia a pasta `Olegverso` em `World of Warcraft\_forever_\Interface\AddOns\`, faça o mesmo com um pacote de áudios e reinicie o jogo. Abra a janela pelo botão no minimapa ou com `/ov`, `/oleg` ou `/olegverso`.

### Criar um pacote de áudios

    pwsh tools/build.ps1 -Audios "C:\Audios\Contrato" -Guilda "Contrato"

Precisa de ffmpeg, node e luajit. O pacote é criado ao lado da pasta do addon (`Olegverso_contrato`), e o script testa, instala no jogo e deixa os zips em `dist/`. Pacotes novos ainda pedem ajuste no `tools/test.lua`, que confere o Contrato.

O arquivo `Pessoa - Frase.mp3` vira o som "Frase" no grupo "Pessoa". Renomear um arquivo cria outro som: favoritos e quem ainda tem o pacote antigo deixam de encontrá-lo.

### Arte

A janela usa as texturas de `Art/`, com as coordenadas em `Art.lua`. As duas saem de `tools/make_skin.py`; prompts e origem em `docs/art-prompts.md`.

### Mana em x% e vida baixa

O jogo esconde os dois valores dos addons (`Vitals.lua` explica cada caminho). A mana é lida quando o jogo deixa e estimada quando não. A vida usa o aviso vermelho do jogo, fixo em 35%. O addon não muda nenhuma opção do jogo. `/oleg teste` mostra o que o addon está enxergando.

## Fim da luta e versões

O registro de combate é proibido para addons no Forever; o top de dano e de cura vem do medidor do próprio jogo (`Fight.lua`), lido quando o grupo sai de combate. Lutas de menos de 10 segundos não contam.

O addon não acessa a internet. Ao entrar, ele diz a própria versão à guilda e ao grupo, e quem tem uma mais nova responde. Por isso o aviso só aparece depois que alguém por perto já atualizou.

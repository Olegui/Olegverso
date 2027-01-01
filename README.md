# Olegverso

**[English](#english)** · **[Português](#português)**

---

## English

A soundboard for **World of Warcraft: Forever**. Click a sound and everyone in your group or guild who has the addon and the same sound pack hears it too.

The addon has no sounds of its own: it needs a **sound pack**, which is a separate addon. It uses the language of your game, in every language WoW has.

### Features

- **Group or guild:** choose who hears you. Shift-click plays a sound only for you.
- **By person:** sounds are listed by who is speaking, with a search that ignores accents. A playing sound lights up.
- **More than one sound pack:** a column of icons separates them. Right-click an icon to change it or rename the pack, only for you, and drag it to change the order. The window reopens where you left it.
- **One sound at a time:** a new sound cuts the previous one. Stop also ends, for those who received it, the sound you sent.
- **Automatic sounds:** death, level up, combat, group invite, mana below a limit you choose, and health below 35%.
- **Soundpad:** up to 40 favorites and a search for any sound, in a small window that you can move, resize and fade (0% to 100%) when the mouse leaves it. Open it with the arrow button at the top of the window. Right-click a favorite to give it a key.
- **When you receive a sound:** a small window shows who sent it, how long is left and a button to stop it only for you. Move it or turn it off in the settings.
- **Volume:** turn the sounds up or down in the window, only for you, without touching the game's sound options.
- **Online:** a separate window lists who in your group and guild has the addon running right now, and their version. Hover over a name to see which packs that person uses and which of yours they do not have.
- **Your choice:** mute people, or turn off the group or the guild.
- **End of fight:** one sound for when you are the top damage and one for the top healing in your group, and the chat says who it was. Bosses only or every fight; on bosses it can also play for the group or raid.
- **What's new:** after an update, a window tells you what changed and lists the new sounds of your packs, with a button to listen. To see it again, `/ov novidades`.
- **New version:** the chat and the window tell you when someone in your guild or group already has a newer one. Sounds only play between people on 1.1.4 or newer.

No audio travels through the game: only the name of the sound does, and each player hears their own copy of the file.

### Installation

Download the latest version from **Releases** (or CurseForge), extract the `Olegverso` folder into `World of Warcraft\_forever_\Interface\AddOns\`, do the same with a sound pack, and restart the game. Open the window with the minimap button, `/ov`, `/oleg` or `/olegverso`.

### Make your own sound pack

Your sounds go in a sound pack, which is a small addon with two text files and a folder of `.ogg` files. No programming needed.

**1.** In `World of Warcraft\_forever_\Interface\AddOns\`, create a folder called `Olegverso_Friends` with a `Sounds` folder inside:

```
Olegverso_Friends\
    Olegverso_Friends.toc
    Pack.lua
    Sounds\
        ana-hello.ogg
        bob-laugh.ogg
```

**2.** Convert your sounds to `.ogg` (Audacity does it for free: File > Export). Use only lowercase letters, numbers and hyphens in the file names, without accents or spaces.

**3.** With Notepad, create `Olegverso_Friends.toc`. It needs the same name as the folder:

```
## Interface: 16001
## Title: Olegverso: Friends
## Version: 1.0.0
## Dependencies: Olegverso

Pack.lua
```

**4.** Create `Pack.lua`, with one line per sound: file name without `.ogg`, person or group, name on the screen, and length in seconds:

```
Olegverso.RegisterPack("friends", "Friends", "Interface\\AddOns\\Olegverso_Friends\\Sounds\\", {
  { "ana-hello", "Ana", "Hello", 1.5 },
  { "bob-laugh", "Bob", "Laugh", 2.0 },
})
```

**5.** Restart the game. Your pack shows up in the window.

**6.** Send the whole folder to your friends. They need the same pack to hear your sounds.

**If the pack does not show up:** check that Windows did not save the files as `Pack.lua.txt` or `.toc.txt`, and that the folder name is the same in all three places.

**Many sounds?** Download this repository, install [Node.js](https://nodejs.org) and [ffmpeg](https://ffmpeg.org), and run:

    node tools/pack.mjs "C:\Sounds\Friends" "Friends"

The pack is created next to the repository folder. Copy it to `AddOns`. A file called `Person - Phrase.mp3` becomes the sound "Phrase" under "Person"; people with a single sound go to "Outros" (others). It evens out the volume and makes the quieter copies for the lower half of the volume bar.

Only share sounds that you have the right to share, and ask people before using their voice.

---

## Português

Uma mesa de som para o **World of Warcraft: Forever**. Clique em um áudio e quem está no seu grupo ou na sua guilda, com o addon e o mesmo pacote de áudios, ouve também.

O addon não traz nenhum áudio: ele precisa de um **pacote de áudios**, que é um addon à parte. A janela usa o idioma do seu jogo, em todos os idiomas do WoW.

### Recursos

- **Grupo ou guilda:** escolha quem ouve. Shift + clique toca só para você.
- **Por pessoa:** os áudios são separados por quem fala, com busca que ignora acentos. O que está tocando acende.
- **Mais de um pacote de áudios:** uma coluna de ícones separa cada um. Clique com o botão direito para trocar o ícone ou renomear o pacote, só na sua tela, e arraste para mudar a ordem. A janela abre onde você parou.
- **Um áudio por vez:** o novo corta o anterior. O Parar também interrompe, em quem recebeu, o áudio que você mandou.
- **Sons automáticos:** morte, nível, combate, convite, e mana abaixo do limite que você escolher, ou vida abaixo de 35%.
- **Soundpad:** até 40 favoritos e uma busca de qualquer áudio, numa janela pequena, que você move, redimensiona e deixa mais transparente (de 0% a 100%) quando o mouse sai de cima. Abra pelo botão da seta, no alto da janela. Clique com o botão direito em um favorito para definir a tecla.
- **Ao receber um áudio:** uma mini janela mostra quem mandou, quanto falta e um botão para parar só para você. Mude o lugar dela ou desligue nas configurações.
- **Volume:** aumente ou abaixe os áudios na própria janela, só para você, sem mexer nas opções de som do jogo.
- **Online:** uma janela separada lista quem do grupo e da guilda está com o addon ligado agora, e a versão de cada um. Passe o mouse em um nome para ver os pacotes que a pessoa usa e quais dos seus ela não tem.
- **Você decide:** silencie pessoas ou desligue o grupo ou a guilda.
- **Fim da luta:** um som para quando você for o top de dano e outro para o top de cura do grupo, e o chat diz quem foi. Só em chefes ou em todos os combates; nos chefes, pode tocar também para o grupo ou a raid.
- **Novidades:** depois de atualizar, uma janela conta o que mudou e lista os áudios novos dos seus pacotes, com um botão para ouvir. Para ver de novo, `/ov novidades`.
- **Versão nova:** o addon avisa no chat e na janela quando alguém da guilda ou do grupo já tem uma mais nova. Os sons só tocam entre quem tem a 1.1.4 ou mais nova.

O áudio não viaja pelo jogo: só vai o nome do som, e cada um ouve o arquivo que tem.

### Instalação

Baixe a versão mais recente em **Releases** (ou no CurseForge), extraia a pasta `Olegverso` em `World of Warcraft\_forever_\Interface\AddOns\`, faça o mesmo com um pacote de áudios e reinicie o jogo. Abra a janela pelo botão no minimapa ou com `/ov`, `/oleg` ou `/olegverso`.

<a id="criar-um-pacote"></a>

### Criar um pacote de áudios

Os seus áudios entram em um pacote, que é um addon pequeno: dois arquivos de texto e uma pasta de arquivos `.ogg`. Não precisa saber programar.

**1.** Em `World of Warcraft\_forever_\Interface\AddOns\`, crie uma pasta chamada `Olegverso_Amigos`, com uma pasta `Sounds` dentro:

```
Olegverso_Amigos\
    Olegverso_Amigos.toc
    Pack.lua
    Sounds\
        ana-bom-dia.ogg
        beto-risada.ogg
```

**2.** Converta os áudios para `.ogg` (o Audacity faz isso de graça: Arquivo > Exportar). No nome do arquivo, use só letras minúsculas, números e hífen, sem acento nem espaço.

**3.** No Bloco de Notas, crie o `Olegverso_Amigos.toc`. Ele precisa ter o mesmo nome da pasta:

```
## Interface: 16001
## Title: Olegverso: Amigos
## Version: 1.0.0
## Dependencies: Olegverso

Pack.lua
```

**4.** Crie o `Pack.lua`, com uma linha por áudio: nome do arquivo sem `.ogg`, pessoa ou grupo, nome na tela e duração em segundos:

```
Olegverso.RegisterPack("amigos", "Amigos", "Interface\\AddOns\\Olegverso_Amigos\\Sounds\\", {
  { "ana-bom-dia", "Ana", "Bom dia", 1.5 },
  { "beto-risada", "Beto", "Risada", 2.0 },
})
```

**5.** Reinicie o jogo. O seu pacote aparece na janela.

**6.** Mande a pasta inteira para os amigos. Eles precisam do mesmo pacote para ouvir os seus áudios.

**Se o pacote não aparecer:** veja se o Windows não salvou os arquivos como `Pack.lua.txt` ou `.toc.txt`, e se o nome da pasta está igual nos três lugares.

**Muitos áudios?** Baixe este repositório, instale o [Node.js](https://nodejs.org) e o [ffmpeg](https://ffmpeg.org) e rode:

    node tools/pack.mjs "C:\Sounds\Amigos" "Amigos"

O pacote é criado ao lado da pasta do repositório. Copie para `AddOns`. O arquivo `Pessoa - Frase.mp3` vira o som "Frase" no grupo "Pessoa"; quem só tem um áudio vai para "Outros". Ele iguala o volume e cria as cópias mais baixas para a metade de baixo da barra. Renomear um arquivo depois muda só o nome na tela: os favoritos continuam valendo.

Compartilhe só áudios que você pode compartilhar, e peça permissão antes de usar a voz de alguém.

### Arte

A janela usa as texturas de `Art/`, com as coordenadas em `Art.lua`. As duas saem de `tools/make_skin.py`; prompts e origem em `docs/art-prompts.md`.

### Mana em x% e vida baixa

O jogo esconde os dois valores dos addons (`Vitals.lua` explica cada caminho). A mana é lida quando o jogo deixa e estimada quando não. A vida usa o aviso vermelho do jogo, fixo em 35%. O addon não muda nenhuma opção do jogo. `/oleg teste` mostra o que o addon está enxergando.

## Fim da luta e versões

O registro de combate é proibido para addons no Forever; o top de dano e de cura vem do medidor do próprio jogo (`Fight.lua`), lido quando o grupo sai de combate. Lutas de menos de 10 segundos não contam.

O addon não acessa a internet. Ao entrar, ele diz a própria versão à guilda e ao grupo, e quem tem uma mais nova responde. Por isso o aviso só aparece depois que alguém por perto já atualizou.

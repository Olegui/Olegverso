## English

**Olegverso** is a soundboard for World of Warcraft: Forever. Click a sound and everyone in your group or guild who has the addon and the same sound pack hears it at the same time.

The addon uses the language of your game, in every language WoW has. Sound packs can be in any language, and you can make your own.

### Getting started

1. Install Olegverso and at least one sound pack. The addon has no sounds of its own.
2. Restart the game. `/reload` is not enough for new sound files.
3. Open the window with the minimap button or `/ov`.
4. Next to **Who hears it**, pick **Only me**, **Group** or **Guild**.
5. Click a sound. Shift-click always plays it only for you.

**Sound packs:** [Olegverso: Olegverso](https://www.curseforge.com/wow/addons/olegverso-olegverso) has 321 memes and sound effects, mostly in Portuguese, with strong language.

### What it does

- **Soundpad:** a small window with up to 40 favorites and a search. Move it, resize it, and let it fade when the mouse leaves. Each favorite can have its own key.
- **Automatic sounds:** when you die, level up, enter combat, get a group invite, run low on mana or health, or finish a fight as top damage or top healing.
- **Several packs at once:** each pack gets an icon. Drag to reorder, right-click to rename it or change the icon.
- **Volume:** only for you, without touching the game's sound options.
- **You are in control:** stop a sound, mute a person, or turn off the group or the guild.
- **Who is online:** see who in your group and guild has the addon running, and which version.

### Use your own sounds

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

**Many sounds?** The generator on [GitHub](https://github.com/Olegui/Olegverso#make-your-own-sound-pack) builds the pack from a folder of MP3s, evens out the volume, and makes the quieter copies that the lower half of the volume bar needs.

Only share sounds that you have the right to share, and ask people before using their voice.

### Common questions

**My friend hears nothing.** You both need the addon and the same pack. Check the target (**Group** or **Guild**), and restart the game after installing or updating.

**Does it send audio through the game?** No. Only the name of the sound is sent, and each player hears their own copy.

**It goes silent when I Alt+Tab.** Turn on **Play with the game in the background** in **Settings**, under **General**.

---

## Português

O **Olegverso** é uma mesa de som para o World of Warcraft: Forever. Clique em um áudio e quem está no seu grupo ou na sua guilda, com o addon e o mesmo pacote de áudios, ouve na mesma hora.

### Como começar

1. Instale o Olegverso e pelo menos um pacote de áudios. O addon não traz nenhum áudio.
2. Reinicie o jogo. O `/reload` não basta para áudios novos.
3. Abra a janela pelo botão no minimapa ou com `/ov`.
4. Em **Quem ouve**, escolha **Só eu**, **Grupo** ou **Guilda**.
5. Clique em um áudio. Shift + clique sempre toca só para você.

**Pacotes de áudios:** o [Olegverso: Olegverso](https://www.curseforge.com/wow/addons/olegverso-olegverso) tem 321 memes e efeitos sonoros. Tem palavrão.

### O que ele faz

- **Soundpad:** uma janela pequena com até 40 favoritos e busca. Mova, mude o tamanho e deixe mais transparente quando o mouse sai de cima. Cada favorito pode ter uma tecla.
- **Sons automáticos:** ao morrer, subir de nível, entrar em combate, ser convidado para um grupo, ficar com pouca mana ou vida, ou terminar a luta como top de dano ou de cura.
- **Vários pacotes juntos:** cada um tem um ícone. Arraste para mudar a ordem e clique com o botão direito para renomear ou trocar o ícone.
- **Volume:** só para você, sem mexer nas opções de som do jogo.
- **Você decide:** pare um áudio, silencie uma pessoa ou desligue o grupo ou a guilda.
- **Quem está online:** veja quem do grupo e da guilda está com o addon ligado, e em qual versão.

### Use os seus próprios áudios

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

**Muitos áudios?** O gerador no [GitHub](https://github.com/Olegui/Olegverso#criar-um-pacote) monta o pacote a partir de uma pasta de MP3, iguala o volume e cria as cópias mais baixas que a metade de baixo da barra de volume precisa.

Compartilhe só áudios que você pode compartilhar, e peça permissão antes de usar a voz de alguém.

### Dúvidas comuns

**Meu amigo não ouve nada.** Os dois precisam do addon e do mesmo pacote. Confira se está em **Grupo** ou **Guilda** e reinicie o jogo depois de instalar ou atualizar.

**O áudio viaja pelo jogo?** Não. Só vai o nome do som, e cada um ouve o arquivo que tem.

**O som some no Alt+Tab.** Marque **Tocar com o jogo em segundo plano** em **Configurações**, na parte **Geral**.

# Olegverso

**[English](#english)** · **[Português](#português)**

---

## English

A soundboard for **World of Warcraft: Forever**. Click a sound and everyone in your group or guild who has the addon and the same sound pack hears it too.

The addon has no sounds of its own: it needs a **sound pack**, which is a separate addon. The window is in Portuguese.

### Features

- **Group or guild:** choose who hears you. Shift-click plays a sound only for you.
- **By person:** sounds are listed by who is speaking, with a search that ignores accents. A playing sound lights up.
- **10 favorites:** right-click one to give it a key.
- **One sound at a time:** a new sound cuts the previous one. Stop also ends, for those who received it, the sound you sent.
- **Automatic sounds:** death, level up, combat, group invite, and mana or health below a limit you choose.
- **Your choice:** mute people, or turn off the group or the guild.

No audio travels through the game: only the name of the sound does, and each player hears their own copy of the file.

### Installation

Download the latest version from **Releases** (or CurseForge), extract the `Olegverso` folder into `World of Warcraft\_forever_\Interface\AddOns\`, do the same with a sound pack, and restart the game. Open the window with `/olegverso` or `/oleg`.

---

## Português

Uma mesa de som para o **World of Warcraft: Forever**. Clique em um áudio e quem está no seu grupo ou na sua guilda, com o addon e o mesmo pacote de áudios, ouve também.

O addon não traz nenhum áudio: ele precisa de um **pacote de áudios**, que é um addon à parte.

### Recursos

- **Grupo ou guilda:** escolha quem ouve. Shift + clique toca só para você.
- **Por pessoa:** os áudios são separados por quem fala, com busca que ignora acentos. O que está tocando acende.
- **10 favoritos:** clique com o botão direito em um deles para definir a tecla.
- **Um áudio por vez:** o novo corta o anterior. O Parar também interrompe, em quem recebeu, o áudio que você mandou.
- **Sons automáticos:** morte, nível, combate, convite, e mana ou vida abaixo do limite que você escolher.
- **Você decide:** silencie pessoas ou desligue o grupo ou a guilda.

O áudio não viaja pelo jogo: só vai o nome do som, e cada um ouve o arquivo que tem.

### Instalação

Baixe a versão mais recente em **Releases** (ou no CurseForge), extraia a pasta `Olegverso` em `World of Warcraft\_forever_\Interface\AddOns\`, faça o mesmo com um pacote de áudios e reinicie o jogo. Abra a janela com `/olegverso` ou `/oleg`.

### Criar um pacote de áudios

    pwsh tools/build.ps1 -Audios "C:\Audios\Contrato" -Guilda "Contrato"

Precisa de ffmpeg, node e luajit. O pacote é criado ao lado da pasta do addon (`Olegverso_contrato`), e o script testa, instala no jogo e deixa os zips em `dist/`. Pacotes novos ainda pedem ajuste no `tools/test.lua`, que confere o Contrato.

O arquivo `Pessoa - Frase.mp3` vira o som "Frase" no grupo "Pessoa". Renomear um arquivo cria outro som: favoritos e quem ainda tem o pacote antigo deixam de encontrá-lo.

### Arte

A janela usa as texturas de `Art/`, com as coordenadas em `Art.lua`. As duas saem de `tools/make_skin.py`; prompts e origem em `docs/art-prompts.md`.

### Mana e vida em x%

O jogo esconde os dois valores dos addons (`Vitals.lua` explica cada caminho). A mana é lida quando o jogo deixa e estimada quando não. A vida usa o alerta sonoro de vida do próprio jogo, com limites de 10 em 10%, ou o aviso vermelho de 35%. `/oleg teste` mostra o que o addon está enxergando.

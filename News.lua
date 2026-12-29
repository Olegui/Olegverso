-- O que mudou nesta versão, para quem atualiza: aparece uma vez, ao entrar no jogo. Trocar a cada versão;
-- o tools/test.lua confere se o número é o do .toc.
local _, ns = ...
ns.NEWS = {
  version = "1.3.1",
  { "Nomes alinhados no soundpad", "O nome dos favoritos sem tecla agora fica no meio do botão." },
  { "Soundpad", "Os seus favoritos numa janela pequena, com a opacidade que você escolher. Abra pelo botão ao lado do fechar." },
  { "Até 40 favoritos", "Botão direito em um áudio para marcar como favorito, e em um favorito do soundpad para definir a tecla." },
  { "Sons automáticos esperam a vez", "Mana, nível, morte e os outros não cortam mais o áudio que outra pessoa mandou." },
  { "Mana baixa do healer", "Em masmorra, o grupo agora ouve mesmo sem funções definidas, se você for de uma classe que cura." },
}

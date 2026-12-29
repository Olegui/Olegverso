-- O que mudou nesta versão, para quem atualiza: aparece uma vez, ao entrar no jogo. Trocar a cada versão;
-- o tools/test.lua confere se o número é o do .toc.
local _, ns = ...
ns.NEWS = {
  version = "1.3.4",
  { "O áudio não some mais", "Sair da janela do jogo no meio de um áudio não deixa mais ele mudo. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano." },
  { "Uma coluna para os pacotes", "Com mais de um pacote de áudios, cada um tem o seu ícone. Botão direito para trocar o ícone ou o nome, e arraste para mudar a ordem." },
  { "Abre onde você parou", "A janela volta no mesmo pacote e no mesmo grupo, mesmo depois de sair do jogo." },
  { "Quem ouve, também no soundpad", "Escolha entre Só eu, Grupo e Guilda sem abrir a janela. Trocar para grupo ou guilda pede confirmação." },
  { "Soundpad", "Até 40 favoritos numa janela pequena, com a opacidade que você escolher. Abra pelo botão ao lado do fechar." },
}

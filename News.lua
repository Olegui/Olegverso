-- O que mudou nesta versão, para quem atualiza: aparece uma vez, ao entrar no jogo. Trocar a cada versão;
-- o tools/test.lua confere se o número é o do .toc.
local _, ns = ...
ns.NEWS = {
  version = "1.3.5",
  { "Busca no soundpad", "Digite para achar qualquer áudio, de todos os pacotes. Sem busca, ficam só os favoritos." },
  { "Soundpad do seu jeito", "A engrenagem abre as configurações dele. A opacidade vai de 0% a 100%: em 0%, ele aparece quando o mouse passa em cima." },
  { "O áudio não some mais", "Sair da janela do jogo no meio de um áudio não deixa mais ele mudo. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano." },
  { "Uma coluna para os pacotes", "Com mais de um pacote de áudios, cada um tem o seu ícone. Botão direito para trocar o ícone ou o nome, e arraste para mudar a ordem." },
  { "Abre onde você parou", "A janela volta no mesmo pacote e no mesmo grupo, mesmo depois de sair do jogo." },
}

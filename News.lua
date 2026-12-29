-- O que mudou nesta versão, para quem atualiza: aparece uma vez, ao entrar no jogo. Trocar a cada versão;
-- o tools/test.lua confere se o número é o do .toc.
local _, ns = ...
ns.NEWS = {
  version = "1.3.6",
  { "Áudio com o jogo em segundo plano", "Para ouvir os áudios mesmo em outra janela (Alt+Tab), marque \"Tocar com o jogo em segundo plano\" em Configurações, na parte Geral." },
  { "Versão e atualizações", "O rodapé mostra a sua versão e avisa quando alguém do grupo ou da guilda já tem uma mais nova. O botão ao lado do fechar abre estas notas." },
  { "Busca no soundpad", "Digite para achar qualquer áudio, de todos os pacotes. Sem busca, ficam só os favoritos." },
  { "Soundpad do seu jeito", "A engrenagem abre as configurações dele. A opacidade vai de 0% a 100%: em 0%, ele aparece quando o mouse passa em cima." },
  { "O áudio não some mais", "Sair da janela do jogo no meio de um áudio não deixa mais ele mudo. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano." },
}

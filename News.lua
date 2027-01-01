-- O que mudou nesta versão, para quem atualiza: aparece uma vez, ao entrar no jogo. Trocar a cada versão;
-- o tools/test.lua confere se o número é o do .toc.
local _, ns = ...
local L = ns.L
ns.NEWS = {
  version = "1.3.8",
  { L["Quem usa cada pacote"], L["Em Online, passe o mouse no nome da pessoa para ver os pacotes que ela usa e os seus que ela não tem. Ela também precisa da 1.3.8."] },
  { L["Áudios novos nas notas"], L["Quando um pacote é atualizado, os áudios novos dele aparecem no alto destas notas, com um botão para ouvir. Só você ouve."] },
  { L["No idioma do seu jogo"], L["O Olegverso agora aparece no idioma do jogo, em todos os idiomas do WoW. Os nomes dos áudios continuam como o autor do pacote escreveu."] },
  { L["Áudio com o jogo em segundo plano"], L["Para ouvir os áudios mesmo em outra janela (Alt+Tab), marque \"Tocar com o jogo em segundo plano\" em Configurações, na parte Geral."] },
  { L["Versão e atualizações"], L["O rodapé mostra a sua versão e avisa quando alguém do grupo ou da guilda já tem uma mais nova. O botão ao lado do fechar abre estas notas."] },
  { L["Busca no soundpad"], L["Digite para achar qualquer áudio, de todos os pacotes. Sem busca, ficam só os favoritos."] },
  { L["Soundpad do seu jeito"], L["A engrenagem abre as configurações dele. A opacidade vai de 0% a 100%: em 0%, ele aparece quando o mouse passa em cima."] },
  { L["O áudio não some mais"], L["Sair da janela do jogo no meio de um áudio não deixa mais ele mudo. Enquanto ele toca, os outros sons do jogo também tocam em segundo plano."] },
}

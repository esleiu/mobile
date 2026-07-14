# Relatorio - Comunicacao segura com API REST e JWT

## Contexto e implementacao

O projeto Quem e o Impostor foi ampliado com uma API em Django REST Framework e
SimpleJWT, seguindo o contrato apresentado nos exemplos do professor. O login e
realizado por `POST /api/token/` com `username` e `password`. A resposta JSON
fornece `access` e `refresh`. O aplicativo armazena somente o access token e o
recupera para consultar `GET /api/categorias/` com o cabecalho `Authorization:
Bearer <token>`. A lista apresenta id, nome e palavras de cada categoria.

O cliente diferencia servidor indisponivel, timeout, credenciais invalidas,
token expirado, JSON invalido e falhas de leitura ou gravacao segura. Uma
resposta 401 remove o token e devolve o usuario automaticamente ao login.

## Flutter Secure Storage

O JWT representa uma credencial temporaria e permite acessar recursos em nome
do usuario. Por isso ele e salvo com `flutter_secure_storage`, que utiliza os
mecanismos protegidos do sistema operacional, como Keychain no iOS e
Keystore/armazenamento cifrado no Android. O token nao aparece na interface nem
e enviado a logs. No logout ou em uma resposta 401, ele e removido.

## SharedPreferences

SharedPreferences e adequado para valores simples e nao sensiveis, como tema,
opcoes de interface, ultimos jogadores, historico da partida ou ultima busca.
Esses dados podem ficar acessiveis em arquivos de preferencias e nao devem ser
tratados como um cofre de credenciais. Assim, o projeto mantem preferencia de
tema e dados do jogo nesse mecanismo, mas nunca armazena nele o JWT ou a senha.

## HTTPS e dados em transito

HTTPS usa TLS para oferecer confidencialidade, integridade e autenticacao do
servidor durante o transporte. Isso reduz o risco de leitura e alteracao das
credenciais e do token por terceiros na rede. O HTTP atual e permitido apenas
no debug local. A variante Android release bloqueia trafego sem criptografia e
a configuracao de producao exige URL `https://`, proxy TLS confiavel, segredo
Django forte e redirecionamento para HTTPS.

## Analise do pacote Encrypt

Nao ha necessidade de adicionar Encrypt neste projeto. HTTPS ja protege os
dados em transito e flutter_secure_storage protege o token em repouso. Uma
camada de criptografia no nivel da aplicacao seria justificavel para dados com
sigilo ponta a ponta, campos que precisem continuar cifrados no proprio servidor
ou arquivos que saiam do armazenamento seguro.

Vantagens: defesa adicional em cenarios especificos e reducao de exposicao do
conteudo a intermediarios autorizados. Desvantagens: gerenciamento e rotacao de
chaves, risco de chave embutida no aplicativo, maior complexidade, impacto em
desempenho e dificuldade de busca e depuracao. Sem um requisito ponta a ponta,
usar Encrypt duplicaria protecoes existentes e poderia criar uma falsa sensacao
de seguranca.

## Principais dificuldades

- Compatibilizar o contrato SimpleJWT do professor com o modelo de categorias
  do jogo.
- Distinguir erros de rede, timeout, autenticacao, JSON e armazenamento seguro
  sem mostrar dados sensiveis.
- Garantir que qualquer 401 limpe a sessao antes do redirecionamento.
- Permitir HTTP somente no desenvolvimento sem enfraquecer a compilacao release.
- Preservar SharedPreferences para preferencias enquanto o JWT usa outro meio.

## Validacao e conclusao

Foram criados testes Django para credenciais invalidas, emissao do par JWT,
consulta protegida e token invalido. No Flutter, os testes comprovam a leitura
da resposta SimpleJWT, o envio do Bearer token, a desserializacao dos tres
atributos, o tratamento de JSON invalido e a remocao da sessao em 401. A analise
estatica do Flutter e os testes dos dois projetos foram executados sem erros.

Referencia didatica: graconlima/DDM-HIBRIDO-2026.1 e graconlima/biblioteca,
branch aut_jwt.

# Relatório - Persistência local com SQLite

## Funcionalidades persistidas

O histórico de partidas do jogo Quem é o Impostor passou a utilizar SQLite por
meio do pacote sqflite. Cada rodada finalizada é inserida automaticamente no
banco e continua disponível depois de encerrar e abrir novamente o aplicativo.
A tela Histórico SQLite também permite inserir registros manualmente, listar,
editar observações e demais campos, favoritar, excluir individualmente, limpar
o histórico e pesquisar localmente.

## Justificativa da entidade

Partida foi escolhida porque representa um evento relevante do domínio e possui
valor após o fim da execução. O usuário pode consultar quem participou, a
categoria, a palavra secreta, o impostor e a data, além de registrar observações
e favoritos. Preferências simples continuam no SharedPreferences, enquanto o
histórico estruturado e consultável fica no SQLite.

## Estrutura do banco

Banco `impostor95.db`, tabela `partidas`:

- `id`: INTEGER, chave primária autoincremento;
- `jogadores`: TEXT, lista convertida para JSON;
- `categoria`, `palavra` e `impostor`: TEXT obrigatório;
- `data`: TEXT em ISO 8601;
- `observacao`: TEXT;
- `favorito`: INTEGER, usando 0 ou 1.

O modelo Partida possui `toMap()` e `fromMap()`. O banco e a tabela são criados
automaticamente no primeiro acesso. Todas as operações usam Future, async e
await.

## CRUD e busca

- Inserção: ao finalizar uma rodada ou pelo formulário do histórico;
- Listagem: consulta ordenada por data e id;
- Atualização: edição do formulário ou alternância de favorito;
- Exclusão: remoção individual ou limpeza total;
- Busca: consulta SQL com `LOWER(campo) LIKE ?` sobre categoria, palavra,
  impostor, jogadores e observação, combinável com filtro de favoritos.

O histórico legado em SharedPreferences é migrado uma única vez para evitar
perda dos dados já existentes.

## Validação

Testes automatizados verificam criação da tabela, mapeamento do modelo, CRUD,
busca SQL, filtro e migração. A análise estática não encontrou problemas e o
aplicativo compilou com a integração nativa do sqflite.

Referência didática: exemplo `exemplos_sqflite.dart` do repositório
`graconlima/DDM-HIBRIDO-2026.1`.

# Relatorio - Implementacao de Estado Global

## Abordagem escolhida

Foi escolhido o `Provider + ChangeNotifier` para implementar o estado global da aplicacao. A ideia foi comparar uma tela simples usando `setState` com outra versao usando um estado compartilhado.

## Justificativa da escolha

Essa abordagem foi escolhida por ser mais simples e direta para este projeto, alem de facilitar a integracao com uma aplicacao ja existente. O `Provider` tambem deixa facil mostrar a diferenca entre estado local e estado global. Em comparacao, `Cubit` exigiria uma estrutura mais robusta e `MobX` dependeria de geracao de codigo.

## Principal dificuldade encontrada

A principal dificuldade foi entender e reorganizar a logica que antes ficava dentro da propria tela com `setState`. Na versao com `Provider`, essa logica passou para uma classe separada, chamada `GlobalStateDemoStore`, deixando mais clara a divisao entre logica e interface.

## Vantagem percebida sobre o setState

A principal vantagem foi a possibilidade de compartilhar o mesmo estado entre widgets e telas diferentes. Assim, quando o estado muda, as partes da interface que dependem dele sao atualizadas automaticamente. Isso deixa o codigo mais organizado e evita repetir a mesma logica em varios widgets.

## Comparacao entre antes e depois

Na versao com `setState`, o estado fica local a propria tela. Ele funciona enquanto a tela esta aberta, mas nao fica naturalmente compartilhado com outras telas. Ja na versao com `Provider + ChangeNotifier`, o estado fica em uma classe separada e pode ser acessado por mais de um widget ou tela ao mesmo tempo.

Na pratica, a versao "Antes com setState" mostra o controle local de rodadas, modo e jogadores marcados. A versao "Atividade de Estado Global" mostra a mesma ideia usando `Provider`, permitindo que a tela principal e a segunda tela reativa usem o mesmo estado compartilhado.

## Prints utilizados

Foram utilizados prints da tela "Antes com setState" e da tela "Atividade de Estado Global". O primeiro print mostra o estado sendo controlado localmente dentro da tela. O segundo print mostra o estado global com `Provider + ChangeNotifier`, evidenciando que mais de um ponto da interface reage as mesmas mudancas.

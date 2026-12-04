# Referência para integração futura (fora de uso)

Esta pasta **não faz parte do aplicativo**: nada aqui é compilado.

- `api.dart.txt` é o cliente HTTP da versão anterior, que conversava com o `servidor.ps1`
  (pasta `GestaoContratos/`): endereço do servidor, token no cabeçalho `X-Sessao` e erros 401.
  Foi renomeado para `.txt` para o Flutter ignorá-lo.

O protótipo atual é um **ambiente de demonstração** com dados fictícios
(`lib/demo/repositorio_ficticio.dart`). Uma integração com um servidor real, quando for
pedida, será uma nova implementação de `Repositorio` (`lib/core/repositorio.dart`),
que também exige devolver ao app o pacote `http`, a permissão `INTERNET` do Android
e as exceções de rede do iOS.

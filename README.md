# Gestão de Contratos — App

[![Testes](https://github.com/GuilhermeAlfeu/gestao-contratos-app/actions/workflows/testes.yml/badge.svg)](https://github.com/GuilhermeAlfeu/gestao-contratos-app/actions/workflows/testes.yml)

**[▶ Testar a demonstração online](https://guilhermealfeu.github.io/gestao-contratos-app/)**: roda no navegador, com dados fictícios. Também há uma [versão com as cores do sistema web](https://guilhermealfeu.github.io/gestao-contratos-app/tema-web/).

Aplicativo mobile, feito em **Flutter**, para escritórios de contabilidade controlarem os contratos de prestação de serviço dos seus clientes: honorários mensais, vigência, aviso prévio, renovação, reajustes e histórico, com alertas de prazo e relatórios.

É a versão mobile do sistema de contratos, feita em parceria com [Yan Pablo](https://github.com/yanpablo-dev): eu desenvolvi o app e ele, o sistema web.

## Telas

| Login | Painel | Contratos | Vencimentos e reajustes |
|---|---|---|---|
| <img src="docs/telas/login.png" width="200" alt="Login"> | <img src="docs/telas/painel.png" width="200" alt="Painel"> | <img src="docs/telas/contratos.png" width="200" alt="Contratos"> | <img src="docs/telas/prazos.png" width="200" alt="Vencimentos e reajustes"> |

## Funcionalidades

- Login com perfis de acesso (administrador, operador e somente consulta) e troca de senha obrigatória no primeiro acesso
- Cadastro de clientes e contratos, com serviços, honorários e vigência
- Alertas de vencimento, aviso prévio e reajuste
- Relatórios
- Módulos de conciliação, modelos de documentos e administração de usuários
- Tema claro e escuro

## Ambiente de demonstração

Esta versão roda **sem servidor**: todos os dados são **fictícios** e gerados no próprio aparelho (`lib/demo/`). Empresas, pessoas, CPFs, CNPJs e valores são inventados.

Usuários de teste: `admin`, `operador`, `consulta` e `novo`, todos com a senha `demo123`.

## Como rodar

```bash
flutter pub get
flutter run
```

## Testes

```bash
flutter analyze
flutter test
```

## Tecnologias

Flutter · Dart · shared_preferences · intl

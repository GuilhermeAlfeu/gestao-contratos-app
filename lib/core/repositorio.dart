/// Fonte de dados do aplicativo.
///
/// Hoje só existe o [RepositorioFicticio] (dados de demonstração no próprio aparelho).
/// Uma integração futura com um servidor real será outra implementação desta interface,
/// sem mudar as telas.
///
/// Os mapas seguem o formato JSON dos modelos em `models.dart`.
/// Erros de regra de negócio são lançados como `ApiErro` (`erros.dart`).
abstract class Repositorio {
  Future<void> iniciar();

  /// Há uma sessão aberta (o usuário não precisa entrar de novo).
  bool get temSessao;

  String get usuarioLembrado;
  Future<void> lembrarUsuario(String login);

  Future<void> entrar(String login, String senha);
  Future<void> sair();

  /// Tudo o que as telas usam: `usuario, clientes, contratos, usuarios, config, servidor`.
  Future<Map<String, dynamic>> dados();

  Future<void> trocarSenha(String atual, String nova);

  /// Cria (sem `id`) ou altera (com `id`) um registro de `clientes` ou `contratos`.
  /// Em contratos, `_evento` define o texto do histórico. Devolve o registro salvo.
  Future<Map<String, dynamic>> salvar(String colecao, Map<String, dynamic> dados);

  Future<void> excluir(String colecao, int id);

  /// Registros dos demais módulos (pastas, assinaturas, cobrança, D&N…), em `dados()['modulos'][colecao]`.
  /// `_evento` define o texto do histórico; `_rotulo` nomeia o módulo no registro de atividades.
  Future<Map<String, dynamic>> salvarRegistro(String colecao, Map<String, dynamic> dados);
  Future<void> excluirRegistro(String colecao, int id);

  /// Administração (só perfil admin).
  Future<void> salvarConfig(Map<String, dynamic> config);
  Future<Map<String, dynamic>> salvarUsuario(Map<String, dynamic> dados);

  /// Apaga tudo e volta aos dados de exemplo (só no ambiente de demonstração).
  Future<void> restaurarExemplo();
}

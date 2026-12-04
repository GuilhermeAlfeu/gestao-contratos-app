/// Erro de regra de negócio, com mensagem em português para mostrar ao usuário.
class ApiErro implements Exception {
  final String mensagem;
  final int status;
  ApiErro(this.mensagem, [this.status = 0]);
  @override
  String toString() => mensagem;
}

class SessaoExpirada extends ApiErro {
  SessaoExpirada() : super('Sua sessão expirou. Entre novamente.', 401);
}

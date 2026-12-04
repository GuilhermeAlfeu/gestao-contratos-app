// Definição de cada módulo do protótipo (todos com dados e operações FICTÍCIOS).
// Organização igual à do sistema do escritório: Visão geral, Documentos, Financeiro e D&N Express.

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/util.dart';
import '../ui/widgets.dart';
import 'modelos.dart';
import 'modulo.dart';

const gVisao = 'Visão geral', gDocs = 'Documentos', gFin = 'Financeiro', gDn = 'D&N Express';

String _s(dynamic v) => v == null ? '' : '$v';
double _n(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
String _quando(Map<String, dynamic> r, String campo) => _s(r[campo]).isEmpty ? '' : data(_s(r[campo]));
String _juntar(List<String> l) => l.where((e) => e.isNotEmpty).join(' · ');

/// Ação que só troca a situação (e opcionalmente outros campos).
Acao _passo(Modulo Function() m, String rotulo, IconData icone, List<String> de, String para,
        {String? evento, Map<String, dynamic> Function(Map<String, dynamic>)? extras, bool principal = false, String? confirmarTexto}) =>
    Acao(rotulo, icone, (r) => de.contains(r['situacao']), (context, r) async {
      if (confirmarTexto != null && !await confirmar(context, rotulo, confirmarTexto, ok: rotulo)) return;
      if (!context.mounted) return;
      await m().alterar(context, r, {'situacao': para, ...?extras?.call(r)}, evento ?? "Situação alterada de '${r['situacao']}' para '$para'");
    }, principal: principal);

// ================================================================ VISÃO GERAL
final Modulo modPastas = Modulo(
  colecao: 'arquivos',
  titulo: 'Pastas',
  singular: 'Arquivo',
  descricao: 'Arquivos simulados da pasta de contratos, com a empresa identificada e a ação sugerida. '
      'Mover para "Contratos Encerrados" fica registrado em Movimentações e pode ser desfeito.',
  grupo: gVisao,
  icone: Icons.folder_outlined,
  campoSituacao: 'classificacao',
  situacoes: const ['Nossa', 'Encerrada no Contask', 'Não é nossa', 'Revisar', 'Modelo', 'Restaurar'],
  podeCriar: false,
  campos: const [
    Campo('nome', 'Arquivo', obrigatorio: true),
    Campo('pasta', 'Subpasta'),
    Campo('local', 'Local', tipo: TipoCampo.opcao, opcoes: ['Ativos', 'Encerrados'], editavel: false),
    Campo('empresa', 'Empresa identificada', tipo: TipoCampo.empresa),
    Campo('motivo', 'Como foi identificada'),
    Campo('dataArquivo', 'Data do arquivo', tipo: TipoCampo.data),
    Campo('tamanhoKb', 'Tamanho (KB)', tipo: TipoCampo.inteiro),
    Campo('classificacao', 'Classificação', tipo: TipoCampo.opcao, opcoes: ['Nossa', 'Encerrada no Contask', 'Não é nossa', 'Revisar', 'Modelo', 'Restaurar']),
  ],
  tituloDe: (r) => _s(r['nome']),
  subtituloDe: (r) => _juntar(['${r['local']}/${r['pasta']}', _s(r['empresa']), _quando(r, 'dataArquivo')]),
  pendentes: (l) => l.where((r) => _sugereMover(r) || r['classificacao'] == 'Revisar' || _sugereRestaurar(r)).length,
  topo: (context, itens) {
    final mover = itens.where(_sugereMover).toList();
    return Resumo([
      ('Arquivos', '${itens.length}'),
      ('Em Encerrados', '${itens.where((r) => r['local'] == 'Encerrados').length}'),
      ('A mover', '${mover.length}'),
      ('Revisar', '${itens.where((r) => r['classificacao'] == 'Revisar').length}'),
    ], botoes: [
      if (podeEditarDados && mover.isNotEmpty)
        FilledButton.icon(
          onPressed: _movendo
              ? null
              : () async {
                  if (!await confirmar(context, 'Mover sugeridos', 'Mover ${mover.length} arquivo(s) para "Contratos Encerrados"? Cada movimento pode ser desfeito em Movimentações.', ok: 'Mover')) {
                    return;
                  }
                  _movendo = true;
                  try {
                    for (final r in mover) {
                      await _mover(r, 'Encerrados');
                    }
                    if (context.mounted) avisar(context, '${mover.length} arquivo(s) movido(s) (simulado).');
                  } catch (e) {
                    if (context.mounted) avisar(context, mensagemErro(e), erro: true);
                  } finally {
                    _movendo = false;
                  }
                },
          icon: const Icon(Icons.drive_file_move_outline, size: 18),
          label: Text('Mover os ${mover.length} sugeridos'),
        ),
      OutlinedButton.icon(
        onPressed: () => avisar(context, 'Análise simulada: nenhum arquivo novo encontrado.'),
        icon: const Icon(Icons.refresh, size: 18),
        label: const Text('Reanalisar pastas'),
      ),
    ]);
  },
  acoes: [
    Acao('Mover para Encerrados', Icons.drive_file_move_outline, (r) => r['local'] == 'Ativos', (context, r) async {
      await _mover(r, 'Encerrados');
      if (context.mounted) avisar(context, 'Arquivo movido para Contratos Encerrados (simulado).');
    }, principal: true),
    Acao('Restaurar para Ativos', Icons.undo, (r) => r['local'] == 'Encerrados', (context, r) async {
      await _mover(r, 'Ativos');
      if (context.mounted) avisar(context, 'Arquivo restaurado (simulado).');
    }),
    Acao('Marcar como nossa', Icons.check_circle_outline, (r) => r['classificacao'] != 'Nossa', (context, r) => modPastas.alterar(context, r, {'classificacao': 'Nossa'}, 'Marcado como "Nossa" manualmente')),
    Acao('Não é nossa', Icons.block, (r) => r['classificacao'] == 'Revisar', (context, r) => modPastas.alterar(context, r, {'classificacao': 'Não é nossa'}, 'Marcado como "Não é nossa" manualmente')),
    Acao('Marcar como modelo', Icons.description_outlined, (r) => r['classificacao'] == 'Revisar', (context, r) => modPastas.alterar(context, r, {'classificacao': 'Modelo'}, 'Marcado como modelo')),
  ],
);

/// Evita disparar "mover sugeridos" duas vezes enquanto a primeira ainda roda.
bool _movendo = false;

bool _sugereMover(Map<String, dynamic> r) => r['local'] == 'Ativos' && (r['classificacao'] == 'Encerrada no Contask' || r['classificacao'] == 'Não é nossa');
bool _sugereRestaurar(Map<String, dynamic> r) => r['local'] == 'Encerrados' && r['classificacao'] == 'Restaurar';

Future<void> _mover(Map<String, dynamic> r, String para) async {
  final de = _s(r['local']);
  await app.salvarRegistro('arquivos', {...r, 'local': para, if (para == 'Ativos' && r['classificacao'] == 'Restaurar') 'classificacao': 'Nossa'},
      evento: para == 'Encerrados' ? 'Movido para Contratos Encerrados' : 'Restaurado para a pasta ativa', rotulo: 'Pastas');
  await app.salvarRegistro(
    'movimentacoes',
    {
      'acao': para == 'Encerrados' ? 'Encerrar' : 'Restaurar',
      'arquivo': r['nome'],
      'arquivoId': r['id'],
      'empresa': r['empresa'],
      'de': '$de/${r['pasta']}',
      'para': '$para/${r['pasta']}',
      'situacao': 'Concluída',
    },
    evento: para == 'Encerrados' ? 'Arquivo movido para Contratos Encerrados' : 'Arquivo restaurado para a pasta ativa',
    rotulo: 'Movimentações',
  );
}

final Modulo modMovimentacoes = Modulo(
  colecao: 'movimentacoes',
  titulo: 'Movimentações',
  singular: 'Movimentação',
  descricao: 'Tudo o que foi movido entre as pastas (simulado). Qualquer movimentação pode ser desfeita.',
  grupo: gVisao,
  icone: Icons.swap_horiz,
  podeCriar: false,
  podeEditar: false,
  podeExcluir: false,
  situacoes: const ['Concluída', 'Desfeita'],
  campos: const [
    Campo('acao', 'Ação'),
    Campo('arquivo', 'Arquivo'),
    Campo('empresa', 'Empresa'),
    Campo('de', 'De'),
    Campo('para', 'Para'),
    Campo('situacao', 'Situação'),
  ],
  tituloDe: (r) => '${r['acao']}: ${r['arquivo']}',
  subtituloDe: (r) => _juntar(['${r['de']} → ${r['para']}', dataHora(_s(r['criadoEm'])), _s(r['criadoPor'])]),
  ordem: (a, b) => _s(b['criadoEm']).compareTo(_s(a['criadoEm'])),
  acoes: [
    Acao('Desfazer', Icons.undo, (r) => r['situacao'] == 'Concluída', (context, r) async {
      final arq = app.registro('arquivos', (r['arquivoId'] as num?)?.toInt() ?? 0);
      if (arq == null) return avisar(context, 'O arquivo desta movimentação não existe mais.', erro: true);
      final volta = _s(r['de']).split('/').first;
      await app.salvarRegistro('arquivos', {...arq, 'local': volta}, evento: 'Movimentação desfeita: voltou para $volta', rotulo: 'Pastas');
      if (context.mounted) await modMovimentacoes.alterar(context, r, {'situacao': 'Desfeita'}, 'Movimentação desfeita', aviso: 'Movimentação desfeita (simulado).');
    }, principal: true),
  ],
);

final Modulo modEmpresas = Modulo(
  colecao: 'empresas',
  titulo: 'Empresas',
  singular: 'Empresa',
  descricao: 'Carteira de empresas simulando o Contask, com a situação de cada uma e quantos contratos foram localizados nas pastas.',
  grupo: gVisao,
  icone: Icons.apartment_outlined,
  situacoes: const ['ATIVA', 'SUSPENSA', 'BAIXADA', 'DISTRATO'],
  campos: const [
    Campo('codigo', 'Nº no Contask'),
    Campo('nome', 'Nome', obrigatorio: true),
    Campo('documento', 'CNPJ / CPF'),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['ATIVA', 'SUSPENSA', 'BAIXADA', 'DISTRATO'], obrigatorio: true),
    Campo('responsavel', 'Responsável'),
    Campo('encerradaEm', 'Encerrada em', tipo: TipoCampo.data),
    Campo('contratosNaPasta', 'Contratos localizados nas pastas', tipo: TipoCampo.inteiro),
  ],
  tituloDe: (r) => _s(r['nome']),
  subtituloDe: (r) => _juntar(['Nº ${r['codigo']}', fmtDoc(_s(r['documento'])), _s(r['responsavel'])]),
  valorDe: (r) => '${r['contratosNaPasta'] ?? 0} contr.',
  ordem: (a, b) => _s(a['nome']).compareTo(_s(b['nome'])),
  pendentes: (l) => l.where((r) => (r['situacao'] == 'ATIVA' && (r['contratosNaPasta'] ?? 0) == 0)).length,
  novoPadrao: () => {'situacao': 'ATIVA', 'codigo': '${1000 + app.registros('empresas').length + 1}', 'contratosNaPasta': 0},
  topo: (context, itens) => Resumo([
    ('Ativas', '${itens.where((r) => r['situacao'] == 'ATIVA').length}'),
    ('Sem contrato', '${itens.where((r) => r['situacao'] == 'ATIVA' && (r['contratosNaPasta'] ?? 0) == 0).length}'),
    ('Encerradas', '${itens.where((r) => r['situacao'] == 'BAIXADA' || r['situacao'] == 'DISTRATO').length}'),
  ], botoes: [
    OutlinedButton.icon(
      onPressed: () => avisar(context, 'Sincronização simulada com o Contask: nenhuma alteração.'),
      icon: const Icon(Icons.sync, size: 18),
      label: const Text('Sincronizar (simulado)'),
    ),
  ]),
);

final Modulo modAssinaturas = Modulo(
  colecao: 'assinaturas',
  titulo: 'Assinaturas',
  singular: 'Documento',
  descricao: 'Documentos enviados para assinatura eletrônica (simulando o Autentique): situação, datas e signatários.',
  grupo: gVisao,
  icone: Icons.draw_outlined,
  situacoes: const ['Aguardando', 'Parcial', 'Assinado', 'Recusado'],
  campos: const [
    Campo('documento', 'Documento', obrigatorio: true),
    Campo('empresa', 'Empresa', tipo: TipoCampo.empresa),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Aguardando', 'Parcial', 'Assinado', 'Recusado']),
    Campo('enviadoEm', 'Enviado em', tipo: TipoCampo.data),
    Campo('assinadoEm', 'Assinado em', tipo: TipoCampo.data),
    Campo('signatarios', 'Signatários'),
    Campo('naPasta', 'PDF salvo na pasta', tipo: TipoCampo.booleano),
  ],
  tituloDe: (r) => _s(r['documento']),
  subtituloDe: (r) => _juntar([_s(r['empresa']), 'Enviado ${_quando(r, 'enviadoEm')}', _s(r['signatarios'])]),
  ordem: (a, b) => _s(b['enviadoEm']).compareTo(_s(a['enviadoEm'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Assinado' && r['naPasta'] != true).length,
  novoPadrao: () => {'situacao': 'Aguardando', 'enviadoEm': hojeIso(), 'naPasta': false},
  topo: (context, itens) => Resumo([
    ('Aguardando', '${itens.where((r) => r['situacao'] == 'Aguardando' || r['situacao'] == 'Parcial').length}'),
    ('Assinados', '${itens.where((r) => r['situacao'] == 'Assinado').length}'),
    ('Sem PDF na pasta', '${itens.where((r) => r['situacao'] == 'Assinado' && r['naPasta'] != true).length}'),
  ]),
  acoes: [
    _passo(() => modAssinaturas, 'Simular 1ª assinatura', Icons.how_to_reg_outlined, const ['Aguardando'], 'Parcial', evento: 'Uma das partes assinou (simulado)'),
    _passo(() => modAssinaturas, 'Simular assinatura final', Icons.verified_outlined, const ['Aguardando', 'Parcial'], 'Assinado',
        evento: 'Todas as partes assinaram (simulado)', extras: (_) => {'assinadoEm': hojeIso()}, principal: true),
    _passo(() => modAssinaturas, 'Simular recusa', Icons.cancel_outlined, const ['Aguardando', 'Parcial'], 'Recusado', evento: 'Signatário recusou o documento (simulado)'),
    Acao('Salvar PDF na pasta', Icons.download_outlined, (r) => r['situacao'] == 'Assinado' && r['naPasta'] != true,
        (context, r) => modAssinaturas.alterar(context, r, {'naPasta': true}, 'PDF assinado salvo na pasta (simulado, nenhum arquivo criado)'),
        principal: true),
  ],
);

final Modulo modAgenda = Modulo(
  colecao: 'agenda',
  titulo: 'Agenda',
  singular: 'Contato',
  descricao: 'Contatos fictícios de clientes e da D&N Express: nome, e-mail, telefone e endereço.',
  grupo: gVisao,
  icone: Icons.contacts_outlined,
  campoSituacao: 'origem',
  situacoes: const ['Gestão', 'Manual', 'D&N'],
  campos: const [
    Campo('nome', 'Nome completo', obrigatorio: true),
    Campo('empresa', 'Empresa', tipo: TipoCampo.empresa),
    Campo('email', 'E-mail'),
    Campo('telefone', 'Telefone'),
    Campo('endereco', 'Endereço'),
    Campo('origem', 'Origem', tipo: TipoCampo.opcao, opcoes: ['Gestão', 'Manual', 'D&N']),
  ],
  tituloDe: (r) => _s(r['nome']),
  subtituloDe: (r) => _juntar([_s(r['empresa']), fmtFone(_s(r['telefone'])), _s(r['email'])]),
  ordem: (a, b) => _s(a['nome']).compareTo(_s(b['nome'])),
  novoPadrao: () => {'origem': 'Manual'},
);

// ================================================================ DOCUMENTOS
final Modulo modAntigos = Modulo(
  colecao: 'contratos_antigos',
  titulo: 'Contratos Antigos',
  singular: 'Contrato antigo',
  descricao: 'Contratos da pasta que ainda não estão no modelo novo (simulado). Os mais antigos aparecem primeiro.',
  grupo: gDocs,
  icone: Icons.history_edu_outlined,
  podeCriar: false,
  situacoes: const ['Sem contrato novo', 'Já tem contrato novo'],
  campos: const [
    Campo('arquivo', 'Arquivo'),
    Campo('empresa', 'Empresa', tipo: TipoCampo.empresa),
    Campo('dataArquivo', 'Data do arquivo', tipo: TipoCampo.data),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Sem contrato novo', 'Já tem contrato novo']),
  ],
  tituloDe: (r) => _s(r['arquivo']),
  subtituloDe: (r) {
    final d = dias(_s(r['dataArquivo']));
    return _juntar([_s(r['empresa']), _quando(r, 'dataArquivo'), if (d != null) '${(-d / 365).toStringAsFixed(1).replaceAll('.', ',')} anos']);
  },
  ordem: (a, b) => _s(a['dataArquivo']).compareTo(_s(b['dataArquivo'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Sem contrato novo').length,
  acoes: [
    Acao('Gerar no novo modelo', Icons.edit_document, (r) => r['situacao'] == 'Sem contrato novo', (context, r) async {
      await abrirGerador(context, modelosContrato.first, empresa: _s(r['empresa']), substitui: _s(r['arquivo']), aoGerar: (_) async {
        await app.salvarRegistro('contratos_antigos', {...r, 'situacao': 'Já tem contrato novo'}, evento: 'Substituído por contrato no modelo novo', rotulo: 'Contratos Antigos');
      });
    }, principal: true),
  ],
);

final Modulo modNovos = Modulo(
  colecao: 'contratos_novos',
  titulo: 'Contratos Novos',
  singular: 'Contrato novo',
  descricao: 'Contratos gerados nos modelos atuais (simulado). Para gerar, use "Modelos de Contrato" ou "Contratos Antigos".',
  grupo: gDocs,
  icone: Icons.note_add_outlined,
  podeCriar: false,
  situacoes: const ['Gerado', 'Enviado p/ assinatura', 'Assinado'],
  campos: const [
    Campo('empresa', 'Empresa', tipo: TipoCampo.empresa),
    Campo('modelo', 'Modelo', editavel: false),
    Campo('arquivo', 'Arquivo (simulado)'),
    Campo('valor', 'Valor mensal', tipo: TipoCampo.moeda),
    Campo('substituiu', 'Substituiu'),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Gerado', 'Enviado p/ assinatura', 'Assinado']),
  ],
  tituloDe: (r) => _s(r['empresa']),
  subtituloDe: (r) => _juntar([_s(r['modelo']), dataHora(_s(r['criadoEm'])), _s(r['criadoPor'])]),
  valorDe: (r) => moeda(_n(r['valor'])),
  acoes: [
    Acao('Ver texto', Icons.article_outlined, (r) => _s(r['texto']).isNotEmpty, (context, r) async {
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(_s(r['modelo'])),
          content: SingleChildScrollView(child: Text(_s(r['texto']), style: const TextStyle(fontSize: 12.5, height: 1.45))),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Fechar'))],
        ),
      );
    }),
    Acao('Enviar para assinatura', Icons.send_outlined, (r) => r['situacao'] == 'Gerado', (context, r) async {
      await app.salvarRegistro('assinaturas', {
        'documento': _s(r['arquivo']).replaceAll('.docx', '.pdf'),
        'empresa': r['empresa'],
        'situacao': 'Aguardando',
        'enviadoEm': hojeIso(),
        'assinadoEm': '',
        'signatarios': '${r['empresa']} ⏳ · Contelb ⏳',
        'naPasta': false,
      }, evento: 'Enviado para assinatura eletrônica (simulado)', rotulo: 'Assinaturas');
      if (context.mounted) {
        await modNovos.alterar(context, r, {'situacao': 'Enviado p/ assinatura'}, 'Enviado para assinatura (simulado)', aviso: 'Enviado. Acompanhe em Assinaturas.');
      }
    }, principal: true),
    _passo(() => modNovos, 'Marcar assinado', Icons.verified_outlined, const ['Enviado p/ assinatura'], 'Assinado'),
  ],
);

final Modulo modAditivos = Modulo(
  colecao: 'aditivos',
  titulo: 'Termos Aditivos',
  singular: 'Termo aditivo',
  descricao: 'Termos aditivos para atualizar contratos antigos às condições atuais (simulado).',
  grupo: gDocs,
  icone: Icons.post_add_outlined,
  situacoes: const ['Pendente', 'Gerado', 'Enviado p/ assinatura', 'Assinado'],
  campos: const [
    Campo('empresa', 'Empresa', tipo: TipoCampo.empresa, obrigatorio: true),
    Campo('contratoAntigo', 'Contrato antigo'),
    Campo('dataContrato', 'Data do contrato antigo', tipo: TipoCampo.data),
    Campo('arquivo', 'Arquivo do termo (simulado)', editavel: false),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Pendente', 'Gerado', 'Enviado p/ assinatura', 'Assinado']),
  ],
  tituloDe: (r) => _s(r['empresa']),
  subtituloDe: (r) => _juntar([_s(r['contratoAntigo']), _quando(r, 'dataContrato')]),
  ordem: (a, b) => _s(a['dataContrato']).compareTo(_s(b['dataContrato'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Pendente').length,
  novoPadrao: () => {'situacao': 'Pendente'},
  acoes: [
    _passo(() => modAditivos, 'Gerar termo', Icons.edit_document, const ['Pendente'], 'Gerado',
        evento: 'Termo aditivo gerado (simulado, nenhum arquivo criado)', extras: (r) => {'arquivo': 'Termo aditivo ${r['empresa']}.docx'}, principal: true),
    Acao('Enviar para assinatura', Icons.send_outlined, (r) => r['situacao'] == 'Gerado', (context, r) async {
      await app.salvarRegistro('assinaturas', {
        'documento': 'Termo aditivo ${r['empresa']}.pdf',
        'empresa': r['empresa'],
        'situacao': 'Aguardando',
        'enviadoEm': hojeIso(),
        'assinadoEm': '',
        'signatarios': '${r['empresa']} ⏳ · Contelb ⏳',
        'naPasta': false,
      }, evento: 'Enviado para assinatura eletrônica (simulado)', rotulo: 'Assinaturas');
      if (context.mounted) await modAditivos.alterar(context, r, {'situacao': 'Enviado p/ assinatura'}, 'Enviado para assinatura (simulado)');
    }),
    _passo(() => modAditivos, 'Marcar assinado', Icons.verified_outlined, const ['Gerado', 'Enviado p/ assinatura'], 'Assinado'),
  ],
);

const _etapas = ['1. Cobrança', '2. Suspensão', '3. Notificação extrajudicial', '4. Termo de acordo', 'Quitado'];
const _datasEtapa = {'2. Suspensão': 'dataSuspensao', '3. Notificação extrajudicial': 'dataNotificacao', '4. Termo de acordo': 'dataAcordo'};

final Modulo modCobranca = Modulo(
  colecao: 'cobrancas',
  titulo: 'Cobrança / Acordos',
  singular: 'Cobrança',
  descricao: 'Clientes em atraso, em quatro passos: 1. Cobrança → 2. Suspensão → 3. Notificação extrajudicial → 4. Termo de acordo. Documentos simulados.',
  grupo: gDocs,
  icone: Icons.request_quote_outlined,
  situacoes: _etapas,
  campos: const [
    Campo('empresa', 'Cliente', tipo: TipoCampo.empresa, obrigatorio: true),
    Campo('debito', 'Débito', tipo: TipoCampo.moeda),
    Campo('mesesAtraso', 'Meses em atraso', tipo: TipoCampo.inteiro),
    Campo('situacao', 'Etapa', tipo: TipoCampo.opcao, opcoes: _etapas, editavel: false),
    Campo('dataCobranca', '1. Cobrança em', tipo: TipoCampo.data),
    Campo('dataSuspensao', '2. Suspensão em', tipo: TipoCampo.data, editavel: false),
    Campo('dataNotificacao', '3. Notificação em', tipo: TipoCampo.data, editavel: false),
    Campo('dataAcordo', '4. Acordo em', tipo: TipoCampo.data, editavel: false),
    Campo('parcelas', 'Parcelas do acordo', tipo: TipoCampo.inteiro),
  ],
  tituloDe: (r) => _s(r['empresa']),
  subtituloDe: (r) => _juntar(['${r['mesesAtraso'] ?? 0} mês(es) em atraso', 'Cobrado ${_quando(r, 'dataCobranca')}']),
  valorDe: (r) => moeda(_n(r['debito'])),
  ordem: (a, b) => _etapas.indexOf(_s(a['situacao'])).compareTo(_etapas.indexOf(_s(b['situacao']))),
  pendentes: (l) => l.where((r) => r['situacao'] != 'Quitado').length,
  novoPadrao: () => {'situacao': '1. Cobrança', 'dataCobranca': hojeIso(), 'mesesAtraso': 1, 'parcelas': 0},
  topo: (context, itens) {
    final abertos = itens.where((r) => r['situacao'] != 'Quitado');
    return Resumo([
      ('Em cobrança', '${abertos.length}'),
      ('Total em atraso', moeda(abertos.fold<double>(0, (a, r) => a + _n(r['debito'])))),
      ('Em acordo', '${itens.where((r) => r['situacao'] == '4. Termo de acordo').length}'),
    ]);
  },
  acoes: [
    Acao('Próximo passo', Icons.arrow_forward, (r) => _etapas.indexOf(_s(r['situacao'])) < 3, (context, r) async {
      final prox = _etapas[_etapas.indexOf(_s(r['situacao'])) + 1];
      var parcelas = (r['parcelas'] as num?)?.toInt() ?? 0;
      if (prox == '4. Termo de acordo') {
        final t = await pedirTexto(context, 'Termo de acordo', 'Número de parcelas', inicial: '3');
        if (t == null) return;
        parcelas = int.tryParse(t) ?? 3;
      } else if (!await confirmar(context, prox, 'Emitir o documento de "$prox" para ${r['empresa']}? (simulado: nenhum arquivo é criado)', ok: 'Emitir')) {
        return;
      }
      if (!context.mounted) return;
      final txt = prox == '4. Termo de acordo'
          ? 'Termo de acordo emitido (simulado): $parcelas parcelas de ${moeda(_n(r['debito']) / (parcelas == 0 ? 1 : parcelas))}'
          : '$prox: documento emitido (simulado)';
      await modCobranca.alterar(context, r, {'situacao': prox, _datasEtapa[prox]!: hojeIso(), 'parcelas': parcelas}, txt);
    }, principal: true),
    _passo(() => modCobranca, 'Registrar pagamento', Icons.paid_outlined, _etapas.sublist(0, 4), 'Quitado',
        evento: 'Pagamento registrado: débito quitado (simulado)', extras: (_) => {'debito': 0.0, 'mesesAtraso': 0}, confirmarTexto: 'Registrar que o cliente quitou o débito?'),
  ],
);

final Modulo modRescisao = Modulo(
  colecao: 'rescisoes',
  titulo: 'Rescisão / Distrato',
  singular: 'Encerramento',
  descricao: 'Notificação de rescisão (a Contelb avisa que encerra o contrato) e distrato (encerramento em comum acordo). Documentos simulados.',
  grupo: gDocs,
  icone: Icons.gavel_outlined,
  situacoes: const ['Em aviso prévio', 'Encerrado sem distrato', 'Com distrato'],
  campos: const [
    Campo('empresa', 'Cliente', tipo: TipoCampo.empresa, obrigatorio: true),
    Campo('tipo', 'Documento', tipo: TipoCampo.opcao, opcoes: ['Notificação de rescisão', 'Distrato']),
    Campo('dataNotificacao', 'Notificado em', tipo: TipoCampo.data),
    Campo('dataEncerramento', 'Encerramento', tipo: TipoCampo.data, obrigatorio: true),
    Campo('motivo', 'Motivo'),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Em aviso prévio', 'Encerrado sem distrato', 'Com distrato'], editavel: false),
  ],
  tituloDe: (r) => _s(r['empresa']),
  subtituloDe: (r) => _juntar([_s(r['tipo']), 'Encerra ${_quando(r, 'dataEncerramento')}', _s(r['motivo'])]),
  pendentes: (l) => l.where((r) => r['situacao'] != 'Com distrato').length,
  novoPadrao: () => {'tipo': 'Notificação de rescisão', 'dataNotificacao': hojeIso(), 'dataEncerramento': addDias(hojeIso(), 30), 'situacao': 'Em aviso prévio'},
  acoes: [
    _passo(() => modRescisao, 'Fazer distrato', Icons.handshake_outlined, const ['Em aviso prévio', 'Encerrado sem distrato'], 'Com distrato',
        evento: 'Distrato emitido e assinado (simulado)', extras: (_) => {'tipo': 'Distrato'}, principal: true),
    _passo(() => modRescisao, 'Registrar encerramento', Icons.event_busy_outlined, const ['Em aviso prévio'], 'Encerrado sem distrato',
        evento: 'Prazo do aviso prévio cumprido: contrato encerrado'),
  ],
);

final Modulo modPropostas = Modulo(
  colecao: 'propostas',
  titulo: 'Propostas',
  singular: 'Proposta',
  descricao: 'Propostas comerciais fictícias: Auditoria, Lucro Presumido mensal, Diagnóstico Fiscal e Simples Nacional mensal. O número segue a sequência do ano.',
  grupo: gDocs,
  icone: Icons.campaign_outlined,
  situacoes: const ['Emitida', 'Enviada', 'Aceita', 'Recusada'],
  campos: const [
    Campo('numero', 'Nº da proposta', editavel: false),
    Campo('tipo', 'Proposta', tipo: TipoCampo.opcao, opcoes: ['Auditoria', 'Lucro Presumido mensal', 'Diagnóstico Fiscal', 'Simples Nacional mensal'], obrigatorio: true),
    Campo('empresa', 'Cliente / prospect', tipo: TipoCampo.empresa, obrigatorio: true),
    Campo('valor', 'Valor', tipo: TipoCampo.moeda),
    Campo('validade', 'Válida até', tipo: TipoCampo.data),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Emitida', 'Enviada', 'Aceita', 'Recusada'], editavel: false),
  ],
  tituloDe: (r) => '${r['numero']} · ${r['empresa']}',
  subtituloDe: (r) => _juntar([_s(r['tipo']), 'Válida até ${_quando(r, 'validade')}']),
  valorDe: (r) => moeda(_n(r['valor'])),
  ordem: (a, b) => _s(b['numero']).compareTo(_s(a['numero'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Enviada').length,
  novoPadrao: () => {'numero': proximoNumero('propostas', 'numero', 'P-${hoje().year}-'), 'situacao': 'Emitida', 'validade': addDias(hojeIso(), 30), 'tipo': 'Simples Nacional mensal'},
  acoes: [
    _passo(() => modPropostas, 'Enviar ao cliente', Icons.send_outlined, const ['Emitida'], 'Enviada', evento: 'Proposta enviada ao cliente (simulado)', principal: true),
    _passo(() => modPropostas, 'Aceita', Icons.thumb_up_alt_outlined, const ['Enviada'], 'Aceita', evento: 'Cliente aceitou a proposta', principal: true),
    Acao('Recusada', Icons.thumb_down_alt_outlined, (r) => r['situacao'] == 'Enviada', (context, r) async {
      final motivo = await pedirTexto(context, 'Proposta recusada', 'Motivo (opcional)', obrigatorio: false);
      if (motivo == null || !context.mounted) return;
      await modPropostas.alterar(context, r, {'situacao': 'Recusada'}, 'Cliente recusou a proposta${motivo.isEmpty ? '' : ': $motivo'}');
    }),
    Acao('Gerar contrato', Icons.edit_document, (r) => r['situacao'] == 'Aceita' && r['tipo'] != 'Auditoria', (context, r) async {
      await abrirGerador(context, modelosContrato.first, empresa: _s(r['empresa']), valor: _n(r['valor']), aoGerar: (_) async {
        await app.salvarRegistro('propostas', r, evento: 'Contrato gerado a partir desta proposta', rotulo: 'Propostas');
      });
    }),
  ],
);

// ================================================================ D&N EXPRESS
final Modulo modMotoristas = Modulo(
  colecao: 'dn_motoristas',
  titulo: 'Motoristas',
  singular: 'Motorista',
  descricao: 'Gestão de frota da D&N Express (fictícia): motoristas, veículos e chave Pix.',
  grupo: gDn,
  icone: Icons.badge_outlined,
  situacoes: const ['Ativo', 'Afastado', 'Desligado'],
  campos: const [
    Campo('nome', 'Nome', obrigatorio: true),
    Campo('documento', 'CPF'),
    Campo('telefone', 'Telefone'),
    Campo('veiculo', 'Veículo'),
    Campo('placa', 'Placa'),
    Campo('pix', 'Chave Pix (fictícia)'),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Ativo', 'Afastado', 'Desligado']),
  ],
  tituloDe: (r) => _s(r['nome']),
  subtituloDe: (r) => _juntar(['${r['veiculo']} ${r['placa']}', fmtFone(_s(r['telefone']))]),
  ordem: (a, b) => _s(a['nome']).compareTo(_s(b['nome'])),
  novoPadrao: () => {'situacao': 'Ativo'},
);

final Modulo modAbastecimentos = Modulo(
  colecao: 'dn_abastecimentos',
  titulo: 'Controle de Frota',
  singular: 'Abastecimento',
  descricao: 'Abastecimentos lançados pelos motoristas (fictícios), para aprovação.',
  grupo: gDn,
  icone: Icons.local_gas_station_outlined,
  situacoes: const ['Lançado', 'Aprovado'],
  campos: const [
    Campo('data', 'Data', tipo: TipoCampo.data, obrigatorio: true),
    Campo('motorista', 'Motorista', tipo: TipoCampo.motorista, obrigatorio: true),
    Campo('placa', 'Placa'),
    Campo('litros', 'Litros', tipo: TipoCampo.numero),
    Campo('valor', 'Valor', tipo: TipoCampo.moeda),
    Campo('posto', 'Posto'),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Lançado', 'Aprovado'], editavel: false),
  ],
  tituloDe: (r) => '${r['motorista']} · ${numBR(_n(r['litros']))} L',
  subtituloDe: (r) => _juntar([_quando(r, 'data'), _s(r['posto']), _s(r['placa'])]),
  valorDe: (r) => moeda(_n(r['valor'])),
  ordem: (a, b) => _s(b['data']).compareTo(_s(a['data'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Lançado').length,
  novoPadrao: () => {'data': hojeIso(), 'situacao': 'Lançado'},
  acoes: [_passo(() => modAbastecimentos, 'Aprovar', Icons.check, const ['Lançado'], 'Aprovado', evento: 'Abastecimento aprovado', principal: true)],
);

final Modulo modOcorrencias = Modulo(
  colecao: 'dn_ocorrencias',
  titulo: 'Ocorrências',
  singular: 'Ocorrência',
  descricao: 'Ocorrências e descontos dos motoristas (fictícios). Ao descontar, o valor entra no fechamento em aberto do motorista.',
  grupo: gDn,
  icone: Icons.report_outlined,
  situacoes: const ['Aberta', 'Descontada', 'Cancelada'],
  campos: const [
    Campo('data', 'Data', tipo: TipoCampo.data, obrigatorio: true),
    Campo('motorista', 'Motorista', tipo: TipoCampo.motorista, obrigatorio: true),
    Campo('tipo', 'Tipo', tipo: TipoCampo.opcao, opcoes: ['Avaria', 'Atraso', 'Multa', 'Extravio', 'Outro']),
    Campo('descricao', 'Descrição', tipo: TipoCampo.longo),
    Campo('desconto', 'Valor a descontar', tipo: TipoCampo.moeda),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Aberta', 'Descontada', 'Cancelada'], editavel: false),
  ],
  tituloDe: (r) => '${r['tipo']} · ${r['motorista']}',
  subtituloDe: (r) => _juntar([_quando(r, 'data'), _s(r['descricao'])]),
  valorDe: (r) => _n(r['desconto']) > 0 ? moeda(_n(r['desconto'])) : null,
  ordem: (a, b) => _s(b['data']).compareTo(_s(a['data'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Aberta').length,
  novoPadrao: () => {'data': hojeIso(), 'situacao': 'Aberta', 'tipo': 'Avaria'},
  acoes: [
    Acao('Descontar no fechamento', Icons.remove_circle_outline, (r) => r['situacao'] == 'Aberta' && _n(r['desconto']) > 0, (context, r) async {
      final aberto = app.registros('dn_fechamentos').where((f) => f['motorista'] == r['motorista'] && f['situacao'] == 'Aberto').toList();
      if (aberto.isEmpty) return avisar(context, 'Não há fechamento em aberto para ${r['motorista']}.', erro: true);
      final f = aberto.first, desc = _n(f['descontos']) + _n(r['desconto']);
      await app.salvarRegistro('dn_fechamentos', {...f, 'descontos': desc, 'liquido': _n(f['valorBruto']) - desc},
          evento: 'Desconto de ${moeda(_n(r['desconto']))} (${r['tipo']}) incluído', rotulo: 'Fechamento quinzenal');
      if (context.mounted) await modOcorrencias.alterar(context, r, {'situacao': 'Descontada'}, 'Descontado no fechamento "${f['periodo']}"');
    }, principal: true),
    _passo(() => modOcorrencias, 'Cancelar', Icons.close, const ['Aberta'], 'Cancelada', evento: 'Ocorrência cancelada'),
  ],
);

final Modulo modFechamentos = Modulo(
  colecao: 'dn_fechamentos',
  titulo: 'Fechamento quinzenal',
  singular: 'Fechamento',
  descricao: 'Entregas, valor bruto, descontos e líquido de cada motorista por quinzena. Pagamento por Pix simulado.',
  grupo: gDn,
  icone: Icons.calculate_outlined,
  situacoes: const ['Aberto', 'Fechado', 'Pago'],
  campos: const [
    Campo('periodo', 'Período', obrigatorio: true),
    Campo('motorista', 'Motorista', tipo: TipoCampo.motorista, obrigatorio: true),
    Campo('entregas', 'Entregas', tipo: TipoCampo.inteiro),
    Campo('valorBruto', 'Valor bruto', tipo: TipoCampo.moeda),
    Campo('descontos', 'Descontos', tipo: TipoCampo.moeda, editavel: false),
    Campo('liquido', 'Líquido a pagar', tipo: TipoCampo.moeda, editavel: false),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Aberto', 'Fechado', 'Pago'], editavel: false),
    Campo('pagoEm', 'Pago em', tipo: TipoCampo.data, editavel: false),
  ],
  tituloDe: (r) => _s(r['motorista']),
  subtituloDe: (r) => _juntar([_s(r['periodo']), '${r['entregas']} entregas']),
  valorDe: (r) => moeda(_n(r['liquido'])),
  ordem: (a, b) => const ['Aberto', 'Fechado', 'Pago'].indexOf(_s(a['situacao'])).compareTo(const ['Aberto', 'Fechado', 'Pago'].indexOf(_s(b['situacao']))),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Fechado').length,
  novoPadrao: () => {'situacao': 'Aberto', 'descontos': 0.0, 'entregas': 0},
  topo: (context, itens) => Resumo([
    ('Em aberto', '${itens.where((r) => r['situacao'] == 'Aberto').length}'),
    ('A pagar', moeda(itens.where((r) => r['situacao'] == 'Fechado').fold<double>(0, (a, r) => a + _n(r['liquido'])))),
    ('Pago', moeda(itens.where((r) => r['situacao'] == 'Pago').fold<double>(0, (a, r) => a + _n(r['liquido'])))),
  ]),
  acoes: [
    Acao('Fechar quinzena', Icons.lock_outline, (r) => r['situacao'] == 'Aberto', (context, r) async {
      final liq = _n(r['valorBruto']) - _n(r['descontos']);
      await modFechamentos.alterar(context, r, {'situacao': 'Fechado', 'liquido': liq}, 'Quinzena fechada: líquido de ${moeda(liq)}');
    }, principal: true),
    Acao('Pagar via Pix (simulado)', Icons.pix, (r) => r['situacao'] == 'Fechado', (context, r) async {
      final m = app.registros('dn_motoristas').where((x) => x['nome'] == r['motorista']);
      final chave = m.isEmpty ? '(sem chave cadastrada)' : _s(m.first['pix']);
      if (!await confirmar(context, 'Pagamento simulado', 'Simular Pix de ${moeda(_n(r['liquido']))} para ${r['motorista']} (chave $chave)?\n\nNenhum valor é transferido: é só uma demonstração.', ok: 'Simular pagamento')) {
        return;
      }
      if (context.mounted) {
        await modFechamentos.alterar(context, r, {'situacao': 'Pago', 'pagoEm': hojeIso()}, 'Pagamento por Pix registrado (simulado, nenhum valor transferido)');
      }
    }, principal: true),
  ],
);

final Modulo modNotas = Modulo(
  colecao: 'dn_notas',
  titulo: 'Notas fiscais',
  singular: 'Nota fiscal',
  descricao: 'Notas fiscais dos motoristas por competência (fictícias).',
  grupo: gDn,
  icone: Icons.receipt_long_outlined,
  situacoes: const ['Pendente', 'Recebida'],
  campos: const [
    Campo('numero', 'Número'),
    Campo('motorista', 'Motorista', tipo: TipoCampo.motorista, obrigatorio: true),
    Campo('competencia', 'Competência'),
    Campo('valor', 'Valor', tipo: TipoCampo.moeda),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Pendente', 'Recebida'], editavel: false),
  ],
  tituloDe: (r) => '${r['motorista']} · ${r['numero']}',
  subtituloDe: (r) => _s(r['competencia']),
  valorDe: (r) => moeda(_n(r['valor'])),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Pendente').length,
  novoPadrao: () => {'situacao': 'Pendente'},
  acoes: [
    Acao('Registrar recebimento', Icons.task_alt, (r) => r['situacao'] == 'Pendente', (context, r) async {
      final n = await pedirTexto(context, 'Nota recebida', 'Número da nota', inicial: _s(r['numero']) == '—' ? '' : _s(r['numero']));
      if (n == null || !context.mounted) return;
      await modNotas.alterar(context, r, {'situacao': 'Recebida', 'numero': n}, 'Nota fiscal $n recebida');
    }, principal: true),
  ],
);

final Modulo modSuporte = Modulo(
  colecao: 'suporte',
  titulo: 'Suporte D&N',
  singular: 'Chamado',
  descricao: 'Pedidos de ajuda dos usuários da D&N Express (fictícios). A resposta fica no histórico do chamado.',
  grupo: gDn,
  icone: Icons.support_agent,
  situacoes: const ['Aberto', 'Respondido', 'Resolvido'],
  campos: const [
    Campo('numero', 'Nº', tipo: TipoCampo.inteiro, editavel: false),
    Campo('assunto', 'Assunto', obrigatorio: true),
    Campo('de', 'De', tipo: TipoCampo.motorista),
    Campo('mensagem', 'Mensagem', tipo: TipoCampo.longo),
    Campo('situacao', 'Situação', tipo: TipoCampo.opcao, opcoes: ['Aberto', 'Respondido', 'Resolvido'], editavel: false),
  ],
  tituloDe: (r) => '#${r['numero']} · ${r['assunto']}',
  subtituloDe: (r) => _juntar([_s(r['de']), dataHora(_s(r['atualizadoEm']))]),
  pendentes: (l) => l.where((r) => r['situacao'] == 'Aberto').length,
  novoPadrao: () => {
    'situacao': 'Aberto',
    'numero': app.registros('suporte').fold<int>(100, (m, r) => ((r['numero'] as num?)?.toInt() ?? 0) > m ? (r['numero'] as num).toInt() : m) + 1,
  },
  acoes: [
    Acao('Responder', Icons.reply, (r) => r['situacao'] != 'Resolvido', (context, r) async {
      final t = await pedirTexto(context, 'Responder chamado #${r['numero']}', 'Resposta');
      if (t == null || !context.mounted) return;
      await modSuporte.alterar(context, r, {'situacao': 'Respondido'}, 'Resposta: $t', aviso: 'Resposta registrada.');
    }, principal: true),
    _passo(() => modSuporte, 'Marcar resolvido', Icons.task_alt, const ['Aberto', 'Respondido'], 'Resolvido'),
    _passo(() => modSuporte, 'Reabrir', Icons.refresh, const ['Resolvido'], 'Aberto', evento: 'Chamado reaberto'),
  ],
);

/// Sub-módulos da D&N Express (tela "Frota e pagamentos").
final modulosDn = [modMotoristas, modAbastecimentos, modOcorrencias, modFechamentos, modNotas];

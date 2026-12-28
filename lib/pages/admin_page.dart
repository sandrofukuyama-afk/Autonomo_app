import 'dart:async';

import 'package:flutter/material.dart';

import '../data/auth_service.dart';
import '../services/admin_service.dart';

const Map<String, List<String>> _texts = {
  // chave: [pt, en, ja, es]
  'title': ['Administração', 'Administration', '管理画面', 'Administración'],
  'overview': ['Visão geral', 'Overview', '概要', 'Resumen'],
  'users': ['Contas', 'Accounts', 'アカウント', 'Cuentas'],
  'history': ['Histórico', 'History', '操作履歴', 'Historial'],
  'total_users': ['Contas cadastradas', 'Registered accounts', '登録アカウント', 'Cuentas registradas'],
  'active_30d': ['Entraram nos últimos 30 dias', 'Signed in, last 30 days', '30日以内にログイン', 'Entraron en los últimos 30 días'],
  'new_30d': ['Novas em 30 dias', 'New in 30 days', '30日以内の新規', 'Nuevas en 30 días'],
  'blocked_count': ['Bloqueadas', 'Blocked', '停止中', 'Bloqueadas'],
  'admins': ['Administradores', 'Administrators', '管理者', 'Administradores'],
  'last_backup': ['Último backup', 'Last backup', '最終バックアップ', 'Última copia de seguridad'],
  'never': ['Nunca', 'Never', 'なし', 'Nunca'],
  'search': ['Buscar por nome, e-mail ou empresa', 'Search by name, email or business', '名前・メール・屋号で検索', 'Buscar por nombre, correo o empresa'],
  'no_users': ['Nenhuma conta encontrada.', 'No accounts found.', 'アカウントが見つかりません。', 'No se encontraron cuentas.'],
  'no_history': ['Nenhuma ação registrada ainda.', 'No actions recorded yet.', '操作履歴はまだありません。', 'Aún no hay acciones registradas.'],
  'load_more': ['Carregar mais', 'Load more', 'さらに読み込む', 'Cargar más'],
  'retry': ['Tentar de novo', 'Try again', '再試行', 'Reintentar'],
  'refresh': ['Atualizar', 'Refresh', '更新', 'Actualizar'],
  'created': ['Cadastro', 'Created', '登録日', 'Registro'],
  'last_access': ['Último acesso', 'Last sign-in', '最終ログイン', 'Último acceso'],
  'entries': ['Entradas', 'Income entries', '売上件数', 'Ingresos'],
  'expenses': ['Despesas', 'Expenses', '経費件数', 'Gastos'],
  'you': ['Você', 'You', '自分', 'Usted'],
  'tag_admin': ['Admin', 'Admin', '管理者', 'Admin'],
  'tag_blocked': ['Bloqueada', 'Blocked', '停止中', 'Bloqueada'],
  'tag_unconfirmed': ['E-mail não confirmado', 'Email not confirmed', 'メール未確認', 'Correo sin confirmar'],
  'promote': ['Tornar administrador', 'Make administrator', '管理者にする', 'Hacer administrador'],
  'demote': ['Remover administrador', 'Remove administrator', '管理者から外す', 'Quitar administrador'],
  'block': ['Bloquear conta', 'Block account', 'アカウントを停止', 'Bloquear cuenta'],
  'unblock': ['Desbloquear conta', 'Unblock account', '停止を解除', 'Desbloquear cuenta'],
  'promote_info': [
    'Esta pessoa poderá ver todas as contas, bloquear usuários e nomear outros administradores.',
    'This person will be able to see all accounts, block users and appoint other administrators.',
    'この人は全アカウントの閲覧、利用停止、管理者の追加ができるようになります。',
    'Esta persona podrá ver todas las cuentas, bloquear usuarios y nombrar otros administradores.'
  ],
  'demote_info': [
    'Esta pessoa perderá o acesso à administração. A conta continua funcionando.',
    'This person will lose access to administration. The account keeps working.',
    'この人は管理画面を使えなくなります。アカウントは引き続き利用できます。',
    'Esta persona perderá el acceso a la administración. La cuenta sigue funcionando.'
  ],
  'block_info': [
    'A pessoa não poderá mais entrar. Se estiver com o app aberto, o acesso pode durar até cerca de 1 hora. Nenhum dado é apagado.',
    'This person can no longer sign in. If the app is open, access may last up to about 1 hour. No data is deleted.',
    'この人はログインできなくなります。使用中の場合、最大約1時間は利用できることがあります。データは削除されません。',
    'La persona ya no podrá entrar. Si tiene la app abierta, el acceso puede durar hasta cerca de 1 hora. No se borra ningún dato.'
  ],
  'unblock_info': ['A pessoa poderá entrar novamente.', 'This person will be able to sign in again.', '再びログインできるようになります。', 'La persona podrá volver a entrar.'],
  'cancel': ['Cancelar', 'Cancel', 'キャンセル', 'Cancelar'],
  'done': ['Alteração feita.', 'Change saved.', '変更しました。', 'Cambio realizado.'],
  'log_promote': ['Tornou administrador', 'Made administrator', '管理者に追加', 'Hizo administrador'],
  'log_demote': ['Removeu administrador', 'Removed administrator', '管理者から除外', 'Quitó administrador'],
  'log_block': ['Bloqueou', 'Blocked', '利用停止', 'Bloqueó'],
  'log_unblock': ['Desbloqueou', 'Unblocked', '停止解除', 'Desbloqueó'],
  'by': ['por', 'by', '実行者', 'por'],
  'err_unauthorized': ['Sessão expirada. Entre novamente.', 'Session expired. Sign in again.', 'セッションが切れました。再度ログインしてください。', 'Sesión expirada. Inicie sesión de nuevo.'],
  'err_forbidden': ['Esta conta não tem acesso à administração.', 'This account has no access to administration.', 'このアカウントには管理権限がありません。', 'Esta cuenta no tiene acceso a la administración.'],
  'err_target_is_admin': ['Remova o acesso de administrador antes de bloquear.', 'Remove administrator access before blocking.', '停止する前に管理者から外してください。', 'Quite el acceso de administrador antes de bloquear.'],
  'err_cannot_change_self': ['Você não pode alterar a própria conta aqui.', 'You cannot change your own account here.', '自分のアカウントはここでは変更できません。', 'No puede modificar su propia cuenta aquí.'],
  'err_user_not_found': ['Conta não encontrada.', 'Account not found.', 'アカウントが見つかりません。', 'Cuenta no encontrada.'],
  'err_generic': ['Não foi possível concluir. Tente de novo.', 'Could not complete. Try again.', '処理できませんでした。もう一度お試しください。', 'No se pudo completar. Inténtelo de nuevo.'],
};

String _t(BuildContext context, String key) {
  const order = ['pt', 'en', 'ja', 'es'];
  final index = order.indexOf(Localizations.localeOf(context).languageCode);
  return _texts[key]![index < 0 ? 1 : index];
}

String _errorText(BuildContext context, Object error) {
  final key = 'err_${error is AdminException ? error.code : 'generic'}';
  return _t(context, _texts.containsKey(key) ? key : 'err_generic');
}

String _date(dynamic value, {bool time = false}) {
  final date = DateTime.tryParse('${value ?? ''}')?.toLocal();
  if (date == null) return '-';
  String two(int n) => n.toString().padLeft(2, '0');
  final day = '${date.year}-${two(date.month)}-${two(date.day)}';
  return time ? '$day ${two(date.hour)}:${two(date.minute)}' : day;
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  static String titleFor(BuildContext context) => _t(context, 'title');

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_t(context, 'title')),
          bottom: TabBar(
            tabs: [
              Tab(text: _t(context, 'overview')),
              Tab(text: _t(context, 'users')),
              Tab(text: _t(context, 'history')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_OverviewTab(), _UsersTab(), _HistoryTab()],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_errorText(context, error), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(_t(context, 'retry')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Carrega [load] e permite atualizar puxando a lista.
class _Loader<T> extends StatefulWidget {
  final Future<T> Function() load;
  final List<Widget> Function(BuildContext context, T data) builder;
  const _Loader({super.key, required this.load, required this.builder});

  @override
  State<_Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<_Loader<T>> {
  late Future<T> _future = widget.load();

  Future<void> _reload() async {
    setState(() {
      _future = widget.load();
    });
    try {
      await _future;
    } catch (_) {
      // O FutureBuilder mostra o erro.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _ErrorView(error: snapshot.error!, onRetry: _reload);
        }
        return RefreshIndicator(
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: widget.builder(context, snapshot.data as T),
          ),
        );
      },
    );
  }
}

class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    return _Loader<Map<String, dynamic>>(
      load: AdminService.overview,
      builder: (context, data) {
        Widget row(IconData icon, String key, String value) => Card(
              child: ListTile(
                leading: Icon(icon),
                title: Text(_t(context, key)),
                trailing: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
        final backup = data['last_backup_at'];
        return [
          row(Icons.people_outline, 'total_users', '${data['users']}'),
          row(Icons.login, 'active_30d', '${data['active_30d']}'),
          row(Icons.person_add_alt, 'new_30d', '${data['new_30d']}'),
          row(Icons.block, 'blocked_count', '${data['blocked']}'),
          row(Icons.admin_panel_settings_outlined, 'admins',
              '${data['admins']}'),
          row(Icons.backup_outlined, 'last_backup',
              backup == null ? _t(context, 'never') : _date(backup)),
        ];
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    return _Loader<List<Map<String, dynamic>>>(
      load: AdminService.audit,
      builder: (context, items) => items.isEmpty
          ? [
              Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  _t(context, 'no_history'),
                  textAlign: TextAlign.center,
                ),
              ),
            ]
          : [
              for (final item in items)
                ListTile(
                  title: Text(
                    '${_t(context, 'log_${item['action']}')}: '
                    '${item['target_email'] ?? '-'}',
                  ),
                  subtitle: Text(
                    '${_date(item['created_at'], time: true)} · '
                    '${_t(context, 'by')} ${item['admin_email'] ?? '-'}',
                  ),
                ),
            ],
    );
  }
}

class _UsersTab extends StatefulWidget {
  const _UsersTab();

  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Map<String, dynamic>> _users = [];
  int _page = 0;
  int _total = 0;
  int _request = 0;
  bool _loading = true;
  bool _saving = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 0}) async {
    // Ignora respostas de buscas antigas que chegarem fora de ordem.
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users =
          await AdminService.users(search: _search.text.trim(), page: page);
      if (!mounted || request != _request) return;
      setState(() {
        _page = page;
        _users = page == 0 ? users : [..._users, ...users];
        if (users.isNotEmpty) {
          _total = (users.first['total_count'] as num).toInt();
        } else {
          _total = _users.length;
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _change(String action, Map<String, dynamic> user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_t(context, action)),
        content: Text('${user['email']}\n\n${_t(context, '${action}_info')}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_t(context, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_t(context, action)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    String message;
    try {
      await AdminService.changeUser(action, user['id'].toString());
      if (!mounted) return;
      message = _t(context, 'done');
      unawaited(_load());
    } catch (e) {
      if (!mounted) return;
      message = _errorText(context, e);
    }
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _tag(String key, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withAlpha(30),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          _t(context, key),
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      );

  Widget _userCard(Map<String, dynamic> user) {
    final isMe = user['id'] == AuthService.instance.currentUser?.id;
    final isAdmin = user['role'] == 'admin';
    final blocked = user['blocked'] == true;
    final name = (user['full_name'] ?? '').toString().trim();
    final business = (user['business_name'] ?? '').toString().trim();

    return Card(
      child: ListTile(
        isThreeLine: true,
        title: Text(name.isEmpty ? '${user['email']}' : name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (name.isNotEmpty) Text('${user['email']}'),
            if (business.isNotEmpty && business != name) Text(business),
            const SizedBox(height: 4),
            Text(
              '${_t(context, 'created')}: ${_date(user['created_at'])} · '
              '${_t(context, 'last_access')}: ${_date(user['last_sign_in_at'])}',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              '${_t(context, 'entries')}: ${user['entries_count']} · '
              '${_t(context, 'expenses')}: ${user['expenses_count']}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (isMe) _tag('you', Colors.blueGrey.shade700),
                if (isAdmin) _tag('tag_admin', Colors.indigo),
                if (blocked) _tag('tag_blocked', Colors.red.shade800),
                if (user['email_confirmed'] != true)
                  _tag('tag_unconfirmed', Colors.brown),
              ],
            ),
          ],
        ),
        trailing: isMe
            ? null
            : PopupMenuButton<String>(
                enabled: !_saving,
                onSelected: (action) => _change(action, user),
                itemBuilder: (_) => [
                  for (final action in [
                    if (isAdmin) 'demote' else if (!blocked) 'promote',
                    if (blocked) 'unblock' else if (!isAdmin) 'block',
                  ])
                    PopupMenuItem(
                      value: action,
                      child: Text(_t(context, action)),
                    ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              labelText: _t(context, 'search'),
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: _t(context, 'refresh'),
                onPressed: _load,
              ),
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), _load);
            },
          ),
        ),
        if (_loading || _saving) const LinearProgressIndicator(),
        Expanded(
          child: _error != null
              ? _ErrorView(error: _error!, onRetry: _load)
              : _users.isEmpty && !_loading
                  ? Center(child: Text(_t(context, 'no_users')))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        for (final user in _users) _userCard(user),
                        if (_users.length < _total)
                          TextButton(
                            onPressed:
                                _loading ? null : () => _load(page: _page + 1),
                            child: Text(_t(context, 'load_more')),
                          ),
                      ],
                    ),
        ),
      ],
    );
  }
}

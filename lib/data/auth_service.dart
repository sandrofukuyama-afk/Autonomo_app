import 'dart:convert';

import 'package:autonomo_app/services/api_config.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

class AppRoles {
  static const String member = 'member';
  static const String admin = 'admin';

  static const Set<String> supported = {
    member,
    admin,
  };
}

class SignUpResult {
  final bool requiresEmailConfirmation;
  final String message;
  const SignUpResult({
    required this.requiresEmailConfirmation,
    required this.message,
  });
}

class AuthService {
  AuthService._private() {
    _client.auth.onAuthStateChange.listen((data) {
      if (data.event == AuthChangeEvent.passwordRecovery) {
        _recoveryMode = true;
        hasCompletedRecovery = false;
      } else if (data.event == AuthChangeEvent.signedOut) {
        _recoveryMode = false;
      }
    });
  }

  bool hasCompletedRecovery = false;

  static bool isRecoveryFromUrl = false; // Flag estática para detecção ultra-precoce

  static final AuthService instance = AuthService._private();

  final SupabaseClient _client = Supabase.instance.client;

  bool _recoveryMode = false;
  bool get recoveryMode => _recoveryMode;

  String? _cachedCompanyId;
  String? _cachedCompanyUserId;
  String? _cachedLanguageCode;
  String? _cachedLanguageUserId;
  String? _cachedFullName;
  String? _cachedBusinessName;
  String? _cachedRole;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  User? get currentUser => _client.auth.currentUser;

  Future<void> exchangeCodeForSession(String code) async {
    await _client.auth.exchangeCodeForSession(code);
  }

  void clearRecoveryMode() {
    _recoveryMode = false;
    hasCompletedRecovery = true;
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    if (cleanEmail.isEmpty) {
      throw Exception('Informe seu e-mail.');
    }

    if (cleanPassword.isEmpty) {
      throw Exception('Informe sua senha.');
    }

    _clearCaches();

    await _client.auth.signInWithPassword(
      email: cleanEmail,
      password: cleanPassword,
    );
  }

  Future<SignUpResult> signUp({
    required String fullName,
    required String businessName,
    required String email,
    required String password,
  }) async {
    final cleanFullName = fullName.trim();
    final cleanBusinessName = businessName.trim();
    final cleanEmail = email.trim().toLowerCase();
    final cleanPassword = password.trim();

    final AuthResponse response = await _client.auth.signUp(
      email: cleanEmail,
      password: cleanPassword,
      data: {
        'full_name': cleanFullName,
        'business_name': cleanBusinessName,
        'language': 'pt',
        'currency': 'JPY',
      },
    );
    

    final User? user = response.user;

    if (user == null) {
      throw Exception('Erro ao criar usuário.');
    }

    final bool requiresEmailConfirmation = response.session == null;

    if (requiresEmailConfirmation) {
      return const SignUpResult(
        requiresEmailConfirmation: true,
        message:
            'Cadastro realizado. Verifique seu e-mail para confirmar a conta.',
      );
    }

    return const SignUpResult(
      requiresEmailConfirmation: false,
      message: 'Cadastro realizado com sucesso.',
    );
  }

  Future<Map<String, dynamic>> getCurrentProfile({
    bool forceRefresh = false,
  }) async {
    final user = currentUser;

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    if (!forceRefresh &&
        _cachedCompanyId != null &&
        _cachedCompanyUserId == user.id &&
        _cachedLanguageUserId == user.id) {
      return {
        'id': user.id,
        'company_id': _cachedCompanyId,
        'language_code': _cachedLanguageCode ?? 'pt',
        'role': _cachedRole ?? AppRoles.member,
      };
    }

    Map<String, dynamic>? profile;

    try {
      profile = await _client
          .from('profiles')
          .select('id, company_id, language_code, full_name, role')
          .eq('id', user.id)
          .maybeSingle();
    } on PostgrestException catch (e) {
      if (!_isMissingRoleColumnError(e)) rethrow;

      profile = await _client
          .from('profiles')
          .select('id, company_id, language_code, full_name')
          .eq('id', user.id)
          .maybeSingle();
    }

    if (profile == null) {
      throw Exception('Perfil não encontrado.');
    }

    final String? companyId = profile['company_id']?.toString();
    final String languageCode = (profile['language_code'] ?? 'pt').toString();
    final String fullName = (profile['full_name'] ?? '').toString();
    final String role = _normalizeRole(profile['role']);

    if (companyId == null) {
      throw Exception('Usuário não possui empresa vinculada.');
    }

    // Fetch business name from companies table
    final company = await _client
        .from('companies')
        .select('business_name')
        .eq('id', companyId)
        .maybeSingle();

    final String businessName = (company?['business_name'] ?? '').toString();

    _cachedCompanyId = companyId;
    _cachedCompanyUserId = user.id;
    _cachedLanguageCode = languageCode;
    _cachedLanguageUserId = user.id;
    _cachedFullName = fullName;
    _cachedBusinessName = businessName;
    _cachedRole = role;

    return {
      'id': user.id,
      'company_id': _cachedCompanyId,
      'language_code': _cachedLanguageCode,
      'full_name': _cachedFullName,
      'business_name': _cachedBusinessName,
      'role': _cachedRole,
    };
  }

  Future<String> getCurrentCompanyId({bool forceRefresh = false}) async {
    final profile = await getCurrentProfile(forceRefresh: forceRefresh);
    final companyId = profile['company_id'];

    if (companyId == null) {
      throw Exception('Usuário não possui empresa vinculada.');
    }

    return companyId.toString();
  }

  Future<String> getCurrentFullName({bool forceRefresh = false}) async {
    final profile = await getCurrentProfile(forceRefresh: forceRefresh);
    return (profile['full_name'] ?? '').toString();
  }

  Future<String> getCurrentBusinessName({bool forceRefresh = false}) async {
    final profile = await getCurrentProfile(forceRefresh: forceRefresh);
    return (profile['business_name'] ?? '').toString();
  }

  Future<String> getCurrentLanguageCode({bool forceRefresh = false}) async {
    final profile = await getCurrentProfile(forceRefresh: forceRefresh);
    final languageCode = (profile['language_code'] ?? 'pt').toString();

    if (languageCode.isEmpty) return 'pt';
    return languageCode;
  }

  Future<String> getCurrentRole({bool forceRefresh = false}) async {
    final profile = await getCurrentProfile(forceRefresh: forceRefresh);
    return _normalizeRole(profile['role']);
  }

  Future<bool> isCurrentUserAdmin({bool forceRefresh = false}) async {
    final role = await getCurrentRole(forceRefresh: forceRefresh);
    return role == AppRoles.admin;
  }

  Future<void> updateCurrentLanguageCode(String languageCode) async {
    final user = currentUser;

    if (user == null) {
      throw Exception('Usuário não autenticado.');
    }

    const allowed = ['pt', 'es', 'en', 'ja'];

    if (!allowed.contains(languageCode)) {
      throw Exception('Idioma inválido.');
    }

    await _client
        .from('profiles')
        .update({'language_code': languageCode}).eq('id', user.id);

    _cachedLanguageCode = languageCode;
    _cachedLanguageUserId = user.id;
  }

  void _clearCaches() {
    _cachedCompanyId = null;
    _cachedCompanyUserId = null;
    _cachedLanguageCode = null;
    _cachedLanguageUserId = null;
    _cachedFullName = null;
    _cachedBusinessName = null;
    _cachedRole = null;
  }

  String _normalizeRole(dynamic value) {
    final normalized = (value ?? '').toString().trim().toLowerCase();
    if (AppRoles.supported.contains(normalized)) {
      return normalized;
    }
    return AppRoles.member;
  }

  bool _isMissingRoleColumnError(PostgrestException error) {
    final code = (error.code ?? '').trim();
    final message = (error.message).toLowerCase();
    return code == '42703' &&
        message.contains('column') &&
        message.contains('profiles.role');
  }

  Future<void> signOut() async {
    _clearCaches();
    await _client.auth.signOut();
  }

  /// Exclui permanentemente a conta do usuário logado e seus dados
  /// (exigência da App Store). Encerra a sessão local no final.
  Future<void> deleteAccount() async {
    final token = _client.auth.currentSession?.accessToken;
    if (token == null) {
      throw Exception('Sessão expirada. Entre novamente.');
    }

    final response = await http.post(
      Uri.parse('${apiBaseUrl()}/api/delete-account'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({}),
    );

    if (response.statusCode != 200) {
      throw Exception('Não foi possível excluir a conta (${response.statusCode}).');
    }

    _clearCaches();
    try {
      await _client.auth.signOut();
    } catch (_) {
      // O usuário já não existe no servidor; basta limpar a sessão local.
    }
  }

  Future<void> resetPasswordForEmail(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) {
      throw Exception('Informe seu e-mail.');
    }

    final String redirectTo = kIsWeb
        ? '${Uri.base.origin}/?type=recovery'
        : 'io.supabase.autonomo://reset-callback';

    await _client.auth.resetPasswordForEmail(
      cleanEmail,
      redirectTo: redirectTo,
    );
  }

  Future<void> updatePassword(String newPassword) async {
    final cleanPassword = newPassword.trim();
    if (cleanPassword.isEmpty) {
      throw Exception('Informe a nova senha.');
    }

    await _client.auth.updateUser(
      UserAttributes(password: cleanPassword),
    );
  }
}

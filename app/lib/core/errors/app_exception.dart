import 'package:supabase_flutter/supabase_flutter.dart';

/// Exceção tipada do app com mensagem em português pronta para exibir.
class AppException implements Exception {
  final String message;
  final String? code;
  final Object? originalError;

  const AppException(
    this.message, {
    this.code,
    this.originalError,
  });

  @override
  String toString() => 'AppException($code): $message';

  /// Converte qualquer exceção em AppException com mensagem amigável.
  factory AppException.from(Object error) {
    if (error is AppException) return error;

    if (error is AuthException) {
      return AppException(_authMessage(error), code: error.statusCode, originalError: error);
    }

    if (error is PostgrestException) {
      return AppException(_postgrestMessage(error), code: error.code, originalError: error);
    }

    if (error is StorageException) {
      return AppException(_storageMessage(error), originalError: error);
    }

    final msg = error.toString().toLowerCase();
    if (msg.contains('socketexception') || msg.contains('connection refused') ||
        msg.contains('network') || msg.contains('timeout')) {
      return AppException(
        'Sem conexão com o servidor. Verifique sua internet.',
        originalError: error,
      );
    }

    return AppException('Erro inesperado. Tente novamente.', originalError: error);
  }

  static String _authMessage(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (msg.contains('already registered') || msg.contains('user already exists')) {
      return 'Este e-mail já está cadastrado. Tente fazer login.';
    }
    if (msg.contains('email not confirmed')) {
      return 'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.';
    }
    if (msg.contains('weak password') || msg.contains('password should be')) {
      return 'Senha muito fraca. Use ao menos 6 caracteres.';
    }
    if (msg.contains('invalid email')) {
      return 'E-mail inválido.';
    }
    if (msg.contains('email rate limit') || msg.contains('too many requests')) {
      return 'Muitas tentativas. Aguarde alguns minutos.';
    }
    return e.message;
  }

  static String _postgrestMessage(PostgrestException e) {
    return switch (e.code) {
      '23505' => 'Registro duplicado. Tente novamente.',
      '23503' => 'Referência inválida. Verifique os dados.',
      '42501' => 'Sem permissão para esta operação.',
      'PGRST116' => 'Registro não encontrado.',
      _ => 'Erro no banco de dados. Tente novamente.',
    };
  }

  static String _storageMessage(StorageException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('exceeded') || msg.contains('too large')) {
      return 'Arquivo muito grande. Máximo permitido: 5MB.';
    }
    if (msg.contains('mime') || msg.contains('type')) {
      return 'Tipo de arquivo não permitido. Use JPEG ou PNG.';
    }
    return 'Erro ao processar arquivo. Tente novamente.';
  }
}

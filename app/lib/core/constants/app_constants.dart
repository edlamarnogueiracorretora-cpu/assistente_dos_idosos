// ignore_for_file: avoid_classes_with_only_static_members
class AppConstants {
  // ── Supabase ───────────────────────────────────────────────
  // Valores injetados via --dart-define-from-file=../.env
  // Nunca hardcode aqui em produção
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://CONFIGURE_EM_DOT_ENV.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'CONFIGURE_EM_DOT_ENV',
  );

  // ── App ────────────────────────────────────────────────────
  static const appName = 'Assistente Idosos';
  static const appVersion = '1.0.0';

  // ── Hidratação ────────────────────────────────────────────
  static const defaultWaterGoal = 8;
  static const waterStartHour = 7;
  static const waterEndHour = 21;

  // ── Notificações (IDs base) ───────────────────────────────
  static const notifMedicationBase = 1000;
  static const notifRoutineBase = 2000;
  static const notifWaterBase = 3000;
  static const notifSosId = 9999;

  // ── Timeouts ──────────────────────────────────────────────
  static const apiTimeout = Duration(seconds: 15);
  static const cacheTimeout = Duration(minutes: 5);

  // ── Paginação ─────────────────────────────────────────────
  static const pageSize = 20;
  static const chatHistoryLimit = 10;
}

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/datasources/supabase_datasource.dart';
import '../../domain/entities/entities.dart';
import '../../services/notification_service.dart';

// ── Datasource singleton ────────────────────────────────────────
final datasourceProvider = Provider<SupabaseDatasource>((ref) {
  return SupabaseDatasource(Supabase.instance.client);
});

// ── Auth state ──────────────────────────────────────────────────
final authStateProvider = StreamProvider<AuthState>((ref) {
  return ref.read(datasourceProvider).authStateStream;
});

final currentUserProvider = Provider<User?>((ref) {
  return Supabase.instance.client.auth.currentUser;
});

// ── Profile ─────────────────────────────────────────────────────
final profileProvider = FutureProvider<UserProfile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  return ref.read(datasourceProvider).getProfile();
});

// ── Elderly ─────────────────────────────────────────────────────
final selectedElderlyProvider = StateProvider<Elderly?>((ref) => null);

final elderlyListProvider = FutureProvider<List<Elderly>>((ref) async {
  return ref.read(datasourceProvider).getElderlyList();
});

// ── Medications ─────────────────────────────────────────────────
final medicationsProvider =
    FutureProvider.family<List<Medication>, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getMedications(elderlyId);
});

// ── Routine ─────────────────────────────────────────────────────
final routineProvider =
    FutureProvider.family<List<RoutineItem>, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getRoutineToday(elderlyId);
});

final waterLogProvider =
    FutureProvider.family<WaterLog, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getWaterLog(elderlyId);
});

// ── Vaccines ────────────────────────────────────────────────────
final vaccinesProvider =
    FutureProvider.family<List<Vaccine>, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getVaccines(elderlyId);
});

// ── Appointments ────────────────────────────────────────────────
final appointmentsProvider =
    FutureProvider.family<List<Appointment>, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getAppointments(elderlyId);
});

// ── Daily Summary ───────────────────────────────────────────────
final dailySummaryProvider =
    FutureProvider.family<DailySummary, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getDailySummary(elderlyId);
});

// ── Chat ────────────────────────────────────────────────────────
final chatHistoryProvider =
    FutureProvider.family<List<ChatMessage>, String>((ref, elderlyId) async {
  return ref.read(datasourceProvider).getChatHistory(elderlyId);
});

// ── Theme mode ──────────────────────────────────────────────────
// ThemeMode importado de 'package:flutter/material.dart'
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

// ── Notification service ────────────────────────────────────────
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

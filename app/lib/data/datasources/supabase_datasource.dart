import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_constants.dart';
import '../../core/errors/app_exception.dart';
import '../../core/utils/app_logger.dart';
import '../../domain/entities/entities.dart';

/// Datasource único — toda comunicação com o Supabase fica aqui.
/// As telas nunca chamam o Supabase diretamente.
class SupabaseDatasource {
  final SupabaseClient _client;

  SupabaseDatasource(this._client);

  String? get _uid => _client.auth.currentUser?.id;

  // ── AUTH ────────────────────────────────────────────────────
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
    String role = 'family',
  }) async {
    try {
      appLogger.d('[AUTH] signUp: $email role=$role');
      await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'name': name.trim(), 'phone': phone?.trim(), 'role': role},
      );
    } catch (e) {
      appLogger.e('[AUTH] signUp error', error: e);
      throw AppException.from(e);
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      appLogger.d('[AUTH] signIn: $email');
      await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } catch (e) {
      appLogger.e('[AUTH] signIn error', error: e);
      throw AppException.from(e);
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
    appLogger.d('[AUTH] signed out');
  }

  Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Session? get currentSession => _client.auth.currentSession;

  Stream<AuthState> get authStateStream => _client.auth.onAuthStateChange;

  // ── PROFILE ─────────────────────────────────────────────────
  Future<UserProfile> getProfile() async {
    try {
      final data = await _client.from('profiles').select().eq('id', _uid!).single();
      return _profileFromMap(data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<void> updateProfile({String? name, String? phone, String? photoUrl}) async {
    try {
      await _client.from('profiles').update({
        if (name != null) 'name': name.trim(),
        if (phone != null) 'phone': phone.trim(),
        if (photoUrl != null) 'photo_url': photoUrl,
      }).eq('id', _uid!);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<String> uploadAvatar(Uint8List bytes, String ext) async {
    try {
      final path = '$_uid/avatar.$ext';
      await _client.storage.from('avatars').uploadBinary(
        path, bytes, fileOptions: FileOptions(upsert: true),
      );
      return _client.storage.from('avatars').getPublicUrl(path);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  // ── ELDERLY ─────────────────────────────────────────────────
  Future<List<Elderly>> getElderlyList() async {
    try {
      final owned = await _client.from('elderly').select().eq('created_by', _uid!);
      final linked = await _client
          .from('elderly_users')
          .select('elderly(*)')
          .eq('user_id', _uid!);

      final all = <String, Elderly>{};
      for (final e in (owned as List)) all[e['id']] = _elderlyFromMap(e);
      for (final eu in (linked as List)) {
        final e = eu['elderly'] as Map<String, dynamic>?;
        if (e != null && !all.containsKey(e['id'])) all[e['id']] = _elderlyFromMap(e);
      }
      return all.values.toList()..sort((a, b) => a.name.compareTo(b.name));
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<Elderly> createElderly({required String name, required String birthDate}) async {
    try {
      final data = await _client.from('elderly').insert({
        'name': name.trim(),
        'birth_date': birthDate,
        'created_by': _uid,
      }).select().single();
      return _elderlyFromMap(data);
    } catch (e) {
      throw AppException.from(e);
    }
  }

  // ── MEDICATIONS ─────────────────────────────────────────────
  Future<List<Medication>> getMedications(String elderlyId) async {
    try {
      final meds = await _client
          .from('medications')
          .select()
          .eq('elderly_id', elderlyId)
          .eq('active', true)
          .order('created_at');

      final today = DateTime.now();
      final todayStart = DateTime(today.year, today.month, today.day).toIso8601String();

      return await Future.wait((meds as List).map((med) async {
        final conf = await _client
            .from('medication_confirmations')
            .select('status, confirmed_at')
            .eq('medication_id', med['id'])
            .gte('confirmed_at', todayStart)
            .order('confirmed_at', ascending: false)
            .limit(1);

        final latest = (conf as List).isNotEmpty ? conf.first : null;
        return _medicationFromMap(med, latest);
      }));
    } catch (e) {
      throw AppException.from(e);
    }
  }

  Future<void> createMedication({
    required String elderlyId, required String name,
    required String dose, required String frequency,
    required List<String> times, String? notes,
  }) async {
    try {
      await _client.from('medications').insert({
        'elderly_id': elderlyId, 'name': name.trim(), 'dose': dose.trim(),
        'frequency': frequency, 'times': times,
        if (notes != null) 'notes': notes.trim(),
      });
    } catch (e) { throw AppException.from(e); }
  }

  Future<void> confirmMedication({required String medicationId, required String status}) async {
    try {
      await _client.from('medication_confirmations').insert({
        'medication_id': medicationId, 'status': status, 'user_id': _uid,
      });
    } catch (e) { throw AppException.from(e); }
  }

  // ── ROUTINE ─────────────────────────────────────────────────
  Future<List<RoutineItem>> getRoutineToday(String elderlyId) async {
    try {
      final items = await _client
          .from('routine_items')
          .select()
          .eq('elderly_id', elderlyId)
          .eq('active', true)
          .order('sort_order');

      final todayStart = DateTime.now();
      final startStr = DateTime(todayStart.year, todayStart.month, todayStart.day).toIso8601String();

      return await Future.wait((items as List).map((item) async {
        final conf = await _client
            .from('routine_confirmations')
            .select('id')
            .eq('routine_item_id', item['id'])
            .gte('confirmed_at', startStr)
            .limit(1);
        return _routineItemFromMap(item, done: (conf as List).isNotEmpty);
      }));
    } catch (e) { throw AppException.from(e); }
  }

  Future<void> confirmRoutineItem(String itemId) async {
    try {
      await _client.from('routine_confirmations').insert({'routine_item_id': itemId, 'user_id': _uid});
    } catch (e) { throw AppException.from(e); }
  }

  Future<WaterLog> getWaterLog(String elderlyId) async {
    try {
      final today = _todayStr();
      final data = await _client
          .from('water_logs').select()
          .eq('elderly_id', elderlyId).eq('date', today).maybeSingle();
      if (data == null) return WaterLog(elderlyId: elderlyId, cups: 0, goalCups: AppConstants.defaultWaterGoal, date: DateTime.now());
      return WaterLog(
        elderlyId: elderlyId,
        cups: data['cups'] as int,
        goalCups: data['goal_cups'] as int,
        date: DateTime.now(),
      );
    } catch (e) { throw AppException.from(e); }
  }

  Future<WaterLog> upsertWaterLog({required String elderlyId, required int cups, int goalCups = 8}) async {
    try {
      final today = _todayStr();
      await _client.from('water_logs').upsert(
        {'elderly_id': elderlyId, 'cups': cups, 'goal_cups': goalCups, 'date': today},
        onConflict: 'elderly_id,date',
      );
      return WaterLog(elderlyId: elderlyId, cups: cups, goalCups: goalCups, date: DateTime.now());
    } catch (e) { throw AppException.from(e); }
  }

  // ── VACCINES ────────────────────────────────────────────────
  Future<List<Vaccine>> getVaccines(String elderlyId) async {
    try {
      final data = await _client.from('vaccines').select()
          .eq('elderly_id', elderlyId).order('applied_at', ascending: false);
      return (data as List).cast<Map<String,dynamic>>().map<Vaccine>(_vaccineFromMap).toList();
    } catch (e) { throw AppException.from(e); }
  }

  Future<void> createVaccine({
    required String elderlyId, required String name,
    required String appliedAt, String? nextDose, String? notes,
  }) async {
    try {
      await _client.from('vaccines').insert({
        'elderly_id': elderlyId, 'name': name.trim(), 'applied_at': appliedAt,
        if (nextDose != null) 'next_dose': nextDose,
        if (notes != null) 'notes': notes.trim(),
      });
    } catch (e) { throw AppException.from(e); }
  }

  // ── APPOINTMENTS ────────────────────────────────────────────
  Future<List<Appointment>> getAppointments(String elderlyId) async {
    try {
      final data = await _client.from('appointments').select()
          .eq('elderly_id', elderlyId).order('date_time');
      return (data as List).cast<Map<String,dynamic>>().map<Appointment>(_appointmentFromMap).toList();
    } catch (e) { throw AppException.from(e); }
  }

  Future<void> createAppointment({
    required String elderlyId, required String specialty,
    required String doctorName, required String location,
    required String dateTime, String? notes,
  }) async {
    try {
      await _client.from('appointments').insert({
        'elderly_id': elderlyId, 'specialty': specialty.trim(),
        'doctor_name': doctorName.trim(), 'location': location.trim(),
        'date_time': dateTime, if (notes != null) 'notes': notes.trim(),
      });
    } catch (e) { throw AppException.from(e); }
  }

  // ── EMERGENCY ───────────────────────────────────────────────
  Future<void> triggerSOS(String elderlyId) async {
    try {
      await _client.from('emergencies').insert({'elderly_id': elderlyId, 'triggered_by': _uid});
    } catch (e) { throw AppException.from(e); }
  }

  // ── AI CHAT ─────────────────────────────────────────────────
  Future<List<ChatMessage>> getChatHistory(String elderlyId) async {
    try {
      final data = await _client.from('chat_messages').select()
          .eq('elderly_id', elderlyId)
          .order('created_at', ascending: false)
          .limit(AppConstants.chatHistoryLimit);
      final msgs = (data as List).cast<Map<String,dynamic>>().map<ChatMessage>(_chatMsgFromMap).toList();
      return msgs.reversed.toList();
    } catch (e) { return []; }
  }

  Future<String> sendAIMessage({required String elderlyId, required String message}) async {
    try {
      final res = await _client.functions.invoke(
        'ai-chat', body: {'elderly_id': elderlyId, 'message': message},
      );
      if (res.status != 200) throw const AppException('Assistente indisponível. Tente novamente.');
      return (res.data as Map)['response'] as String;
    } catch (e) {
      if (e is AppException) rethrow;
      throw AppException.from(e);
    }
  }

  // ── DAILY SUMMARY ───────────────────────────────────────────
  Future<DailySummary> getDailySummary(String elderlyId) async {
    try {
      final res = await _client.rpc('fn_daily_summary', params: {'p_elderly_id': elderlyId});
      final data = res as Map<String, dynamic>;
      final apptData = data['next_appointment'] as Map<String, dynamic>?;
      return DailySummary(
        medicationsTotal: data['medications_total'] as int? ?? 0,
        medicationsTaken: data['medications_taken'] as int? ?? 0,
        routineTotal: data['routine_total'] as int? ?? 0,
        routineDone: data['routine_done'] as int? ?? 0,
        waterCups: data['water_cups'] as int? ?? 0,
        waterGoal: data['water_goal'] as int? ?? 8,
        recentEmergencies: data['recent_emergencies'] as int? ?? 0,
        nextAppointment: apptData != null ? _appointmentFromMap({...apptData, 'id': '', 'elderly_id': elderlyId, 'status': 'scheduled'}) : null,
      );
    } catch (e) {
      throw AppException.from(e);
    }
  }

  // ── Helpers ─────────────────────────────────────────────────
  String _todayStr() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2,'0')}-${now.day.toString().padLeft(2,'0')}';
  }

  UserProfile _profileFromMap(Map<String, dynamic> m) => UserProfile(
        id: m['id'], name: m['name'], phone: m['phone'], role: m['role'], photoUrl: m['photo_url'],
      );

  Elderly _elderlyFromMap(Map<String, dynamic> m) => Elderly(
        id: m['id'], name: m['name'],
        birthDate: DateTime.parse(m['birth_date']),
        photoUrl: m['photo_url'], notes: m['notes'], createdBy: m['created_by'],
      );

  Medication _medicationFromMap(Map<String, dynamic> m, Map<String, dynamic>? conf) => Medication(
        id: m['id'], elderlyId: m['elderly_id'], name: m['name'], dose: m['dose'],
        frequency: m['frequency'], times: List<String>.from(m['times'] ?? []),
        notes: m['notes'], active: m['active'] ?? true,
        confirmed: conf?['status'] == 'taken',
        todayStatus: conf?['status'],
      );

  RoutineItem _routineItemFromMap(Map<String, dynamic> m, {bool done = false}) => RoutineItem(
        id: m['id'], elderlyId: m['elderly_id'], title: m['title'], subtitle: m['subtitle'],
        time: m['time'], category: m['category'], sortOrder: m['sort_order'] ?? 0, done: done,
      );

  Vaccine _vaccineFromMap(Map<String, dynamic> m) => Vaccine(
        id: m['id'], elderlyId: m['elderly_id'], name: m['name'],
        appliedAt: DateTime.parse(m['applied_at']),
        nextDose: m['next_dose'] != null ? DateTime.parse(m['next_dose']) : null,
        notes: m['notes'],
      );

  Appointment _appointmentFromMap(Map<String, dynamic> m) => Appointment(
        id: m['id'], elderlyId: m['elderly_id'] ?? '', specialty: m['specialty'],
        doctorName: m['doctor_name'], location: m['location'],
        dateTime: DateTime.parse(m['date_time']),
        notes: m['notes'], status: m['status'] ?? 'scheduled',
      );

  ChatMessage _chatMsgFromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id'], elderlyId: m['elderly_id'], role: m['role'], content: m['content'],
        createdAt: DateTime.parse(m['created_at']),
      );
}

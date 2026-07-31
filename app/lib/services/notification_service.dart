import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';

/// NotificationService
/// Compatível com:
///   flutter_local_notifications ^21.0.0
///   flutter_timezone ^5.1.0
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    // flutter_timezone 5.x: TimezoneInfo.identifier (não .name)
    final tzInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    appLogger.d('[NOTIF] Timezone: ${tzInfo.identifier}');

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    // flutter_local_notifications v21: initialize usa parâmetro nomeado settings:
    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
    );

    await _createChannels();
    appLogger.d('[NOTIF] Initialized');
  }

  Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'medications', 'Medicamentos',
      description: 'Lembretes de medicamentos diários',
      importance: Importance.high, playSound: true, enableVibration: true,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'water', 'Hidratação', description: 'Lembretes de água',
      importance: Importance.defaultImportance,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'routine', 'Rotina', description: 'Lembretes de rotina diária',
      importance: Importance.defaultImportance,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'emergency', 'Emergência', description: 'Alertas SOS',
      importance: Importance.max, playSound: true, enableVibration: true,
    ));
  }

  /// Agenda medicamento — repete diariamente no horário.
  Future<void> scheduleMedication({
    required int id, required String name,
    required String dose, required int hour, required int minute,
  }) async {
    // v21: zonedSchedule usa parâmetros nomeados: id:, title:, body:, scheduledDate:, notificationDetails:
    await _plugin.zonedSchedule(
      id: id,
      title: 'Hora do medicamento 💊',
      body: '$name — $dose',
      scheduledDate: _next(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('medications', 'Medicamentos',
            importance: Importance.high, priority: Priority.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    appLogger.d('[NOTIF] Medication scheduled: $name at $hour:$minute');
  }

  /// Agenda lembretes de água ao longo do dia.
  Future<void> scheduleWaterReminders({
    required int goalCups,
    int startHour = AppConstants.waterStartHour,
    int endHour = AppConstants.waterEndHour,
  }) async {
    // Cancela lembretes anteriores (IDs 3000–3049)
    for (int i = AppConstants.notifWaterBase; i < AppConstants.notifWaterBase + 50; i++) {
      await _plugin.cancel(id: i);
    }
    final interval = ((endHour - startHour) * 60) ~/ goalCups;
    for (int i = 0; i < goalCups; i++) {
      final total = startHour * 60 + i * interval;
      await _plugin.zonedSchedule(
        id: AppConstants.notifWaterBase + i,
        title: 'Hora de beber água 💧',
        body: '${i + 1} de $goalCups copos. Continue assim!',
        scheduledDate: _next(total ~/ 60, total % 60),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('water', 'Hidratação'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  /// Agenda lembrete de rotina.
  Future<void> scheduleRoutineItem({
    required int id, required String title, required String body,
    required int hour, required int minute,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _next(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('routine', 'Rotina'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Notificação imediata (SOS, alertas).
  Future<void> showImmediate({
    required int id, required String title, required String body,
    bool isEmergency = false,
  }) async {
    // v21: show() usa parâmetros posicionais (id, title, body, details)
    await _plugin.show(
      id, title, body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          isEmergency ? 'emergency' : 'routine',
          isEmergency ? 'Emergência' : 'Alertas',
          importance: Importance.max, priority: Priority.max,
          fullScreenIntent: isEmergency,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  // v21: cancel() usa parâmetro nomeado id:
  Future<void> cancel(int id) => _plugin.cancel(id: id);
  Future<void> cancelAll() => _plugin.cancelAll();

  static tz.TZDateTime _next(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (t.isBefore(now)) t = t.add(const Duration(days: 1));
    return t;
  }
}

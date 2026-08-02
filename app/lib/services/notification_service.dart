import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../core/constants/app_constants.dart';
import '../core/utils/app_logger.dart';

/// NotificationService
///
/// Compatível com flutter_local_notifications ^21.0.0
/// Assinaturas verificadas no código-fonte (v21.0.0):
///
///   initialize({
///     required InitializationSettings settings,
///     ...
///   })
///
///   show({
///     required int id,          ← nomeado
///     String? title,            ← nomeado
///     String? body,             ← nomeado
///     NotificationDetails? notificationDetails,  ← nomeado
///     String? payload,
///   })
///
///   zonedSchedule({
///     required int id,          ← nomeado
///     required TZDateTime scheduledDate,
///     required NotificationDetails notificationDetails,
///     required AndroidScheduleMode androidScheduleMode,
///     String? title,
///     String? body,
///     DateTimeComponents? matchDateTimeComponents,
///   })
///
///   cancel({required int id, String? tag})
///
/// flutter_timezone ^5.1.0:
///   getLocalTimezone() → TimezoneInfo
///   TimezoneInfo.identifier  (não .name)
class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    final tzInfo = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
    appLogger.d('[NOTIF] Timezone: ${tzInfo.identifier}');

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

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
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'water', 'Hidratação',
      description: 'Lembretes para beber água',
      importance: Importance.defaultImportance,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'routine', 'Rotina',
      description: 'Lembretes de rotina diária',
      importance: Importance.defaultImportance,
    ));
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      'emergency', 'Emergência',
      description: 'Alertas de emergência SOS',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    ));
  }

  /// Agenda medicamento — repete diariamente no horário.
  Future<void> scheduleMedication({
    required int id,
    required String name,
    required String dose,
    required int hour,
    required int minute,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: _next(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'medications', 'Medicamentos',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: 'Hora do medicamento 💊',
      body: '$name — $dose',
      matchDateTimeComponents: DateTimeComponents.time,
    );
    appLogger.d('[NOTIF] Medication scheduled: $name at $hour:$minute');
  }

  /// Agenda lembretes de hidratação ao longo do dia.
  Future<void> scheduleWaterReminders({
    required int goalCups,
    int startHour = AppConstants.waterStartHour,
    int endHour = AppConstants.waterEndHour,
  }) async {
    for (int i = AppConstants.notifWaterBase; i < AppConstants.notifWaterBase + 50; i++) {
      await _plugin.cancel(id: i);
    }
    final interval = ((endHour - startHour) * 60) ~/ goalCups;
    for (int i = 0; i < goalCups; i++) {
      final total = startHour * 60 + i * interval;
      await _plugin.zonedSchedule(
        id: AppConstants.notifWaterBase + i,
        scheduledDate: _next(total ~/ 60, total % 60),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails('water', 'Hidratação'),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        title: 'Hora de beber água 💧',
        body: '${i + 1} de $goalCups copos. Continue assim!',
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  /// Agenda lembrete de item de rotina.
  Future<void> scheduleRoutineItem({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: _next(hour, minute),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('routine', 'Rotina'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      title: title,
      body: body,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Exibe notificação imediata (SOS, alertas urgentes).
  Future<void> showImmediate({
    required int id,
    required String title,
    required String body,
    bool isEmergency = false,
  }) async {
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          isEmergency ? 'emergency' : 'routine',
          isEmergency ? 'Emergência' : 'Alertas',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: isEmergency,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  Future<void> cancel(int id) => _plugin.cancel(id: id);

  Future<void> cancelAll() => _plugin.cancelAll();

  static tz.TZDateTime _next(int h, int m) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    if (t.isBefore(now)) t = t.add(const Duration(days: 1));
    return t;
  }
}

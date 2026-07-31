import 'package:equatable/equatable.dart';

// ── User / Profile ─────────────────────────────────────────────
class UserProfile extends Equatable {
  final String id;
  final String name;
  final String? phone;
  final String role; // 'elderly' | 'family' | 'caregiver'
  final String? photoUrl;

  const UserProfile({
    required this.id,
    required this.name,
    this.phone,
    required this.role,
    this.photoUrl,
  });

  @override
  List<Object?> get props => [id, name, phone, role, photoUrl];

  UserProfile copyWith({String? name, String? phone, String? photoUrl}) => UserProfile(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        role: role,
        photoUrl: photoUrl ?? this.photoUrl,
      );
}

// ── Elderly ────────────────────────────────────────────────────
class Elderly extends Equatable {
  final String id;
  final String name;
  final DateTime birthDate;
  final String? photoUrl;
  final String? notes;
  final String createdBy;

  const Elderly({
    required this.id,
    required this.name,
    required this.birthDate,
    this.photoUrl,
    this.notes,
    required this.createdBy,
  });

  int get age {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) age--;
    return age;
  }

  @override
  List<Object?> get props => [id, name, birthDate, photoUrl, createdBy];
}

// ── Medication ─────────────────────────────────────────────────
class Medication extends Equatable {
  final String id;
  final String elderlyId;
  final String name;
  final String dose;
  final String frequency;
  final List<String> times;
  final String? notes;
  final bool active;
  final bool confirmed;       // confirmado hoje
  final String? todayStatus;  // 'taken' | 'skipped' | 'snoozed'

  const Medication({
    required this.id,
    required this.elderlyId,
    required this.name,
    required this.dose,
    required this.frequency,
    required this.times,
    this.notes,
    this.active = true,
    this.confirmed = false,
    this.todayStatus,
  });

  @override
  List<Object?> get props => [id, name, confirmed, todayStatus];
}

// ── Routine Item ────────────────────────────────────────────────
class RoutineItem extends Equatable {
  final String id;
  final String elderlyId;
  final String title;
  final String? subtitle;
  final String time; // HH:mm
  final String category; // 'food' | 'medicine' | 'exercise' | 'sleep' | 'water' | 'activity'
  final int sortOrder;
  final bool done;

  const RoutineItem({
    required this.id,
    required this.elderlyId,
    required this.title,
    this.subtitle,
    required this.time,
    required this.category,
    this.sortOrder = 0,
    this.done = false,
  });

  RoutineItem copyWith({bool? done}) => RoutineItem(
        id: id, elderlyId: elderlyId, title: title, subtitle: subtitle,
        time: time, category: category, sortOrder: sortOrder, done: done ?? this.done,
      );

  @override
  List<Object?> get props => [id, done];
}

// ── Water Log ───────────────────────────────────────────────────
class WaterLog extends Equatable {
  final String elderlyId;
  final int cups;
  final int goalCups;
  final DateTime date;

  const WaterLog({
    required this.elderlyId,
    required this.cups,
    required this.goalCups,
    required this.date,
  });

  bool get goalReached => cups >= goalCups;
  double get progress => goalCups > 0 ? cups / goalCups : 0;

  WaterLog copyWith({int? cups}) =>
      WaterLog(elderlyId: elderlyId, cups: cups ?? this.cups, goalCups: goalCups, date: date);

  @override
  List<Object?> get props => [elderlyId, cups, goalCups, date];
}

// ── Vaccine ─────────────────────────────────────────────────────
class Vaccine extends Equatable {
  final String id;
  final String elderlyId;
  final String name;
  final DateTime appliedAt;
  final DateTime? nextDose;
  final String? notes;

  const Vaccine({
    required this.id,
    required this.elderlyId,
    required this.name,
    required this.appliedAt,
    this.nextDose,
    this.notes,
  });

  @override
  List<Object?> get props => [id, name, appliedAt];
}

// ── Appointment ─────────────────────────────────────────────────
class Appointment extends Equatable {
  final String id;
  final String elderlyId;
  final String specialty;
  final String doctorName;
  final String location;
  final DateTime dateTime;
  final String? notes;
  final String status; // 'scheduled' | 'completed' | 'cancelled'

  const Appointment({
    required this.id,
    required this.elderlyId,
    required this.specialty,
    required this.doctorName,
    required this.location,
    required this.dateTime,
    this.notes,
    this.status = 'scheduled',
  });

  bool get isToday {
    final now = DateTime.now();
    return dateTime.year == now.year && dateTime.month == now.month && dateTime.day == now.day;
  }

  @override
  List<Object?> get props => [id, specialty, dateTime, status];
}

// ── Chat Message ────────────────────────────────────────────────
class ChatMessage extends Equatable {
  final String? id;
  final String elderlyId;
  final String role; // 'user' | 'assistant'
  final String content;
  final DateTime createdAt;
  final bool isOffline;

  const ChatMessage({
    this.id,
    required this.elderlyId,
    required this.role,
    required this.content,
    DateTime? createdAt,
    this.isOffline = false,
  }) : createdAt = createdAt ?? const _Now();

  bool get isAI => role == 'assistant';

  @override
  List<Object?> get props => [id, role, content, createdAt];
}

// Helper para default DateTime
class _Now implements DateTime {
  const _Now();
  @override
  dynamic noSuchMethod(Invocation i) => DateTime.now().noSuchMethod(i);
}

// ── Daily Summary ────────────────────────────────────────────────
class DailySummary extends Equatable {
  final int medicationsTotal;
  final int medicationsTaken;
  final int routineTotal;
  final int routineDone;
  final int waterCups;
  final int waterGoal;
  final Appointment? nextAppointment;
  final int recentEmergencies;

  const DailySummary({
    required this.medicationsTotal,
    required this.medicationsTaken,
    required this.routineTotal,
    required this.routineDone,
    required this.waterCups,
    required this.waterGoal,
    this.nextAppointment,
    this.recentEmergencies = 0,
  });

  double get medicationProgress =>
      medicationsTotal > 0 ? medicationsTaken / medicationsTotal : 0;
  double get routineProgress =>
      routineTotal > 0 ? routineDone / routineTotal : 0;

  @override
  List<Object?> get props => [medicationsTotal, medicationsTaken, routineTotal, routineDone, waterCups];
}

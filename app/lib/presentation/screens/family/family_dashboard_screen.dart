import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class FamilyDashboardScreen extends ConsumerWidget {
  const FamilyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        BlueHeader(
          title: 'Painel Familiar',
          subtitle: elderly != null ? 'Acompanhando ${elderly.name.split(' ').first}' : null,
        ),
        Expanded(
          child: elderly == null
              ? const Center(child: Text('Selecione um idoso na tela Início',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16)))
              : _DashboardBody(elderly: elderly),
        ),
      ]),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  final Elderly elderly;
  const _DashboardBody({required this.elderly});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dailySummaryProvider(elderly.id));
    final medsAsync    = ref.watch(medicationsProvider(elderly.id));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dailySummaryProvider(elderly.id));
        ref.invalidate(medicationsProvider(elderly.id));
      },
      child: ListView(padding: const EdgeInsets.all(16), children: [
        // Card do idoso
        _ElderlyInfoCard(elderly: elderly),
        const SizedBox(height: 8),

        // Resumo do dia
        const SectionLabel('Resumo de hoje'),
        summaryAsync.when(
          loading: () => const LoadingCard(height: 160),
          error: (e, _) => ErrorCard(message: e.toString()),
          data: (s) => _SummaryGrid(summary: s),
        ),
        const SizedBox(height: 8),

        // Próxima consulta
        summaryAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (s) => s.nextAppointment != null
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SectionLabel('Próxima consulta'),
                  _NextAppointmentCard(a: s.nextAppointment!),
                  const SizedBox(height: 8),
                ])
              : const SizedBox.shrink(),
        ),

        // Status de medicamentos
        const SectionLabel('Medicamentos hoje'),
        medsAsync.when(
          loading: () => const LoadingCard(),
          error: (e, _) => ErrorCard(message: e.toString()),
          data: (meds) => meds.isEmpty
              ? const AppCard(child: Text('Nenhum medicamento cadastrado.'))
              : Column(
                  children: meds.map((m) => _MedStatusRow(med: m)).toList()),
        ),

        const SizedBox(height: 8),
        // Emergências recentes
        summaryAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (s) => s.recentEmergencies > 0
              ? AppCard(
                  borderColor: AppColors.error,
                  backgroundColor: AppColors.errorLight,
                  child: Row(children: [
                    const Icon(Icons.warning_amber_outlined, color: AppColors.error, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${s.recentEmergencies} pedido(s) de ajuda nas últimas 24h.',
                        style: const TextStyle(fontSize: 16, color: AppColors.error, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ]),
                )
              : const SizedBox.shrink(),
        ),
      ]),
    );
  }
}

class _ElderlyInfoCard extends StatelessWidget {
  final Elderly elderly;
  const _ElderlyInfoCard({required this.elderly});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(children: [
        InitialsAvatar(name: elderly.name, radius: 30, color: AppColors.primary),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(elderly.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            Text('${elderly.age} anos', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            if (elderly.notes != null && elderly.notes!.isNotEmpty)
              Text(elderly.notes!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final DailySummary summary;
  const _SummaryGrid({required this.summary});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(children: [
        Row(children: [
          _MetricTile('Remédios', '${summary.medicationsTaken}/${summary.medicationsTotal}',
              Icons.medication, AppColors.catMedicine,
              progress: summary.medicationProgress),
          const SizedBox(width: 12),
          _MetricTile('Rotina', '${summary.routineDone}/${summary.routineTotal}',
              Icons.checklist, AppColors.teal,
              progress: summary.routineProgress),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _MetricTile('Água', '${summary.waterCups}/${summary.waterGoal} copos',
              Icons.water_drop, AppColors.catWater,
              progress: summary.waterGoal > 0 ? summary.waterCups / summary.waterGoal : 0),
          const SizedBox(width: 12),
          _MetricTile('Emergências', '${summary.recentEmergencies} hoje',
              Icons.sos, summary.recentEmergencies > 0 ? AppColors.error : AppColors.textSecondary,
              progress: null),
        ]),
      ]),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final double? progress;
  const _MetricTile(this.label, this.value, this.icon, this.color, {this.progress});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
          ]),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
          if (progress != null) ...[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress!.clamp(0.0, 1.0), minHeight: 5,
                backgroundColor: Colors.white,
                valueColor: AlwaysStoppedAnimation(color),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  final Appointment a;
  const _NextAppointmentCard({required this.a});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat("dd/MM/yyyy 'às' HH:mm");
    return AppCard(
      borderColor: a.isToday ? AppColors.primary : null,
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
          child: const Icon(Icons.event, color: AppColors.primary, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.specialty, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            Text('${a.doctorName} — ${a.location}',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.schedule, size: 13, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(fmt.format(a.dateTime),
                  style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w500)),
            ]),
          ]),
        ),
        if (a.isToday) Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
          child: const Text('Hoje', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

class _MedStatusRow extends StatelessWidget {
  final Medication med;
  const _MedStatusRow({required this.med});

  @override
  Widget build(BuildContext context) {
    final color = switch (med.todayStatus) {
      'taken'   => AppColors.success,
      'skipped' => AppColors.error,
      'snoozed' => AppColors.warning,
      _         => AppColors.textSecondary,
    };
    final label = switch (med.todayStatus) {
      'taken'   => '✓ Tomado',
      'skipped' => '✗ Pulado',
      'snoozed' => '⏰ Adiado',
      _         => 'Pendente',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(Icons.medication, color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(med.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            Text(med.times.join(', '), style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Text(label, style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }
}

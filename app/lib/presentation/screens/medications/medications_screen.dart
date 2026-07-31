import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class MedicationsScreen extends ConsumerWidget {
  const MedicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedElderly = ref.watch(selectedElderlyProvider);

    return Scaffold(
      body: Column(
        children: [
          BlueHeader(
            title: 'Medicamentos',
            subtitle: selectedElderly != null ? 'Hoje — ${DateFormat("d 'de' MMMM", 'pt_BR').format(DateTime.now())}' : null,
            trailing: [
              IconButton(
                icon: const Icon(Icons.add, color: Colors.white, size: 28),
                onPressed: () => context.push(AppRoutes.addMedication),
              ),
            ],
          ),
          Expanded(
            child: selectedElderly == null
                ? const _NoElderlyMessage()
                : _MedicationsList(elderlyId: selectedElderly.id),
          ),
        ],
      ),
    );
  }
}

class _NoElderlyMessage extends StatelessWidget {
  const _NoElderlyMessage();
  @override
  Widget build(BuildContext context) => const Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.person_search, size: 64, color: AppColors.textSecondary),
          SizedBox(height: 12),
          Text('Selecione um idoso na tela Início', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
        ]),
      );
}

class _MedicationsList extends ConsumerWidget {
  final String elderlyId;
  const _MedicationsList({required this.elderlyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final medsAsync = ref.watch(medicationsProvider(elderlyId));

    return medsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _ErrorView(message: e.toString(), onRetry: () => ref.invalidate(medicationsProvider(elderlyId))),
      data: (meds) {
        if (meds.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.medication_outlined, size: 72, color: AppColors.textSecondary),
              const SizedBox(height: 16),
              const Text('Nenhum medicamento cadastrado', style: TextStyle(fontSize: 18, color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: AppButton(
                  label: 'Cadastrar medicamento',
                  icon: Icons.add,
                  onTap: () => context.push(AppRoutes.addMedication),
                  height: 52,
                ),
              ),
            ]),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(medicationsProvider(elderlyId)),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: meds.length,
            itemBuilder: (_, i) => _MedicationCard(med: meds[i], elderlyId: elderlyId),
          ),
        );
      },
    );
  }
}

class _MedicationCard extends ConsumerStatefulWidget {
  final Medication med;
  final String elderlyId;
  const _MedicationCard({required this.med, required this.elderlyId});

  @override
  ConsumerState<_MedicationCard> createState() => _MedicationCardState();
}

class _MedicationCardState extends ConsumerState<_MedicationCard> {
  bool _loading = false;

  Color get _bgColor {
    return switch (widget.med.todayStatus) {
      'taken'   => AppColors.successLight,
      'skipped' => AppColors.errorLight,
      'snoozed' => AppColors.warningLight,
      _         => Colors.white,
    };
  }

  Color get _borderColor {
    return switch (widget.med.todayStatus) {
      'taken'   => AppColors.success,
      'skipped' => AppColors.error,
      'snoozed' => AppColors.warning,
      _         => AppColors.border,
    };
  }

  Future<void> _confirm(String status) async {
    setState(() => _loading = true);
    try {
      await ref.read(datasourceProvider).confirmMedication(
        medicationId: widget.med.id, status: status,
      );
      ref.invalidate(medicationsProvider(widget.elderlyId));
      ref.invalidate(dailySummaryProvider(widget.elderlyId));
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final med = widget.med;
    return AppCard(
      backgroundColor: _bgColor,
      borderColor: _borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42, height: 42,
                decoration: const BoxDecoration(color: AppColors.catMedicineBg, shape: BoxShape.circle),
                child: const Icon(Icons.medication, color: AppColors.catMedicine, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(med.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  Text(med.dose, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ]),
              ),
              _statusBadge(med.todayStatus),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: med.times.map((t) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.schedule, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(t, style: const TextStyle(fontSize: 14, color: AppColors.primary, fontWeight: FontWeight.w500)),
              ]),
            )).toList(),
          ),
          if (med.notes != null) ...[
            const SizedBox(height: 8),
            Text(med.notes!, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
          if (med.todayStatus == null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            _loading
                ? const Center(child: CircularProgressIndicator())
                : Row(children: [
                    Expanded(child: _ActionBtn('✓ Tomei', AppColors.success, () => _confirm('taken'))),
                    const SizedBox(width: 8),
                    Expanded(child: _ActionBtn('⏰ Depois', AppColors.warning, () => _confirm('snoozed'))),
                    const SizedBox(width: 8),
                    Expanded(child: _ActionBtn('✗ Pulei', AppColors.error, () => _confirm('skipped'))),
                  ]),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(String? status) {
    return switch (status) {
      'taken'   => StatusBadge.done(label: 'Tomado'),
      'skipped' => StatusBadge.late(label: 'Pulado'),
      'snoozed' => StatusBadge.pending(label: 'Adiado'),
      _         => StatusBadge.pending(label: 'Pendente'),
    };
  }
}

class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(this.label, this.color, this.onTap);

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: color,
        backgroundColor: color.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
      child: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.error_outline, size: 48, color: AppColors.error),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
      const SizedBox(height: 16),
      TextButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Tentar novamente')),
    ]),
  );
}

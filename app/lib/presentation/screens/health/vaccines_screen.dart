import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class VaccinesScreen extends ConsumerWidget {
  const VaccinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        BlueHeader(
          title: 'Vacinas',
          showBack: true,
          trailing: [
            IconButton(
              icon: const Icon(Icons.add, color: Colors.white, size: 28),
              onPressed: () => _showAddSheet(context, ref, elderly?.id ?? ''),
            ),
          ],
        ),
        Expanded(
          child: elderly == null
              ? const Center(child: Text('Selecione um idoso'))
              : _VaccinesList(elderlyId: elderly.id),
        ),
      ]),
    );
  }

  void _showAddSheet(BuildContext ctx, WidgetRef ref, String elderlyId) {
    showModalBottomSheet(
      context: ctx, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddVaccineSheet(elderlyId: elderlyId, ref: ref),
    );
  }
}

class _VaccinesList extends ConsumerWidget {
  final String elderlyId;
  const _VaccinesList({required this.elderlyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(vaccinesProvider(elderlyId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorCard(message: e.toString()),
      data: (vaccines) {
        if (vaccines.isEmpty) {
          return Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.vaccines_outlined, size: 64, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              const Text('Nenhuma vacina cadastrada',
                  style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: AppButton(
                  label: 'Registrar vacina', icon: Icons.add, height: 52,
                  onTap: () => showModalBottomSheet(
                    context: context, isScrollControlled: true,
                    shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                    builder: (_) => _AddVaccineSheet(elderlyId: elderlyId, ref: ref),
                  ),
                ),
              ),
            ]),
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(vaccinesProvider(elderlyId)),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: vaccines.length,
            itemBuilder: (_, i) => _VaccineCard(v: vaccines[i]),
          ),
        );
      },
    );
  }
}

class _VaccineCard extends StatelessWidget {
  final Vaccine v;
  const _VaccineCard({required this.v});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final hasNextDose = v.nextDose != null;
    final nextDoseOverdue = hasNextDose && v.nextDose!.isBefore(DateTime.now());

    return AppCard(
      borderColor: nextDoseOverdue ? AppColors.warning : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 46, height: 46,
          decoration: const BoxDecoration(color: Color(0xFFE0F2F1), shape: BoxShape.circle),
          child: const Icon(Icons.vaccines, color: AppColors.teal, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(v.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.check_circle_outline, size: 14, color: AppColors.success),
              const SizedBox(width: 4),
              Text('Aplicada em ${fmt.format(v.appliedAt)}',
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ]),
            if (hasNextDose) ...[
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.event, size: 14,
                    color: nextDoseOverdue ? AppColors.warning : AppColors.textSecondary),
                const SizedBox(width: 4),
                Text('Próxima dose: ${fmt.format(v.nextDose!)}',
                    style: TextStyle(
                        fontSize: 13,
                        color: nextDoseOverdue ? AppColors.warning : AppColors.textSecondary,
                        fontWeight: nextDoseOverdue ? FontWeight.w600 : FontWeight.normal)),
              ]),
            ],
            if (v.notes != null) ...[
              const SizedBox(height: 4),
              Text(v.notes!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ]),
        ),
        if (nextDoseOverdue)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: AppColors.warningLight, borderRadius: BorderRadius.circular(12)),
            child: const Text('Vencida', style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}

class _AddVaccineSheet extends StatefulWidget {
  final String elderlyId;
  final WidgetRef ref;
  const _AddVaccineSheet({required this.elderlyId, required this.ref});

  @override
  State<_AddVaccineSheet> createState() => _AddVaccineSheetState();
}

class _AddVaccineSheetState extends State<_AddVaccineSheet> {
  final _nameCtrl  = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _appliedAt = DateTime.now();
  DateTime? _nextDose;
  bool _loading = false;
  String? _error;

  final _fmt = DateFormat('dd/MM/yyyy');

  @override
  void dispose() { _nameCtrl.dispose(); _notesCtrl.dispose(); super.dispose(); }

  Future<void> _pickDate({required bool isNextDose}) async {
    final initial = isNextDose ? (_nextDose ?? DateTime.now().add(const Duration(days: 365))) : _appliedAt;
    final picked = await showDatePicker(
      context: context, initialDate: initial,
      firstDate: DateTime(2000), lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => isNextDose ? _nextDose = picked : _appliedAt = picked);
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Informe o nome da vacina.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final toIso = (DateTime d) => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
      await widget.ref.read(datasourceProvider).createVaccine(
        elderlyId: widget.elderlyId,
        name: _nameCtrl.text,
        appliedAt: toIso(_appliedAt),
        nextDose: _nextDose != null ? toIso(_nextDose!) : null,
        notes: _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
      );
      widget.ref.invalidate(vaccinesProvider(widget.elderlyId));
      if (mounted) Navigator.pop(context);
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Registrar Vacina', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        const SizedBox(height: 16),
        AppTextField(label: 'Nome da vacina *', hint: 'Ex: Gripe (Influenza)', controller: _nameCtrl),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_available, color: AppColors.success),
          title: Text('Data de aplicação: ${_fmt.format(_appliedAt)}',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
          trailing: TextButton(onPressed: () => _pickDate(isNextDose: false), child: const Text('Alterar')),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.event, color: _nextDose != null ? AppColors.primary : AppColors.border),
          title: Text(
            _nextDose != null ? 'Próxima dose: ${_fmt.format(_nextDose!)}' : 'Próxima dose (opcional)',
            style: TextStyle(fontSize: 15, color: _nextDose != null ? AppColors.textSecondary : AppColors.textSecondary),
          ),
          trailing: TextButton(
            onPressed: () => _pickDate(isNextDose: true),
            child: Text(_nextDose != null ? 'Alterar' : 'Definir'),
          ),
        ),
        AppTextField(label: 'Observações (opcional)', hint: 'Lote, local...', controller: _notesCtrl, maxLines: 2),
        if (_error != null) ErrorCard(message: _error!),
        AppButton(label: 'Salvar vacina', icon: Icons.save, onTap: _save, loading: _loading),
        const SizedBox(height: 12),
      ]),
    );
  }
}

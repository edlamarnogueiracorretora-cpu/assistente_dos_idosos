import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../providers/providers.dart';

class AddMedicationScreen extends ConsumerStatefulWidget {
  const AddMedicationScreen({super.key});
  @override
  ConsumerState<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends ConsumerState<AddMedicationScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _doseCtrl  = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _frequency = 'Todos os dias';
  final List<TimeOfDay> _times = [const TimeOfDay(hour: 8, minute: 0)];
  bool _loading = false;
  String? _error;

  static const _frequencies = [
    'Todos os dias', 'Segunda a Sexta', 'Final de semana',
    'A cada 8 horas', 'A cada 12 horas', 'Quando necessário',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose(); _doseCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';

  Future<void> _pickTime(int index) async {
    final picked = await showTimePicker(
      context: context, initialTime: _times[index],
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (picked != null) setState(() => _times[index] = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final elderly = ref.read(selectedElderlyProvider);
    if (elderly == null) { setState(() => _error = 'Selecione um idoso na tela inicial.'); return; }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(datasourceProvider).createMedication(
        elderlyId: elderly.id, name: _nameCtrl.text, dose: _doseCtrl.text,
        frequency: _frequency, times: _times.map(_fmt).toList(),
        notes: _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
      );
      ref.invalidate(medicationsProvider(elderly.id));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Medicamento cadastrado!')));
        context.pop();
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novo medicamento'),
          leading: IconButton(icon: const Icon(Icons.arrow_back_ios), onPressed: () => context.pop())),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppTextField(label: 'Nome do medicamento *', hint: 'Ex: Losartana 50mg',
                controller: _nameCtrl, textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o nome' : null),
            AppTextField(label: 'Dose *', hint: 'Ex: 1 comprimido, 5ml',
                controller: _doseCtrl, textInputAction: TextInputAction.next,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe a dose' : null),
            const SectionLabel('Frequência'),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _frequency,
              decoration: const InputDecoration(),
              items: _frequencies.map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
              onChanged: (v) => setState(() => _frequency = v!),
            ),
            const SizedBox(height: 20),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const SectionLabel('Horários'),
              if (_times.length < 5)
                TextButton.icon(
                  onPressed: () => setState(() => _times.add(const TimeOfDay(hour: 12, minute: 0))),
                  icon: const Icon(Icons.add, size: 18), label: const Text('Adicionar'),
                ),
            ]),
            const SizedBox(height: 8),
            ..._times.asMap().entries.map((e) {
              final i = e.key;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 44, height: 44,
                  decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
                  child: const Icon(Icons.schedule, color: AppColors.primary),
                ),
                title: Text(_fmt(_times[i]),
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppColors.primary)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _pickTime(i)),
                  if (_times.length > 1)
                    IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.error),
                        onPressed: () => setState(() => _times.removeAt(i))),
                ]),
              );
            }),
            AppTextField(label: 'Observações (opcional)', hint: 'Ex: Tomar com alimento...',
                controller: _notesCtrl, maxLines: 3),
            if (_error != null) ErrorCard(message: _error!),
            const SizedBox(height: 8),
            AppButton(label: 'Salvar medicamento', icon: Icons.save, onTap: _save, loading: _loading),
          ]),
        ),
      ),
    );
  }
}

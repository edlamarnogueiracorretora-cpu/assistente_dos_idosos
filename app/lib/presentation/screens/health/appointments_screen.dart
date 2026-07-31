import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        BlueHeader(
          title: 'Consultas',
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
              : _AppointmentsList(elderlyId: elderly.id),
        ),
      ]),
    );
  }

  void _showAddSheet(BuildContext ctx, WidgetRef ref, String elderlyId) {
    showModalBottomSheet(
      context: ctx, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _AddAppointmentSheet(elderlyId: elderlyId, ref: ref),
    );
  }
}

class _AppointmentsList extends ConsumerWidget {
  final String elderlyId;
  const _AppointmentsList({required this.elderlyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(appointmentsProvider(elderlyId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => ErrorCard(message: e.toString()),
      data: (all) {
        if (all.isEmpty) {
          return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.calendar_today_outlined, size: 64, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            const Text('Nenhuma consulta agendada',
                style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: AppButton(
                label: 'Agendar consulta', icon: Icons.add, height: 52,
                onTap: () => showModalBottomSheet(
                  context: context, isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                  builder: (_) => _AddAppointmentSheet(elderlyId: elderlyId, ref: ref),
                ),
              ),
            ),
          ]));
        }

        final upcoming = all.where((a) => a.dateTime.isAfter(DateTime.now())).toList();
        final past     = all.where((a) => !a.dateTime.isAfter(DateTime.now())).toList();

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(appointmentsProvider(elderlyId)),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (upcoming.isNotEmpty) ...[
                const SectionLabel('Próximas consultas'),
                ...upcoming.map((a) => _AppointmentCard(a: a)),
              ],
              if (past.isNotEmpty) ...[
                const SectionLabel('Anteriores'),
                ...past.map((a) => _AppointmentCard(a: a, past: true)),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final Appointment a;
  final bool past;
  const _AppointmentCard({required this.a, this.past = false});

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat("dd/MM/yyyy 'às' HH:mm");
    return AppCard(
      borderColor: a.isToday ? AppColors.primary : null,
      backgroundColor: a.isToday ? AppColors.primaryLight : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            color: past ? AppColors.background : AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.calendar_today, color: past ? AppColors.textSecondary : AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(a.specialty,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600,
                        color: past ? AppColors.textSecondary : AppColors.textSecondary)),
              ),
              if (a.isToday) Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(12)),
                child: const Text('Hoje', style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w600)),
              ),
            ]),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(a.doctorName, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Expanded(child: Text(a.location,
                  style: const TextStyle(fontSize: 14, color: AppColors.textSecondary))),
            ]),
            const SizedBox(height: 2),
            Row(children: [
              const Icon(Icons.schedule, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(dateFmt.format(a.dateTime),
                  style: TextStyle(fontSize: 14,
                      color: past ? AppColors.textSecondary : AppColors.textSecondary,
                      fontWeight: a.isToday ? FontWeight.w600 : FontWeight.normal)),
            ]),
            if (a.notes != null) ...[
              const SizedBox(height: 4),
              Text(a.notes!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _AddAppointmentSheet extends StatefulWidget {
  final String elderlyId;
  final WidgetRef ref;
  const _AddAppointmentSheet({required this.elderlyId, required this.ref});

  @override
  State<_AddAppointmentSheet> createState() => _AddAppointmentSheetState();
}

class _AddAppointmentSheetState extends State<_AddAppointmentSheet> {
  final _specialtyCtrl  = TextEditingController();
  final _doctorCtrl     = TextEditingController();
  final _locationCtrl   = TextEditingController();
  final _notesCtrl      = TextEditingController();
  DateTime _dateTime    = DateTime.now().add(const Duration(days: 7));
  bool _loading = false;
  String? _error;

  final _dateFmt = DateFormat("dd/MM/yyyy 'às' HH:mm");

  @override
  void dispose() {
    _specialtyCtrl.dispose(); _doctorCtrl.dispose();
    _locationCtrl.dispose(); _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context, initialDate: _dateTime,
      firstDate: DateTime.now(), lastDate: DateTime(2030),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context, initialTime: TimeOfDay.fromDateTime(_dateTime),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (time == null) return;
    setState(() => _dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _save() async {
    if (_specialtyCtrl.text.isEmpty || _doctorCtrl.text.isEmpty || _locationCtrl.text.isEmpty) {
      setState(() => _error = 'Preencha especialidade, médico e local.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await widget.ref.read(datasourceProvider).createAppointment(
        elderlyId: widget.elderlyId,
        specialty: _specialtyCtrl.text,
        doctorName: _doctorCtrl.text,
        location: _locationCtrl.text,
        dateTime: _dateTime.toIso8601String(),
        notes: _notesCtrl.text.isNotEmpty ? _notesCtrl.text : null,
      );
      widget.ref.invalidate(appointmentsProvider(widget.elderlyId));
      widget.ref.invalidate(dailySummaryProvider(widget.elderlyId));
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
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Agendar Consulta', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          AppTextField(label: 'Especialidade *', hint: 'Ex: Cardiologista', controller: _specialtyCtrl),
          AppTextField(label: 'Médico *', hint: 'Ex: Dr. João Silva', controller: _doctorCtrl),
          AppTextField(label: 'Local *', hint: 'Ex: Clínica São Lucas — Sala 3', controller: _locationCtrl),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event, color: AppColors.primary),
            title: Text('Data e hora: ${_dateFmt.format(_dateTime)}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            trailing: TextButton(onPressed: _pickDateTime, child: const Text('Alterar')),
          ),
          AppTextField(label: 'Observações (opcional)', hint: 'Ex: Levar exames de sangue',
              controller: _notesCtrl, maxLines: 2),
          if (_error != null) ErrorCard(message: _error!),
          AppButton(label: 'Agendar', icon: Icons.save, onTap: _save, loading: _loading),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }
}

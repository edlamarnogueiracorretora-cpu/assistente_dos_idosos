import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        BlueHeader(
          title: 'Minha Rotina',
          subtitle: DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(DateTime.now()),
        ),
        Expanded(
          child: elderly == null
              ? const Center(child: Text('Selecione um idoso na tela Início',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16)))
              : _RoutineBody(elderlyId: elderly.id),
        ),
      ]),
    );
  }
}

class _RoutineBody extends ConsumerWidget {
  final String elderlyId;
  const _RoutineBody({required this.elderlyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routineAsync = ref.watch(routineProvider(elderlyId));
    final waterAsync   = ref.watch(waterLogProvider(elderlyId));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(routineProvider(elderlyId));
        ref.invalidate(waterLogProvider(elderlyId));
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Água ──────────────────────────────────────────
          waterAsync.when(
            loading: () => const LoadingCard(height: 110),
            error: (_, __) => const SizedBox.shrink(),
            data: (w) => _WaterCard(water: w, elderlyId: elderlyId),
          ),
          const SizedBox(height: 8),
          // ── Itens da rotina ───────────────────────────────
          routineAsync.when(
            loading: () => Column(children: List.generate(4, (_) => const LoadingCard())),
            error: (e, _) => ErrorCard(message: e.toString()),
            data: (items) {
              if (items.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Column(children: [
                      Icon(Icons.checklist_outlined, size: 64, color: AppColors.textSecondary),
                      SizedBox(height: 12),
                      Text('Nenhum item de rotina cadastrado.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                    ]),
                  ),
                );
              }
              // Agrupa por período
              final manha  = items.where((i) => _period(i.time) == 0).toList();
              final tarde  = items.where((i) => _period(i.time) == 1).toList();
              final noite  = items.where((i) => _period(i.time) == 2).toList();
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (manha.isNotEmpty)  ...[const SectionLabel('☀  Manhã'),  ..._cards(manha,  elderlyId, ref)],
                if (tarde.isNotEmpty)  ...[const SectionLabel('🌤  Tarde'),  ..._cards(tarde,  elderlyId, ref)],
                if (noite.isNotEmpty)  ...[const SectionLabel('🌙  Noite'),  ..._cards(noite,  elderlyId, ref)],
              ]);
            },
          ),
        ],
      ),
    );
  }

  int _period(String time) {
    final h = int.tryParse(time.split(':')[0]) ?? 0;
    if (h < 12) return 0;
    if (h < 18) return 1;
    return 2;
  }

  List<Widget> _cards(List<RoutineItem> items, String elderlyId, WidgetRef ref) =>
      items.map((i) => _RoutineCard(item: i, elderlyId: elderlyId)).toList();
}

class _WaterCard extends ConsumerStatefulWidget {
  final WaterLog water;
  final String elderlyId;
  const _WaterCard({required this.water, required this.elderlyId});

  @override
  ConsumerState<_WaterCard> createState() => _WaterCardState();
}

class _WaterCardState extends ConsumerState<_WaterCard> {
  bool _loading = false;

  Future<void> _addCup() async {
    if (widget.water.goalReached) return;
    setState(() => _loading = true);
    try {
      await ref.read(datasourceProvider).upsertWaterLog(
        elderlyId: widget.elderlyId,
        cups: widget.water.cups + 1,
        goalCups: widget.water.goalCups,
      );
      ref.invalidate(waterLogProvider(widget.elderlyId));
      ref.invalidate(dailySummaryProvider(widget.elderlyId));
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _removeCup() async {
    if (widget.water.cups == 0) return;
    setState(() => _loading = true);
    try {
      await ref.read(datasourceProvider).upsertWaterLog(
        elderlyId: widget.elderlyId,
        cups: widget.water.cups - 1,
        goalCups: widget.water.goalCups,
      );
      ref.invalidate(waterLogProvider(widget.elderlyId));
      ref.invalidate(dailySummaryProvider(widget.elderlyId));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.water;
    final pct = (w.progress * 100).round();
    return AppCard(
      backgroundColor: AppColors.catWaterBg,
      borderColor: w.goalReached ? AppColors.catWater : AppColors.border,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.water_drop, color: AppColors.catWater, size: 26),
          const SizedBox(width: 8),
          const Text('Hidratação diária',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.catWater)),
          const Spacer(),
          if (w.goalReached)
            const StatusBadge(label: 'Meta atingida!', bg: AppColors.catWaterBg, fg: AppColors.catWater,
                icon: Icons.check_circle_outline),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: w.progress.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: Colors.white,
            valueColor: const AlwaysStoppedAnimation(AppColors.catWater),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Text('${w.cups} de ${w.goalCups} copos ($pct%)',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.catWater)),
          const Spacer(),
          _loading
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
              : Row(children: [
                  if (w.cups > 0)
                    IconButton(icon: const Icon(Icons.remove_circle_outline, color: AppColors.catWater),
                        onPressed: _removeCup),
                  ElevatedButton.icon(
                    onPressed: w.goalReached ? null : _addCup,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Copo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.catWater,
                      minimumSize: const Size(100, 40),
                      textStyle: const TextStyle(fontSize: 15),
                    ),
                  ),
                ]),
        ]),
      ]),
    );
  }
}

class _RoutineCard extends ConsumerStatefulWidget {
  final RoutineItem item;
  final String elderlyId;
  const _RoutineCard({required this.item, required this.elderlyId});

  @override
  ConsumerState<_RoutineCard> createState() => _RoutineCardState();
}

class _RoutineCardState extends ConsumerState<_RoutineCard> {
  bool _loading = false;

  static const _catColors = {
    'food':     (bg: AppColors.catFoodBg,     fg: AppColors.catFood),
    'medicine': (bg: AppColors.catMedicineBg, fg: AppColors.catMedicine),
    'exercise': (bg: AppColors.catExerciseBg, fg: AppColors.catExercise),
    'sleep':    (bg: AppColors.catSleepBg,    fg: AppColors.catSleep),
    'water':    (bg: AppColors.catWaterBg,    fg: AppColors.catWater),
    'activity': (bg: AppColors.primaryLight,  fg: AppColors.primary),
  };

  static const _catIcons = {
    'food':     Icons.restaurant,
    'medicine': Icons.medication,
    'exercise': Icons.directions_walk,
    'sleep':    Icons.bedtime,
    'water':    Icons.water_drop,
    'activity': Icons.star_outline,
  };

  Future<void> _confirm() async {
    if (widget.item.done) return;
    setState(() => _loading = true);
    try {
      await ref.read(datasourceProvider).confirmRoutineItem(widget.item.id);
      ref.invalidate(routineProvider(widget.elderlyId));
      ref.invalidate(dailySummaryProvider(widget.elderlyId));
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final cat  = _catColors[item.category] ?? (bg: AppColors.primaryLight, fg: AppColors.primary);
    final icon = _catIcons[item.category] ?? Icons.circle;

    return AppCard(
      backgroundColor: item.done ? AppColors.successLight : null,
      borderColor:     item.done ? AppColors.success : null,
      child: Row(children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(color: cat.bg, shape: BoxShape.circle),
          child: Icon(icon, color: cat.fg, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item.title,
                style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w600,
                  decoration: item.done ? TextDecoration.lineThrough : null,
                  color: item.done ? AppColors.textSecondary : AppColors.textSecondary,
                )),
            if (item.subtitle != null)
              Text(item.subtitle!,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Row(children: [
              const Icon(Icons.schedule, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(item.time, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        _loading
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
            : item.done
                ? const Icon(Icons.check_circle, color: AppColors.success, size: 32)
                : GestureDetector(
                    onTap: _confirm,
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border, width: 2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: AppColors.border, size: 20),
                    ),
                  ),
      ]),
    );
  }
}

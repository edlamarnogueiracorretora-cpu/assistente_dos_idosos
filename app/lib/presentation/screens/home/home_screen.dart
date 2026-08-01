import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync      = ref.watch(profileProvider);
    final selectedElderly   = ref.watch(selectedElderlyProvider);
    final summaryAsync = selectedElderly != null
        ? ref.watch(dailySummaryProvider(selectedElderly.id))
        : const AsyncValue<DailySummary>.loading();

    final hour     = DateTime.now().hour;
    final greeting = hour < 12 ? 'Bom dia' : hour < 18 ? 'Boa tarde' : 'Boa noite';
    final dateStr  = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(DateTime.now());

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              color: AppColors.primary,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 16,
                left: 20, right: 20, bottom: 24,
              ),
              child: Row(
                children: [
                  profileAsync.when(
                    data: (p) => p?.photoUrl != null
                        ? CircleAvatar(radius: 28, backgroundImage: NetworkImage(p!.photoUrl!))
                        : InitialsAvatar(
                            name: p?.name ?? 'U', radius: 28,
                            color: Colors.white.withValues(alpha: 0.3)),
                    loading: () => const CircleAvatar(radius: 28, backgroundColor: Colors.white24),
                    error: (_, __) => const CircleAvatar(
                        radius: 28, backgroundColor: Colors.white24,
                        child: Icon(Icons.person, color: Colors.white)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        profileAsync.when(
                          data: (p) => Text(
                            '$greeting, ${p?.name.split(' ').first ?? ''}!',
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white),
                          ),
                          loading: () => const Text('Carregando...',
                              style: TextStyle(color: Colors.white70)),
                          error: (_, __) =>
                              const Text('Olá!', style: TextStyle(color: Colors.white)),
                        ),
                        Text(
                          _capitalize(dateStr),
                          style: const TextStyle(fontSize: 14, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.person_outline, color: Colors.white),
                    onPressed: () => context.push(AppRoutes.profile),
                  ),
                ],
              ),
            ),
          ),

          // ── Body ────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Resumo ou seletor de idoso
                if (selectedElderly != null)
                  summaryAsync.when(
                    data: (s) => _DailySummaryCard(summary: s),
                    loading: () => const LoadingCard(height: 120),
                    error: (_, __) => const SizedBox.shrink(),
                  )
                else
                  _SelectElderlyCard(ref: ref),

                const SizedBox(height: 8),

                // Ações rápidas
                AppButton(
                  label: 'Meus remédios',
                  icon: Icons.medication,
                  onTap: () => context.go(AppRoutes.medications),
                  color: AppColors.primary,
                ),
                AppButton(
                  label: 'Minha rotina',
                  icon: Icons.checklist,
                  onTap: () => context.go(AppRoutes.routine),
                  color: AppColors.teal,
                ),
                AppButton(
                  label: 'Falar com IA',
                  icon: Icons.chat_bubble_outline,
                  onTap: () => context.push(AppRoutes.ai),
                  color: AppColors.textSecondary,
                ),
                AppButton(
                  label: 'PEDIR AJUDA 🚨',
                  icon: Icons.sos,
                  onTap: () => context.push(AppRoutes.emergency),
                  color: AppColors.error,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ── DailySummary card — tipagem explícita ─────────────────────
class _DailySummaryCard extends StatelessWidget {
  final DailySummary summary;    // ← TIPAGEM CORRETA, não dynamic
  const _DailySummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.primaryLight,
      borderColor: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.smart_toy, color: AppColors.primary, size: 22),
            const SizedBox(width: 8),
            Text(
              'Resumo de hoje',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.primary),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _Metric(
              '${summary.medicationsTaken}/${summary.medicationsTotal}',
              'Remédios', Icons.medication, AppColors.catMedicine,
            ),
            _Metric(
              '${summary.routineDone}/${summary.routineTotal}',
              'Rotina', Icons.checklist, AppColors.teal,
            ),
            _Metric(
              '${summary.waterCups}/${summary.waterGoal}',
              'Copos', Icons.water_drop, AppColors.catWater,
            ),
          ]),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String value, label;
  final IconData icon;
  final Color color;
  const _Metric(this.value, this.label, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: color)),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ]),
    );
  }
}

class _SelectElderlyCard extends StatelessWidget {
  final WidgetRef ref;
  const _SelectElderlyCard({required this.ref});

  @override
  Widget build(BuildContext context) {
    final elderlyAsync = ref.watch(elderlyListProvider);
    return AppCard(
      child: elderlyAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Text('Erro ao carregar idosos.'),
        data: (list) {
          if (list.isEmpty) {
            return Column(children: [
              const Icon(Icons.elderly, size: 48, color: AppColors.textSecondary),
              const SizedBox(height: 8),
              const Text('Nenhum idoso cadastrado.', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              AppButton(label: 'Cadastrar idoso', icon: Icons.add, onTap: () {}, height: 48),
            ]);
          }
          return DropdownButtonFormField<String>(
            decoration: const InputDecoration(labelText: 'Selecione o idoso'),
            items: list
                .map((e) => DropdownMenuItem(value: e.id, child: Text(e.name)))
                .toList(),
            onChanged: (id) {
              final elderly = list.firstWhere((e) => e.id == id);
              ref.read(selectedElderlyProvider.notifier).state = elderly;
            },
          );
        },
      ),
    );
  }
}

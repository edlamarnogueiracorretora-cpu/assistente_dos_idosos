import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../providers/providers.dart';

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        const BlueHeader(title: 'Saúde', subtitle: 'Vacinas e consultas'),
        Expanded(
          child: elderly == null
              ? const Center(child: Text('Selecione um idoso na tela Início',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 16)))
              : ListView(padding: const EdgeInsets.all(20), children: [
                  _HealthTile(
                    icon: Icons.vaccines,
                    color: AppColors.teal,
                    title: 'Histórico de Vacinas',
                    subtitle: 'Vacinas aplicadas e próximas doses',
                    onTap: () => context.push(AppRoutes.vaccines),
                  ),
                  _HealthTile(
                    icon: Icons.calendar_today,
                    color: AppColors.primary,
                    title: 'Consultas Médicas',
                    subtitle: 'Agenda e histórico de consultas',
                    onTap: () => context.push(AppRoutes.appointments),
                  ),
                  if (elderly.notes != null && elderly.notes!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const SectionLabel('Observações gerais'),
                    AppCard(
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Icon(Icons.info_outline, color: AppColors.warning, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(elderly.notes!,
                              style: const TextStyle(fontSize: 15, height: 1.5)),
                        ),
                      ]),
                    ),
                  ],
                ]),
        ),
      ]),
    );
  }
}

class _HealthTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, subtitle;
  final VoidCallback onTap;
  const _HealthTile({required this.icon, required this.color, required this.title,
      required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 52, height: 52,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(subtitle, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          ]),
        ),
        const Icon(Icons.chevron_right, color: AppColors.textSecondary),
      ]),
    );
  }
}

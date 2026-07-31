import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../providers/providers.dart';

class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});

  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseAnim;
  bool _sending = false;
  bool _sent = false;
  String? _sentAt;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _triggerSOS() async {
    final elderly = ref.read(selectedElderlyProvider);
    if (elderly == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um idoso na tela Início.')));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Pedir Ajuda?',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.error)),
        content: const Text(
          'Isso enviará um alerta de emergência para todos os seus contatos cadastrados.',
          style: TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar', style: TextStyle(fontSize: 16)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error, minimumSize: const Size(130, 50),
            ),
            child: const Text('🚨 SIM, PEDIR AJUDA', style: TextStyle(fontSize: 15)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _sending = true);
    try {
      await ref.read(datasourceProvider).triggerSOS(elderly.id);
      ref.invalidate(dailySummaryProvider(elderly.id));
      final now = DateFormat("HH:mm 'de' dd/MM/yyyy").format(DateTime.now());
      if (mounted) setState(() { _sent = true; _sentAt = now; });
    } on AppException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        Container(
          color: AppColors.error,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 12,
            left: 20, right: 16, bottom: 20,
          ),
          child: Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            const SizedBox(width: 4),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Emergência', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: Colors.white)),
                Text('Botão de SOS', style: TextStyle(fontSize: 14, color: Colors.white70)),
              ]),
            ),
          ]),
        ),

        Expanded(
          child: Center(
            child: _sent ? _SentView(sentAt: _sentAt!, onReset: () => setState(() { _sent = false; _sentAt = null; }))
                : Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('PRECISA DE AJUDA?',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.error),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        const Text(
                          'Pressione o botão abaixo para alertar seus contatos de emergência.',
                          style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 48),

                        // Botão SOS pulsante
                        _sending
                            ? const CircularProgressIndicator(color: AppColors.error)
                            : ScaleTransition(
                                scale: _pulseAnim,
                                child: GestureDetector(
                                  onTap: _triggerSOS,
                                  child: Container(
                                    width: 180, height: 180,
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(color: AppColors.error.withValues(alpha: 0.4),
                                            blurRadius: 30, spreadRadius: 8),
                                      ],
                                    ),
                                    child: const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.sos, color: Colors.white, size: 56),
                                        SizedBox(height: 8),
                                        Text('PEDIR AJUDA',
                                            style: TextStyle(color: Colors.white, fontSize: 16,
                                                fontWeight: FontWeight.w800, letterSpacing: 1)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                        const SizedBox(height: 40),
                        const Divider(),
                        const SizedBox(height: 16),
                        const Text('Outros serviços de emergência',
                            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 12),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          _CallChip('🚑 SAMU', '192'),
                          const SizedBox(width: 12),
                          _CallChip('🚒 Bombeiros', '193'),
                          const SizedBox(width: 12),
                          _CallChip('🚓 Polícia', '190'),
                        ]),
                      ],
                    ),
                  ),
          ),
        ),
      ]),
    );
  }
}

class _SentView extends StatelessWidget {
  final String sentAt;
  final VoidCallback onReset;
  const _SentView({required this.sentAt, required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 100, height: 100,
          decoration: const BoxDecoration(color: AppColors.successLight, shape: BoxShape.circle),
          child: const Icon(Icons.check_circle, color: AppColors.success, size: 56),
        ),
        const SizedBox(height: 24),
        const Text('Alerta enviado!',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.success)),
        const SizedBox(height: 12),
        Text('Seus contatos foram notificados às $sentAt.',
            style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
            textAlign: TextAlign.center),
        const SizedBox(height: 8),
        const Text('Se precisar de atendimento médico urgente, ligue 192 (SAMU).',
            style: TextStyle(fontSize: 15, color: AppColors.error, height: 1.5),
            textAlign: TextAlign.center),
        const SizedBox(height: 32),
        AppButton(label: 'Fechar', icon: Icons.close, onTap: onReset,
            color: AppColors.textSecondary, height: 52),
      ]),
    );
  }
}

class _CallChip extends StatelessWidget {
  final String label, number;
  const _CallChip(this.label, this.number);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        Text(number, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.error)),
      ]),
    );
  }
}

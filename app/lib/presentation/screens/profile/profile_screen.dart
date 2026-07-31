import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../providers/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _editing = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _startEdit(profile) {
    _nameCtrl.text  = profile.name;
    _phoneCtrl.text = profile.phone ?? '';
    setState(() { _editing = true; _error = null; });
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Nome não pode ficar vazio.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(datasourceProvider).updateProfile(
        name: _nameCtrl.text,
        phone: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text : null,
      );
      ref.invalidate(profileProvider);
      if (mounted) {
        setState(() { _editing = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Perfil atualizado com sucesso!')));
      }
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sair da conta?'),
        content: const Text('Você precisará fazer login novamente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(datasourceProvider).signOut();
    if (mounted) context.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Perfil'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios), onPressed: () => context.pop()),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => profileAsync.whenData(_startEdit),
            ),
        ],
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: ErrorCard(message: e.toString())),
        data: (profile) {
          if (profile == null) return const Center(child: Text('Perfil não encontrado'));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              // Avatar
              const SizedBox(height: 12),
              InitialsAvatar(name: profile.name, radius: 48, color: AppColors.primary),
              const SizedBox(height: 12),
              if (!_editing) ...[
                Text(profile.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(ref.read(datasourceProvider).currentSession?.user.email ?? '',
                    style: const TextStyle(fontSize: 15, color: AppColors.textSecondary)),
                const SizedBox(height: 24),

                // Informações
                _InfoRow(Icons.person_outline, 'Nome', profile.name),
                _InfoRow(Icons.phone_outlined, 'Telefone', profile.phone ?? 'Não informado'),
                _InfoRow(Icons.badge_outlined, 'Perfil', _roleLabel(profile.role)),
                const SizedBox(height: 32),

                // Botão logout
                AppButton(
                  label: 'Sair da conta',
                  icon: Icons.logout,
                  onTap: _logout,
                  color: AppColors.error,
                  height: 54,
                ),
              ] else ...[
                const SizedBox(height: 24),
                AppTextField(
                  label: 'Nome completo',
                  controller: _nameCtrl,
                  textInputAction: TextInputAction.next,
                  validator: (v) => (v == null || v.isEmpty) ? 'Nome obrigatório' : null,
                ),
                AppTextField(
                  label: 'Telefone (opcional)',
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                ),
                if (_error != null) ErrorCard(message: _error!),
                const SizedBox(height: 8),
                AppButton(label: 'Salvar', icon: Icons.save, onTap: _save, loading: _loading),
                const SizedBox(height: 8),
                AppButton(
                  label: 'Cancelar',
                  icon: Icons.close,
                  onTap: () => setState(() => _editing = false),
                  color: AppColors.textSecondary,
                  height: 52,
                ),
              ],
            ]),
          );
        },
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
    'family'    => 'Familiar',
    'caregiver' => 'Cuidador',
    'elderly'   => 'Idoso',
    _           => role,
  };
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Row(children: [
        Icon(icon, color: AppColors.primary, size: 22),
        const SizedBox(width: 14),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ]),
      ]),
    );
  }
}

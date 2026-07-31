import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/errors/app_exception.dart';
import '../../providers/providers.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey  = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _phoneCtrl = TextEditingController();
  String _role = 'family';
  bool _loading = false;
  bool _obscure = true;
  String? _error;
  String? _emailError;

  static const _roles = [
    {'value': 'family',    'label': 'Familiar',    'icon': Icons.family_restroom, 'desc': 'Acompanho um idoso da minha família'},
    {'value': 'caregiver', 'label': 'Cuidador',    'icon': Icons.health_and_safety, 'desc': 'Sou profissional de saúde ou cuidador'},
    {'value': 'elderly',   'label': 'Sou o idoso', 'icon': Icons.elderly, 'desc': 'Quero acompanhar minha própria rotina'},
  ];

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() { _error = null; _emailError = null; });
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(datasourceProvider).signUp(
        name: _nameCtrl.text, email: _emailCtrl.text,
        password: _passCtrl.text,
        phone: _phoneCtrl.text.isNotEmpty ? _phoneCtrl.text : null,
        role: _role,
      );
      if (!mounted) return;
      _showEmailConfirm();
    } on AppException catch (e) {
      if (!mounted) return;
      if (e.message.toLowerCase().contains('cadastrado') || e.message.toLowerCase().contains('registered')) {
        setState(() => _emailError = e.message);
        _formKey.currentState?.validate();
      } else {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Erro inesperado. Verifique sua conexão.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showEmailConfirm() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Confirme seu e-mail', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        content: Text(
          'Enviamos um link de confirmação para ${_emailCtrl.text}.\n\nConfirme e depois faça login.',
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () { Navigator.pop(context); context.go(AppRoutes.login); },
            style: ElevatedButton.styleFrom(minimumSize: const Size(140, 48)),
            child: const Text('Ir para login'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Criar conta'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bem-vindo!', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text('Preencha os dados para criar sua conta.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 24),
              AppTextField(
                label: 'Nome completo',
                hint: 'Como você se chama?',
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe seu nome';
                  if (v.trim().split(' ').where((p) => p.isNotEmpty).length < 2) return 'Informe nome e sobrenome';
                  return null;
                },
              ),
              AppTextField(
                label: 'E-mail',
                hint: 'seu@email.com',
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Informe seu e-mail';
                  if (!RegExp(r'^[\w.+-]+@[\w-]+\.[a-z]{2,}$', caseSensitive: false).hasMatch(v.trim())) return 'E-mail inválido';
                  if (_emailError != null) { final e = _emailError; _emailError = null; return e; }
                  return null;
                },
              ),
              AppTextField(
                label: 'Telefone (opcional)',
                hint: '(00) 9 0000-0000',
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
              ),
              AppTextField(
                label: 'Senha',
                hint: '••••••••',
                controller: _passCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Informe uma senha';
                  if (v.length < 6) return 'Mínimo 6 caracteres';
                  return null;
                },
              ),
              const SectionLabel('Você é:'),
              const SizedBox(height: 8),
              ..._roles.map((r) {
                final selected = _role == r['value'];
                return GestureDetector(
                  onTap: () => setState(() => _role = r['value'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primaryLight : Theme.of(context).cardTheme.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 2 : 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(r['icon'] as IconData,
                            color: selected ? AppColors.primary : AppColors.textSecondary, size: 28),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r['label'] as String,
                                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500,
                                      color: selected ? AppColors.primary : AppColors.textSecondary)),
                              Text(r['desc'] as String,
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        if (selected) const Icon(Icons.check_circle, color: AppColors.primary),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),
              if (_error != null) ...[
                ErrorCard(message: _error!, onDismiss: () => setState(() => _error = null)),
              ],
              AppButton(label: 'Criar conta', icon: Icons.person_add, onTap: _register, loading: _loading),
            ],
          ),
        ),
      ),
    );
  }
}

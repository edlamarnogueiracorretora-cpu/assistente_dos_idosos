import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../domain/entities/entities.dart';
import '../../providers/providers.dart';

class AiScreen extends ConsumerStatefulWidget {
  const AiScreen({super.key});

  @override
  ConsumerState<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends ConsumerState<AiScreen> {
  final _ctrl   = TextEditingController();
  final _scroll = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _loading = false;
  bool _initialized = false;

  static const _quickChips = [
    '💊 Meus remédios',
    '📅 Consultas',
    '💧 Água',
    '🆘 Emergência',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHistory());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final elderly = ref.read(selectedElderlyProvider);
    if (elderly == null) return;
    try {
      final history = await ref.read(datasourceProvider).getChatHistory(elderly.id);
      if (mounted) {
        setState(() {
          _messages.addAll(history);
          _initialized = true;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) setState(() => _initialized = true);
    }
  }

  Future<void> _send([String? text]) async {
    final msg = (text ?? _ctrl.text).trim();
    if (msg.isEmpty || _loading) return;
    final elderly = ref.read(selectedElderlyProvider);
    if (elderly == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione um idoso na tela Início.')));
      return;
    }

    _ctrl.clear();
    setState(() {
      _messages.add(ChatMessage(elderlyId: elderly.id, role: 'user', content: msg, createdAt: DateTime.now()));
      _loading = true;
    });
    _scrollToBottom();

    try {
      final reply = await ref.read(datasourceProvider).sendAIMessage(
        elderlyId: elderly.id, message: msg,
      );
      if (mounted) setState(() {
        _messages.add(ChatMessage(elderlyId: elderly.id, role: 'assistant', content: reply, createdAt: DateTime.now()));
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() {
        _messages.add(ChatMessage(
          elderlyId: elderly.id, role: 'assistant',
          content: 'Não consegui processar sua mensagem. Tente novamente.',
          createdAt: DateTime.now(),
        ));
        _loading = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final elderly = ref.watch(selectedElderlyProvider);
    return Scaffold(
      body: Column(children: [
        // Header
        Container(
          color: AppColors.primary,
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 12,
            left: 16, right: 16, bottom: 16,
          ),
          child: Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => context.pop(),
            ),
            Container(
              width: 40, height: 40,
              decoration: const BoxDecoration(color: Colors.white24, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Assistente IA',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                Text(
                  elderly != null ? 'Assistindo ${elderly.name.split(' ').first}' : 'Selecione um idoso',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ]),
            ),
            if (_messages.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.white70),
                tooltip: 'Limpar conversa',
                onPressed: () => setState(() => _messages.clear()),
              ),
          ]),
        ),

        // Mensagens
        Expanded(
          child: !_initialized
              ? const Center(child: CircularProgressIndicator())
              : _messages.isEmpty
                  ? _WelcomeView(onChipTap: _send)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_loading ? 1 : 0),
                      itemBuilder: (_, i) {
                        if (i == _messages.length) return const _TypingIndicator();
                        return _MessageBubble(msg: _messages[i]);
                      },
                    ),
        ),

        // Chips de atalho
        if (_messages.isNotEmpty)
          Container(
            height: 44,
            color: Theme.of(context).scaffoldBackgroundColor,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              itemCount: _quickChips.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ActionChip(
                label: Text(_quickChips[i], style: const TextStyle(fontSize: 13)),
                onPressed: () => _send(_quickChips[i]),
                backgroundColor: AppColors.primaryLight,
                side: const BorderSide(color: AppColors.primary),
              ),
            ),
          ),

        // Input
        Container(
          padding: EdgeInsets.only(
            left: 12, right: 8, top: 8,
            bottom: MediaQuery.of(context).viewInsets.bottom + 8,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
          ),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Digite sua mensagem...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: AppColors.border)),
                  filled: true,
                  fillColor: AppColors.background,
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: _loading ? AppColors.border : AppColors.primary,
              radius: 24,
              child: _loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: _send,
                    ),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  const _MessageBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isUser = msg.role == 'user';
    final timeFmt = DateFormat('HH:mm');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 34, height: 34,
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: const Icon(Icons.smart_toy, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4 : 18),
                ),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 1))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(msg.content,
                    style: TextStyle(
                      fontSize: 16, height: 1.4,
                      color: isUser ? Colors.white : AppColors.textSecondary,
                    )),
                const SizedBox(height: 4),
                Text(timeFmt.format(msg.createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color: isUser ? Colors.white60 : AppColors.textSecondary,
                    )),
              ]),
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        width: 34, height: 34,
        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
        child: const Icon(Icons.smart_toy, color: Colors.white, size: 18),
      ),
      const SizedBox(width: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          _Dot(delay: 0),
          SizedBox(width: 4),
          _Dot(delay: 200),
          SizedBox(width: 4),
          _Dot(delay: 400),
        ]),
      ),
    ]);
  }
}

class _Dot extends StatefulWidget {
  final int delay;
  const _Dot({required this.delay});

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _c, curve: Curves.easeInOut),
    );
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _anim,
        child: Container(
          width: 8, height: 8,
          decoration: const BoxDecoration(color: AppColors.textSecondary, shape: BoxShape.circle),
        ),
      );
}

class _WelcomeView extends StatelessWidget {
  final void Function(String) onChipTap;
  const _WelcomeView({required this.onChipTap});

  static const _chips = [
    '💊 Que remédio tomo agora?',
    '📅 Tenho consulta hoje?',
    '💧 Meta de água',
    '🆘 Pedir ajuda',
  ];

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 80, height: 80,
            decoration: const BoxDecoration(color: AppColors.primaryLight, shape: BoxShape.circle),
            child: const Icon(Icons.smart_toy, color: AppColors.primary, size: 44),
          ),
          const SizedBox(height: 20),
          const Text('Olá! Sou seu assistente.',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
            'Posso ajudar com medicamentos, consultas, rotina e muito mais.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 28),
          const Text('Sugestões', style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10, runSpacing: 10, alignment: WrapAlignment.center,
            children: _chips.map((c) => ActionChip(
              label: Text(c, style: const TextStyle(fontSize: 14)),
              onPressed: () => onChipTap(c),
              backgroundColor: AppColors.primaryLight,
              side: const BorderSide(color: AppColors.primary),
            )).toList(),
          ),
        ]),
      ),
    );
  }
}

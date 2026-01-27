import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/routes.dart';
import '../../../actions/domain/default_quick_actions.dart';
import '../../../actions/domain/quick_action.dart';
import '../../../actions/presentation/controllers/quick_actions_controller.dart';
import '../../../actions/presentation/utils/quick_action_icon.dart';
import '../../../chat/domain/chat_message.dart';
import '../../../chat/domain/chat_session.dart';
import '../../../chat/presentation/controllers/chat_messages_controller.dart';
import '../../../chat/presentation/controllers/chat_sessions_controller.dart';
import '../../../chat/presentation/providers/active_chat_session_provider.dart';
import '../../../coins/presentation/controllers/coin_balance_controller.dart';
import '../../../common/presentation/widgets/app_drawer.dart';
import '../../../news/domain/news_article.dart';
import '../../../news/presentation/controllers/news_controller.dart';
import '../../../profile/domain/profile.dart';
import '../../../profile/presentation/controllers/profile_controller.dart';

const String kTalkGoPolicyPrefix =
    'POLITICA_TALK_GO: Responde con tono cordial, breve y formal institucional.';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _messageController = TextEditingController();
  final _chatScrollController = ScrollController();
  final _pageController = PageController();
  int _currentPage = 0;
  final List<String> _talkGoPhrases = const [
    'Talk Go! : Habla con el Rector Hernan Porras',
    'Hola Andres, ¿tienes alguna pregunta?',
    '¿Cómo estás hoy?',
  ];
  Timer? _talkGoTimer;
  Timer? _talkGoBlinkTimer;
  int _talkGoIndex = 0;
  int _talkGoChar = 0;
  bool _talkGoOnlineBlink = true;
  final Set<String> _talkGoSessions = {};
  final Set<String> _talkGoPolicySent = {};
  static const String _talkGoPolicy = kTalkGoPolicyPrefix;
  final _picker = ImagePicker();
  final List<_PendingAttachment> _attachments = [];
  bool _isSending = false;
  ProviderSubscription<AsyncValue<List<ChatSession>>>? _sessionSubscription;

  @override
  void initState() {
    super.initState();
    _startTalkGoTyping();
    _talkGoBlinkTimer = Timer.periodic(const Duration(milliseconds: 800), (_) {
      if (!mounted) return;
      setState(() => _talkGoOnlineBlink = !_talkGoOnlineBlink);
    });
    _sessionSubscription = ref.listenManual(chatSessionsControllerProvider, (
      prev,
      next,
    ) {
      next.whenData((sessions) {
        final current = ref.read(activeChatSessionIdProvider);
        if (current == null && sessions.isNotEmpty) {
          ref.read(activeChatSessionIdProvider.notifier).state =
              sessions.first.id;
        }
      });
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _chatScrollController.dispose();
    _pageController.dispose();
    _talkGoTimer?.cancel();
    _talkGoBlinkTimer?.cancel();
    _sessionSubscription?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileControllerProvider);
    final coinBalanceAsync = ref.watch(coinBalanceControllerProvider);
    final Profile? profile = profileAsync.valueOrNull;
    final coins = coinBalanceAsync.valueOrNull?.balance;

    final sessionsAsync = ref.watch(chatSessionsControllerProvider);
    final sessionId = ref.watch(activeChatSessionIdProvider);
    final messagesAsync =
        sessionId == null
            ? const AsyncValue<List<ChatMessage>>.data(<ChatMessage>[])
            : ref.watch(chatMessagesControllerProvider(sessionId));
    final quickActionsAsync = ref.watch(quickActionsControllerProvider);
    final fullNameTrimmed = profile?.fullName?.trim();
    final avatarLabel =
        (fullNameTrimmed == null || fullNameTrimmed.isEmpty)
            ? 'U'
            : fullNameTrimmed[0].toUpperCase();
    final composer = _ChatComposer(
      controller: _messageController,
      attachments: _attachments,
      isSending: _isSending,
      onSend: _sendMessage,
      onPickImage: _addAttachment,
      onRemoveAttachment:
          (index) => setState(() => _attachments.removeAt(index)),
    );

    return Scaffold(
      drawer: const AppDrawer(),
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(90),
        child: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.06),
          centerTitle: true,
          titleSpacing: 0,
          leadingWidth: 64,
          leading: Builder(
            builder:
                (context) => IconButton(
                  icon: const Icon(
                    Icons.menu_rounded,
                    color: Color(0xFF0F2217),
                  ),
                  onPressed: () => Scaffold.of(context).openDrawer(),
                ),
          ),
          title: _CoinsHeader(profile: profile, coins: coins),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => context.go(AppRoutes.profile),
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0x1A27CC7F),
                  child: Text(
                    avatarLabel,
                    style: const TextStyle(
                      color: Color(0xFF0F2217),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (index) => setState(() => _currentPage = index),
            children: [
              SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TalkGoBanner(
                        text: _talkGoPhrases[_talkGoIndex].substring(
                          0,
                          _talkGoChar.clamp(
                            0,
                            _talkGoPhrases[_talkGoIndex].length,
                          ),
                        ),
                        online: _talkGoOnlineBlink,
                        onTap: _startTalkGoChat,
                        profileName: fullNameTrimmed ?? 'Andres',
                      ),
                      const SizedBox(height: 10),
                      _SectionStack(
                        badgeLabel: 'UIS Hoy',
                        onTap: () => context.go(AppRoutes.news),
                        child: const _NewsCarousel(height: 148),
                      ),
                      const SizedBox(height: 10),
                      _SectionStack(
                        badgeLabel: 'Explora UIS Go',
                        onTap: () => context.go(AppRoutes.groups),
                        alignLeft: true,
                        child: _QuickActionsCarousel(
                          actionsAsync: quickActionsAsync,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SectionHeader(
                        title: 'Historial de chats',
                        onSeeAll: _createSession,
                        showArrowOnly: true,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFE4ECE5)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 18,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                        child: _RecentChatsList(
                          sessionsAsync: sessionsAsync,
                          selectedId: sessionId,
                          onSelect: (session) {
                            ref
                                .read(activeChatSessionIdProvider.notifier)
                                .state = session.id;
                            if (session.title.toLowerCase().contains(
                              'talk go',
                            )) {
                              _talkGoSessions.add(session.id);
                              _talkGoPolicySent.add(session.id);
                            }
                            _goToChatViewAndScroll();
                          },
                          onDelete: _deleteSession,
                          onCreate: _createNewChatAndGo,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: _LiveChatCard(
                          messagesAsync: messagesAsync,
                          controller: _chatScrollController,
                          composer: composer,
                          isTalkGo: _isTalkGoSession(sessionId),
                        ),
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ],
          ),
          // Degradado inferior para resaltar el slider
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 70,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [const Color(0xE6F4FBF6), const Color(0x00F4FBF6)],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _ChatSlider(
                isChatView: _currentPage == 1,
                onToggle: _currentPage == 1 ? _goToHomeView : _goToChatView,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createSession() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _attachments.clear();
      _messageController.clear();
    });
    // Crea una sesión nueva y navega directo al chat
    final newSession = await ref
        .read(chatSessionsControllerProvider.notifier)
        .createSession('Nuevo chat');
    ref.read(activeChatSessionIdProvider.notifier).state = newSession.id;
    await _goToChatViewAndScroll();
  }

  Future<void> _addAttachment() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final mimeType = picked.mimeType ?? 'image/jpeg';
    setState(() {
      _attachments.add(
        _PendingAttachment(
          bytes: bytes,
          mimeType: mimeType,
          fileName: picked.name,
        ),
      );
    });
  }

  Future<String> _createSessionFromFirstMessage(String seedText) async {
    final title = _deriveSessionTitle(seedText);
    final session = await ref
        .read(chatSessionsControllerProvider.notifier)
        .createSession(title);
    ref.read(activeChatSessionIdProvider.notifier).state = session.id;
    return session.id;
  }

  String _deriveSessionTitle(String raw) {
    final sanitized = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (sanitized.isEmpty) {
      final formatter = DateFormat('d MMM yyyy • HH:mm', 'es');
      return 'Chat ${formatter.format(DateTime.now())}';
    }
    final words = sanitized.split(' ');
    final snippet = words.take(6).join(' ');
    final display = snippet.length < sanitized.length ? '$snippet…' : snippet;
    final capitalized = display[0].toUpperCase() + display.substring(1);
    return 'Consulta: $capitalized';
  }

  Future<void> _sendMessage() async {
    FocusScope.of(context).unfocus();
    var sessionId = ref.read(activeChatSessionIdProvider);
    final text = _messageController.text.trim();
    if (text.isEmpty && _attachments.isEmpty) return;
    setState(() => _isSending = true);
    try {
      sessionId ??= await _createSessionFromFirstMessage(text);
      final isTalkGo = _isTalkGoSession(sessionId);
      if (isTalkGo && !_talkGoPolicySent.contains(sessionId)) {
        await ref
            .read(chatMessagesControllerProvider(sessionId).notifier)
            .sendMessage(content: _talkGoPolicy);
        _talkGoPolicySent.add(sessionId);
      }
      final attachments = _attachments.map((file) => file.asDataUrl()).toList();
      await ref
          .read(chatMessagesControllerProvider(sessionId).notifier)
          .sendMessage(
            content: text,
            attachments: attachments.isEmpty ? null : attachments,
          );
      _messageController.clear();
      setState(() => _attachments.clear());
      await ref.read(coinBalanceControllerProvider.notifier).refresh();
      await _scrollToBottom();
    } on DioException catch (error) {
      if (!mounted) return;
      final detail = error.response?.data;
      final message =
          detail is Map && detail['detail'] is String
              ? detail['detail'] as String
              : error.message ?? 'Error enviando mensaje';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _scrollToBottom() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!_chatScrollController.hasClients) return;
    await _chatScrollController.animateTo(
      _chatScrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> _goToChatView() async {
    await _pageController.animateToPage(
      1,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _goToHomeView() async {
    await _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _goToChatViewAndScroll() async {
    await _goToChatView();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await _scrollToBottom();
  }

  Future<void> _deleteSession(String id) async {
    try {
      await ref.read(chatSessionsControllerProvider.notifier).deleteSession(id);
      if (ref.read(activeChatSessionIdProvider) == id) {
        ref.read(activeChatSessionIdProvider.notifier).state = null;
      }
    } catch (e) {
      // Silenciar UI; solo log al debug console.
      // ignore: avoid_print
      print('No se pudo borrar el chat: $e');
    }
  }

  Future<void> _createNewChatAndGo() async {
    final session = await ref
        .read(chatSessionsControllerProvider.notifier)
        .createSession('Nuevo chat');
    ref.read(activeChatSessionIdProvider.notifier).state = session.id;
    setState(() {
      _attachments.clear();
      _messageController.clear();
    });
    await _goToChatViewAndScroll();
  }

  bool _isTalkGoSession(String? id) =>
      id != null && _talkGoSessions.contains(id);

  void _startTalkGoTyping() {
    _talkGoTimer?.cancel();
    _talkGoChar = 0;
    _talkGoTimer = Timer.periodic(const Duration(milliseconds: 95), (timer) {
      if (!mounted) return;
      final text = _talkGoPhrases[_talkGoIndex];
      if (_talkGoChar < text.length) {
        setState(() => _talkGoChar++);
      } else {
        timer.cancel();
        Future.delayed(const Duration(milliseconds: 2500), () {
          if (!mounted) return;
          setState(() {
            _talkGoIndex = (_talkGoIndex + 1) % _talkGoPhrases.length;
            _talkGoChar = 0;
          });
          _startTalkGoTyping();
        });
      }
    });
  }

  Future<void> _startTalkGoChat() async {
    final session = await ref
        .read(chatSessionsControllerProvider.notifier)
        .createSession('Talk Go');
    _talkGoSessions.add(session.id);
    ref.read(activeChatSessionIdProvider.notifier).state = session.id;
    await _goToChatView(); // navegación inmediata
    // seed policy (oculto en UI)
    await ref
        .read(chatMessagesControllerProvider(session.id).notifier)
        .sendMessage(content: _talkGoPolicy);
    _talkGoPolicySent.add(session.id);
    // mensaje inicial personalizado
    final userName =
        ref.read(profileControllerProvider).valueOrNull?.fullName ?? 'Andres';
    final greeting =
        'Hola $userName, soy Hernan Porras, Rector de la Universidad Industrial de Santander (UIS). '
        'Dime, cuéntame en qué puedo ayudarte hoy?';
    await _appendAssistantMessage(session.id, greeting);
    await _goToChatViewAndScroll();
  }

  Future<void> _appendAssistantMessage(String sessionId, String content) async {
    await ref
        .read(chatMessagesControllerProvider(sessionId).notifier)
        .addLocalAssistantMessage(content);
  }
}

class _NewsCarousel extends ConsumerStatefulWidget {
  const _NewsCarousel({this.height = 170});

  final double height;

  @override
  ConsumerState<_NewsCarousel> createState() => _NewsCarouselState();
}

class _NewsCarouselState extends ConsumerState<_NewsCarousel> {
  late final PageController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.9);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAuto(int count) {
    _timer?.cancel();
    if (count < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_controller.hasClients) return;
      final next = ((_controller.page ?? 0).round() + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final newsAsync = ref.watch(newsControllerProvider);
    final theme = Theme.of(context);
    return SizedBox(
      height: widget.height,
      child: newsAsync.when(
        loading: () => const _NewsPlaceholder(),
        error: (error, _) => _NewsCarouselError(message: error.toString()),
        data: (articles) {
          if (articles.isEmpty) {
            return const _NewsCarouselEmpty();
          }
          final visible = articles.take(5).toList();
          _startAuto(visible.length);
          return PageView.builder(
            controller: _controller,
            itemCount: visible.length,
            itemBuilder: (_, index) {
              final article = visible[index];
              final previewImage =
                  article.thumbnailUrl ??
                  article.heroImageUrl ??
                  article.imageUrl;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                child: InkWell(
                  onTap: () => context.go(AppRoutes.news),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (previewImage != null)
                          Positioned.fill(
                            child: Image.network(
                              previewImage,
                              fit: BoxFit.cover,
                            ),
                          ),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xCC0B4228), Color(0xCC10794B)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            boxShadow: [
                              BoxShadow(
                                color: Colors.white.withValues(alpha: 0.08),
                                blurRadius: 22,
                                spreadRadius: -10,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
                                      ),
                                      blurRadius: 12,
                                      spreadRadius: -6,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  article.tag ?? article.category,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                article.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _shortDescription(article),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  static String _shortDescription(NewsArticle article) {
    final text = article.subtitle ?? article.body;
    if (text.length <= 90) return text;
    return '${text.substring(0, 90)}...';
  }
}

class _NewsPlaceholder extends StatelessWidget {
  const _NewsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return PageView.builder(
      controller: PageController(viewportFraction: 0.88),
      itemBuilder:
          (_, __) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Center(child: CircularProgressIndicator()),
            ),
          ),
      itemCount: 1,
    );
  }
}

class _NewsCarouselEmpty extends StatelessWidget {
  const _NewsCarouselEmpty();

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No hay noticias disponibles por ahora',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}

class _NewsCarouselError extends StatelessWidget {
  const _NewsCarouselError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }
}

class _CoinsHeader extends StatelessWidget {
  const _CoinsHeader({required this.profile, required this.coins});

  final Profile? profile;
  final int? coins;

  @override
  Widget build(BuildContext context) {
    final level = profile?.level ?? 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'UIS GO!',
                style: TextStyle(
                  color: Color(0xFF0F2217),
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  letterSpacing: 0.2,
                ),
              ),
              Text(
                'Nivel $level',
                style: const TextStyle(
                  color: Color(0xFF52635A),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          _CoinsBadge(value: coins),
        ],
      ),
    );
  }
}

class _CoinsBadge extends StatelessWidget {
  const _CoinsBadge({required this.value});

  final int? value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE7ECE8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFFFFE08A), Color(0xFFF9C041)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.5),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Text(
                '\$',
                style: TextStyle(
                  color: Colors.brown.shade800,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${value ?? '--'} coins',
            style: const TextStyle(
              color: Color(0xFF162A1F),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.onSeeAll,
    this.showArrowOnly = false,
  });

  final String title;
  final VoidCallback? onSeeAll;
  final bool showArrowOnly;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF1FB56A),
            fontSize: 18,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: Color(0x551FB56A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        if (onSeeAll != null)
          IconButton(
            onPressed: onSeeAll,
            icon: Icon(
              showArrowOnly ? Icons.arrow_forward_rounded : Icons.chevron_right,
              color: const Color(0xFF1FB56A),
              size: showArrowOnly ? 22 : 24,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            splashRadius: 22,
          ),
      ],
    );
  }
}

class _SectionStack extends StatelessWidget {
  const _SectionStack({
    required this.badgeLabel,
    required this.child,
    this.onTap,
    this.alignLeft = false,
  });

  final String badgeLabel;
  final Widget child;
  final VoidCallback? onTap;
  final bool alignLeft;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(padding: const EdgeInsets.only(top: 12), child: child),
        Positioned(
          top: 0,
          right: alignLeft ? null : 10,
          left: alignLeft ? 10 : null,
          child: GestureDetector(
            onTap: onTap,
            child: _HeaderBadge(label: badgeLabel),
          ),
        ),
      ],
    );
  }
}

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFF0F6D3A),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0x991FB56A),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.6),
            blurRadius: 14,
            spreadRadius: -12,
          ),
        ],
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 15,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _TalkGoBanner extends StatelessWidget {
  const _TalkGoBanner({
    required this.text,
    required this.online,
    required this.onTap,
    required this.profileName,
  });

  final String text;
  final bool online;
  final VoidCallback onTap;
  final String profileName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'Hola $profileName, ¿Cómo estás hoy?',
            style: const TextStyle(color: Color(0xFF0B1F16)),
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Row(
            children: [
              Stack(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundImage: AssetImage(
                      'assets/images/talk_go_avatar.png',
                    ),
                  ),
                  Positioned(
                    bottom: 4,
                    right: 2,
                    child: AnimatedOpacity(
                      opacity: online ? 1 : 0.25,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1FB56A),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFF1FB56A,
                              ).withValues(alpha: 0.6),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F6D3A),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1FB56A).withValues(alpha: 0.28),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedOpacity(
                        opacity: online ? 1 : 0.2,
                        duration: const Duration(milliseconds: 300),
                        child: const Text(
                          '|',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActionsCarousel extends ConsumerStatefulWidget {
  const _QuickActionsCarousel({required this.actionsAsync});

  final AsyncValue<List<QuickAction>> actionsAsync;

  @override
  ConsumerState<_QuickActionsCarousel> createState() =>
      _QuickActionsCarouselState();
}

class _QuickActionsCarouselState extends ConsumerState<_QuickActionsCarousel> {
  late final PageController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.9);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _startAuto(int count) {
    _timer?.cancel();
    if (count < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_controller.hasClients) return;
      final current = (_controller.page ?? 0).round();
      final next = (current - 1 + count) % count; // hacia la derecha
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 156,
      child: widget.actionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, _) => Text(
              'No pudimos cargar las acciones: $error',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        data: (actions) {
          final raw = actions.isNotEmpty ? actions : defaultQuickActions;
          final mutable = List<QuickAction>.from(raw);
          mutable.removeWhere((a) => a.title.toLowerCase() == 'inicio');
          final mapIndex = mutable.indexWhere(
            (a) => a.title.toLowerCase().contains('mapa'),
          );
          if (mapIndex != -1) {
            final map = mutable.removeAt(mapIndex);
            mutable.insert(
              0,
              QuickAction(
                id: map.id,
                title: 'UIS Map',
                subtitle: map.subtitle,
                icon: map.icon,
                targetRoute: map.targetRoute,
                allowedRoles: map.allowedRoles,
                orderIndex: map.orderIndex,
                active: map.active,
              ),
            );
          }
          final visible = mutable.take(6).toList();
          _startAuto(visible.length);
          return PageView.builder(
            controller: _controller,
            itemCount: visible.length,
            itemBuilder:
                (context, index) => Padding(
                  padding: EdgeInsets.only(
                    right: index == visible.length - 1 ? 0 : 12,
                  ),
                  child: _QuickActionCard(action: visible[index]),
                ),
          );
        },
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({required this.action});

  final QuickAction action;

  @override
  Widget build(BuildContext context) {
    final iconData = quickActionIcon(action.icon);
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => context.go(action.targetRoute),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFF1F7F3)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: const Color(0xFFE2F0E9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.8),
              blurRadius: 14,
              offset: const Offset(-10, -10),
              spreadRadius: -12,
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.35),
              blurRadius: 18,
              spreadRadius: -12,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF26CE79), Color(0xFF3DE18E)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF26CE79).withValues(alpha: 0.28),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(iconData, color: Colors.white),
              ),
              const Spacer(),
              Text(
                action.title,
                style: const TextStyle(
                  color: Color(0xFF0A1F16),
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                action.subtitle ?? 'Descubre más dentro de la app',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF4F5B53),
                  fontSize: 12.5,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentChatsList extends StatelessWidget {
  const _RecentChatsList({
    required this.sessionsAsync,
    required this.selectedId,
    required this.onSelect,
    required this.onDelete,
    required this.onCreate,
  });

  final AsyncValue<List<ChatSession>> sessionsAsync;
  final String? selectedId;
  final ValueChanged<ChatSession> onSelect;
  final ValueChanged<String> onDelete;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return sessionsAsync.when(
      loading: () => const LinearProgressIndicator(),
      error:
          (error, _) => Text(
            'No pudimos cargar tus chats: $error',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      data: (sessions) {
        if (sessions.isEmpty) {
          return Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFE4ECE5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text(
                      'Aún no tienes conversaciones',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B1F16),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crea tu primer chat para comenzar',
                      style: TextStyle(color: Color(0xFF4F5B53)),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1FB56A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.add),
                        label: const Text(
                          'Crear nuevo chat',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onPressed: onCreate,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }
        final visible = sessions.take(4).toList();
        return Column(
          children: [
            for (final session in visible)
              _RecentChatTile(
                title: session.title,
                subtitle:
                    'Actualizado ${DateFormat('dd MMM, HH:mm', 'es').format(session.updatedAt)}',
                selected: session.id == selectedId,
                onTap: () => onSelect(session),
                onDelete: () => onDelete(session.id),
              ),
            TextButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: const Text('Nuevo chat'),
            ),
          ],
        );
      },
    );
  }
}

class _RecentChatTile extends StatelessWidget {
  const _RecentChatTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    required this.onDelete,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white,
        border: Border.all(
          color: selected ? const Color(0xFF2AD382) : const Color(0xFFE0E7E3),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.4),
            blurRadius: 16,
            spreadRadius: -10,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: const Icon(
          Icons.chat_bubble_outline,
          color: Color(0xFF2AD382),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF0B1F16),
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Color(0xFF4F5B53)),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFB23B3B)),
              onPressed: onDelete,
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF4F5B53)),
          ],
        ),
      ),
    );
  }
}

class _ChatSlider extends StatelessWidget {
  const _ChatSlider({required this.isChatView, required this.onToggle});

  final bool isChatView;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    const activeGradient = LinearGradient(
      colors: [Color(0xFF1FB56A), Color(0xFF36D48A)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return GestureDetector(
      onTap: onToggle,
      child: Container(
        width: 186,
        height: 68,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(36),
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE0E7E3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SliderIcon(
                icon: Icons.home_rounded,
                active: !isChatView,
                gradient: activeGradient,
              ),
              _SliderIcon(
                icon: Icons.chat_rounded,
                active: isChatView,
                gradient: activeGradient,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SliderIcon extends StatelessWidget {
  const _SliderIcon({
    required this.icon,
    required this.active,
    required this.gradient,
  });

  final IconData icon;
  final bool active;
  final Gradient gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active ? gradient : null,
        color: active ? null : const Color(0xFFF6F8F7),
        boxShadow:
            active
                ? [
                  BoxShadow(
                    color: const Color(0xFF1FB56A).withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 10),
                  ),
                ]
                : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 9,
                    offset: const Offset(0, 6),
                  ),
                ],
      ),
      child: Icon(
        icon,
        color: active ? Colors.white : const Color(0xFF7A8A82),
        size: 24,
      ),
    );
  }
}

class _LiveChatCard extends StatelessWidget {
  const _LiveChatCard({
    required this.messagesAsync,
    required this.controller,
    required this.composer,
    required this.isTalkGo,
  });

  final AsyncValue<List<ChatMessage>> messagesAsync;
  final ScrollController controller;
  final Widget composer;
  final bool isTalkGo;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE4ECE5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  'Chat en vivo',
                  style: TextStyle(
                    color: Color(0xFF0B1F16),
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Icon(Icons.more_horiz, color: Color(0xFF4F5B53)),
              ],
            ),
          ),
          Expanded(
            child: messagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:
                  (error, _) => Center(
                    child: Text(
                      'Error en el chat: $error',
                      style: const TextStyle(color: Color(0xFF0B1F16)),
                    ),
                  ),
              data:
                  (messages) => _ChatList(
                    controller: controller,
                    messages: messages,
                    isTalkGo: isTalkGo,
                  ),
            ),
          ),
          composer,
        ],
      ),
    );
  }
}

class _ChatList extends StatelessWidget {
  const _ChatList({
    required this.controller,
    required this.messages,
    required this.isTalkGo,
  });

  final ScrollController controller;
  final List<ChatMessage> messages;
  final bool isTalkGo;

  @override
  Widget build(BuildContext context) {
    final filtered =
        messages.where((m) {
          if (m.content.startsWith(kTalkGoPolicyPrefix)) return false;
          if (isTalkGo &&
              m.role == 'assistant' &&
              (m.content.toLowerCase().startsWith(
                    '¡claro, estoy aquí para ayudarte',
                  ) ||
                  m.content.toLowerCase().startsWith(
                    'claro, estoy aquí para ayudarte',
                  ))) {
            return false;
          }
          if (isTalkGo &&
              m.role == 'assistant' &&
              m.content.toLowerCase().contains('aquí estoy para ayudarte')) {
            return false;
          }
          return true;
        }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Escribe tu primera consulta para comenzar la conversación.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.black54),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) => _ChatBubble(message: filtered[index]),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message});

  final ChatMessage message;

  bool get _isUser => message.role == 'user';

  @override
  Widget build(BuildContext context) {
    final bubbleColor = _isUser ? const Color(0xFF1CB36A) : Colors.white;
    final textColor = _isUser ? Colors.white : const Color(0xFF0B1F16);

    final avatar = CircleAvatar(
      radius: 16,
      backgroundColor:
          _isUser ? const Color(0xFF1CB36A) : const Color(0xFF0F6D3A),
      child:
          _isUser
              ? const Icon(Icons.person, color: Colors.white, size: 18)
              : const Icon(Icons.bolt, color: Colors.white, size: 18),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            _isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!_isUser) ...[avatar, const SizedBox(width: 8)],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(_isUser ? 18 : 6),
                  bottomRight: Radius.circular(_isUser ? 6 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message.content, style: TextStyle(color: textColor)),
                    if (message.attachments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children:
                            message.attachments
                                .map((url) => _AttachmentPreview(url: url))
                                .toList(),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      TimeOfDay.fromDateTime(
                        message.createdAt.toLocal(),
                      ).format(context),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: textColor.withValues(alpha: 0.7),
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isUser) ...[const SizedBox(width: 8), avatar],
        ],
      ),
    );
  }
}

class _AttachmentPreview extends StatelessWidget {
  const _AttachmentPreview({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (url.startsWith('data:image')) {
      try {
        final data = UriData.parse(url);
        child = Image.memory(
          Uint8List.fromList(data.contentAsBytes()),
          width: 80,
          height: 80,
          fit: BoxFit.cover,
        );
      } catch (_) {
        child = const Icon(Icons.image_not_supported);
      }
    } else {
      child = Image.network(
        url,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const Icon(Icons.broken_image),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(width: 80, height: 80, child: child),
    );
  }
}

class _ChatComposer extends StatelessWidget {
  const _ChatComposer({
    required this.controller,
    required this.attachments,
    required this.onPickImage,
    required this.onSend,
    required this.onRemoveAttachment,
    required this.isSending,
  });

  final TextEditingController controller;
  final List<_PendingAttachment> attachments;
  final VoidCallback onPickImage;
  final VoidCallback onSend;
  final ValueChanged<int> onRemoveAttachment;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (attachments.isNotEmpty)
              SizedBox(
                height: 90,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: attachments.length,
                  itemBuilder: (_, index) {
                    final attachment = attachments[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              attachment.bytes,
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => onRemoveAttachment(index),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(4),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
                border: Border.all(color: const Color(0xFFE7ECE8)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: onPickImage,
                      style: IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary.withValues(
                          alpha: 0.08,
                        ),
                      ),
                      icon: const Icon(Icons.add_photo_alternate),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration.collapsed(
                          hintText: 'Pregúntame cualquier cosa...',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1FB56A), Color(0xFF36D48A)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFF1FB56A,
                            ).withValues(alpha: 0.3),
                            blurRadius: 14,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: IconButton(
                        icon:
                            isSending
                                ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                : const Icon(Icons.send, color: Colors.white),
                        onPressed: isSending ? null : onSend,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PendingAttachment {
  _PendingAttachment({
    required this.bytes,
    required this.mimeType,
    required this.fileName,
  });

  final Uint8List bytes;
  final String mimeType;
  final String fileName;

  String asDataUrl() => 'data:$mimeType;base64,${base64Encode(bytes)}';
}

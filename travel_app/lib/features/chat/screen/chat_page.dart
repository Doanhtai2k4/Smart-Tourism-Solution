import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:travel_app/features/auth/provider/auth_providers.dart';
import 'package:travel_app/features/auth/models/user_model.dart';
import 'package:travel_app/features/addtrip/repository/ai_backend_service.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/models/travel_db_model.dart';
import '../../../core/utils.dart';
import '../models/ai_chat_message.dart';
import '../models/message_model.dart';
import '../provider/ai_chat_provider.dart';
import '../provider/chat_provider.dart';
import '../provider/group_chat_provider.dart';
import 'widgets/chat_markdown.dart';
import 'widgets/typing_indicator.dart';
import 'widgets/empty_state.dart';
import 'widgets/modern_input_field.dart';
import 'widgets/modern_chat_header.dart';

class ChatPage extends ConsumerStatefulWidget {
  final TravelDbModel trip;

  const ChatPage({super.key, required this.trip});

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _aiScrollController = ScrollController();
  final ScrollController _groupScrollController = ScrollController();
  final List<AiChatMessage> _unsavedAiMessages = [];
  bool _isSendingAiMessage = false;
  bool _isClearingAiHistory = false;
  int _lastAiMessageCount = -1;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  String _sanitizeAiText(String input) {
    if (input.isEmpty) return input;
    var s = input;
    s = s.replaceAll(RegExp(r'<[^>]*>'), '');
    s = s.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return s.trim();
  }

  void _scrollToBottom(ScrollController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (controller.hasClients) {
          final position = controller.position.maxScrollExtent;
          await controller.animateTo(
            position,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      } catch (_) {}
    });
  }

  Future<void> _sendAiMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _isSendingAiMessage || _isClearingAiHistory) return;
    if (text.length > 8000) {
      _showChatNotice('Tin nhắn không được vượt quá 8.000 ký tự.');
      return;
    }

    final user = ref.read(userInfoProvider);
    if (user == null) {
      _showChatNotice('Đăng nhập để lưu và tiếp tục hội thoại AI.');
      return;
    }

    setState(() => _isSendingAiMessage = true);

    var userMessageSaved = false;
    try {
      final storedMessages = await ref.read(
        aiChatMessagesProvider(user.uid, widget.trip.travelId).future,
      );
      final chatHistory = [...storedMessages, ..._unsavedAiMessages]
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
      final recentHistory = chatHistory.length > 12
          ? chatHistory.sublist(chatHistory.length - 12)
          : chatHistory;
      final repository = ref.read(aiChatRepositoryProvider);
      await repository.addMessage(
        userId: user.uid,
        tripId: widget.trip.travelId,
        text: text,
        sender: AiChatSender.user,
      );
      userMessageSaved = true;
      _textController.clear();

      final aiResponse = await ref
          .read(chatProvider.notifier)
          .getAiResponse(
            text,
            widget.trip,
            recentHistory.map((message) => message.toHistoryMap()).toList(),
          );
      final replyText = _sanitizeAiText(aiResponse.reply);
      if (replyText.isEmpty) {
        throw const FormatException('AI returned an empty reply');
      }
      final responseData = _responseToJson(aiResponse);
      try {
        await repository.addMessage(
          userId: user.uid,
          tripId: widget.trip.travelId,
          text: replyText,
          sender: AiChatSender.ai,
          responseData: responseData,
        );
      } on Exception catch (error) {
        debugPrint('Unable to persist AI chat response: $error');
        if (mounted) {
          setState(() {
            _unsavedAiMessages.add(
              AiChatMessage(
                id: 'unsaved-${DateTime.now().microsecondsSinceEpoch}',
                text: replyText,
                sender: AiChatSender.ai,
                timestamp: DateTime.now(),
                responseData: responseData,
              ),
            );
          });
          _showChatNotice(
            'Đã nhận câu trả lời nhưng chưa lưu được. Kiểm tra kết nối rồi thử lại.',
          );
        }
      }
    } on Exception catch (error) {
      debugPrint('Unable to send AI chat message: $error');
      final detail = error is AiBackendException
          ? error.message
          : 'Lỗi ${error.runtimeType}.';
      _showChatNotice(
        userMessageSaved
            ? 'Câu hỏi đã được lưu nhưng AI chưa phản hồi. $detail'
            : 'Không thể lưu tin nhắn. $detail',
      );
    } finally {
      if (mounted) {
        setState(() => _isSendingAiMessage = false);
        _scrollToBottom(_aiScrollController);
      }
    }
  }

  Map<String, dynamic> _responseToJson(AiChatResponse response) {
    return {
      'reply': _sanitizeAiText(response.reply),
      'places': response.places,
      'accommodations': response.accommodations,
      'hotelSearchLinks': response.hotelSearchLinks,
      'hotelSearchUrl': response.hotelSearchUrl,
      'availabilityNote': response.availabilityNote,
    };
  }

  void _showChatNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmClearAiHistory() async {
    final user = ref.read(userInfoProvider);
    if (user == null || _isSendingAiMessage || _isClearingAiHistory) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa lịch sử AI?'),
        content: const Text(
          'Thao tác này xóa vĩnh viễn hội thoại AI của bạn trong chuyến đi hiện tại.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isClearingAiHistory = true);
    try {
      await ref
          .read(aiChatRepositoryProvider)
          .deleteHistory(user.uid, widget.trip.travelId);
      if (!mounted) return;
      setState(_unsavedAiMessages.clear);
      _showChatNotice('Đã xóa lịch sử AI của chuyến đi này.');
    } on Exception catch (error) {
      debugPrint('Unable to delete AI chat history: $error');
      _showChatNotice('Không thể xóa lịch sử. Vui lòng thử lại.');
    } finally {
      if (mounted) setState(() => _isClearingAiHistory = false);
    }
  }

  Future<void> _sendGroupMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    final user = ref.read(userInfoProvider);
    if (user == null) return;

    _textController.clear();

    final message = MessageModel(
      id: '',
      senderId: user.uid,
      senderName: user.name ?? 'Người dùng',
      senderPhoto: user.profilePic,
      text: text,
      createdAt: DateTime.now(),
    );

    await ref
        .read(groupChatRepositoryProvider)
        .sendMessage(widget.trip.travelId, message);
    _scrollToBottom(_groupScrollController);
  }

  void _handleSend() {
    if (_tabController.index == 0) {
      _sendAiMessage();
    } else {
      _sendGroupMessage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(userInfoProvider);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFBFC),
      appBar: ModernChatHeader(
        destination: widget.trip.destination,
        subtitle: _tabController.index == 0 ? "Trợ lý AI" : "Trò chuyện nhóm",
        onBackPressed: () => Navigator.pop(context),
        onClearHistory:
            _tabController.index == 0 &&
                currentUser != null &&
                !_isSendingAiMessage &&
                !_isClearingAiHistory
            ? _confirmClearAiHistory
            : null,
        bottom: TabBar(
          controller: _tabController,
          onTap: (index) => setState(() {}),
          indicatorColor: Colors.blue.shade600,
          labelColor: Colors.blue.shade600,
          unselectedLabelColor: Colors.grey,
          labelStyle: GoogleFonts.beVietnamPro(fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: "Trợ lý AI"),
            Tab(text: "Trò chuyện nhóm"),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildAiView(currentUser), _buildGroupView()],
            ),
          ),
          ModernInputField(
            controller: _textController,
            onSend: _handleSend,
            isLoading: _tabController.index == 0
                ? ref.watch(chatProvider) ||
                      _isSendingAiMessage ||
                      _isClearingAiHistory
                : false,
            onAttach: () {
              // TODO: Implement attachment picker later
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAiView(UserModel? currentUser) {
    final isTyping = ref.watch(chatProvider);
    if (currentUser == null) {
      return const Center(child: Text('Đăng nhập để sử dụng trò chuyện AI.'));
    }

    final messagesAsync = ref.watch(
      aiChatMessagesProvider(currentUser.uid, widget.trip.travelId),
    );
    return messagesAsync.when(
      data: (messages) {
        final displayMessages = [...messages, ..._unsavedAiMessages]
          ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
        if (displayMessages.length != _lastAiMessageCount) {
          _lastAiMessageCount = displayMessages.length;
          _scrollToBottom(_aiScrollController);
        }
        if (displayMessages.isEmpty) {
          return EmptyState(
            destination: widget.trip.destination,
            onSuggestionTap: (suggestion) {
              _textController.text = suggestion;
              _sendAiMessage();
            },
          );
        }
        return ListView.builder(
          controller: _aiScrollController,
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: displayMessages.length + (isTyping ? 1 : 0),
          itemBuilder: (context, index) {
            if (isTyping && index == displayMessages.length) {
              return const TypingIndicator();
            }
            final message = displayMessages[index];
            final responseData = message.responseData;
            final response = responseData == null
                ? null
                : AiChatResponse.fromJson(responseData);
            final isUser = message.sender == AiChatSender.user;
            return _ChatBubble(
              text: message.text,
              isUser: isUser,
              senderName: isUser ? "Bạn" : "AI Du lịch",
              time: message.timestamp,
              places: response?.places ?? const [],
              accommodations: response?.accommodations ?? const [],
              hotelSearchLinks: response?.hotelSearchLinks ?? const [],
              hotelSearchUrl: response?.hotelSearchUrl,
              availabilityNote: response?.availabilityNote,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) {
        debugPrint('Unable to load AI chat history: $error');
        return const Center(
          child: Text('Không thể tải lịch sử trò chuyện AI.'),
        );
      },
    );
  }

  Widget _buildGroupView() {
    final messagesAsync = ref.watch(
      groupMessagesProvider(widget.trip.travelId),
    );
    final currentUser = ref.watch(userInfoProvider);

    return messagesAsync.when(
      data: (messages) {
        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline,
                  size: 64,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text(
                  "Bắt đầu trò chuyện với mọi người!",
                  style: GoogleFonts.beVietnamPro(
                    color: Colors.grey,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          );
        }
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _scrollToBottom(_groupScrollController),
        );
        return ListView.builder(
          controller: _groupScrollController,
          reverse: true, // Show newest at bottom
          padding: const EdgeInsets.symmetric(vertical: 12),
          itemCount: messages.length,
          itemBuilder: (context, index) {
            final m = messages[index];
            final isMe = m.senderId == currentUser?.uid;
            return _ChatBubble(
              text: m.text,
              isUser: isMe,
              senderName: m.senderName,
              senderPhoto: m.senderPhoto,
              time: m.createdAt,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Lỗi: $e")),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _textController.dispose();
    _aiScrollController.dispose();
    _groupScrollController.dispose();
    super.dispose();
  }
}

class _ChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final String senderName;
  final String? senderPhoto;
  final DateTime? time;
  final List<Map<String, dynamic>> places;
  final List<Map<String, dynamic>> accommodations;
  final List<Map<String, dynamic>> hotelSearchLinks;
  final String? hotelSearchUrl;
  final String? availabilityNote;

  const _ChatBubble({
    required this.text,
    required this.isUser,
    required this.senderName,
    this.senderPhoto,
    this.time,
    this.places = const [],
    this.accommodations = const [],
    this.hotelSearchLinks = const [],
    this.hotelSearchUrl,
    this.availabilityNote,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 4),
                child: Text(
                  senderName,
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!isUser)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: const Color(0xFFE4E6EB),
                      backgroundImage: getAvatarProvider(senderPhoto),
                      child: getAvatarProvider(senderPhoto) == null
                          ? const Icon(
                              Icons.person,
                              color: Color(0xFF8A8D91),
                              size: 16,
                            )
                          : null,
                    ),
                  ),
                Flexible(
                  child: Container(
                    width: isUser ? null : double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF0084FF)
                          : const Color(0xFFF5F7FA),
                      border: isUser
                          ? null
                          : Border.all(color: const Color(0xFFE7EBF0)),
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(18),
                        topRight: const Radius.circular(18),
                        bottomLeft: Radius.circular(isUser ? 18 : 4),
                        bottomRight: Radius.circular(isUser ? 4 : 18),
                      ),
                    ),
                    child: isUser
                        ? Text(
                            text,
                            style: GoogleFonts.beVietnamPro(
                              color: Colors.white,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          )
                        : ChatMarkdown(
                            data: text,
                            onOpenLink: (url) => _openLink(context, url),
                          ),
                  ),
                ),
              ],
            ),
            if (!isUser && places.isNotEmpty)
              _buildResultCards(context, places, title: 'Địa điểm phù hợp'),
            if (!isUser && accommodations.isNotEmpty)
              _buildResultCards(
                context,
                accommodations,
                title:
                    accommodations.any((result) => result['checkedAt'] != null)
                    ? 'Chỗ nghỉ có giá trực tiếp'
                    : 'Chỗ nghỉ tham khảo',
              ),
            if (!isUser && availabilityNote != null)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: SizedBox(
                  width: (MediaQuery.sizeOf(context).width - 72)
                      .clamp(0.0, 310.0)
                      .toDouble(),
                  child: Text(
                    availabilityNote!,
                    style: GoogleFonts.beVietnamPro(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ),
              ),
            if (!isUser && hotelSearchLinks.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: hotelSearchLinks.map((searchLink) {
                    final provider =
                        searchLink['provider']?.toString() ?? 'Tìm chỗ nghỉ';
                    final url = searchLink['url']?.toString() ?? '';
                    return OutlinedButton.icon(
                      onPressed: url.isEmpty
                          ? null
                          : () => _openLink(context, url),
                      icon: const Icon(Icons.open_in_new),
                      label: Text(provider),
                    );
                  }).toList(),
                ),
              )
            else if (!isUser && hotelSearchUrl != null)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: OutlinedButton.icon(
                  onPressed: () => _openLink(context, hotelSearchUrl!),
                  icon: const Icon(Icons.hotel_outlined),
                  label: const Text('Tìm chỗ nghỉ trên Booking.com'),
                ),
              ),
            if (time != null)
              Padding(
                padding: const EdgeInsets.only(top: 2, right: 4, left: 4),
                child: Text(
                  DateFormat('HH:mm').format(time!),
                  style: GoogleFonts.beVietnamPro(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCards(
    BuildContext context,
    List<Map<String, dynamic>> results, {
    required String title,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 36, top: 8),
      child: SizedBox(
        width: (MediaQuery.sizeOf(context).width - 72)
            .clamp(0.0, 310.0)
            .toDouble(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                title,
                style: GoogleFonts.beVietnamPro(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            ...results.map((result) {
              final name = result['name']?.toString() ?? 'Địa điểm';
              final address = result['address']?.toString() ?? '';
              final price = result['priceLabel']?.toString() ?? '';
              final rating = result['rating']?.toString();
              final ratingLabel = result['ratingLabel']?.toString();
              final source = result['source']?.toString() ?? '';
              final mapsUrl = result['mapsUrl']?.toString() ?? '';
              final sourceUrl = result['sourceUrl']?.toString() ?? '';
              final imageUrl = result['imageUrl']?.toString() ?? '';
              final imageUri = Uri.tryParse(imageUrl);
              final hasImage =
                  imageUri != null &&
                  imageUri.scheme == 'https' &&
                  imageUri.host.isNotEmpty;
              final actionUrl = mapsUrl.isNotEmpty ? mapsUrl : sourceUrl;
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  onTap: actionUrl.isEmpty
                      ? null
                      : () => _openLink(context, actionUrl),
                  leading: hasImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 56,
                              height: 56,
                              color: const Color(0xFFE9EEF4),
                              child: const Icon(Icons.image_outlined),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 56,
                              height: 56,
                              color: const Color(0xFFE9EEF4),
                              child: const Icon(
                                Icons.image_not_supported_outlined,
                              ),
                            ),
                          ),
                        )
                      : null,
                  title: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [
                      if (address.isNotEmpty) address,
                      if (ratingLabel != null && ratingLabel.isNotEmpty)
                        ratingLabel,
                      if ((ratingLabel == null || ratingLabel.isEmpty) &&
                          rating != null &&
                          rating.isNotEmpty)
                        'Đánh giá $rating/5',
                      if (price.isNotEmpty) price,
                      if (source.isNotEmpty) 'Nguồn: $source',
                    ].join('\n'),
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    tooltip: mapsUrl.isNotEmpty ? 'Mở bản đồ' : 'Mở liên kết',
                    icon: Icon(
                      mapsUrl.isNotEmpty
                          ? Icons.directions_outlined
                          : Icons.open_in_new,
                    ),
                    onPressed: actionUrl.isEmpty
                        ? null
                        : () => _openLink(context, actionUrl),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _openLink(BuildContext context, String value) async {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (opened || !context.mounted) return;
    } catch (error) {
      debugPrint('Unable to open travel result URL: $error');
    }
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không thể mở liên kết')));
    }
  }
}

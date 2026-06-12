import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../models/user_model.dart';
import '../services/signalr_service.dart';
import 'package:get_it/get_it.dart';

class ChatPage extends StatefulWidget {
  final String roomId;
  final String roomName;
  final User currentUser;

  const ChatPage({
    super.key,
    required this.roomId,
    required this.roomName,
    required this.currentUser,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late SignalRService _signalRService;
  final TextEditingController _messageController = TextEditingController();
  final List<Message> _messages = [];
  bool _isConnected = false;
  String? _connectionError;

  @override
  void initState() {
    super.initState();
    _signalRService = GetIt.instance<SignalRService>();
    _setupSignalR();
    _joinRoom();
  }

  void _setupSignalR() {
    _signalRService.onConnected = _handleConnected;
    _signalRService.onDisconnected = _handleDisconnected;
    _signalRService.onMessageReceived = _handleMessageReceived;
    _signalRService.onError = _handleError;
  }

  void _handleConnected() {
    setState(() {
      _isConnected = true;
      _connectionError = null;
    });
  }

  void _handleDisconnected() {
    setState(() {
      _isConnected = false;
    });
  }

  void _handleMessageReceived(Message message) {
    setState(() {
      _messages.add(message);
    });
  }

  void _handleError(String error) {
    setState(() {
      _connectionError = error;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error), backgroundColor: Colors.red),
    );
  }

  Future<void> _joinRoom() async {
    try {
      await _signalRService.joinRoom(widget.roomId);
      if (!_signalRService.isConnected) {
        await _signalRService.connect();
      }
    } catch (e) {
      _handleError('Failed to join room: $e');
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final messageText = _messageController.text;
    _messageController.clear();

    try {
      await _signalRService.sendMessageToGroup(widget.roomId, messageText);

      // Add message locally
      final localMessage = Message(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        content: messageText,
        sender: widget.currentUser,
        timestamp: DateTime.now(),
        roomId: widget.roomId,
        isRead: true,
      );

      setState(() {
        _messages.add(localMessage);
      });
    } catch (e) {
      _handleError('Failed to send message: $e');
      _messageController.text = messageText;
    }
  }

  Future<void> _leaveRoom() async {
    try {
      await _signalRService.leaveRoom(widget.roomId);
    } catch (e) {
      _handleError('Failed to leave room: $e');
    }
  }

  @override
  void dispose() {
    _leaveRoom();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return WillPopScope(
      onWillPop: () async {
        await _leaveRoom();
        return true;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.roomName),
              Text(
                _isConnected ? 'Connected' : 'Disconnected',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: _isConnected ? Colors.green[300] : Colors.red[300],
                    ),
              ),
            ],
          ),
          elevation: 0,
          backgroundColor: Theme.of(context).colorScheme.primary,
          actions: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: CircleAvatar(
                  radius: 4,
                  backgroundColor: _isConnected ? Colors.green : Colors.red,
                ),
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            // Messages List
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline,
                              size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No messages yet',
                              style: Theme.of(context).textTheme.bodyLarge),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final message = _messages[index];
                        final isCurrentUser =
                            message.sender.id == widget.currentUser.id;

                        return Align(
                          alignment: isCurrentUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            constraints: BoxConstraints(
                              maxWidth: isMobile
                                  ? MediaQuery.of(context).size.width * 0.75
                                  : MediaQuery.of(context).size.width * 0.5,
                            ),
                            decoration: BoxDecoration(
                              color: isCurrentUser
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: isCurrentUser
                                  ? CrossAxisAlignment.end
                                  : CrossAxisAlignment.start,
                              children: [
                                if (!isCurrentUser)
                                  Text(
                                    message.sender.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  message.content,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: isCurrentUser
                                            ? Colors.white
                                            : Colors.black,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: isCurrentUser
                                            ? Colors.white70
                                            : Colors.grey[600],
                                      ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            // Message Input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(color: Colors.grey[300]!),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      enabled: _isConnected,
                      decoration: InputDecoration(
                        hintText: _isConnected
                            ? 'Type a message...'
                            : 'Connecting...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      maxLines: null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  FloatingActionButton(
                    mini: true,
                    onPressed: _isConnected ? _sendMessage : null,
                    child: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

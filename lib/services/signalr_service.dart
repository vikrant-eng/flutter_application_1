import 'package:signalr_netcore/signalr_client.dart';
import '../models/message_model.dart';

typedef OnMessageReceived = void Function(Message message);
typedef OnConnected = void Function();
typedef OnDisconnected = void Function();
typedef OnError = void Function(String error);

class SignalRService {
  static const String defaultHubUrl = 'https://api.example.com/hubs/chat';

  late HubConnection _hubConnection;
  
  // Callbacks
  OnMessageReceived? onMessageReceived;
  OnConnected? onConnected;
  OnDisconnected? onDisconnected;
  OnError? onError;

  bool get isConnected {
    try {
      return _hubConnection.state == HubConnectionState.Connected;
    } catch (e) {
      return false;
    }
  }

  /// Initialize SignalR connection
  Future<void> initialize({
    String hubUrl = defaultHubUrl,
    String? accessToken,
  }) async {
    try {
      _hubConnection = HubConnectionBuilder()
          .withUrl(hubUrl)
          .withAutomaticReconnect(
            retryDelays: [0, 2000, 10000, 30000],
          )
          .build();

      // Setup event handlers
      _hubConnection.onclose(({error}) {
        onDisconnected?.call();
        final errorMessage = error?.toString() ?? 'Connection closed';
        onError?.call(errorMessage);
      });

      _hubConnection.on('ReceiveMessage', _handleMessageReceived);
      _hubConnection.on('UserConnected', _handleUserConnected);
      _hubConnection.on('UserDisconnected', _handleUserDisconnected);
      _hubConnection.onreconnected(({connectionId}) {
        onConnected?.call();
      });
    } catch (e) {
      onError?.call('Failed to initialize SignalR: $e');
    }
  }

  /// Connect to SignalR hub
  Future<void> connect() async {
    try {
      await _hubConnection.start();
      onConnected?.call();
    } catch (e) {
      onError?.call('Failed to connect: $e');
      rethrow;
    }
  }

  /// Disconnect from SignalR hub
  Future<void> disconnect() async {
    try {
      await _hubConnection.stop();
      onDisconnected?.call();
    } catch (e) {
      onError?.call('Failed to disconnect: $e');
    }
  }

  /// Send message to specific user
  Future<void> sendMessageToUser(String userId, String message) async {
    try {
      await _hubConnection.invoke('SendMessageToUser', args: [userId, message]);
    } catch (e) {
      onError?.call('Failed to send message: $e');
    }
  }

  /// Send message to group/room
  Future<void> sendMessageToGroup(String groupId, String message) async {
    try {
      await _hubConnection.invoke('SendMessageToGroup', args: [groupId, message]);
    } catch (e) {
      onError?.call('Failed to send group message: $e');
    }
  }

  /// Join a chat room/group
  Future<void> joinRoom(String roomId) async {
    try {
      await _hubConnection.invoke('JoinRoom', args: [roomId]);
    } catch (e) {
      onError?.call('Failed to join room: $e');
    }
  }

  /// Leave a chat room/group
  Future<void> leaveRoom(String roomId) async {
    try {
      await _hubConnection.invoke('LeaveRoom', args: [roomId]);
    } catch (e) {
      onError?.call('Failed to leave room: $e');
    }
  }

  /// Get connected users in a room
  Future<List<String>> getConnectedUsers(String roomId) async {
    try {
      final users = await _hubConnection.invoke('GetConnectedUsers',
          args: [roomId]) as List<dynamic>;
      return users.cast<String>();
    } catch (e) {
      onError?.call('Failed to get connected users: $e');
      return [];
    }
  }

  // Private event handlers
  void _handleMessageReceived(List<Object?>? arguments) {
    if (arguments != null && arguments.isNotEmpty) {
      try {
        final messageJson = arguments[0] as Map<String, dynamic>;
        final message = Message.fromJson(messageJson);
        onMessageReceived?.call(message);
      } catch (e) {
        onError?.call('Error processing received message: $e');
      }
    }
  }

  void _handleUserConnected(List<Object?>? arguments) {
    if (arguments != null && arguments.isNotEmpty) {
      final userId = arguments[0] as String;
      onError?.call('User connected: $userId');
    }
  }

  void _handleUserDisconnected(List<Object?>? arguments) {
    if (arguments != null && arguments.isNotEmpty) {
      final userId = arguments[0] as String;
      onError?.call('User disconnected: $userId');
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    try {
      await _hubConnection.stop();
    } catch (e) {
      onError?.call('Error disposing SignalR: $e');
    }
  }
}

import 'car.dart';

class ChatMessage {
  ChatMessage({required this.text, required this.mine, DateTime? time})
    : time = time ?? DateTime.now();

  final String text;
  final bool mine;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'text': text,
    'mine': mine,
    'time': time.toIso8601String(),
  };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    text: j['text'] as String,
    mine: j['mine'] as bool,
    time: DateTime.parse(j['time'] as String),
  );
}

class Conversation {
  Conversation({
    required this.id,
    required this.car,
    required this.otherName,
    required this.otherId,
    required this.isBuying,
    List<ChatMessage>? messages,
    this.unread = 0,
  }) : messages = messages ?? [];

  final String id;

  /// Snapshot of the ad, so the chat still makes sense after it is sold.
  Car car;
  final String otherName;
  final String otherId;

  /// true = I'm the buyer talking to the seller.
  final bool isBuying;
  final List<ChatMessage> messages;
  int unread;

  ChatMessage? get last => messages.isEmpty ? null : messages.last;

  Map<String, dynamic> toJson() => {
    'id': id,
    'car': car.toJson(),
    'otherName': otherName,
    'otherId': otherId,
    'isBuying': isBuying,
    'messages': [for (final m in messages) m.toJson()],
    'unread': unread,
  };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
    id: j['id'] as String,
    car: Car.fromJson(j['car'] as Map<String, dynamic>),
    otherName: j['otherName'] as String,
    otherId: j['otherId'] as String,
    isBuying: j['isBuying'] as bool,
    messages: [
      for (final m in j['messages'] as List)
        ChatMessage.fromJson(m as Map<String, dynamic>),
    ],
    unread: j['unread'] as int? ?? 0,
  );
}

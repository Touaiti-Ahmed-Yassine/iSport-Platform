import 'package:flutter_test/flutter_test.dart';
import 'package:isport_mobile/models/auth_models.dart';
import 'package:isport_mobile/models/chat_message.dart';
import 'package:isport_mobile/models/event.dart';

void main() {
  group('ChatMessage canonical contract', () {
    test('reads senderName from backend MessageResponse JSON', () {
      final msg = ChatMessage.fromJson({
        'id': 42,
        'eventId': 10,
        'senderId': 3,
        'senderName': 'amine',
        'content': 'RDV à 18h !',
        'createdAt': '2026-12-20T15:30:00Z',
      });

      expect(msg.id, 42);
      expect(msg.eventId, 10);
      expect(msg.senderId, 3);
      expect(msg.senderName, 'amine');
      expect(msg.content, 'RDV à 18h !');
    });

    test('falls back to Utilisateur when senderName missing', () {
      final msg = ChatMessage.fromJson({
        'id': 1,
        'eventId': 2,
        'content': 'Test',
      });
      expect(msg.senderName, 'Utilisateur');
    });
  });

  group('Event model helpers', () {
    test('isCreator and isParticipant match case-insensitively', () {
      final event = Event.fromJson({
        'id': 5,
        'titre': 'Five',
        'sport': {'id': 1, 'name': 'Football'},
        'date': '2026-12-25',
        'heure': '18:30:00',
        'lieu': 'El Menzah',
        'maxParticipants': 10,
        'status': 'OUVERT',
        'creator': {'id': 1, 'login': 'Aymen'},
        'participantsCount': 1,
        'participantLogins': ['Maram'],
      });

      expect(event.isCreator('aymen'), isTrue);
      expect(event.isCreator('maram'), isFalse);
      expect(event.isParticipant('maram'), isTrue);
      expect(event.isParticipant('other'), isFalse);
    });
  });

  group('AuthResponseModel', () {
    test('parses valid JWT auth response', () {
      final auth = AuthResponseModel.fromJson({
        'id': 7,
        'login': 'amine',
        'email': 'amine@isport.tn',
        'token': 'jwt.token.value',
        'tokenType': 'Bearer',
      });

      expect(auth.id, 7);
      expect(auth.login, 'amine');
      expect(auth.token, 'jwt.token.value');
    });

    test('throws FormatException when token is missing', () {
      expect(
        () => AuthResponseModel.fromJson({
          'id': 7,
          'login': 'amine',
          'email': 'amine@isport.tn',
        }),
        throwsFormatException,
      );
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

// Adapter le préfixe "isport_mobile" au nom du paquet défini dans pubspec.yaml.
import 'package:isport_mobile/models/event_search_filters.dart';
import 'package:isport_mobile/models/event_summary.dart';
import 'package:isport_mobile/models/page_response.dart';
import 'package:isport_mobile/utils/formatters.dart';

void main() {
  group('EventSearchFilters (US-14/15/16)', () {
    test('les filtres vides ne sont pas envoyés', () {
      expect(EventSearchFilters.empty.toQuery(), isEmpty);
      expect(const EventSearchFilters(lieu: '   ').toQuery(), isEmpty);
    });

    test('mêmes noms de paramètres que le web', () {
      final query = EventSearchFilters(
        sportId: 2,
        dateFrom: DateTime(2026, 12, 5),
        dateTo: DateTime(2026, 12, 20),
        lieu: ' Radès ',
      ).toQuery();

      expect(query, {
        'sportId': '2',
        'dateFrom': '2026-12-05',
        'dateTo': '2026-12-20',
        'lieu': 'Radès',
      });
    });
  });

  group('PageResponse (US-18)', () {
    test('lit une page du backend', () {
      final page = PageResponse.fromJson({
        'content': [
          {
            'id': 1,
            'titre': 'Five du samedi',
            'sport': {'id': 2, 'name': 'Football'},
            'date': '2026-12-20',
            'heure': '18:30:00',
            'dureeMinutes': 90,
            'lieu': 'Complexe El Menzah',
            'maxParticipants': 10,
            'status': 'OUVERT',
            'creator': {'id': 1, 'login': 'aymen'},
          }
        ],
        'page': 0,
        'size': 10,
        'totalElements': 1,
        'totalPages': 1,
        'first': true,
        'last': true,
      }, EventSummary.fromJson);

      final event = page.content.single;
      expect(event.sport!.name, 'Football');
      expect(event.date, DateTime(2026, 12, 20));
      expect(event.creatorLogin, 'aymen');
      expect(page.last, isTrue);
    });
  });

  group('formatters', () {
    test('durée et heure', () {
      expect(formatDuration(90), '1h30');
      expect(formatDuration(120), '2h');
      expect(formatDuration(45), '45 min');
      expect(formatTime('18:30:00'), '18:30');
    });

    test('date en français', () {
      expect(formatDay(DateTime(2026, 12, 20)), 'dim. 20 décembre');
    });
  });
}

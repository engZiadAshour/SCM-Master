import 'package:flutter_test/flutter_test.dart';
import 'package:freshguard_ai/core/network/api_response.dart';

void main() {
  group('ApiEnvelope', () {
    test('dataMap unwraps the proposed {status, data} envelope', () {
      final payload = ApiEnvelope.dataMap({
        'status': 'success',
        'data': {'inspection_id': 'FG-1048'},
      });
      expect(payload['inspection_id'], 'FG-1048');
    });

    test('dataMap passes plain v1.0 bodies through unchanged', () {
      final payload = ApiEnvelope.dataMap({
        'inspection': {'id': 51},
      });
      expect(payload.containsKey('inspection'), isTrue);
    });

    test('dataList accepts plain list bodies', () {
      final items = ApiEnvelope.dataList([
        {'id': 1},
        {'id': 2},
      ]);
      expect(items.length, 2);
    });

    test('dataList unwraps named containers from v1.0 responses', () {
      expect(
        ApiEnvelope.dataList({
          'alerts': [
            {'id': 1}
          ]
        }, listKeys: [
          'alerts'
        ]),
        hasLength(1),
      );
      expect(
        ApiEnvelope.dataList(
          {
            'data': {
              'inspections': [
                {'id': 1}
              ]
            }
          },
          listKeys: ['inspections'],
        ),
        hasLength(1),
      );
      expect(ApiEnvelope.dataList({'unexpected': 'shape'}), isEmpty);
    });

    test('errorMessage extracts the v1.0 {"error": ...} body', () {
      expect(ApiEnvelope.errorMessage({'error': 'Invalid defect_type'}),
          'Invalid defect_type');
      expect(ApiEnvelope.errorMessage({'data': 'ok'}), isNull);
      expect(ApiEnvelope.errorMessage(null), isNull);
    });
  });
}

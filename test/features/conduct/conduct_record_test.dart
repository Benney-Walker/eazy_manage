import 'package:eazy_manage/features/conduct/data/conduct_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentConductRecord', () {
    test('reads the saved flag from the load response', () {
      final saved = StudentConductRecord.fromJson({
        'studentId': 'STD1',
        'semesterId': 'SE1',
        'regular': 'EXCELLENT',
        'saved': true,
      });
      final unsaved = StudentConductRecord.fromJson({
        'studentId': 'STD2',
        'semesterId': 'SE1',
        'saved': false,
      });
      final older = StudentConductRecord.fromJson({'studentId': 'STD3'});

      expect(saved.saved, isTrue);
      expect(unsaved.saved, isFalse);
      expect(older.saved, isFalse);
    });

    test('keeps saved through edits and never sends it', () {
      final r = StudentConductRecord.fromJson({
        'studentId': 'STD1',
        'semesterId': 'SE1',
        'saved': true,
      }).withRating('regular', 'GOOD');

      expect(r.saved, isTrue);
      expect(r.regular, 'GOOD');
      expect(r.toSaveJson().containsKey('saved'), isFalse);
    });
  });
}

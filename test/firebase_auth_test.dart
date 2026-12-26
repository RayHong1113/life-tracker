import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/models/activity_log.dart';
import 'package:life_tracker/services/firebase_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FirebaseService & Incremental Sync Tests', () {
    test('FirebaseService initial state test', () {
      final service = FirebaseService.instance;
      expect(service.isSignedIn, isFalse);
      expect(service.currentUser, isNull);
      expect(FirebaseService.maxBatchSize, lessThanOrEqualTo(500));
    });

    test('chunkList splits write operations safely under Firestore 500-op limit', () {
      expect(FirebaseService.chunkList<int>([], 450), isEmpty);
      expect(FirebaseService.chunkList<int>([1, 2, 3], 0), isEmpty);

      final exactBatch = List.generate(450, (i) => i);
      final exactChunks =
          FirebaseService.chunkList(exactBatch, FirebaseService.maxBatchSize);
      expect(exactChunks.length, 1);
      expect(exactChunks.first.length, 450);

      final overflowBatch = List.generate(451, (i) => i);
      final overflowChunks = FirebaseService.chunkList(
        overflowBatch,
        FirebaseService.maxBatchSize,
      );
      expect(overflowChunks.length, 2);
      expect(overflowChunks[0].length, 450);
      expect(overflowChunks[1].length, 1);

      final largeBatch = List.generate(1200, (i) => i);
      final largeChunks =
          FirebaseService.chunkList(largeBatch, FirebaseService.maxBatchSize);
      expect(largeChunks.length, 3);
      expect(largeChunks.map((c) => c.length).toList(), [450, 450, 300]);
    });

    test('Incremental sync methods safely no-op when signed out', () async {
      final service = FirebaseService.instance;
      final sampleLog = ActivityLog(
        id: 'sync_test_1',
        title: 'Coding',
        startTime: DateTime(2026, 12, 25, 10, 0),
        endTime: DateTime(2026, 12, 25, 11, 0),
      );

      await service.upsertActivity(sampleLog);
      await service.upsertActivitiesBatch([sampleLog]);
      await service.deleteActivitiesBatch(['sync_test_1']);
      await service.upsertExcludedDates({'2026-12-25'});
    });
  });
}

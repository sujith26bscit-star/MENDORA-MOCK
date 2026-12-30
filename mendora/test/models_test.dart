import 'package:flutter_test/flutter_test.dart';
import 'package:mendora/models/active_repair.dart';
import 'package:mendora/models/completed_work.dart';
import 'package:mendora/models/repair_guide.dart';
import 'package:mendora/models/repair_step.dart';

void main() {
  group('Models', () {
    test('RepairGuide round-trips through JSON', () {
      const guide = RepairGuide(
        id: 'test-guide',
        categoryId: 'plumbing',
        title: 'Test Guide',
        summary: 'Short summary',
        difficulty: RepairDifficulty.medium,
        estimatedMinutes: 30,
        estimatedSavings: 90,
        isRecommended: true,
        safetyNote: 'Turn off water.',
        tools: ['Wrench'],
        materials: ['Washer'],
        steps: [
          RepairStep(
            order: 2,
            title: 'Second',
            instruction: 'Do second',
          ),
          RepairStep(
            order: 1,
            title: 'First',
            instruction: 'Do first',
            tip: 'Go slowly',
          ),
        ],
      );

      final parsed = RepairGuide.fromJson(guide.toJson());
      expect(parsed.id, 'test-guide');
      expect(parsed.difficulty, RepairDifficulty.medium);
      expect(parsed.steps.first.order, 1);
      expect(parsed.steps.first.tip, 'Go slowly');
    });

    test('ActiveRepair calculates progress and serializes steps', () {
      final repair = ActiveRepair(
        guideId: 'fix-dripping-faucet',
        completedSteps: {1, 3},
        updatedAt: DateTime(2026, 1, 15, 10, 30),
      );

      expect(repair.progressFor(4), 0.5);
      expect(repair.progressFor(0), 0);

      final restored = ActiveRepair.fromMap(repair.toMap());
      expect(restored.guideId, repair.guideId);
      expect(restored.completedSteps, {1, 3});
    });

    test('CompletedWork serializes and restores fields', () {
      final work = CompletedWork(
        id: 7,
        guideId: 'unclog-slow-drain',
        title: 'Clear a Slow Bathroom Sink Drain',
        categoryId: 'plumbing',
        durationMinutes: 25,
        estimatedSavings: 75,
        completedAt: DateTime(2026, 2, 10, 18, 0),
        notes: 'Cleared hair trap.',
      );

      final restored = CompletedWork.fromMap(work.toMap());
      expect(restored.id, 7);
      expect(restored.guideId, 'unclog-slow-drain');
      expect(restored.notes, 'Cleared hair trap.');
      expect(restored.estimatedSavings, 75);
    });
  });
}

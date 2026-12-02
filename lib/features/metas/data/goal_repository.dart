import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/goal.dart';

class GoalRepository {
  final FirebaseFirestore? _firestore;

  List<Goal> _inMemoryGoals = [];
  final StreamController<List<Goal>> _controller = StreamController<List<Goal>>.broadcast();

  bool _useFirebase = false;

  GoalRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null) {
    final fs = _firestore;
    if (fs != null) {
      try {
        fs.settings = const Settings(persistenceEnabled: true);
        _useFirebase = true;
      } catch (e) {
        _useFirebase = false;
      }
    }
  }

  Stream<List<Goal>> streamGoals(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('metas')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Goal.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _controller.add(List.unmodifiable(_inMemoryGoals)));
    return _controller.stream;
  }

  Future<void> saveGoal(String householdId, Goal item) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('metas')
          .doc(item.id.isEmpty ? null : item.id);
      final itemWithId = item.id.isEmpty ? item.copyWith(id: docRef.id) : item;
      await docRef.set(itemWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryGoals.indexWhere((g) => g.id == item.id);
    if (index >= 0) {
      _inMemoryGoals[index] = item;
    } else {
      _inMemoryGoals.add(item);
    }
    _controller.add(List.unmodifiable(_inMemoryGoals));
  }

  Future<void> contributeToGoal(String householdId, String goalId, {required double deltaUyu, required double deltaUsd}) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('metas')
          .doc(goalId);
      final doc = await docRef.get();
      if (doc.exists && doc.data() != null) {
        final current = Goal.fromMap(doc.data()!, doc.id);
        final newUyu = (current.currentAmountUyu + deltaUyu).clamp(0.0, double.infinity);
        final newUsd = (current.currentAmountUsd + deltaUsd).clamp(0.0, double.infinity);
        await docRef.update({
          'montoActualUyu': newUyu,
          'montoActualUsd': newUsd,
        });
      }
      return;
    }

    final index = _inMemoryGoals.indexWhere((g) => g.id == goalId);
    if (index >= 0) {
      final current = _inMemoryGoals[index];
      final newUyu = (current.currentAmountUyu + deltaUyu).clamp(0.0, double.infinity);
      final newUsd = (current.currentAmountUsd + deltaUsd).clamp(0.0, double.infinity);
      _inMemoryGoals[index] = current.copyWith(
        currentAmountUyu: newUyu,
        currentAmountUsd: newUsd,
      );
      _controller.add(List.unmodifiable(_inMemoryGoals));
    }
  }

  Future<void> cancelGoal(String householdId, String id) async {
    if (_useFirebase && householdId.isNotEmpty) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('metas')
          .doc(id)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryGoals.indexWhere((g) => g.id == id);
    if (index >= 0) {
      _inMemoryGoals[index] = _inMemoryGoals[index].copyWith(isCanceled: true);
      _controller.add(List.unmodifiable(_inMemoryGoals));
    }
  }

  void setInMemoryGoals(List<Goal> list) {
    _inMemoryGoals = List.from(list);
    _controller.add(List.unmodifiable(_inMemoryGoals));
  }
}

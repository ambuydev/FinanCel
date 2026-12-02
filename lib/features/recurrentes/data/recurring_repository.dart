import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/recurring_expense.dart';

class RecurringRepository {
  final FirebaseFirestore? _firestore;

  List<RecurringExpense> _inMemoryRecurring = [];
  final StreamController<List<RecurringExpense>> _controller = StreamController<List<RecurringExpense>>.broadcast();

  bool _useFirebase = false;

  RecurringRepository({FirebaseFirestore? firestore})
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

  Stream<List<RecurringExpense>> streamRecurring(String householdId) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('recurrentes')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => RecurringExpense.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _controller.add(List.unmodifiable(_inMemoryRecurring)));
    return _controller.stream;
  }

  Future<void> saveRecurring(String householdId, RecurringExpense item) async {
    if (_useFirebase) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('recurrentes')
          .doc(item.id.isEmpty ? null : item.id);
      final itemWithId = item.id.isEmpty ? item.copyWith(id: docRef.id) : item;
      await docRef.set(itemWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryRecurring.indexWhere((r) => r.id == item.id);
    if (index >= 0) {
      _inMemoryRecurring[index] = item;
    } else {
      _inMemoryRecurring.add(item);
    }
    _controller.add(List.unmodifiable(_inMemoryRecurring));
  }

  Future<void> cancelRecurring(String householdId, String id) async {
    if (_useFirebase) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('recurrentes')
          .doc(id)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryRecurring.indexWhere((r) => r.id == id);
    if (index >= 0) {
      _inMemoryRecurring[index] = _inMemoryRecurring[index].copyWith(isCanceled: true);
      _controller.add(List.unmodifiable(_inMemoryRecurring));
    }
  }

  void setInMemoryRecurring(List<RecurringExpense> list) {
    _inMemoryRecurring = List.from(list);
    _controller.add(List.unmodifiable(_inMemoryRecurring));
  }
}

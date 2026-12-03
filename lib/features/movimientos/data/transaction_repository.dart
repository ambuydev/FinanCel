import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import '../domain/transaction.dart';

class TransactionRepository {
  final FirebaseFirestore? _firestore;

  List<Transaction> _inMemoryTransactions = [];
  final StreamController<List<Transaction>> _controller = StreamController<List<Transaction>>.broadcast();
  final StreamController<bool> _pendingSyncController = StreamController<bool>.broadcast();

  bool _useFirebase = false;

  TransactionRepository({FirebaseFirestore? firestore})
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

  Stream<bool> streamHasPendingWrites(String householdId) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .snapshots()
          .map((snapshot) => snapshot.metadata.hasPendingWrites);
    }
    scheduleMicrotask(() => _pendingSyncController.add(false));
    return _pendingSyncController.stream;
  }

  Stream<List<Transaction>> streamTransactions(String householdId) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Transaction.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _controller.add(List.unmodifiable(_inMemoryTransactions)));
    return _controller.stream;
  }

  /// Low read-cost query filtering by `claveMes` (e.g. "2026-12")
  Stream<List<Transaction>> streamTransactionsByMonth(String householdId, String monthKey) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .where('claveMes', isEqualTo: monthKey)
          .where('anulado', isEqualTo: false)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Transaction.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() {
      final filtered = _inMemoryTransactions.where((t) {
        final key = '${t.month.year}-${t.month.month.toString().padLeft(2, '0')}';
        return key == monthKey && !t.isCanceled;
      }).toList();
      _controller.add(List.unmodifiable(filtered));
    });
    return _controller.stream;
  }

  /// Streams the 10 most recently created/loaded transactions (excluding canceled ones)
  Stream<List<Transaction>> streamRecentTransactions(String householdId, {int limit = 10}) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .orderBy('creadoEn', descending: true)
          .limit(limit * 2)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) => Transaction.fromMap(doc.data(), doc.id))
            .where((t) => !t.isCanceled)
            .take(limit)
            .toList();
      });
    }
    scheduleMicrotask(() {
      final sorted = List<Transaction>.from(_inMemoryTransactions.where((t) => !t.isCanceled))
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _controller.add(List.unmodifiable(sorted.take(limit).toList()));
    });
    return _controller.stream;
  }

  Future<void> saveTransaction(String householdId, Transaction tx) async {
    if (_useFirebase) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .doc(tx.id.isEmpty ? null : tx.id);
      final txWithId = tx.id.isEmpty ? tx.copyWith(id: docRef.id) : tx;
      await docRef.set(txWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryTransactions.indexWhere((t) => t.id == tx.id);
    if (index >= 0) {
      _inMemoryTransactions[index] = tx;
    } else {
      _inMemoryTransactions.insert(0, tx);
    }
    _controller.add(List.unmodifiable(_inMemoryTransactions));
  }

  Future<void> cancelTransaction(String householdId, String txId) async {
    if (_useFirebase) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('movimientos')
          .doc(txId)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryTransactions.indexWhere((t) => t.id == txId);
    if (index >= 0) {
      _inMemoryTransactions[index] = _inMemoryTransactions[index].copyWith(isCanceled: true);
      _controller.add(List.unmodifiable(_inMemoryTransactions));
    }
  }

  void setInMemoryTransactions(List<Transaction> list) {
    _inMemoryTransactions = List.from(list);
    _controller.add(List.unmodifiable(_inMemoryTransactions));
  }
}

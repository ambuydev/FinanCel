import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/installment.dart';

class InstallmentRepository {
  final FirebaseFirestore? _firestore;

  List<Installment> _inMemoryInstallments = [];
  final StreamController<List<Installment>> _controller = StreamController<List<Installment>>.broadcast();

  bool _useFirebase = false;

  InstallmentRepository({FirebaseFirestore? firestore})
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

  Stream<List<Installment>> streamInstallments(String householdId) {
    if (_useFirebase) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuotas')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Installment.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _controller.add(List.unmodifiable(_inMemoryInstallments)));
    return _controller.stream;
  }

  Future<void> saveInstallment(String householdId, Installment item) async {
    if (_useFirebase) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuotas')
          .doc(item.id.isEmpty ? null : item.id);
      final itemWithId = item.id.isEmpty ? item.copyWith(id: docRef.id) : item;
      await docRef.set(itemWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryInstallments.indexWhere((c) => c.id == item.id);
    if (index >= 0) {
      _inMemoryInstallments[index] = item;
    } else {
      _inMemoryInstallments.add(item);
    }
    _controller.add(List.unmodifiable(_inMemoryInstallments));
  }

  Future<void> cancelInstallment(String householdId, String id) async {
    if (_useFirebase) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuotas')
          .doc(id)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryInstallments.indexWhere((c) => c.id == id);
    if (index >= 0) {
      _inMemoryInstallments[index] = _inMemoryInstallments[index].copyWith(isCanceled: true);
      _controller.add(List.unmodifiable(_inMemoryInstallments));
    }
  }

  void setInMemoryInstallments(List<Installment> list) {
    _inMemoryInstallments = List.from(list);
    _controller.add(List.unmodifiable(_inMemoryInstallments));
  }
}

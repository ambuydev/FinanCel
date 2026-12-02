import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/account.dart';
import '../../metas/data/goal_repository.dart';

class AccountRepository {
  final FirebaseFirestore? _firestore;
  final GoalRepository? _goalRepository;

  List<Account> _inMemoryAccounts = [];
  final StreamController<List<Account>> _controller = StreamController<List<Account>>.broadcast();

  bool _useFirebase = false;

  AccountRepository({
    FirebaseFirestore? firestore,
    GoalRepository? goalRepository,
  })  : _firestore = firestore ?? (Firebase.apps.isNotEmpty ? FirebaseFirestore.instance : null),
        _goalRepository = goalRepository {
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

  Stream<List<Account>> streamAccounts(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuentas')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Account.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _controller.add(List.unmodifiable(_inMemoryAccounts)));
    return _controller.stream;
  }

  Future<void> saveAccount(String householdId, Account item) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuentas')
          .doc(item.id.isEmpty ? null : item.id);
      final itemWithId = item.id.isEmpty ? item.copyWith(id: docRef.id) : item;
      await docRef.set(itemWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryAccounts.indexWhere((a) => a.id == item.id);
    if (index >= 0) {
      _inMemoryAccounts[index] = item;
    } else {
      _inMemoryAccounts.add(item);
    }
    _controller.add(List.unmodifiable(_inMemoryAccounts));
  }

  Future<void> transferBetweenAccounts(
    String householdId, {
    required String sourceAccountId,
    required String destinationAccountId,
    required double amountUyu,
    required double amountUsd,
  }) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final batch = _firestore!.batch();
      final sourceRef = _firestore!.collection('hogares').doc(householdId).collection('cuentas').doc(sourceAccountId);
      final destRef = _firestore!.collection('hogares').doc(householdId).collection('cuentas').doc(destinationAccountId);

      final sourceDoc = await sourceRef.get();
      final destDoc = await destRef.get();

      if (sourceDoc.exists && destDoc.exists) {
        final src = Account.fromMap(sourceDoc.data()!, sourceDoc.id);
        final dst = Account.fromMap(destDoc.data()!, destDoc.id);

        batch.update(sourceRef, {
          'montoUyu': (src.amountUyu - amountUyu).clamp(0.0, double.infinity),
          'montoUsd': (src.amountUsd - amountUsd).clamp(0.0, double.infinity),
          'actualizadoEn': Timestamp.now(),
        });

        batch.update(destRef, {
          'montoUyu': dst.amountUyu + amountUyu,
          'montoUsd': dst.amountUsd + amountUsd,
          'actualizadoEn': Timestamp.now(),
        });

        await batch.commit();
      }
      return;
    }

    final srcIdx = _inMemoryAccounts.indexWhere((a) => a.id == sourceAccountId);
    final dstIdx = _inMemoryAccounts.indexWhere((a) => a.id == destinationAccountId);

    if (srcIdx >= 0 && dstIdx >= 0) {
      final src = _inMemoryAccounts[srcIdx];
      final dst = _inMemoryAccounts[dstIdx];

      _inMemoryAccounts[srcIdx] = src.copyWith(
        amountUyu: (src.amountUyu - amountUyu).clamp(0.0, double.infinity),
        amountUsd: (src.amountUsd - amountUsd).clamp(0.0, double.infinity),
        updatedAt: DateTime.now(),
      );

      _inMemoryAccounts[dstIdx] = dst.copyWith(
        amountUyu: dst.amountUyu + amountUyu,
        amountUsd: dst.amountUsd + amountUsd,
        updatedAt: DateTime.now(),
      );

      _controller.add(List.unmodifiable(_inMemoryAccounts));
    }
  }

  Future<void> transferToGoal(
    String householdId, {
    required String sourceAccountId,
    required String goalId,
    required double amountUyu,
    required double amountUsd,
  }) async {
    // 1. Deduct from account
    if (_useFirebase && householdId.isNotEmpty) {
      final sourceRef = _firestore!.collection('hogares').doc(householdId).collection('cuentas').doc(sourceAccountId);
      final sourceDoc = await sourceRef.get();
      if (sourceDoc.exists) {
        final src = Account.fromMap(sourceDoc.data()!, sourceDoc.id);
        await sourceRef.update({
          'montoUyu': (src.amountUyu - amountUyu).clamp(0.0, double.infinity),
          'montoUsd': (src.amountUsd - amountUsd).clamp(0.0, double.infinity),
          'actualizadoEn': Timestamp.now(),
        });
      }
    } else {
      final srcIdx = _inMemoryAccounts.indexWhere((a) => a.id == sourceAccountId);
      if (srcIdx >= 0) {
        final src = _inMemoryAccounts[srcIdx];
        _inMemoryAccounts[srcIdx] = src.copyWith(
          amountUyu: (src.amountUyu - amountUyu).clamp(0.0, double.infinity),
          amountUsd: (src.amountUsd - amountUsd).clamp(0.0, double.infinity),
          updatedAt: DateTime.now(),
        );
        _controller.add(List.unmodifiable(_inMemoryAccounts));
      }
    }

    // 2. Add to goal using GoalRepository
    final goalRepo = _goalRepository ?? GoalRepository(firestore: _firestore);
    await goalRepo.contributeToGoal(
      householdId,
      goalId,
      deltaUyu: amountUyu,
      deltaUsd: amountUsd,
    );
  }

  Future<void> cancelAccount(String householdId, String id) async {
    if (_useFirebase && householdId.isNotEmpty) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('cuentas')
          .doc(id)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryAccounts.indexWhere((a) => a.id == id);
    if (index >= 0) {
      _inMemoryAccounts[index] = _inMemoryAccounts[index].copyWith(isCanceled: true);
      _controller.add(List.unmodifiable(_inMemoryAccounts));
    }
  }

  void setInMemoryAccounts(List<Account> list) {
    _inMemoryAccounts = List.from(list);
    _controller.add(List.unmodifiable(_inMemoryAccounts));
  }
}

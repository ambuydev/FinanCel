import 'dart:async';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/household.dart';
import '../domain/concept_catalog.dart';
import '../domain/household_member.dart';
import '../../auth/domain/app_user.dart';

class HouseholdRepository {
  final FirebaseFirestore? _firestore;

  final List<Household> _inMemoryHouseholds = [];

  Household _inMemoryHousehold = Household(
    id: 'hogar_principal',
    name: 'Hogar Familia',
    creatorId: '',
    inviteCode: 'FC8X2K',
    memberIds: const [],
    members: const [],
    creditCards: const [],
    createdAt: DateTime.now(),
  );

  final List<ConceptCatalog> _inMemoryConcepts = [];

  final List<HouseholdMember> _inMemoryMembers = [];

  final StreamController<Household> _householdController = StreamController<Household>.broadcast();
  final StreamController<List<Household>> _userHouseholdsController = StreamController<List<Household>>.broadcast();
  final StreamController<List<ConceptCatalog>> _conceptsController = StreamController<List<ConceptCatalog>>.broadcast();
  final StreamController<List<HouseholdMember>> _membersController = StreamController<List<HouseholdMember>>.broadcast();

  bool _useFirebase = false;

  HouseholdRepository({FirebaseFirestore? firestore})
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

  static String generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();
  }

  Stream<Household> streamHousehold(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!.collection('hogares').doc(householdId).snapshots().map((doc) {
        if (!doc.exists || doc.data() == null) return _inMemoryHousehold;
        return Household.fromMap(doc.data()!, doc.id);
      });
    }
    scheduleMicrotask(() => _householdController.add(_inMemoryHousehold));
    return _householdController.stream;
  }

  Stream<List<Household>> streamUserHouseholds(String userUid) {
    if (_useFirebase && userUid.isNotEmpty) {
      return _firestore!
          .collection('hogares')
          .where('miembrosIds', arrayContains: userUid)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Household.fromMap(doc.data(), doc.id)).toList();
      });
    }

    scheduleMicrotask(() {
      final list = _inMemoryHouseholds.isEmpty ? [_inMemoryHousehold] : _inMemoryHouseholds;
      _userHouseholdsController.add(List.unmodifiable(list));
    });
    return _userHouseholdsController.stream;
  }

  Future<Household> ensurePersonalHousehold(AppUser user) async {
    final personalName = 'Personal';

    if (_useFirebase) {
      final query = await _firestore!
          .collection('hogares')
          .where('creadorId', isEqualTo: user.uid)
          .where('nombre', isEqualTo: personalName)
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return Household.fromMap(query.docs.first.data(), query.docs.first.id);
      }
    } else {
      final existing = _inMemoryHouseholds.where((h) => h.creatorId == user.uid && (h.name == personalName || h.name.contains('Personal'))).firstOrNull;
      if (existing != null) return existing;
    }

    return await createHouseholdForUser(user, householdName: personalName);
  }

  Future<List<Household>> ensureDefaultWorkspacesForUser(AppUser user, {String defaultSharedHouseholdName = 'Mi Hogar'}) async {
    final List<Household> userWorkspaces = [];

    if (_useFirebase) {
      final sharedQuery = await _firestore!
          .collection('hogares')
          .where('miembrosIds', arrayContains: user.uid)
          .get();

      Household? sharedHogar;
      for (final doc in sharedQuery.docs) {
        final h = Household.fromMap(doc.data(), doc.id);
        if (!h.name.contains('Personal') && !h.name.contains('👤')) {
          sharedHogar = h;
          userWorkspaces.add(h);
        }
      }

      if (sharedHogar == null) {
        final newShared = await createHouseholdForUser(user, householdName: defaultSharedHouseholdName);
        userWorkspaces.add(newShared);
      }
    } else {
      final shared = _inMemoryHouseholds.where((h) => h.memberIds.contains(user.uid) && !h.name.contains('Personal')).firstOrNull;
      if (shared != null) {
        userWorkspaces.add(shared);
      } else {
        final newShared = await createHouseholdForUser(user, householdName: defaultSharedHouseholdName);
        userWorkspaces.add(newShared);
      }
    }

    final personal = await ensurePersonalHousehold(user);
    if (!userWorkspaces.any((h) => h.id == personal.id)) {
      userWorkspaces.add(personal);
    }

    return userWorkspaces;
  }

  Stream<List<ConceptCatalog>> streamConcepts(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!.collection('hogares').doc(householdId).collection('catalogos').snapshots().map((snapshot) {
        return snapshot.docs.map((doc) => ConceptCatalog.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _conceptsController.add(List.unmodifiable(_inMemoryConcepts)));
    return _conceptsController.stream;
  }

  Stream<List<HouseholdMember>> streamMembers(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!.collection('hogares').doc(householdId).collection('miembros').snapshots().map((snapshot) {
        return snapshot.docs.map((doc) => HouseholdMember.fromMap(doc.data(), doc.id)).toList();
      });
    }
    scheduleMicrotask(() => _membersController.add(List.unmodifiable(_inMemoryMembers)));
    return _membersController.stream;
  }

  Future<Household> createHouseholdForUser(AppUser user, {String householdName = 'Mi Hogar'}) async {
    final inviteCode = generateInviteCode();
    final now = DateTime.now();
    final initialMemberName = (user.displayName != null && user.displayName!.isNotEmpty) ? user.displayName! : 'Miembro 1';

    final household = Household(
      id: _useFirebase ? _firestore!.collection('hogares').doc().id : 'hogar_${now.millisecondsSinceEpoch}_${Random().nextInt(1000)}',
      name: householdName,
      creatorId: user.uid,
      inviteCode: inviteCode,
      memberIds: [user.uid],
      members: [initialMemberName],
      creditCards: const [],
      createdAt: now,
    );

    if (_useFirebase) {
      final hogRef = _firestore!.collection('hogares').doc(household.id);
      await hogRef.set(household.toMap());

      final member = HouseholdMember(
        uid: user.uid,
        name: initialMemberName,
        role: 'creador',
        addedAt: now,
      );
      await hogRef.collection('miembros').doc(user.uid).set(member.toMap());
    } else {
      _inMemoryHousehold = household;
      _inMemoryHouseholds.add(household);
      _inMemoryMembers.add(HouseholdMember(
        uid: user.uid,
        name: initialMemberName,
        role: 'creador',
        addedAt: now,
      ));
      _householdController.add(_inMemoryHousehold);
      _userHouseholdsController.add(List.unmodifiable(_inMemoryHouseholds));
      _membersController.add(List.unmodifiable(_inMemoryMembers));
    }

    return household;
  }

  Future<Household> joinHouseholdWithCode(String inviteCode, AppUser user) async {
    final cleanCode = inviteCode.trim().toUpperCase();
    final userName = (user.displayName != null && user.displayName!.isNotEmpty) ? user.displayName! : 'Miembro 2';

    if (_useFirebase) {
      final query = await _firestore!
          .collection('hogares')
          .where('codigoInvitacion', isEqualTo: cleanCode)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        throw Exception('No se encontró ningún hogar con el código $cleanCode.');
      }

      final doc = query.docs.first;
      final hogRef = doc.reference;
      final household = Household.fromMap(doc.data(), doc.id);

      await hogRef.update({
        'miembrosIds': FieldValue.arrayUnion([user.uid]),
        'miembros': FieldValue.arrayUnion([userName]),
      });

      final member = HouseholdMember(
        uid: user.uid,
        name: userName,
        role: 'miembro',
        addedAt: DateTime.now(),
      );
      await hogRef.collection('miembros').doc(user.uid).set(member.toMap());

      return household.copyWith(
        memberIds: [...household.memberIds, user.uid],
        members: [...household.members, userName],
      );
    }

    final found = _inMemoryHouseholds.where((h) => h.inviteCode.toUpperCase() == cleanCode).firstOrNull ?? _inMemoryHousehold;
    if (found.inviteCode.toUpperCase() != cleanCode) {
      throw Exception('No se encontró ningún hogar con el código $cleanCode.');
    }

    final updated = found.copyWith(
      memberIds: [...found.memberIds, user.uid],
      members: [...found.members, userName],
    );

    final idx = _inMemoryHouseholds.indexWhere((h) => h.id == updated.id);
    if (idx >= 0) {
      _inMemoryHouseholds[idx] = updated;
    } else {
      _inMemoryHouseholds.add(updated);
    }

    _inMemoryHousehold = updated;
    _inMemoryMembers.add(HouseholdMember(
      uid: user.uid,
      name: userName,
      role: 'miembro',
      addedAt: DateTime.now(),
    ));

    _householdController.add(_inMemoryHousehold);
    _userHouseholdsController.add(List.unmodifiable(_inMemoryHouseholds));
    _membersController.add(List.unmodifiable(_inMemoryMembers));

    return updated;
  }

  Future<void> saveConcept(String householdId, ConceptCatalog concept) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('catalogos')
          .doc(concept.id.isEmpty ? null : concept.id);
      final conceptWithId = concept.id.isEmpty ? ConceptCatalog(
        id: docRef.id,
        name: concept.name,
        category: concept.category,
        type: concept.type,
        defaultPerson: concept.defaultPerson,
      ) : concept;
      await docRef.set(conceptWithId.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryConcepts.indexWhere((c) => c.id == concept.id || c.name.toLowerCase() == concept.name.toLowerCase());
    if (index >= 0) {
      _inMemoryConcepts[index] = concept;
    } else {
      _inMemoryConcepts.add(concept);
    }
    _conceptsController.add(List.unmodifiable(_inMemoryConcepts));
  }

  Future<void> saveHousehold(Household household) async {
    if (_useFirebase && household.id.isNotEmpty) {
      await _firestore!.collection('hogares').doc(household.id).set(household.toMap(), SetOptions(merge: true));
      return;
    }
    _inMemoryHousehold = household;
    final idx = _inMemoryHouseholds.indexWhere((h) => h.id == household.id);
    if (idx >= 0) {
      _inMemoryHouseholds[idx] = household;
    } else {
      _inMemoryHouseholds.add(household);
    }
    _householdController.add(_inMemoryHousehold);
    _userHouseholdsController.add(List.unmodifiable(_inMemoryHouseholds));
  }
}

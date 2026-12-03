import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../domain/project.dart';

class ProjectRepository {
  final FirebaseFirestore? _firestore;

  final List<Project> _inMemoryProjects = [];
  final StreamController<List<Project>> _controller = StreamController<List<Project>>.broadcast();

  bool _useFirebase = false;

  ProjectRepository({FirebaseFirestore? firestore})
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

  Stream<List<Project>> streamProjects(String householdId) {
    if (_useFirebase && householdId.isNotEmpty) {
      return _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('proyectos')
          .snapshots()
          .map((snapshot) {
        return snapshot.docs.map((doc) => Project.fromMap(doc.data(), doc.id)).toList();
      });
    }

    scheduleMicrotask(() {
      _controller.add(List.unmodifiable(_inMemoryProjects));
    });
    return _controller.stream;
  }

  Future<void> saveProject(String householdId, Project project) async {
    if (_useFirebase && householdId.isNotEmpty) {
      final docRef = _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('proyectos')
          .doc(project.id.isEmpty ? null : project.id);

      final toSave = project.id.isEmpty ? project.copyWith(id: docRef.id) : project;
      await docRef.set(toSave.toMap(), SetOptions(merge: true));
      return;
    }

    final index = _inMemoryProjects.indexWhere((p) => p.id == project.id);
    if (index >= 0) {
      _inMemoryProjects[index] = project;
    } else {
      _inMemoryProjects.add(project);
    }
    _controller.add(List.unmodifiable(_inMemoryProjects));
  }

  Future<void> deleteProject(String householdId, String projectId) async {
    if (_useFirebase && householdId.isNotEmpty && projectId.isNotEmpty) {
      await _firestore!
          .collection('hogares')
          .doc(householdId)
          .collection('proyectos')
          .doc(projectId)
          .update({'anulado': true});
      return;
    }

    final index = _inMemoryProjects.indexWhere((p) => p.id == projectId);
    if (index >= 0) {
      _inMemoryProjects[index] = _inMemoryProjects[index].copyWith(isCanceled: true);
    }
    _controller.add(List.unmodifiable(_inMemoryProjects));
  }
}

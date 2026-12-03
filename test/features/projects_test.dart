import 'package:flutter_test/flutter_test.dart';
import 'package:financel/features/proyectos/data/project_repository.dart';
import 'package:financel/features/proyectos/domain/project.dart';

void main() {
  group('ProjectRepository and Domain Tests', () {
    late ProjectRepository repository;
    const householdId = 'hogar_123';

    setUp(() {
      repository = ProjectRepository();
    });

    test('creates and retrieves project from repository', () async {
      final now = DateTime.now();
      final project = Project(
        id: 'proj_1',
        name: 'Invernadero Hidropónico A',
        clientName: 'Juan Pérez',
        estimatedBudgetUyu: 50000.0,
        status: ProjectStatus.inProgress,
        createdAt: now,
        updatedAt: now,
      );

      await repository.saveProject(householdId, project);

      final projects = await repository.streamProjects(householdId).first;
      expect(projects.length, equals(1));
      expect(projects.first.name, equals('Invernadero Hidropónico A'));
      expect(projects.first.clientName, equals('Juan Pérez'));
      expect(projects.first.estimatedBudgetUyuCentavos, equals(5000000));
    });

    test('cancels project soft delete', () async {
      final now = DateTime.now();
      final project = Project(
        id: 'proj_2',
        name: 'Jardín Casa Verano',
        createdAt: now,
        updatedAt: now,
      );

      await repository.saveProject(householdId, project);
      await repository.deleteProject(householdId, 'proj_2');

      final projects = await repository.streamProjects(householdId).first;
      expect(projects.first.isCanceled, isTrue);
    });

    test('ProjectStatus parses and formats display names correctly', () {
      expect(ProjectStatus.quote.displayName, equals('En Cotización'));
      expect(ProjectStatus.inProgress.displayName, equals('En Ejecución'));
      expect(ProjectStatus.completed.displayName, equals('Finalizado'));

      expect(ProjectStatus.fromString('en_cotizacion'), equals(ProjectStatus.quote));
      expect(ProjectStatus.fromString('finalizado'), equals(ProjectStatus.completed));
    });
  });
}

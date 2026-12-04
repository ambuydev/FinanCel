import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/localization/localization_service.dart';
import '../domain/project.dart';
import 'projects_controller.dart';
import '../../hogar/presentation/household_controller.dart';

class ProjectFormDialog extends ConsumerStatefulWidget {
  final Project? project;

  const ProjectFormDialog({super.key, this.project});

  static Future<void> show(BuildContext context, {Project? project}) async {
    await showDialog(
      context: context,
      builder: (context) => ProjectFormDialog(project: project),
    );
  }

  @override
  ConsumerState<ProjectFormDialog> createState() => _ProjectFormDialogState();
}

class _ProjectFormDialogState extends ConsumerState<ProjectFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _clientController = TextEditingController();
  final _budgetUyuController = TextEditingController();
  final _budgetUsdController = TextEditingController();
  final _notesController = TextEditingController();

  ProjectStatus _status = ProjectStatus.inProgress;

  @override
  void initState() {
    super.initState();
    if (widget.project != null) {
      final p = widget.project!;
      _nameController.text = p.name;
      _clientController.text = p.clientName;
      _budgetUyuController.text = p.estimatedBudgetUyu > 0 ? p.estimatedBudgetUyu.toStringAsFixed(2) : '';
      _budgetUsdController.text = p.estimatedBudgetUsd > 0 ? p.estimatedBudgetUsd.toStringAsFixed(2) : '';
      _notesController.text = p.notes ?? '';
      _status = p.status;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _clientController.dispose();
    _budgetUyuController.dispose();
    _budgetUsdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final client = _clientController.text.trim();
    final budgetUyu = double.tryParse(_budgetUyuController.text.replaceAll(',', '.')) ?? 0.0;
    final budgetUsd = double.tryParse(_budgetUsdController.text.replaceAll(',', '.')) ?? 0.0;
    final notes = _notesController.text.trim();

    final isEdit = widget.project != null;
    final projectId = isEdit ? widget.project!.id : const Uuid().v4();
    final now = DateTime.now();

    final newProject = Project(
      id: projectId,
      name: name,
      clientName: client,
      estimatedBudgetUyu: budgetUyu,
      estimatedBudgetUsd: budgetUsd,
      status: _status,
      notes: notes.isEmpty ? null : notes,
      createdAt: isEdit ? widget.project!.createdAt : now,
      updatedAt: now,
      createdBy: isEdit ? widget.project!.createdBy : 'miembro',
    );

    final householdId = ref.read(currentHouseholdIdProvider);
    final repo = ref.read(projectRepositoryProvider);

    await repo.saveProject(householdId, newProject);

    if (mounted) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEdit ? 'Proyecto actualizado con éxito' : '¡Proyecto creado con éxito!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(languageProvider);
    final loc = LocalizationService();

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.work, color: Colors.indigo),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.project != null ? loc.text('editar_proyecto') : loc.text('nuevo_proyecto'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: loc.text('nombre_proyecto'),
                  hintText: 'Ej: Instalación Invernadero A',
                  border: const OutlineInputBorder(),
                ),
                validator: (val) => val == null || val.trim().isEmpty ? 'Ingrese un nombre de proyecto' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _clientController,
                decoration: InputDecoration(
                  labelText: loc.text('cliente_propietario'),
                  hintText: 'Ej: Juan Pérez',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ProjectStatus>(
                initialValue: _status,
                decoration: InputDecoration(
                  labelText: loc.text('estado_proyecto'),
                  border: const OutlineInputBorder(),
                ),
                items: ProjectStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.displayName))).toList(),
                onChanged: (val) => setState(() => _status = val!),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _budgetUyuController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Presupuesto \$ (UYU)',
                        border: OutlineInputBorder(),
                        prefixText: r'$ ',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _budgetUsdController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Presupuesto U\$S (USD)',
                        border: OutlineInputBorder(),
                        prefixText: r'U$S ',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: loc.text('notas_cotizacion'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(loc.text('cancelar')),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(loc.text('guardar')),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/async_view.dart';
import '../../../models/cafeteria.dart';
import '../../../providers/catalog_provider.dart';

class CafeteriasAdminScreen extends ConsumerWidget {
  const CafeteriasAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cafeterias = ref.watch(cafeteriasProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('Add cafeteria'),
      ),
      body: AsyncView(
        value: cafeterias,
        onRetry: () => ref.invalidate(cafeteriasProvider),
        isEmpty: (list) => list.isEmpty,
        emptyIcon: Icons.storefront_outlined,
        emptyTitle: 'No cafeterias',
        emptyMessage: 'Add the first dining hall.',
        data: (list) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final cafeteria = list[index];
              return ListTile(
                title: Text(cafeteria.name),
                subtitle: Text(
                  '${cafeteria.location} · ${formatClockMinutes(cafeteria.openMinutes)} – ${formatClockMinutes(cafeteria.closeMinutes)} · ${cafeteria.avgPrepMinutes} min',
                ),
                trailing: IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _edit(context, ref, cafeteria),
                  icon: const Icon(Icons.edit_outlined),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Cafeteria? cafeteria) async {
    final saved = await showModalBottomSheet<Cafeteria>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _CafeteriaEditor(initial: cafeteria),
    );
    if (saved == null) return;
    try {
      if (cafeteria == null) {
        await ref.read(cafeteriaServiceProvider).create(saved);
      } else {
        await ref.read(cafeteriaServiceProvider).save(saved);
      }
      if (context.mounted) AppSnack.show(context, 'Cafeteria saved.');
    } catch (_) {
      if (context.mounted) AppSnack.show(context, 'Could not save that cafeteria.');
    }
  }
}

class _CafeteriaEditor extends StatefulWidget {
  const _CafeteriaEditor({this.initial});

  final Cafeteria? initial;

  @override
  State<_CafeteriaEditor> createState() => _CafeteriaEditorState();
}

class _CafeteriaEditorState extends State<_CafeteriaEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _location;
  late final TextEditingController _description;
  late final TextEditingController _image;
  late final TextEditingController _prep;
  late TimeOfDay _open;
  late TimeOfDay _close;
  late bool _isOpen;

  @override
  void initState() {
    super.initState();
    final item = widget.initial;
    _name = TextEditingController(text: item?.name ?? '');
    _location = TextEditingController(text: item?.location ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _image = TextEditingController(text: item?.imageUrl ?? '');
    _prep = TextEditingController(text: '${item?.avgPrepMinutes ?? 3}');
    _open = _fromMinutes(item?.openMinutes ?? 8 * 60);
    _close = _fromMinutes(item?.closeMinutes ?? 21 * 60);
    _isOpen = item?.isOpen ?? true;
  }

  TimeOfDay _fromMinutes(int minutes) {
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  int _toMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _description.dispose();
    _image.dispose();
    _prep.dispose();
    super.dispose();
  }

  Future<void> _pick(bool open) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: open ? _open : _close,
    );
    if (picked == null) return;
    setState(() {
      if (open) {
        _open = picked;
      } else {
        _close = picked;
      }
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final open = _toMinutes(_open);
    final close = _toMinutes(_close);
    if (close <= open) {
      AppSnack.show(context, 'Closing time has to be after opening time.');
      return;
    }
    final prep = int.tryParse(_prep.text.trim()) ?? 3;
    final current = widget.initial;
    Navigator.pop(
      context,
      Cafeteria(
        id: current?.id ?? '',
        name: _name.text.trim(),
        location: _location.text.trim(),
        description: _description.text.trim(),
        imageUrl: _image.text.trim(),
        openMinutes: open,
        closeMinutes: close,
        avgPrepMinutes: prep <= 0 ? 3 : prep,
        activeOrderCount: current?.activeOrderCount ?? 0,
        isOpen: _isOpen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.lg + bottom),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(widget.initial == null ? 'New cafeteria' : 'Edit cafeteria', style: text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _name,
              label: 'Name',
              validator: (value) => (value ?? '').trim().length < 2 ? 'Enter a name.' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _location, label: 'Location'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _description, label: 'Description', maxLines: 2),
            const SizedBox(height: AppSpacing.md),
            AppTextField(controller: _image, label: 'Image URL'),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _prep,
              label: 'Average prep minutes',
              keyboardType: TextInputType.number,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Opens'),
              trailing: Text(_open.format(context)),
              onTap: () => _pick(true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Closes'),
              trailing: Text(_close.format(context)),
              onTap: () => _pick(false),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open for orders'),
              value: _isOpen,
              onChanged: (value) => setState(() => _isOpen = value),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(label: 'Save', onPressed: _save),
          ],
        ),
      ),
    );
  }
}

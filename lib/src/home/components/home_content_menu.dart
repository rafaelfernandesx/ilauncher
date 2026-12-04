import 'package:flutter/cupertino.dart';

Future<T?> showHomeChoices<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> choices,
}) =>
    showCupertinoModalPopup<T>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(title),
        actions: [
          for (final entry in choices.entries)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
      ),
    );

Future<String?> askFolderName(BuildContext context, {String? current}) =>
    showCupertinoDialog<String>(
      context: context,
      builder: (context) => _FolderNameDialog(current: current),
    );

class _FolderNameDialog extends StatefulWidget {
  const _FolderNameDialog({this.current});

  final String? current;

  @override
  State<_FolderNameDialog> createState() => _FolderNameDialogState();
}

class _FolderNameDialogState extends State<_FolderNameDialog> {
  late final _name = TextEditingController(text: widget.current ?? '');

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    Navigator.pop(
        context, name.isEmpty ? widget.current ?? 'Nova pasta' : name);
  }

  @override
  Widget build(BuildContext context) => CupertinoAlertDialog(
        title: Text(widget.current == null ? 'Nova pasta' : 'Renomear pasta'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(
            controller: _name,
            placeholder: 'Nome da pasta',
            maxLength: 32,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          CupertinoDialogAction(
            onPressed: _submit,
            child: const Text('Salvar'),
          ),
        ],
      );
}

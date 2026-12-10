import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill.dart';
import '../../history/history_section.dart';
import '../tashkeel/tashkeel_editor.dart';
import '../tashkeel/tashkeel_toolbar.dart';
import 'sample_verses.dart';

/// الميزان: where a verse is typed and sent to be analyzed.
class InputScreen extends ConsumerStatefulWidget {
  const InputScreen({super.key});

  static const Key sadrField = Key('sadr-field');
  static const Key ajuzField = Key('ajuz-field');
  static const Key analyzeButton = Key('analyze-button');
  static const Key sampleButton = Key('sample-button');
  static const Key settingsButton = Key('settings-button');

  @override
  ConsumerState<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends ConsumerState<InputScreen> {
  final _sadr = TextEditingController();
  final _ajuz = TextEditingController();
  final _sadrFocus = FocusNode();
  final _ajuzFocus = FocusNode();
  String? _sadrError;
  String? _ajuzError;

  @override
  void initState() {
    super.initState();
    _sadrFocus.addListener(_onFocusChanged);
    _ajuzFocus.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _sadr.dispose();
    _ajuz.dispose();
    _sadrFocus.dispose();
    _ajuzFocus.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  /// The verse field being typed in, if any.
  TextEditingController? get _active {
    if (_sadrFocus.hasFocus) return _sadr;
    if (_ajuzFocus.hasFocus) return _ajuz;
    return null;
  }

  void _applyMark(TashkeelMark mark) {
    final field = _active;
    if (field == null || !field.selection.isValid) return;
    final edit = TashkeelEditor.apply(field.text, field.selection.end, mark);
    field.value = TextEditingValue(
      text: edit.text,
      selection: TextSelection.collapsed(offset: edit.cursor),
    );
  }

  void _fillWithSample() {
    final samples = ref.read(sampleVersesProvider);
    final verse = samples[ref.read(randomProvider).nextInt(samples.length)];
    setState(() {
      _sadr.text = verse.sadr;
      _ajuz.text = verse.ajuz;
      _sadrError = null;
      _ajuzError = null;
    });
  }

  void _submit() {
    final sadr = _sadr.text.trim();
    final ajuz = _ajuz.text.trim();
    setState(() {
      _sadrError = sadr.isEmpty ? Strings.sadrMissing : null;
      _ajuzError = ajuz.isEmpty ? Strings.ajuzMissing : null;
    });
    if (sadr.isEmpty || ajuz.isEmpty) return;
    FocusScope.of(context).unfocus();
    context.push(AppRoutes.result(sadr, ajuz));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(Strings.analyzerTab),
        actions: [
          IconButton(
            key: InputScreen.settingsButton,
            tooltip: Strings.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ContentList(
              children: [
                _VerseCard(
                  sadr: _sadr,
                  ajuz: _ajuz,
                  sadrFocus: _sadrFocus,
                  ajuzFocus: _ajuzFocus,
                  sadrError: _sadrError,
                  ajuzError: _ajuzError,
                  onSubmit: _submit,
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    key: InputScreen.sampleButton,
                    onPressed: _fillWithSample,
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: const Text(Strings.trySample),
                  ),
                ),
                const HistorySection(),
              ],
            ),
          ),
          if (_active != null) TashkeelToolbar(onMark: _applyMark),
        ],
      ),
    );
  }
}

/// The card with the two halves and the button.
class _VerseCard extends StatelessWidget {
  const _VerseCard({
    required this.sadr,
    required this.ajuz,
    required this.sadrFocus,
    required this.ajuzFocus,
    required this.sadrError,
    required this.ajuzError,
    required this.onSubmit,
  });

  final TextEditingController sadr;
  final TextEditingController ajuz;
  final FocusNode sadrFocus;
  final FocusNode ajuzFocus;
  final String? sadrError;
  final String? ajuzError;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.x16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HalfField(
              fieldKey: InputScreen.sadrField,
              label: Strings.sadr,
              controller: sadr,
              focusNode: sadrFocus,
              error: sadrError,
              action: TextInputAction.next,
              onSubmitted: (_) => ajuzFocus.requestFocus(),
            ),
            const SizedBox(height: AppSpacing.x16),
            _HalfField(
              fieldKey: InputScreen.ajuzField,
              label: Strings.ajuz,
              controller: ajuz,
              focusNode: ajuzFocus,
              error: ajuzError,
              action: TextInputAction.done,
              onSubmitted: (_) => onSubmit(),
            ),
            const SizedBox(height: AppSpacing.x16),
            FilledButton(
              key: InputScreen.analyzeButton,
              onPressed: onSubmit,
              child: const Text(Strings.analyze),
            ),
          ],
        ),
      ),
    );
  }
}

/// One half of the verse: a labeled field that grows with its text.
class _HalfField extends StatelessWidget {
  const _HalfField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.focusNode,
    required this.error,
    required this.action,
    required this.onSubmitted,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? error;
  final TextInputAction action;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      style: context.typography.verseInput,
      textDirection: TextDirection.rtl,
      minLines: 1,
      maxLines: 3,
      keyboardType: TextInputType.text,
      textInputAction: action,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        errorText: error,
      ),
    );
  }
}

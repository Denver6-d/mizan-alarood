import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/page_scroll.dart';
import '../../../core/widgets/segmented_control.dart';
import '../../history/history_section.dart';
import '../tashkeel/tashkeel_editor.dart';
import '../tashkeel/tashkeel_toolbar.dart';
import 'sample_verses.dart';
import 'verse_draft.dart';

/// What is weighed: a whole verse, or one half on its own.
enum InputMode { verse, half }

/// الميزان: where a verse, or one half, is typed and sent to be analyzed.
class InputScreen extends ConsumerStatefulWidget {
  const InputScreen({super.key});

  static const Key modeControl = Key('input-mode');
  static const Key sadrField = Key('sadr-field');
  static const Key ajuzField = Key('ajuz-field');
  static const Key halfField = Key('half-field');
  static const Key sadrLabel = Key('sadr-label');
  static const Key ajuzLabel = Key('ajuz-label');
  static const Key halfLabel = Key('half-label');

  /// The segment of [mode] in the control.
  static Key modeSegment(InputMode mode) => ValueKey(mode);
  static const Key verseCard = Key('verse-fields');
  static const Key missingHalfCaption = Key('missing-half');
  static const Key analyzeButton = Key('analyze-button');
  static const Key sampleButton = Key('sample-button');
  static const Key settingsButton = Key('settings-button');

  @override
  ConsumerState<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends ConsumerState<InputScreen>
    with WidgetsBindingObserver {
  final _sadr = TextEditingController();
  final _ajuz = TextEditingController();
  final _line = TextEditingController();
  final _sadrFocus = FocusNode();
  final _ajuzFocus = FocusNode();
  final _lineFocus = FocusNode();

  /// A whole verse, or one half on its own. Each keeps its own text.
  InputMode _mode = InputMode.verse;

  bool get _isHalf => _mode == InputMode.half;

  /// The half «زِنِ البيت» found empty (2 for the one half of «شطر واحد»),
  /// and the text of the fields then. The caption that names it stays
  /// until something is typed in.
  ({int half, String sadr, String ajuz})? _missing;

  /// Whether the keyboard is up. A field keeps the focus when Android's back
  /// button closes the keyboard; the toolbar goes with the keyboard all the
  /// same, and comes back with it.
  bool _keyboardOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final Listenable source in [
      _sadrFocus,
      _ajuzFocus,
      _lineFocus,
      _sadr,
      _ajuz,
      _line,
    ]) {
      source.addListener(_refresh);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _keyboardOpen = _keyboardIsOpen();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final open = _keyboardIsOpen();
    if (open != _keyboardOpen) setState(() => _keyboardOpen = open);
  }

  /// The keyboard's inset, read from the window: the scaffold of the shell
  /// takes it away from the MediaQuery this screen sees.
  bool _keyboardIsOpen() => View.of(context).viewInsets.bottom > 0;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sadr.dispose();
    _ajuz.dispose();
    _line.dispose();
    _sadrFocus.dispose();
    _ajuzFocus.dispose();
    _lineFocus.dispose();
    super.dispose();
  }

  /// The focus, the text or the cursor moved: the toolbar follows, and the
  /// caption on an empty half goes once something is typed.
  void _refresh() => setState(() {
    final missing = _missing;
    if (missing != null &&
        (missing.half == 2
            ? missing.sadr != _line.text
            : (missing.sadr != _sadr.text || missing.ajuz != _ajuz.text))) {
      _missing = null;
    }
  });

  void _setMode(InputMode mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      _missing = null;
    });
  }

  /// The verse field being typed in, if any.
  TextEditingController? get _active {
    if (_sadrFocus.hasFocus) return _sadr;
    if (_ajuzFocus.hasFocus) return _ajuz;
    if (_lineFocus.hasFocus) return _line;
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
    if (_isHalf) {
      // One half to weigh: the first of a famous verse.
      _line.text = verse.sadr;
      return;
    }
    _sadr.text = verse.sadr;
    _ajuz.text = verse.ajuz;
  }

  /// Puts [draft] in the fields of its mode, with the cursor where it
  /// asks: a verse in the two halves, a half on its own in its one field.
  void _showDraft(VerseDraft draft) {
    final half = draft.verse.isHalf;
    setState(() {
      _mode = half ? InputMode.half : InputMode.verse;
      _missing = null;
    });
    final TextEditingController field;
    final FocusNode focus;
    if (half) {
      _line.text = draft.verse.sadr;
      field = _line;
      focus = _lineFocus;
    } else {
      _sadr.text = draft.verse.sadr;
      _ajuz.text = draft.verse.ajuz;
      field = draft.half == 0 ? _sadr : _ajuz;
      focus = draft.half == 0 ? _sadrFocus : _ajuzFocus;
    }
    field.selection = TextSelection.collapsed(
      offset: draft.cursor.clamp(0, field.text.length),
    );
    if (!draft.focus) return;
    // The screen that asked may still be on top: the focus is taken once it
    // has left.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  void _submit() {
    if (_isHalf) {
      final text = _line.text.trim();
      if (text.isEmpty) {
        setState(() => _missing = (half: 2, sadr: _line.text, ajuz: ''));
        _lineFocus.requestFocus();
        return;
      }
      FocusScope.of(context).unfocus();
      context.push(AppRoutes.result(text, '', half: true));
      return;
    }
    final sadr = _sadr.text.trim();
    final ajuz = _ajuz.text.trim();
    // A half that is still to be written takes the focus, and is named
    // under the card.
    if (sadr.isEmpty || ajuz.isEmpty) {
      final half = sadr.isEmpty ? 0 : 1;
      setState(
        () => _missing = (half: half, sadr: _sadr.text, ajuz: _ajuz.text),
      );
      (half == 0 ? _sadrFocus : _ajuzFocus).requestFocus();
      return;
    }
    FocusScope.of(context).unfocus();
    context.push(AppRoutes.result(sadr, ajuz));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(verseDraftProvider, (_, draft) {
      if (draft == null) return;
      _showDraft(draft);
      ref.read(verseDraftProvider.notifier).clear();
    });

    final active = _active;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: PageScroll(
                top: 0,
                children: [
                  PageHeader(
                    title: Strings.analyzerTab,
                    action: AppIconButton(
                      key: InputScreen.settingsButton,
                      icon: Icons.tune_outlined,
                      label: Strings.settings,
                      onPressed: () => context.push(AppRoutes.settings),
                    ),
                  ),
                  Text(
                    Strings.analyzerIntro,
                    style: context.typography.bodySmall.colored(
                      context.palette.text2,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.x20),
                  SegmentedControl<InputMode>(
                    key: InputScreen.modeControl,
                    segments: const [
                      (InputMode.verse, Strings.verseMode),
                      (InputMode.half, Strings.halfMode),
                    ],
                    selected: _mode,
                    onChanged: _setMode,
                  ),
                  const SizedBox(height: AppSpacing.x12),
                  AppCard(
                    key: InputScreen.verseCard,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_isHalf)
                          _HalfField(
                            fieldKey: InputScreen.halfField,
                            labelKey: InputScreen.halfLabel,
                            label: Strings.half,
                            hint: Strings.halfHint,
                            hintLines: 3,
                            controller: _line,
                            focusNode: _lineFocus,
                            action: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                          )
                        else ...[
                          _HalfField(
                            fieldKey: InputScreen.sadrField,
                            labelKey: InputScreen.sadrLabel,
                            label: Strings.sadr,
                            hint: Strings.sadrHint,
                            controller: _sadr,
                            focusNode: _sadrFocus,
                            action: TextInputAction.next,
                            onSubmitted: (_) => _ajuzFocus.requestFocus(),
                          ),
                          const CardDivider(),
                          _HalfField(
                            fieldKey: InputScreen.ajuzField,
                            labelKey: InputScreen.ajuzLabel,
                            label: Strings.ajuz,
                            hint: Strings.ajuzHint,
                            controller: _ajuz,
                            focusNode: _ajuzFocus,
                            action: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (_missing case final missing?) ...[
                    const SizedBox(height: AppSpacing.x8),
                    Padding(
                      // In line with the labels of the halves.
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.card,
                      ),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          switch (missing.half) {
                            0 => Strings.sadrMissing,
                            1 => Strings.ajuzMissing,
                            _ => Strings.halfMissing,
                          },
                          key: InputScreen.missingHalfCaption,
                          style: context.typography.caption.colored(
                            context.palette.text2,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.stack),
                  PrimaryButton(
                    key: InputScreen.analyzeButton,
                    label: _isHalf ? Strings.analyzeHalf : Strings.analyze,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.stack),
                  Center(
                    child: AppTextButton(
                      key: InputScreen.sampleButton,
                      icon: Icons.casino_outlined,
                      label: Strings.trySample,
                      onPressed: _fillWithSample,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  const HistorySection(),
                ],
              ),
            ),
            if (active != null && _keyboardOpen)
              TashkeelToolbar(
                onMark: _applyMark,
                active: active.selection.isValid
                    ? TashkeelEditor.marksAt(active.text, active.selection.end)
                    : const {},
              ),
          ],
        ),
      ),
    );
  }
}

/// One half of the verse: its name above a field with no border.
class _HalfField extends StatelessWidget {
  const _HalfField({
    required this.fieldKey,
    required this.labelKey,
    required this.label,
    required this.hint,
    required this.controller,
    required this.focusNode,
    required this.action,
    required this.onSubmitted,
    this.hintLines = 1,
  });

  final Key fieldKey;
  final Key labelKey;
  final String label;
  final String hint;
  final TextEditingController controller;
  final FocusNode focusNode;
  final TextInputAction action;
  final ValueChanged<String> onSubmitted;

  /// The most lines the hint may take: a half's hint says what the field
  /// is for.
  final int hintLines;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final typography = context.typography;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: focusNode.requestFocus,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.card),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label,
              key: labelKey,
              style: typography.label.colored(
                focusNode.hasFocus ? palette.primary : palette.text2,
              ),
            ),
            const SizedBox(height: AppSpacing.x4),
            TextField(
              key: fieldKey,
              controller: controller,
              focusNode: focusNode,
              style: typography.verseInput,
              cursorColor: palette.primary,
              // Two lines at rest; a long half may take more.
              minLines: 2,
              maxLines: 4,
              keyboardType: TextInputType.text,
              textInputAction: action,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: typography.verseInput.colored(palette.text3),
                hintMaxLines: hintLines,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

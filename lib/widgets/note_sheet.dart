import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../navigation/app_nav.dart';
import 'app_theme.dart';
import 'buttons.dart';
import 'input_box.dart';
import 'input_text.dart';
import 'keep_words.dart';
import 'layer_sheet.dart';
import 'motion.dart';
import 'small_button.dart';
import 'store_list.dart' show itemTrim;

/// 요청사항이 없음을 뜻하는 칸 이름. 장바구니는 처음에 이것이 선택돼 있다(2026-12-30 결정).
const noNote = '요청사항 없음';

/// 요청사항 시트를 띄운다(S-PRNOTE). 선택하거나 입력한 글을 주고, 그냥 닫으면 null 이다.
/// 맨 위 「요청사항 없음」을 누르면 빈 글('')을 준다 — 고른 요청사항을 비운다. [selected] 가 null 이면 그 줄이 선택돼 있다.
/// [삭제]하면 [onDelete] 가 true 를 줄 때만 [notes] 에서 없앤다([onDelete] 가 없으면 바로 없앤다). [write] 면 직접 입력 시트까지 연다.
Future<String?> chooseNote(
  List<String> notes, {
  String? selected,
  bool write = false,
  Future<bool> Function(String note)? onDelete,
}) => appNav.layerSheet<String>(
  _NoteSheet(
    notes: notes,
    selected: selected,
    write: write,
    onDelete: onDelete,
  ),
);

/// 닫히는 동안 다시 눌러도 아래 화면이 닫히지 않게 한다.
void _close(BuildContext context, [String? note]) {
  if (ModalRoute.isCurrentOf(context) ?? true) appNav.close(note);
}

/// 최근 쓴 요청사항. 구성은 옛 시안(594:24568), 모양은 지금 시안의 시트를 따른다.
class _NoteSheet extends StatefulWidget {
  const _NoteSheet({
    required this.notes,
    required this.selected,
    required this.write,
    required this.onDelete,
  });

  final List<String> notes;
  final String? selected;
  final bool write;
  final Future<bool> Function(String note)? onDelete;

  @override
  State<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<_NoteSheet> {
  /// 화면에 있는 줄. 삭제한 글은 접힐 때까지 있다.
  late final _shown = [...widget.notes];

  @override
  void initState() {
    super.initState();
    if (!widget.write) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _write();
    });
  }

  Future<void> _write() async {
    final note = await appNav.layerSheet<String>(
      const _WriteSheet(),
      drag: false,
    );
    if (note != null && mounted) _close(context, note);
  }

  @override
  Widget build(BuildContext context) => LayerSheet(
    title: '요청사항',
    bottom: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton.look('+ 직접입력', ButtonLook.line, onTap: _write),
        const SizedBox(height: 18 - itemTrim),
        const KeepWordsText(
          '※최근 사용한 요청사항이 5개까지 표시됩니다.',
          style: AppText.itemSub,
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_none(), _list()],
      ),
    ),
  );

  /// 맨 위 「요청사항 없음」. 삭제할 수 없다.
  Widget _none() {
    final selected = widget.selected == null;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.sheetLine)),
      ),
      child: Tappable(
        onTap: () => _close(context, ''),
        selected: selected,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.centerLeft,
          child: KeepWordsText(
            noNote,
            style: AppText.item.copyWith(
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.primary : AppColors.sub,
            ),
          ),
        ),
      ),
    );
  }

  Widget _list() => _shown.isEmpty
      ? Padding(
          padding: const EdgeInsets.symmetric(vertical: 32 - itemTrim),
          child: KeepWordsText(
            '저장된 요청사항이 없습니다.',
            textAlign: TextAlign.center,
            style: AppText.item.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.sub,
            ),
          ),
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final note in _shown)
              Reveal(
                key: ValueKey(note),
                visible: widget.notes.contains(note),
                onHidden: () => setState(() => _shown.remove(note)),
                child: _row(note),
              ),
          ],
        );

  Widget _row(String note) {
    final selected = note == widget.selected;
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: note == widget.notes.lastOrNull
              ? BorderSide.none
              : const BorderSide(color: AppColors.sheetLine),
        ),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Tappable(
              onTap: () => _close(context, note),
              selected: selected,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(vertical: 8),
                alignment: Alignment.centerLeft,
                child: KeepWordsText(
                  note,
                  style: AppText.item.copyWith(
                    fontWeight: FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.sub,
                  ),
                ),
              ),
            ),
          ),
          SmallButton(
            '삭제',
            onTap: () async {
              final ok =
                  await (widget.onDelete?.call(note) ?? Future.value(true));
              if (ok && mounted) setState(() => widget.notes.remove(note));
            },
            color: AppColors.hint,
            border: AppColors.soft,
          ),
        ],
      ),
    );
  }
}

/// 요청사항 직접 입력. 구성은 옛 시안(594:24650)을 따른다.
class _WriteSheet extends StatefulWidget {
  const _WriteSheet();

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  static const _max = 80;
  static const _none = '입력된 요청사항이 없습니다.';

  final _text = TextEditingController();
  bool _missing = false;

  String get _note => _text.text.trim();

  /// 넘치면 앞 80 코드 포인트까지만 남긴다(한 번에 붙여 넣어도 자른다).
  static TextEditingValue _limitRunes(
    TextEditingValue old,
    TextEditingValue next,
  ) {
    final runes = next.text.runes;
    if (runes.length <= _max) return next;
    // 이미 80자면 더 넣지 않는다 — 가운데에 넣어도 맨 끝 글자가 지워지지 않게.
    if (old.text.runes.length >= _max) return old;
    final text = String.fromCharCodes(runes.take(_max));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _enter() {
    if (_note.isEmpty) return setState(() => _missing = true);
    _close(context, _note);
  }

  @override
  Widget build(BuildContext context) {
    final length = _text.text.runes.length;
    return BackScope(
      dirty: _note.isNotEmpty,
      child: LayerSheet(
        title: '요청사항 직접 입력',
        bottom: Row(
          spacing: AppSpace.buttons,
          children: [
            Expanded(
              child: AppButton.look(
                '취소',
                ButtonLook.line,
                onTap: () => _close(context),
              ),
            ),
            Expanded(
              child: AppButton.look('입력', ButtonLook.active, onTap: _enter),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 34 - itemTrim),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16 - itemTrim,
            children: [
              InputBox(
                label: '요청사항',
                hint: '요청사항 ($_max자까지)',
                controller: _text,
                lines: 5,
                error: _missing ? _none : null,
                // 주문서에 한 줄로 보이므로 줄을 바꾸지 않는다.
                keyboardType: TextInputType.text,
                inputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.singleLineFormatter,
                  // 서버와 같게 코드 포인트로 센다 — 이모지는 보이는 한 글자가 여러 코드 포인트다.
                  TextInputFormatter.withFunction(_limitRunes),
                ],
                onChanged: (_) => setState(() => _missing = false),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 18,
                children: [
                  Expanded(
                    child: ExcludeSemantics(
                      excluding: !_missing,
                      child: InputNote(_none, error: true, visible: _missing),
                    ),
                  ),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$length',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const TextSpan(text: '/$_max'),
                      ],
                    ),
                    semanticsLabel: '$_max자 중 $length자',
                    style: AppText.itemSub,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

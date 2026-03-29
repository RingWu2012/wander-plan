import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/plan_query_provider.dart';

/// 行程建议提示词（随机展示）
const _hints = [
  '五一游',
  '川西游',
  '国庆游',
  '周边游',
  '云南旅行',
  '西藏自驾',
  '海南三亚',
  '新疆环线',
];

/// 单行输入区域 + 发送按钮
class PlanInputSection extends ConsumerStatefulWidget {
  const PlanInputSection({
    super.key,
    this.onSubmit,
    this.showQuickStart = true,
    this.dense = false,
  });

  final void Function(String text)? onSubmit;
  final bool showQuickStart;
  final bool dense;

  @override
  ConsumerState<PlanInputSection> createState() => _PlanInputSectionState();
}

class _PlanInputSectionState extends ConsumerState<PlanInputSection> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    String text = _controller.text.trim();
    if (text.isEmpty) {
      final idx = DateTime.now().millisecond % _hints.length;
      text = _hints[idx];
      _controller.text = text;
      _controller.selection =
          TextSelection.fromPosition(TextPosition(offset: text.length));
    }
    _focusNode.unfocus();
    widget.onSubmit?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final phase = ref.watch(planQueryProvider).phase;
    final isLoading = phase == PlanQueryPhase.searching;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final panelColor = isDark
        ? const Color(0xFF152636).withValues(alpha: 0.92)
        : Colors.white.withValues(alpha: 0.88);
    final borderColor =
        isDark ? const Color(0xFF314B62) : const Color(0xFFD8E6F5);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.22)
        : const Color(0xFF5C7FA3).withValues(alpha: 0.08);
    final searchChipColor =
        isDark ? const Color(0xFF1F3447) : const Color(0xFFEAF3FF);
    final textColor =
        isDark ? const Color(0xFFF1F6FB) : const Color(0xFF17324D);
    final hintColor =
        isDark ? const Color(0xFF8FA5BA) : const Color(0xFF87A0B6);
    final clearColor =
        isDark ? const Color(0xFF94A9BC) : const Color(0xFF8AA0B6);
    final quickStartColor =
        isDark ? const Color(0xFF9CB0C3) : const Color(0xFF6E879E);

    return Padding(
      padding: EdgeInsets.fromLTRB(14, widget.dense ? 6 : 12, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(
              8,
              widget.dense ? 6 : 8,
              8,
              widget.dense ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: panelColor,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: widget.dense ? 36 : 40,
                  height: widget.dense ? 36 : 40,
                  decoration: BoxDecoration(
                    color: searchChipColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.search_rounded,
                    size: widget.dense ? 18 : 20,
                    color: const Color(0xFF3D7DF0),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    maxLines: 1,
                    textInputAction: TextInputAction.search,
                    stylusHandwritingEnabled: false,
                    contextMenuBuilder: (context, editableTextState) {
                      final buttonItems =
                          editableTextState.contextMenuButtonItems
                              .where(
                                (item) =>
                                    item.type !=
                                    ContextMenuButtonType.liveTextInput,
                              )
                              .toList(growable: false);
                      return AdaptiveTextSelectionToolbar.buttonItems(
                        anchors: editableTextState.contextMenuAnchors,
                        buttonItems: buttonItems,
                      );
                    },
                    onSubmitted: (_) => _submit(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: textColor,
                      fontSize: widget.dense ? 14 : null,
                    ),
                    decoration: InputDecoration(
                      hintText: '输入目的地、玩法或一句旅行想法',
                      hintStyle: TextStyle(
                        color: hintColor,
                        fontSize: widget.dense ? 14 : 15,
                        fontWeight: FontWeight.w500,
                      ),
                      border: InputBorder.none,
                      isCollapsed: true,
                      contentPadding: EdgeInsets.symmetric(
                        vertical: widget.dense ? 8 : 10,
                      ),
                      suffixIcon: _hasText
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              splashRadius: 16,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              color: clearColor,
                              onPressed: () {
                                _controller.clear();
                                _focusNode.requestFocus();
                              },
                            )
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: widget.dense ? 40 : 44,
                  height: widget.dense ? 40 : 44,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: isLoading
                          ? const LinearGradient(
                              colors: [Color(0xFF9FC3FF), Color(0xFF82AEF8)],
                            )
                          : const LinearGradient(
                              colors: [Color(0xFF55A8FF), Color(0xFF2C7AF6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF2D7CF8).withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: isLoading ? null : _submit,
                        child: Center(
                          child: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.arrow_upward_rounded,
                                  size: 19,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.showQuickStart && !_hasText) ...[
            const SizedBox(height: 10),
            Text(
              '快速开始',
              style: theme.textTheme.bodySmall?.copyWith(
                color: quickStartColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final hint in _hints.take(4))
                  _HintChip(
                    label: hint,
                    onTap: isLoading
                        ? null
                        : () {
                            _controller.text = hint;
                            _controller.selection = TextSelection.fromPosition(
                              TextPosition(offset: hint.length),
                            );
                            _submit();
                          },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HintChip extends StatelessWidget {
  const _HintChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF182A3A).withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isDark ? const Color(0xFF355067) : const Color(0xFFD7E5F4),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isDark ? const Color(0xFFC9D8E6) : const Color(0xFF35526E),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

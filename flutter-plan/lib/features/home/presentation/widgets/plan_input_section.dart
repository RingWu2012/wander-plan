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
  const PlanInputSection({super.key, this.onSubmit});

  final void Function(String text)? onSubmit;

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

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ── 输入框 ──────────────────────────────
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              decoration: BoxDecoration(
                color:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                maxLines: 1,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submit(),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: '输入目的地或描述旅行计划…',
                  hintStyle: TextStyle(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.45),
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  suffixIcon: _hasText
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          splashRadius: 16,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          color: Colors.grey,
                          onPressed: () {
                            _controller.clear();
                            _focusNode.requestFocus();
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // ── 发送按钮 ──────────────────────────────
          SizedBox(
            width: 42,
            height: 42,
            child: FilledButton(
              onPressed: isLoading ? null : _submit,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

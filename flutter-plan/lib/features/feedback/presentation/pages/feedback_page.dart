import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/pocketbase_service.dart';

/// 反馈页面
class FeedbackPage extends ConsumerStatefulWidget {
  const FeedbackPage({super.key});

  @override
  ConsumerState<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends ConsumerState<FeedbackPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _feedbackType = 'bug';
  bool _isSubmitting = false;

  static const _typeLabels = {
    'bug': '问题反馈',
    'feature': '功能建议',
    'experience': '体验改善',
    'other': '其他',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final sent = await PocketBaseService.instance.submitFeedback(
        type: _feedbackType,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
      );

      if (!mounted) return;

      if (sent) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('反馈已提交，感谢您的支持！'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      } else {
        // PocketBase 未连接时降级为本地提示
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('反馈已记录（离线模式）')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('提交失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('意见反馈'), centerTitle: true),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── 反馈类型 ────────────────────────────────────────
            Text('反馈类型', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: _typeLabels.entries.map((e) {
                final selected = _feedbackType == e.key;
                return FilterChip(
                  label: Text(e.value),
                  selected: selected,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _feedbackType = e.key),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // ── 标题 ────────────────────────────────────────────
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: '标题',
                hintText: '简要描述您的问题或建议',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.title),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '请输入标题' : null,
            ),
            const SizedBox(height: 16),

            // ── 详细描述 ────────────────────────────────────────
            TextFormField(
              controller: _contentController,
              decoration: const InputDecoration(
                labelText: '详细描述',
                hintText: '请详细描述您遇到的问题或建议（选填）',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 5,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 24),

            // ── 提交按钮 ─────────────────────────────────────────
            FilledButton.icon(
              onPressed: _isSubmitting ? null : _submitFeedback,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(_isSubmitting ? '提交中…' : '提交反馈'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
            const SizedBox(height: 16),

            // ── 提示 ────────────────────────────────────────────
            Text(
              '感谢您的反馈！我们会认真阅读每一条建议，持续改进产品体验。',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.outline,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/geo_search_service.dart';
import '../../data/repositories/plan_repository.dart';
import '../providers/plan_query_provider.dart';

/// 添加地点全屏页面
///
/// 用户在搜索框输入地名，下方展示候选列表（GeoCandidate），
/// 点击候选项后将其添加到 planQueryProvider.selectedCandidates 并弹出页面。
class AddPlacePage extends ConsumerStatefulWidget {
  const AddPlacePage({super.key});

  @override
  ConsumerState<AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends ConsumerState<AddPlacePage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _debounce;

  bool _isLoading = false;
  List<GeoCandidate> _results = [];
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    // 自动聚焦
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _focusNode.requestFocus());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _search(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) {
      setState(() {
        _results = [];
        _errorMsg = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMsg = null;
    });

    try {
      final repo = ref.read(planRepositoryProvider);
      final candidates = await repo.searchPlaces(q, limit: 12);
      if (!mounted) return;
      setState(() {
        _results = candidates;
        _errorMsg = candidates.isEmpty ? '未找到相关地点，请换个关键词' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMsg = '搜索失败：$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addCandidate(GeoCandidate candidate) {
    ref.read(planQueryProvider.notifier).addGeoCandidate(candidate);
    // 添加后不弹出，让用户继续添加更多地点
    // 给用户视觉反馈
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('已添加：${candidate.name}'),
        duration: const Duration(milliseconds: 1200),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedCandidates = ref.watch(planQueryProvider).selectedCandidates;

    return Scaffold(
      appBar: AppBar(
        title: const Text('添加地点'),
        // ── 搜索框嵌入 AppBar ──────────────────────────────
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: TextField(
              controller: _searchController,
              focusNode: _focusNode,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              onChanged: (v) {
                _debounce?.cancel();
                if (v.trim().isEmpty) {
                  setState(() {
                    _results = [];
                    _errorMsg = null;
                  });
                  return;
                }
                _debounce = Timer(const Duration(milliseconds: 300), () {
                  _search(v);
                });
              },
              decoration: InputDecoration(
                hintText: '搜索地名，如：西湖、峨眉山…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _results = [];
                                _errorMsg = null;
                              });
                            },
                          )
                        : null,
                filled: true,
                fillColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // ── 已选地点提示条 ──────────────────────────────────
          if (selectedCandidates.isNotEmpty)
            Material(
              elevation: 1,
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '已选 ${selectedCandidates.length} 个地点：'
                        '${selectedCandidates.take(3).map((c) => c.name).join("、")}'
                        '${selectedCandidates.length > 3 ? "…" : ""}',
                        style: TextStyle(
                          fontSize: 12,
                          color:
                              Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ── 搜索结果列表 ───────────────────────────────────
          Expanded(
            child: _buildResultsBody(selectedCandidates),
          ),
        ],
      ),

      // ── 完成按钮 ────────────────────────────────────────────
      floatingActionButton: selectedCandidates.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.check),
              label: Text('完成（${selectedCandidates.length}）'),
            )
          : null,
    );
  }

  Widget _buildResultsBody(List<GeoCandidate> selected) {
    if (_errorMsg != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.search_off, size: 48, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                _errorMsg!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty && _searchController.text.isEmpty) {
      // 空态提示
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.place_outlined,
                size: 56,
                color: Colors.grey.shade300,
              ),
              const SizedBox(height: 16),
              Text(
                '输入地名后按回车搜索',
                style: TextStyle(fontSize: 15, color: Colors.grey.shade500),
              ),
              const SizedBox(height: 8),
              Text(
                '支持景点、城市、地区名称',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade400),
              ),
            ],
          ),
        ),
      );
    }

    if (_results.isEmpty) return const SizedBox.shrink();

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: _results.length,
      itemBuilder: (context, i) {
        final candidate = _results[i];
        final alreadyAdded = selected.any((c) => c.name == candidate.name);
        return ListTile(
          leading: CircleAvatar(
            radius: 18,
            backgroundColor: alreadyAdded
                ? Colors.green.shade100
                : Theme.of(context).colorScheme.primaryContainer,
            child: Icon(
              alreadyAdded ? Icons.check : Icons.place,
              size: 18,
              color: alreadyAdded
                  ? Colors.green.shade700
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          title: Text(
            candidate.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: _buildCandidateSubtitle(candidate),
          trailing: alreadyAdded
              ? const Icon(Icons.check_circle, color: Colors.green, size: 20)
              : const Icon(Icons.add_circle_outline, size: 20),
          onTap: alreadyAdded ? null : () => _addCandidate(candidate),
        );
      },
    );
  }

  Widget? _levelText(GeoCandidate c) {
    final parts = [
      if (c.province != null) c.province!,
      if (c.city != null) c.city!,
    ];
    if (parts.isEmpty) return null;
    return Text(
      parts.join(' · '),
      style: const TextStyle(fontSize: 12),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget? _buildCandidateSubtitle(GeoCandidate c) {
    final level = _levelText(c);
    final address = c.address?.trim();
    if ((address == null || address.isEmpty) && level == null) return null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (address != null && address.isNotEmpty)
          Text(
            address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        if (level != null) ...[
          if (address != null && address.isNotEmpty) const SizedBox(height: 2),
          DefaultTextStyle.merge(
            style: const TextStyle(fontSize: 11),
            child: level,
          ),
        ],
      ],
    );
  }
}

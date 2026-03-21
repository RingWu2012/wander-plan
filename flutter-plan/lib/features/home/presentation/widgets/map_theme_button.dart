import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../map/presentation/providers/map_provider.dart';

/// 地图主题切换按钮
class MapThemeButton extends ConsumerWidget {
  const MapThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mapState = ref.watch(mapStateProvider);

    return FloatingActionButton(
      mini: true,
      onPressed: () {
        ref.read(mapStateProvider.notifier).toggleTheme();
      },
      child: Icon(
        mapState.isDarkTheme ? Icons.light_mode : Icons.dark_mode,
      ),
    );
  }
}

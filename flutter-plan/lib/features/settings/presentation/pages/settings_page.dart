import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../../../core/theme/theme_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/services/pmtiles_cache_service.dart';
import '../../../../core/services/pocketbase_service.dart';

// ─────────────────────────────────────────────────────────────
// Providers
// ─────────────────────────────────────────────────────────────

/// 语言 Provider
final localeProvider = StateProvider<Locale>((ref) => const Locale('zh', 'CN'));

// ─────────────────────────────────────────────────────────────
// SettingsPage
// ─────────────────────────────────────────────────────────────

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool _notifEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  bool _notifLoaded = false;
  bool _authLoaded = false;
  bool _authBusy = false;
  bool _isGuest = true;
  String? _authEmail;

  @override
  void initState() {
    super.initState();
    _loadNotifPrefs();
    _loadAuthState();
  }

  Future<void> _loadNotifPrefs() async {
    final prefs = await NotificationService.loadReminderPrefs();
    if (!mounted) return;
    setState(() {
      _notifEnabled = prefs.enabled;
      _reminderTime = TimeOfDay(hour: prefs.hour, minute: prefs.minute);
      _notifLoaded = true;
    });
  }

  Future<void> _loadAuthState() async {
    final pb = PocketBaseService.instance;
    if (!pb.isInitialized) return;
    if (!mounted) return;
    setState(() {
      _authLoaded = true;
      _isGuest = pb.isGuestUser;
      _authEmail = pb.currentUserEmail;
    });
  }

  Future<void> _toggleNotification(bool value) async {
    final svc = ref.read(notificationServiceProvider);
    if (value) {
      final granted = await svc.requestPermissions();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('未获得通知权限，请在系统设置中开启')),
        );
        return;
      }
      // Android 12+: 若精确闹钟权限未授予，跳转系统设置并提示
      final canExact = await svc.canScheduleExact();
      if (!canExact && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('请在「闹钟与提醒」设置中允许精确提醒，已为您跳转'),
            duration: Duration(seconds: 3),
          ),
        );
        await svc.requestExactAlarmPermission();
        // 跳转后仍继续，用非精确模式兜底
      }
      await svc.scheduleDailyReminder(
        hour: _reminderTime.hour,
        minute: _reminderTime.minute,
      );
    } else {
      await svc.cancelDailyReminder();
    }
    if (!mounted) return;
    setState(() => _notifEnabled = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value ? '每日提醒已开启' : '每日提醒已关闭'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickReminderTime() async {
    // 将 TimeOfDay 转成 DateTime（CupertinoDatePicker 需要）
    final now = DateTime.now();
    var picked = DateTime(
      now.year,
      now.month,
      now.day,
      _reminderTime.hour,
      _reminderTime.minute,
    );

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return SizedBox(
          height: 320,
          child: Column(
            children: [
              // 标题栏
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '选择每日提醒时间',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('确定'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              // 滚轮选择器
              Expanded(
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.time,
                  use24hFormat: true,
                  initialDateTime: picked,
                  onDateTimeChanged: (dt) => picked = dt,
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted) return;
    final newTime = TimeOfDay(hour: picked.hour, minute: picked.minute);
    setState(() => _reminderTime = newTime);
    if (_notifEnabled) {
      await ref.read(notificationServiceProvider).scheduleDailyReminder(
            hour: newTime.hour,
            minute: newTime.minute,
          );
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('reminder_hour', newTime.hour);
      await prefs.setInt('reminder_min', newTime.minute);
    }
  }

  Future<void> _showLanguageDialog() async {
    final locale = ref.read(localeProvider);
    Locale? selected = locale;
    final result = await showDialog<Locale>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('选择语言'),
          content: RadioGroup<Locale>(
            groupValue: selected,
            onChanged: (v) => setDialogState(() => selected = v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final entry in const [
                  (label: '简体中文', locale: Locale('zh', 'CN')),
                  (label: 'English', locale: Locale('en', 'US')),
                  (label: '日本語', locale: Locale('ja', 'JP')),
                ])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Radio<Locale>(value: entry.locale),
                    title: Text(entry.label),
                    onTap: () => setDialogState(() => selected = entry.locale),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selected),
              child: const Text('确认'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      ref.read(localeProvider.notifier).state = result;
    }
  }

  Future<void> _showEmailAuthDialog() async {
    final emailCtrl = TextEditingController(text: _authEmail ?? '');
    final pwdCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    var isRegister = false;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isRegister ? '邮箱注册' : '邮箱登录'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: '邮箱',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '密码',
                  border: OutlineInputBorder(),
                ),
              ),
              if (isRegister) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: '昵称（可选）',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () =>
                      setDialogState(() => isRegister = !isRegister),
                  child: Text(isRegister ? '已有账号？去登录' : '没有账号？去注册'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(
                  ctx,
                  isRegister ? 'register' : 'login',
                );
              },
              child: Text(isRegister ? '注册' : '登录'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    final email = emailCtrl.text.trim();
    final password = pwdCtrl.text;
    if (email.isEmpty || password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入正确邮箱和至少 6 位密码')),
      );
      return;
    }

    setState(() => _authBusy = true);
    final pb = PocketBaseService.instance;
    bool ok = false;
    if (action == 'register') {
      ok = await pb.registerWithEmail(
        email: email,
        password: password,
        name: nameCtrl.text.trim(),
      );
    } else {
      ok = await pb.signInWithEmail(email: email, password: password);
    }
    if (!mounted) return;
    setState(() => _authBusy = false);
    await _loadAuthState();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '登录成功' : '登录失败，请检查账号或网络')),
    );
  }

  Future<void> _signInWithApple() async {
    if (!await SignInWithApple.isAvailable()) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前设备不支持 Apple 登录')),
      );
      return;
    }
    setState(() => _authBusy = true);
    bool ok = false;
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final token = credential.identityToken;
      if (token == null || token.isEmpty) {
        ok = false;
      } else {
        ok = await PocketBaseService.instance.signInWithApple(
          identityToken: token,
          authorizationCode: credential.authorizationCode,
          givenName: credential.givenName,
          familyName: credential.familyName,
        );
      }
    } catch (e) {
      ok = false;
      debugPrint('[Settings] Apple 登录失败: $e');
    }

    if (!mounted) return;
    setState(() => _authBusy = false);
    await _loadAuthState();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? 'Apple 登录成功' : 'Apple 登录失败')),
    );
  }

  Future<void> _signOutToGuest() async {
    setState(() => _authBusy = true);
    await PocketBaseService.instance.signOut();
    if (!mounted) return;
    setState(() => _authBusy = false);
    await _loadAuthState();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已切换为游客模式')),
    );
  }

  Future<void> _clearCache() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('清除缓存'),
        content: const Text('将清除地图瓦片缓存，下次使用时需重新下载。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('清除'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await PmtilesCacheService.instance.clearCache();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('缓存已清除')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('清除失败: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(appThemeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('设置'), centerTitle: true),
      body: ListView(
        children: [
          // ── 外观 ─────────────────────────────────────────────
          _SectionHeader('外观', theme),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: SegmentedButton<AppThemeMode>(
              segments: AppThemeMode.values
                  .map(
                    (m) => ButtonSegment<AppThemeMode>(
                      value: m,
                      icon: Icon(m.icon),
                      label: Text(m.label),
                    ),
                  )
                  .toList(),
              selected: {themeMode},
              onSelectionChanged: (values) {
                if (values.isNotEmpty) {
                  ref.read(appThemeModeProvider.notifier).setMode(values.first);
                }
              },
            ),
          ),
          const Divider(),

          // ── 账号 ─────────────────────────────────────────────
          _SectionHeader('账号', theme),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(
              _authLoaded ? (_isGuest ? '游客模式' : '已登录') : '账号状态加载中',
            ),
            subtitle: Text(
              _authLoaded
                  ? (_authEmail?.isNotEmpty == true ? _authEmail! : '未绑定邮箱')
                  : '...',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _authBusy ? null : _showEmailAuthDialog,
                  icon: const Icon(Icons.email_outlined),
                  label: const Text('邮箱登录'),
                ),
                OutlinedButton.icon(
                  onPressed: _authBusy ? null : _signInWithApple,
                  icon: const Icon(Icons.apple),
                  label: const Text('Apple 登录'),
                ),
                if (!_isGuest)
                  TextButton(
                    onPressed: _authBusy ? null : _signOutToGuest,
                    child: const Text('退出到游客模式'),
                  ),
              ],
            ),
          ),
          const Divider(),

          // ── 区域 ─────────────────────────────────────────────
          _SectionHeader('区域', theme),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('语言'),
            subtitle: Text(_languageName(locale)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _showLanguageDialog,
          ),
          const Divider(),

          // ── 通知 ─────────────────────────────────────────────
          _SectionHeader('通知', theme),
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined),
            title: const Text('每日出行提醒'),
            subtitle: const Text('在指定时间提醒查看计划'),
            value: _notifLoaded ? _notifEnabled : false,
            onChanged: _notifLoaded ? _toggleNotification : null,
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _notifEnabled
                ? ListTile(
                    key: const ValueKey('time_tile'),
                    leading: const Icon(Icons.access_time_outlined),
                    title: const Text('提醒时间'),
                    subtitle: Text(_reminderTime.format(context)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _pickReminderTime,
                  )
                : const SizedBox.shrink(key: ValueKey('time_hidden')),
          ),
          const Divider(),

          // ── 存储 ─────────────────────────────────────────────
          _SectionHeader('存储', theme),
          ListTile(
            leading: const Icon(Icons.delete_sweep_outlined),
            title: const Text('清除地图缓存'),
            subtitle: const Text('释放本地瓦片缓存占用空间'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _clearCache,
          ),
          const Divider(),

          // ── 关于 ─────────────────────────────────────────────
          _SectionHeader('关于', theme),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('关于 漫游计划'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: '漫游计划',
              applicationVersion: '1.0.0',
              applicationIcon: const Icon(Icons.map, size: 48),
              children: const [
                Text('智能旅行规划助手，基于 AI + 地图引擎，帮你规划完美旅程。'),
                SizedBox(height: 8),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('隐私政策'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSimplePage(
              context,
              title: '隐私政策',
              body: '本应用仅在本地存储您的旅行计划数据。\n\n'
                  '使用地图服务时，设备 IP 会发送给地图瓦片服务器。\n\n'
                  '我们不会主动收集或分享您的个人信息。',
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '漫游计划 v1.0.0',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  static String _languageName(Locale locale) => switch (locale.languageCode) {
        'zh' => '简体中文',
        'en' => 'English',
        _ => locale.languageCode,
      };

  static void _showSimplePage(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Section Header
// ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.label, this.theme);
  final String label;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

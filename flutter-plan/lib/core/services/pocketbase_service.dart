import 'dart:convert';
import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_env.dart';

// ─────────────────────────────────────────────────────────────
// PocketBase 配置
// ─────────────────────────────────────────────────────────────
const String _pbBaseUrl = AppEnv.pocketBaseUrl;
const String _kDeviceIdKey = 'pb_device_id';
const String _kDevicePasswordKey = 'pb_device_password';
const String _kAuthTokenKey = 'pb_auth_token';

// ─────────────────────────────────────────────────────────────
// PocketBaseService
// ─────────────────────────────────────────────────────────────

/// PocketBase 客户端封装
///
/// 认证方式：
///  - 设备匿名账号（首次启动自动注册，用 device_id 作用户名）
///  - Apple Sign-In（OAuth2，PocketBase Admin 中配置 Apple provider）
///  - 微信/QQ 登录（defer）
///
/// 数据操作：
///  - user_plans：离线优先，修改后立即同步（shared/public），
///    private 计划批量懒同步
///  - 可见性管理：private / shared / public + sharedWith 列表
///  - 邀请链接 token：join 时把用户追加到 sharedWith
///  - 封面图上传（分享海报）
class PocketBaseService {
  PocketBaseService._();
  static final PocketBaseService instance = PocketBaseService._();
  static const Duration _kInitNetworkTimeout = Duration(
    milliseconds: AppEnv.pocketBaseInitTimeoutMs,
  );

  late final PocketBase _pb;
  bool _initialized = false;
  bool _isDeviceAccount = false;
  Future<void>? _initFuture;

  PocketBase get client {
    assert(_initialized, 'PocketBaseService.init() 未调用');
    return _pb;
  }

  bool get isInitialized => _initialized;
  bool get isSignedIn => _initialized && _pb.authStore.isValid;
  bool get isGuestUser => _initialized && _isDeviceAccount;
  bool get hasLoggedInUser => isSignedIn && !_isDeviceAccount;
  String? get currentUserId =>
      _initialized ? _pb.authStore.record?.id : null;
  String? get currentUserEmail =>
      _initialized ? _pb.authStore.record?.getStringValue('email') : null;

  // ── 初始化 ─────────────────────────────────────────────────

  Future<void> init() async {
    if (_initFuture != null) {
      return _initFuture!;
    }
    _initFuture = _doInit();
    return _initFuture!;
  }

  Future<void> _doInit() async {
    final prefs = await SharedPreferences.getInstance();

    // 从本地恢复 token（持久化登录状态）
    final savedToken = prefs.getString(_kAuthTokenKey) ?? '';
    final store = AsyncAuthStore(
      save: (String data) async => prefs.setString(_kAuthTokenKey, data),
      initial: savedToken,
    );

    _pb = PocketBase(_pbBaseUrl, authStore: store);
    _initialized = true;

    // 未登录时自动以设备账号登录
    if (!_pb.authStore.isValid) {
      await _signInWithDevice(prefs);
    } else {
      _refreshAccountMode();
    }

    debugPrint(
      '[PocketBaseService] 初始化完成，userId=$currentUserId, guest=$isGuestUser',
    );
  }

  // ── 设备匿名账号 ───────────────────────────────────────────

  /// 用设备唯一 ID 自动注册/登录 PocketBase
  Future<void> _signInWithDevice(SharedPreferences prefs) async {
    try {
      String deviceId = prefs.getString(_kDeviceIdKey) ?? '';
      final existingDevice = deviceId.isNotEmpty;
      if (deviceId.isEmpty) {
        deviceId = _generateDeviceId();
        await prefs.setString(_kDeviceIdKey, deviceId);
      }

      final email = 'device_$deviceId@wanderplan.local';
      const legacyPassword =
          String.fromEnvironment('POCKETBASE_DEVICE_PASSWORD');
      var password = prefs.getString(_kDevicePasswordKey);
      if (password == null || password.isEmpty) {
        password = existingDevice && legacyPassword.isNotEmpty
            ? legacyPassword
            : generateToken();
        await prefs.setString(_kDevicePasswordKey, password);
      }

      try {
        // 先尝试登录（账号已存在）
        await _pb
            .collection('users')
            .authWithPassword(email, password)
            .timeout(_kInitNetworkTimeout);
        _isDeviceAccount = true;
      } catch (_) {
        // 账号不存在 → 注册
        try {
          await _pb.collection('users').create(
            body: {
              'email': email,
              'password': password,
              'passwordConfirm': password,
              'name': '旅行者_${deviceId.substring(0, 6)}',
            },
          ).timeout(_kInitNetworkTimeout);
          await _pb
              .collection('users')
              .authWithPassword(email, password)
              .timeout(_kInitNetworkTimeout);
          _isDeviceAccount = true;
        } catch (e) {
          debugPrint('[PocketBaseService] 设备账号注册失败: $e');
        }
      }
    } catch (e) {
      debugPrint('[PocketBaseService] 设备登录失败: $e');
    }
  }

  /// Apple Sign-In（通过 PocketBase OAuth2）
  ///
  /// 调用前需在 PocketBase Admin → Settings → Auth Providers 中配置 Apple。
  /// Flutter 端使用 `sign_in_with_apple` 获取 identityToken，
  /// 然后通过 PocketBase authWithOAuth2Code 完成登录。
  Future<bool> signInWithApple({
    required String identityToken,
    required String authorizationCode,
    String? givenName,
    String? familyName,
  }) async {
    if (!_initialized) return false;
    try {
      await _pb.collection('users').authWithOAuth2Code(
        'apple',
        authorizationCode,
        '', // codeVerifier 留空（Apple 不使用 PKCE）
        '', // redirectUrl 留空（移动端）
        createData: {
          if (givenName != null || familyName != null)
            'name': '${givenName ?? ''} ${familyName ?? ''}'.trim(),
        },
      );
      _isDeviceAccount = false;
      _refreshAccountMode();
      debugPrint('[PocketBaseService] Apple 登录成功，userId=$currentUserId');
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] Apple 登录失败: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    _pb.authStore.clear();
    // 重新以设备账号登录（保持可用状态）
    final prefs = await SharedPreferences.getInstance();
    await _signInWithDevice(prefs);
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_initialized) return false;
    try {
      await _pb.collection('users').authWithPassword(email.trim(), password);
      _isDeviceAccount = false;
      _refreshAccountMode();
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] 邮箱登录失败: $e');
      return false;
    }
  }

  Future<bool> registerWithEmail({
    required String email,
    required String password,
    String? name,
  }) async {
    if (!_initialized) return false;
    final trimmed = email.trim();
    try {
      await _pb.collection('users').create(
        body: {
          'email': trimmed,
          'password': password,
          'passwordConfirm': password,
          if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        },
      );
      await _pb.collection('users').authWithPassword(trimmed, password);
      _isDeviceAccount = false;
      _refreshAccountMode();
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] 邮箱注册失败: $e');
      return false;
    }
  }

  // ── 计划同步（离线优先） ────────────────────────────────────

  /// 同步单条计划到 PocketBase
  ///
  /// 规则：
  ///  - [UserPlan.pbRecordId] 为 null → create
  ///  - 不为 null → update（覆盖写）
  ///
  /// 返回远端 record ID（失败返回 null）
  Future<String?> syncPlan(Map<String, dynamic> planData) async {
    if (!_initialized || !isSignedIn) return null;
    try {
      final recordId = planData['pb_record_id'] as String?;
      final body = {
        'owner': currentUserId,
        'title': planData['title'],
        'travel_mode': planData['travel_mode'] ?? 'relaxed',
        'locations_json': planData['locations_json'] ?? '[]',
        'routes_json': planData['routes_json'] ?? '{}',
        'daily_itineraries_json': planData['daily_itineraries_json'] ?? '[]',
        'tags': planData['tags'] ?? '',
        'visibility': planData['visibility'] ?? 'private',
        'shared_with': jsonDecode(planData['shared_with_json'] ?? '[]'),
        'share_token': planData['share_token'],
        'start_date': planData['start_date'],
        'end_date': planData['end_date'],
      };

      RecordModel record;
      if (recordId == null || recordId.isEmpty) {
        record = await _pb.collection('user_plans').create(body: body);
      } else {
        record =
            await _pb.collection('user_plans').update(recordId, body: body);
      }
      return record.id;
    } catch (e) {
      debugPrint('[PocketBaseService] syncPlan 失败: $e');
      return null;
    }
  }

  /// 批量懒同步（private 计划后台批量推送）
  Future<List<String?>> syncAllPlans(List<Map<String, dynamic>> plans) async {
    final results = <String?>[];
    for (final p in plans) {
      results.add(await syncPlan(p));
    }
    return results;
  }

  // ── 封面图上传 ─────────────────────────────────────────────

  /// 上传分享海报图到 PocketBase，绑定到指定 record
  Future<bool> uploadCoverImage(
    String recordId,
    Uint8List imageBytes, {
    String filename = 'cover.png',
  }) async {
    if (!_initialized || !isSignedIn) return false;
    try {
      await _pb.collection('user_plans').update(
        recordId,
        files: [
          http.MultipartFile.fromBytes(
            'cover_image',
            imageBytes,
            filename: filename,
          ),
        ],
      );
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] uploadCoverImage 失败: $e');
      return false;
    }
  }

  /// 获取封面图 URL（PocketBase Files API）
  String? getCoverImageUrl(String recordId, String filename) {
    if (filename.isEmpty) return null;
    return _pb.files
        .getUrl(
          RecordModel({
            'id': recordId,
            'collectionName': 'user_plans',
            'collectionId': '',
          }),
          filename,
        )
        .toString();
  }

  // ── 可见性管理 ─────────────────────────────────────────────

  /// 更新计划可见性
  ///
  /// [visibility]: private / shared / public
  ///
  /// 改为 private 时：
  ///  - shareToken 置 null（邀请链接失效）
  ///  - sharedWith 保持不变（已邀请的人仍可访问，方案 C）
  Future<bool> updateVisibility(
    String recordId, {
    required String visibility,
    String? shareToken,
  }) async {
    if (!_initialized || !isSignedIn) return false;
    try {
      await _pb.collection('user_plans').update(
        recordId,
        body: {
          'visibility': visibility,
          // 改为 private 时 token 清空，其余时候只在首次设置
          if (visibility == 'private') 'share_token': null,
          if (shareToken != null) 'share_token': shareToken,
        },
      );
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] updateVisibility 失败: $e');
      return false;
    }
  }

  /// 通过邀请 token 加入计划（将当前用户 ID 追加到 sharedWith）
  ///
  /// 返回加入的 record ID（失败返回 null）
  Future<String?> joinPlanByToken(String token, String planId) async {
    if (!_initialized || !isSignedIn) return null;
    try {
      // 1. 验证 token 合法性
      final record = await _pb.collection('user_plans').getOne(planId);
      final recordToken = record.data['share_token'] as String?;
      if (recordToken == null || recordToken != token) {
        debugPrint('[PocketBaseService] 邀请 token 无效或已失效');
        return null;
      }
      if (record.data['visibility'] == 'private') {
        debugPrint('[PocketBaseService] 计划已改为私密，邀请链接失效');
        return null;
      }

      // 2. 把当前用户追加到 shared_with（服务端去重）
      final current =
          List<String>.from(record.data['shared_with'] as List<dynamic>? ?? []);
      if (!current.contains(currentUserId)) {
        current.add(currentUserId!);
        await _pb.collection('user_plans').update(
          planId,
          body: {'shared_with': current},
        );
      }
      return planId;
    } catch (e) {
      debugPrint('[PocketBaseService] joinPlanByToken 失败: $e');
      return null;
    }
  }

  /// 移除某个用户的访问权限
  Future<bool> removeMember(String recordId, String memberId) async {
    if (!_initialized || !isSignedIn) return false;
    try {
      final record = await _pb.collection('user_plans').getOne(recordId);
      final current =
          List<String>.from(record.data['shared_with'] as List<dynamic>? ?? []);
      current.remove(memberId);
      await _pb.collection('user_plans').update(
        recordId,
        body: {'shared_with': current},
      );
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] removeMember 失败: $e');
      return false;
    }
  }

  // ── 拉取计划 ──────────────────────────────────────────────

  /// 根据 record ID 拉取计划（用于深链接）
  Future<Map<String, dynamic>?> fetchPlanById(String recordId) async {
    if (!_initialized) return null;
    try {
      final record = await _pb.collection('user_plans').getOne(recordId);
      return record.data;
    } catch (e) {
      debugPrint('[PocketBaseService] fetchPlanById 失败: $e');
      return null;
    }
  }

  /// 拉取已共享给当前用户的计划列表
  Future<List<Map<String, dynamic>>> fetchSharedWithMe() async {
    if (!_initialized || !isSignedIn) return [];
    try {
      final result = await _pb.collection('user_plans').getFullList(
            filter: 'shared_with ~ "${currentUserId!}"',
          );
      return result.map((r) => r.data).toList();
    } catch (e) {
      debugPrint('[PocketBaseService] fetchSharedWithMe 失败: $e');
      return [];
    }
  }

  /// 拉取广场公开计划（用于 Explore 页面）
  Future<List<Map<String, dynamic>>> fetchPublicPlans({
    int page = 1,
    int perPage = 20,
  }) async {
    if (!_initialized) return [];
    try {
      final result = await _pb.collection('user_plans').getList(
            page: page,
            perPage: perPage,
            filter: 'visibility = "public"',
            sort: '-created',
          );
      return result.items.map((r) => r.data).toList();
    } catch (e) {
      debugPrint('[PocketBaseService] fetchPublicPlans 失败: $e');
      return [];
    }
  }

  // ── 反馈 ──────────────────────────────────────────────────

  /// 提交用户反馈
  Future<bool> submitFeedback({
    required String type,
    required String title,
    required String content,
  }) async {
    if (!_initialized) return false;
    try {
      await _pb.collection('user_feedback').create(
        body: {
          'type': type,
          'title': title,
          'content': content,
          'user': currentUserId,
          'created': DateTime.now().toIso8601String(),
        },
      );
      return true;
    } catch (e) {
      debugPrint('[PocketBaseService] submitFeedback 失败: $e');
      return false;
    }
  }

  // ── 链接生成 ───────────────────────────────────────────────

  /// 生成邀请链接（shared 模式）
  /// 格式：wanderplan://join?token={shareToken}&plan={recordId}
  String buildInviteLink(String shareToken, String recordId) =>
      'wanderplan://join?token=$shareToken&plan=$recordId';

  /// 生成公开链接（public 模式）
  /// 格式：wanderplan://view?plan={recordId}
  String buildPublicLink(String recordId) => 'wanderplan://view?plan=$recordId';

  // ── 工具 ──────────────────────────────────────────────────

  static String generateToken() {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rand = Random.secure();
    return List.generate(32, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  static String _generateDeviceId() {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final rand = Random.secure();
    return List.generate(16, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  void _refreshAccountMode() {
    final email = currentUserEmail ?? '';
    _isDeviceAccount = email.endsWith('@wanderplan.local');
  }
}

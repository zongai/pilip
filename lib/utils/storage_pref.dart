import 'dart:convert';
import 'dart:io';

import 'package:PiliPlus/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart'
    show deviceTouchSlop;
import 'package:PiliPlus/common/widgets/pair.dart';
import 'package:PiliPlus/http/sponsor_block_api.dart';
import 'package:PiliPlus/models/common/bar_hide_type.dart';
import 'package:PiliPlus/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:PiliPlus/models/common/dynamic/dynamics_type.dart';
import 'package:PiliPlus/models/common/dynamic/up_panel_position.dart';
import 'package:PiliPlus/models/common/follow_order_type.dart';
import 'package:PiliPlus/models/common/member/tab_type.dart';
import 'package:PiliPlus/models/common/mine_tab_type.dart';
import 'package:PiliPlus/models/common/msg/msg_unread_type.dart';
import 'package:PiliPlus/models/common/nav_bar_config.dart';
import 'package:PiliPlus/models/common/rcmd_source.dart';
import 'package:PiliPlus/models/common/reply/reply_sort_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/segment_type.dart';
import 'package:PiliPlus/models/common/sponsor_block/skip_type.dart';
import 'package:PiliPlus/models/common/super_chat_type.dart';
import 'package:PiliPlus/models/common/super_resolution_type.dart';
import 'package:PiliPlus/models/common/theme/theme_type.dart';
import 'package:PiliPlus/models/common/video/base_quality.dart';
import 'package:PiliPlus/models/common/video/cdn_type.dart';
import 'package:PiliPlus/models/common/video/subtitle_pref_type.dart';
import 'package:PiliPlus/models/common/video/video_decode_type.dart';
import 'package:PiliPlus/models/user/danmaku_rule.dart';
import 'package:PiliPlus/models/user/info.dart';
import 'package:PiliPlus/pages/setting/pages/fullscreen_sc.dart'
    show kFullScreenSCWidth;
import 'package:PiliPlus/plugin/pl_player/models/audio_output_type.dart';
import 'package:PiliPlus/plugin/pl_player/models/bottom_progress_behavior.dart';
import 'package:PiliPlus/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:PiliPlus/plugin/pl_player/models/hwdec_type.dart';
import 'package:PiliPlus/plugin/pl_player/models/play_repeat.dart';
import 'package:PiliPlus/utils/device_utils.dart';
import 'package:PiliPlus/utils/extension/iterable_ext.dart';
import 'package:PiliPlus/utils/global_data.dart';
import 'package:PiliPlus/utils/login_utils.dart';
import 'package:PiliPlus/utils/platform_utils.dart';
import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/utils.dart';
import 'package:crypto/crypto.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart' show FlexSchemeVariant;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

abstract final class Pref {
  static final Box _setting = GStorage.setting;
  static final Box _video = GStorage.video;
  static final Box _localCache = GStorage.localCache;

  static UserInfoData? get userInfoCache =>
      GStorage.userInfo.get('userInfoCache');

  static double get dynamicDetailRatioV2 =>
      _setting.get(SettingBoxKey.dynamicDetailRatioV2, defaultValue: 0.6);

  static Set<int> get blackMids =>
      _localCache.get(LocalCacheKey.blackMids, defaultValue: <int>{});

  static set blackMids(Set<int> blackMidsSet) =>
      _localCache.put(LocalCacheKey.blackMids, blackMidsSet);

  static RuleFilter get danmakuFilterRule => _localCache.get(
    LocalCacheKey.danmakuFilterRules,
    defaultValue: RuleFilter.empty(),
  );

  static void setBlackMid(int mid) => _localCache.put(
    LocalCacheKey.blackMids,
    GlobalData().blackMids..add(mid),
  );

  static void removeBlackMid(int mid) => _localCache.put(
    LocalCacheKey.blackMids,
    GlobalData().blackMids..remove(mid),
  );

  static void replaceBlackMids(Set<int> mids) {
    blackMids = mids;
    GlobalData().blackMids
      ..clear()
      ..addAll(mids);
  }

  static void mergeBlackMids(Set<int> mids) {
    final set = Set<int>.from(blackMids)..addAll(mids);
    replaceBlackMids(set);
  }

  /// 本地关注列表 [{mid, name, face}, ...]
  /// 本地功能总开关：关闭时界面保持原始样式（显示动态、隐藏本地关注/合集等）
  static bool get enableLocalFeatures =>
      _setting.get(SettingBoxKey.enableLocalFeatures, defaultValue: true);

  static set enableLocalFeatures(bool v) =>
      _setting.put(SettingBoxKey.enableLocalFeatures, v);

  static bool get enableLanAutoSync =>
      _setting.get(SettingBoxKey.enableLanAutoSync, defaultValue: false);

  static set enableLanAutoSync(bool v) =>
      _setting.put(SettingBoxKey.enableLanAutoSync, v);

  static const List<String> lanSyncCategoryAll = [
    'follows',
    'blacklist',
    'playlists',
    'videoPlaylists',
    'seasons',
    'history',
    'later',
    'searchHistory',
    'favHideKeywords',
  ];

  static List<String> get lanSyncCategories {
    final raw = _setting.get(SettingBoxKey.lanSyncCategories);
    if (raw is List && raw.isNotEmpty) {
      return [for (final e in raw) '$e'];
    }
    return List<String>.from(lanSyncCategoryAll);
  }

  static set lanSyncCategories(List<String> v) =>
      _setting.put(SettingBoxKey.lanSyncCategories, v);

  static String get lanDeviceId {
    final existing = _localCache.get(LocalCacheKey.lanDeviceId);
    if (existing is String && existing.isNotEmpty) return existing;
    final id =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(16)}-${DateTime.now().microsecond.toRadixString(16)}';
    _localCache.put(LocalCacheKey.lanDeviceId, id);
    return id;
  }

  static List<Map> get lanTrustedPeers {
    final raw = _localCache.get(LocalCacheKey.lanTrustedPeers, defaultValue: <dynamic>[]);
    if (raw is! List) return [];
    return [
      for (final e in raw)
        if (e is Map) Map<String, dynamic>.from(e)
    ];
  }

  static set lanTrustedPeers(List<Map> list) =>
      _localCache.put(LocalCacheKey.lanTrustedPeers, list);

  static void upsertLanTrustedPeer({
    required String deviceId,
    required String name,
    String? host,
    int? port,
    String? pin,
  }) {
    final list = List<Map>.from(lanTrustedPeers);
    final i = list.indexWhere((e) => '${e['deviceId']}' == deviceId);
    final row = <String, dynamic>{
      'deviceId': deviceId,
      'name': name,
      if (host != null) 'host': host,
      if (port != null) 'port': port,
      if (pin != null) 'pin': pin,
      'updatedAt': DateTime.now().toIso8601String(),
    };
    if (i >= 0) {
      list[i] = {...Map<String, dynamic>.from(list[i]), ...row};
    } else {
      list.add(row);
    }
    lanTrustedPeers = list;
  }

  static void removeLanTrustedPeer(String deviceId) {
    lanTrustedPeers = [
      for (final e in lanTrustedPeers)
        if ('${e['deviceId']}' != deviceId) e
    ];
  }

  static Map? findLanTrustedPeer(String deviceId) {
    for (final e in lanTrustedPeers) {
      if ('${e['deviceId']}' == deviceId) return e;
    }
    return null;
  }

  /// 收藏/合集列表按标题关键字隐藏
  static bool get hideFavByKeywords =>
      _setting.get(SettingBoxKey.hideFavByKeywords, defaultValue: false);

  static set hideFavByKeywords(bool v) =>
      _setting.put(SettingBoxKey.hideFavByKeywords, v);

  /// 时长短于 3 分钟的视频在列表中默认视为已看完
  static bool get autoWatchShortVideos =>
      _setting.get(SettingBoxKey.autoWatchShortVideos, defaultValue: true);

  static set autoWatchShortVideos(bool v) =>
      _setting.put(SettingBoxKey.autoWatchShortVideos, v);

  static List<String> get favHideKeywords {
    final raw = _setting.get(SettingBoxKey.favHideKeywords, defaultValue: <String>[]);
    if (raw is! List) return <String>[];
    return [
      for (final e in raw)
        if ('$e'.trim().isNotEmpty) '$e'.trim(),
    ];
  }

  static set favHideKeywords(List<String> list) =>
      _setting.put(
        SettingBoxKey.favHideKeywords,
        [for (final e in list) if (e.trim().isNotEmpty) e.trim()],
      );

  static void addFavHideKeyword(String keyword) {
    final k = keyword.trim();
    if (k.isEmpty) return;
    final list = List<String>.from(favHideKeywords);
    if (list.any((e) => e.toLowerCase() == k.toLowerCase())) return;
    list.add(k);
    favHideKeywords = list;
  }

  static void removeFavHideKeyword(String keyword) {
    favHideKeywords = [
      for (final e in favHideKeywords)
        if (e.toLowerCase() != keyword.toLowerCase()) e,
    ];
  }

  static bool shouldHideByKeyword(String? title) {
    if (!hideFavByKeywords) return false;
    if (title == null || title.isEmpty) return false;
    final t = title.toLowerCase();
    for (final k in favHideKeywords) {
      if (k.isNotEmpty && t.contains(k.toLowerCase())) return true;
    }
    return false;
  }

  static List<Map> get localFollows {
    final raw = _localCache.get(LocalCacheKey.localFollows, defaultValue: <dynamic>[]);
    if (raw is! List) return <Map>[];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static set localFollows(List<Map> list) =>
      _localCache.put(LocalCacheKey.localFollows, list);

  static bool isLocalFollowed(int mid) =>
      GlobalData().localFollowMids.contains(mid);

  static void addLocalFollow({
    required int mid,
    String? name,
    String? face,
  }) {
    final list = List<Map>.from(localFollows);
    final idx = list.indexWhere((e) => e['mid'] == mid);
    final item = {
      'mid': mid,
      'name': name ?? (idx >= 0 ? list[idx]['name'] : null) ?? '',
      'face': face ?? (idx >= 0 ? list[idx]['face'] : null) ?? '',
    };
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    localFollows = list;
    GlobalData().localFollowMids.add(mid);
    GlobalData().localFollowList = list;
  }

  static void removeLocalFollow(int mid) {
    final list = List<Map>.from(localFollows)..removeWhere((e) => e['mid'] == mid);
    localFollows = list;
    GlobalData().localFollowMids.remove(mid);
    GlobalData().localFollowList = list;
  }


  static int _mapId(dynamic v) {
    if (v == null) return -1;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? -1;
  }

  /// 本地合集收藏 [{id, title, cover, mediaCount, mid, upperName}, ...]
  static List<Map> get localSeasons {
    final raw = _localCache.get(LocalCacheKey.localSeasons, defaultValue: <dynamic>[]);
    if (raw is! List) return <Map>[];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static set localSeasons(List<Map> list) =>
      _localCache.put(LocalCacheKey.localSeasons, list);

  static bool isLocalSeasonFav(dynamic seasonId) {
    if (seasonId == null) return false;
    final id = seasonId is int ? seasonId : int.tryParse('$seasonId');
    if (id == null) return false;
    return GlobalData().localSeasonIds.contains(id);
  }

  static void addLocalSeason({
    required dynamic seasonId,
    String? title,
    String? cover,
    int? mediaCount,
    int? mid,
    String? upperName,
  }) {
    final id = seasonId is int ? seasonId : int.tryParse('$seasonId');
    if (id == null) return;
    final list = List<Map>.from(localSeasons);
    final idx = list.indexWhere((e) => _mapId(e['id']) == id);
    final item = {
      'id': id,
      'title': title ?? (idx >= 0 ? list[idx]['title'] : null) ?? '',
      'cover': cover ?? (idx >= 0 ? list[idx]['cover'] : null) ?? '',
      'mediaCount': mediaCount ?? (idx >= 0 ? list[idx]['mediaCount'] : null) ?? 0,
      'mid': mid ?? (idx >= 0 ? list[idx]['mid'] : null),
      'upperName': upperName ?? (idx >= 0 ? list[idx]['upperName'] : null) ?? '',
    };
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    localSeasons = list;
    GlobalData().localSeasonIds.add(id);
    GlobalData().localSeasonList = list;
  }

  static void removeLocalSeason(dynamic seasonId) {
    final id = seasonId is int ? seasonId : int.tryParse('$seasonId');
    if (id == null) return;
    final list = List<Map>.from(localSeasons)
      ..removeWhere((e) {
        final eid = e['id'];
        if (eid is int) return eid == id;
        if (eid is num) return eid.toInt() == id;
        return int.tryParse('$eid') == id;
      });
    localSeasons = list;
    GlobalData().localSeasonIds.remove(id);
    GlobalData().localSeasonList = list;
  }

  /// 本地播放列表收藏 [{mediaId, title, cover, mediaCount, upperName}, ...]
  static List<Map> get localPlaylists {
    final raw = _localCache.get(LocalCacheKey.localPlaylists, defaultValue: <dynamic>[]);
    if (raw is! List) return <Map>[];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static set localPlaylists(List<Map> list) =>
      _localCache.put(LocalCacheKey.localPlaylists, list);

  static bool isLocalPlaylist(int mediaId) =>
      GlobalData().localPlaylistIds.contains(mediaId);

  static void addLocalPlaylist({
    required int mediaId,
    String? title,
    String? cover,
    int? mediaCount,
    String? upperName,
  }) {
    final list = List<Map>.from(localPlaylists);
    final idx = list.indexWhere((e) => e['mediaId'] == mediaId);
    final item = {
      'mediaId': mediaId,
      'title': title ?? (idx >= 0 ? list[idx]['title'] : null) ?? '',
      'cover': cover ?? (idx >= 0 ? list[idx]['cover'] : null) ?? '',
      'mediaCount': mediaCount ?? (idx >= 0 ? list[idx]['mediaCount'] : null) ?? 0,
      'upperName': upperName ?? (idx >= 0 ? list[idx]['upperName'] : null) ?? '',
    };
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    localPlaylists = list;
    GlobalData().localPlaylistIds.add(mediaId);
    GlobalData().localPlaylistList = list;
  }

  static void removeLocalPlaylist(int mediaId) {
    final list = List<Map>.from(localPlaylists)
      ..removeWhere((e) => e['mediaId'] == mediaId);
    localPlaylists = list;
    GlobalData().localPlaylistIds.remove(mediaId);
    GlobalData().localPlaylistList = list;
  }


  /// 将 Hive 读出的 _Map<dynamic,dynamic> 规范为 Map<String,dynamic>
  static Map<String, dynamic> _normMap(dynamic v) {
    if (v is! Map) return <String, dynamic>{};
    final out = <String, dynamic>{};
    v.forEach((k, val) {
      final key = k is String ? k : '$k';
      if (val is Map) {
        out[key] = _normMap(val);
      } else if (val is List) {
        out[key] = val.map((e) => e is Map ? _normMap(e) : e).toList();
      } else {
        out[key] = val;
      }
    });
    return out;
  }

  static List<Map<String, dynamic>> _normMapList(dynamic raw) {
    if (raw is! List) return <Map<String, dynamic>>[];
    return [
      for (final e in raw)
        if (e is Map) _normMap(e),
    ];
  }

  /// 当前连播的本地播单 id（持久化，播放页侧栏只认这个）
  static int? get lastLocalPlaylistId {
    final v = _localCache.get('lastLocalPlaylistId');
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v');
  }

  static set lastLocalPlaylistId(int? id) {
    if (id == null) {
      _localCache.delete('lastLocalPlaylistId');
    } else {
      _localCache.put('lastLocalPlaylistId', id);
    }
  }

  static String? get lastLocalPlaylistTitle {
    final v = _localCache.get('lastLocalPlaylistTitle');
    return v is String ? v : (v == null ? null : '$v');
  }

  static set lastLocalPlaylistTitle(String? title) {
    if (title == null || title.isEmpty) {
      _localCache.delete('lastLocalPlaylistTitle');
    } else {
      _localCache.put('lastLocalPlaylistTitle', title);
    }
  }

  /// 多播放列表：[{id,title,items:[{aid,bvid,cid,title,cover,authorName,authorMid,duration}]}]
  /// 兼容旧版扁平列表自动迁移为「默认列表」
  static List<Map> get localVideoPlaylists {
    final raw = _localCache.get(LocalCacheKey.localVideoPlaylist, defaultValue: <dynamic>[]);
    if (raw is! List || raw.isEmpty) return <Map>[];
    // 旧格式：直接是视频 item
    final first = raw.first;
    if (first is Map && first.containsKey('items')) {
      return _normMapList(raw);
    }
    // 迁移
    final items = _normMapList(raw);
    final migrated = [
      {
        'id': 1,
        'title': '默认列表',
        'items': items,
      }
    ];
    localVideoPlaylists = migrated;
    return migrated;
  }

  static set localVideoPlaylists(List<Map> list) {
    // 经 JSON 规范化，彻底去掉 Hive 的 _Map<dynamic,dynamic>
    final encoded = <Map<String, dynamic>>[];
    for (final pl in list) {
      final m = _normMap(pl);
      final items = m['items'];
      if (items is List) {
        m['items'] = [
          for (final e in items)
            if (e is Map) _normMap(e),
        ];
      } else {
        m['items'] = <Map<String, dynamic>>[];
      }
      m['id'] = _plId(m['id']) ?? DateTime.now().millisecondsSinceEpoch;
      m['title'] = '${m['title'] ?? ''}';
      encoded.add(m);
    }
    // 再过一遍 JSON，确保写入 Box 的全是纯 JSON 类型
    final pure = jsonDecode(jsonEncode(encoded));
    _localCache.put(LocalCacheKey.localVideoPlaylist, pure);
    GlobalData().localVideoPlaylists = _normMapList(pure);
    GlobalData().localVideoPlaylistList = localVideoPlaylist;
  }

  /// 兼容：默认列表的 items
  static List<Map> get localVideoPlaylist {
    final pls = localVideoPlaylists;
    if (pls.isEmpty) return <Map>[];
    final items = pls.first['items'];
    if (items is! List) return <Map>[];
    return items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  /// 自然排序：1-1, 1-2, … 1-10, 1-11（而非字符串序 1-1, 1-10, 1-2）
  static final RegExp _natChunk = RegExp(r'(\d+)|(\D+)');

  static List<Object> _natKey(String s) {
    final key = <Object>[];
    for (final m in _natChunk.allMatches(s.toLowerCase())) {
      if (m.group(1) != null) {
        key.add(int.tryParse(m.group(1)!) ?? 0);
      } else {
        key.add(m.group(2) ?? '');
      }
    }
    return key;
  }

  static int _natCompare(String a, String b) {
    final ka = _natKey(a);
    final kb = _natKey(b);
    final n = ka.length < kb.length ? ka.length : kb.length;
    for (var i = 0; i < n; i++) {
      final x = ka[i];
      final y = kb[i];
      if (x is int && y is int) {
        final c = x.compareTo(y);
        if (c != 0) return c;
      } else if (x is String && y is String) {
        final c = x.compareTo(y);
        if (c != 0) return c;
      } else {
        // 数字优先于文字，保持稳定
        return x is int ? -1 : 1;
      }
    }
    return ka.length.compareTo(kb.length);
  }

  /// 公开：按标题自然比较（春天 09-1 < 春天 14-01）
  static int natCompareTitle(String a, String b) => _natCompare(a, b);

  static void _sortItems(List<Map> items) {
    items.sort((a, b) {
      final ta = '${a['title'] ?? ''}';
      final tb = '${b['title'] ?? ''}';
      return _natCompare(ta, tb);
    });
  }

  static Map _ensureDefaultPlaylist() {
    final pls = List<Map>.from(localVideoPlaylists);
    if (pls.isEmpty) {
      final pl = {
        'id': DateTime.now().millisecondsSinceEpoch,
        'title': '默认列表',
        'items': <Map>[],
      };
      pls.add(pl);
      localVideoPlaylists = pls;
      return pl;
    }
    return Map<String, dynamic>.from(pls.first);
  }

  static int createLocalVideoPlaylist(String title) {
    final id = DateTime.now().millisecondsSinceEpoch;
    final pls = List<Map>.from(localVideoPlaylists);
    pls.add({'id': id, 'title': title, 'items': <Map>[]});
    localVideoPlaylists = pls;
    return id;
  }

  static void renameLocalVideoPlaylist(int id, String title) {
    final pls = List<Map>.from(localVideoPlaylists);
    for (var i = 0; i < pls.length; i++) {
      if (_plId(pls[i]['id']) == id) {
        pls[i] = {...Map<String, dynamic>.from(pls[i]), 'title': title};
        break;
      }
    }
    localVideoPlaylists = pls;
  }

  static void deleteLocalVideoPlaylist(int id) {
    final pls = List<Map>.from(localVideoPlaylists)..removeWhere((e) => _plId(e['id']) == id);
    localVideoPlaylists = pls;
  }

  static int? _plId(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v');
  }

  static List<Map> getLocalVideoPlaylistItems(int? playlistId) {
    final pls = localVideoPlaylists;
    if (pls.isEmpty) return <Map>[];
    Map<String, dynamic> pl;
    if (playlistId == null) {
      pl = _normMap(pls.first);
    } else {
      Map<String, dynamic>? found;
      for (final e in pls) {
        if (_plId(e['id']) == playlistId) {
          found = _normMap(e);
          break;
        }
      }
      pl = found ?? _normMap(pls.first);
    }
    final items = pl['items'];
    if (items is! List) return <Map>[];
    final list = _normMapList(items);
    _sortItems(list);
    return list;
  }

  static void _setPlaylistItems(int playlistId, List<Map> items) {
    final normalized = _normMapList(items);
    _sortItems(normalized);
    final pls = _normMapList(localVideoPlaylists);
    var matched = false;
    for (var i = 0; i < pls.length; i++) {
      if (_plId(pls[i]['id']) == playlistId) {
        pls[i] = {
          ...pls[i],
          'items': normalized,
        };
        matched = true;
        break;
      }
    }
    if (!matched && pls.isNotEmpty) {
      // 找不到 id 时写入第一个列表，避免“添加无效果”
      pls[0] = {
        ...pls[0],
        'items': normalized,
      };
    }
    localVideoPlaylists = pls;
  }

  static bool isInLocalVideoPlaylist({int? aid, String? bvid, int? playlistId}) {
    final key = bvid ?? (aid != null ? 'av$aid' : null);
    if (key == null) return false;
    final items = getLocalVideoPlaylistItems(playlistId);
    return items.any((e) => (e['bvid'] ?? 'av${e['aid']}') == key);
  }

  static void addLocalVideoPlaylistItem({
    int? playlistId,
    int? aid,
    String? bvid,
    int? cid,
    String? title,
    String? cover,
    String? authorName,
    int? authorMid,
    int? duration,
  }) {
    if ((bvid == null || bvid.isEmpty) && aid == null) return;
    final Map pl;
    if (playlistId == null) {
      pl = _ensureDefaultPlaylist();
    } else {
      Map? found;
      for (final e in localVideoPlaylists) {
        if (_plId(e['id']) == playlistId) {
          found = Map<String, dynamic>.from(e);
          break;
        }
      }
      pl = found ?? _ensureDefaultPlaylist();
    }
    final id = _plId(pl['id']) ?? playlistId ?? DateTime.now().millisecondsSinceEpoch;
    final list = getLocalVideoPlaylistItems(id);
    final key = bvid ?? 'av$aid';
    list.removeWhere((e) => (e['bvid'] ?? 'av${e['aid']}') == key);
    list.add(_normMap({
      'aid': aid,
      'bvid': bvid,
      'cid': cid,
      'title': title ?? '',
      'cover': cover ?? '',
      'authorName': authorName ?? '',
      'authorMid': authorMid,
      'duration': duration ?? 0,
    }));
    _setPlaylistItems(id, list);
  }

  static void addLocalVideoPlaylistItems(List<Map> items, {int? playlistId}) {
    final Map pl;
    if (playlistId == null) {
      pl = _ensureDefaultPlaylist();
    } else {
      Map? found;
      for (final e in localVideoPlaylists) {
        if (_plId(e['id']) == playlistId) {
          found = _normMap(e);
          break;
        }
      }
      pl = found ?? _ensureDefaultPlaylist();
    }
    final id = _plId(pl['id']) ?? playlistId ?? DateTime.now().millisecondsSinceEpoch;
    final list = getLocalVideoPlaylistItems(id);
    for (final e in items) {
      final m = _normMap(e);
      final aid = _plId(m['aid']);
      final bvidRaw = m['bvid']?.toString();
      final bvid = (bvidRaw == null || bvidRaw.isEmpty) ? null : bvidRaw;
      if ((bvid == null || bvid.isEmpty) && aid == null) continue;
      final key = bvid ?? 'av$aid';
      list.removeWhere((x) => (x['bvid'] ?? 'av${x['aid']}') == key);
      list.add(_normMap({
        'aid': aid,
        'bvid': bvid,
        'cid': _plId(m['cid']),
        'title': '${m['title'] ?? ''}',
        'cover': '${m['cover'] ?? ''}',
        'authorName': '${m['authorName'] ?? ''}',
        'authorMid': _plId(m['authorMid']),
        'duration': _plId(m['duration']) ?? 0,
      }));
    }
    _setPlaylistItems(id, list);
  }

  static void removeLocalVideoPlaylistItem({int? playlistId, int? aid, String? bvid}) {
    final key = bvid ?? (aid != null ? 'av$aid' : null);
    if (key == null) return;
    final pls = localVideoPlaylists;
    if (pls.isEmpty) return;
    final id = playlistId ?? pls.first['id'] as int;
    final list = getLocalVideoPlaylistItems(id)
      ..removeWhere((e) => (e['bvid'] ?? 'av${e['aid']}') == key);
    _setPlaylistItems(id, list);
  }

  static void clearLocalVideoPlaylist({int? playlistId}) {
    final pls = localVideoPlaylists;
    if (pls.isEmpty) return;
    final id = playlistId ?? pls.first['id'] as int;
    _setPlaylistItems(id, []);
  }

  static void replaceLocalVideoPlaylist(List<Map> list, {int? playlistId}) {
    final pls = localVideoPlaylists;
    if (pls.isEmpty) {
      createLocalVideoPlaylist('默认列表');
    }
    final id = playlistId ?? localVideoPlaylists.first['id'] as int;
    _setPlaylistItems(id, List<Map>.from(list));
  }





  /// 本地观看历史 [{aid,bvid,cid,title,cover,authorName,authorMid,progress,duration,viewAt}, ...]
  static List<Map> get localHistory {
    final raw = _localCache.get(LocalCacheKey.localHistory, defaultValue: <dynamic>[]);
    if (raw is! List) return <Map>[];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static set localHistory(List<Map> list) =>
      _localCache.put(LocalCacheKey.localHistory, list);

  static bool _historyMatch(Map e, {int? aid, String? bvid}) {
    final eb = e['bvid']?.toString();
    final ea = e['aid'];
    if (bvid != null && bvid.isNotEmpty && eb != null && eb.isNotEmpty) {
      if (eb == bvid) return true;
    }
    if (aid != null && ea != null) {
      if (ea == aid || ea.toString() == '$aid') return true;
    }
    return false;
  }

  static int _asProgress(dynamic pv) {
    if (pv is int) return pv;
    if (pv is num) return pv.toInt();
    return int.tryParse('$pv') ?? 0;
  }

  /// 进度优劣：已看完(-1) > 更大秒数 > 更小秒数
  static int _pickBetterProgress(int a, int b) {
    if (a < 0) return a;
    if (b < 0) return b;
    return a >= b ? a : b;
  }

  static void addLocalHistory({
    int? aid,
    String? bvid,
    int? cid,
    String? title,
    String? cover,
    String? authorName,
    int? authorMid,
    int? progress,
    int? duration,
  }) {
    if ((bvid == null || bvid.isEmpty) && aid == null) return;
    final list = List<Map>.from(localHistory);
    Map? prev;
    for (final e in list) {
      if (_historyMatch(e, aid: aid, bvid: bvid)) {
        prev = e;
        break;
      }
    }
    // 同时清掉 bvid / aid 两种键的重复项
    list.removeWhere((e) => _historyMatch(e, aid: aid, bvid: bvid));

    int prog = progress ?? 0;
    int dur = duration ?? 0;
    if (prev != null) {
      final oldP = _asProgress(prev['progress']);
      prog = _pickBetterProgress(oldP, prog);
      if (dur <= 0) {
        final oldDur = prev['duration'];
        if (oldDur is int) {
          dur = oldDur;
        } else if (oldDur is num) {
          dur = oldDur.toInt();
        }
      }
    }
    // 无意义的 0 进度且无旧记录：不写入
    if (prev == null && prog == 0) {
      return;
    }

    final aidVal = aid ?? (prev?['aid'] is int
        ? prev!['aid'] as int
        : int.tryParse('${prev?['aid']}'));
    final bvidVal = (bvid != null && bvid.isNotEmpty)
        ? bvid
        : prev?['bvid']?.toString();

    list.insert(0, {
      'aid': aidVal,
      'bvid': bvidVal,
      'cid': cid ?? prev?['cid'],
      'title': (title != null && title.isNotEmpty)
          ? title
          : (prev?['title'] ?? ''),
      'cover': (cover != null && cover.isNotEmpty)
          ? cover
          : (prev?['cover'] ?? ''),
      'authorName': (authorName != null && authorName.isNotEmpty)
          ? authorName
          : (prev?['authorName'] ?? ''),
      'authorMid': authorMid ?? prev?['authorMid'],
      'progress': prog,
      'duration': dur,
      'viewAt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });

    // 已看完写入持久状态，避免历史被裁切后变回未看
    if (prog < 0) {
      _setWatchStatus('watched', aid: aidVal, bvid: bvidVal);
    }

    // 裁切前把将要丢掉的已看完写入 status
    if (list.length > 500) {
      for (final e in list.sublist(500)) {
        if (_asProgress(e['progress']) < 0) {
          _setWatchStatus(
            'watched',
            aid: e['aid'] is int ? e['aid'] as int : int.tryParse('${e['aid']}'),
            bvid: e['bvid']?.toString(),
          );
        }
      }
      list.removeRange(500, list.length);
    }
    localHistory = list;
    GlobalData().localHistoryList = list;
  }

  static void removeLocalHistory(String key) {
    final list = List<Map>.from(localHistory);
    list.removeWhere((e) {
      final eb = e['bvid']?.toString() ?? '';
      final ea = e['aid'];
      if (eb.isNotEmpty && eb == key) return true;
      if (ea != null) {
        if (key == 'av$ea' || key == '$ea') return true;
      }
      return false;
    });
    localHistory = list;
    GlobalData().localHistoryList = list;
  }

  static void clearLocalHistory() {
    localHistory = [];
    GlobalData().localHistoryList = [];
  }

  /// 短视频时长（秒）：低于此时长在列表中默认视为已看完（可手动标未看）
  static const int shortVideoAutoWatchedSec = 180;

  static String? _watchKey({int? aid, String? bvid}) {
    if (bvid != null && bvid.isNotEmpty) return bvid;
    if (aid != null) return 'av$aid';
    return null;
  }

  /// 手动观看状态：key -> watched | unwatched（优先于历史与短视频默认）
  static Map<String, String> get localWatchStatus {
    final raw = _localCache.get(
      LocalCacheKey.localWatchStatus,
      defaultValue: <String, dynamic>{},
    );
    if (raw is Map) {
      return {for (final e in raw.entries) '${e.key}': '${e.value}'};
    }
    return <String, String>{};
  }

  static set localWatchStatus(Map<String, String> map) => _localCache.put(
        LocalCacheKey.localWatchStatus,
        Map<String, String>.from(map),
      );

  static void _setWatchStatus(String status, {int? aid, String? bvid}) {
    final keys = <String>{};
    if (bvid != null && bvid.isNotEmpty) {
      keys.add(bvid);
      keys.add(bvid.toLowerCase());
    }
    if (aid != null) {
      keys.add('av$aid');
      keys.add('$aid');
    }
    if (keys.isEmpty) return;
    final map = Map<String, String>.from(localWatchStatus);
    for (final k in keys) {
      map[k] = status;
    }
    localWatchStatus = map;
  }

  static String? _manualWatchStatus({int? aid, String? bvid}) {
    final map = localWatchStatus;
    if (bvid != null && bvid.isNotEmpty) {
      final v = map[bvid] ?? map[bvid.toLowerCase()];
      if (v != null) return v;
    }
    if (aid != null) {
      final v = map['av$aid'] ?? map['$aid'];
      if (v != null) return v;
    }
    return null;
  }

  // 兼容旧版 localUnwatched
  static Set<String> get localUnwatched {
    final raw = _localCache.get(
      LocalCacheKey.localUnwatched,
      defaultValue: <String>[],
    );
    if (raw is! List) return <String>{};
    return {for (final e in raw) '$e'};
  }

  static set localUnwatched(Set<String> set) =>
      _localCache.put(LocalCacheKey.localUnwatched, set.toList());

  /// 本地观看进度：null=未看，-1=已看完，0=已看（无具体进度），>0=已看到的秒数
  static int? getLocalWatchProgress({int? aid, String? bvid, int? duration}) {
    // 1) 手动状态优先（解决可标已看却无法取消）
    final manual = _manualWatchStatus(aid: aid, bvid: bvid);
    if (manual == 'unwatched') return null;
    if (manual == 'watched') return -1;

    // 2) 兼容旧 localUnwatched
    final u = localUnwatched;
    if (bvid != null && bvid.isNotEmpty) {
      if (u.contains(bvid) || u.contains(bvid.toLowerCase())) return null;
    }
    if (aid != null && (u.contains('av$aid') || u.contains('$aid'))) {
      return null;
    }

    // 3) 本地历史进度（同片可能有多条键，取最好进度）
    int? bestProg;
    int bestDur = duration ?? 0;
    for (final e in GlobalData().localHistoryList) {
      if (!_historyMatch(e, aid: aid, bvid: bvid)) continue;
      final prog = _asProgress(e['progress']);
      if (bestProg == null) {
        bestProg = prog;
      } else {
        bestProg = _pickBetterProgress(bestProg, prog);
      }
      final dv = e['duration'];
      if (bestDur <= 0) {
        if (dv is int) {
          bestDur = dv;
        } else if (dv is num) {
          bestDur = dv.toInt();
        }
      }
    }
    if (bestProg != null) {
      if (bestProg < 0) return -1;
      if (bestProg == 0) return 0;
      if (bestDur > 0 && bestProg >= (bestDur * 0.95).floor()) {
        return -1;
      }
      return bestProg;
    }

    // 4) 短视频默认已看
    final dur = duration ?? 0;
    if (autoWatchShortVideos && dur > 0 && dur < shortVideoAutoWatchedSec) {
      return -1;
    }
    return null;
  }

  static bool isLocalWatched({int? aid, String? bvid, int? duration}) {
    return getLocalWatchProgress(aid: aid, bvid: bvid, duration: duration) !=
        null;
  }

  /// 手动标为已看 / 已看完
  static void markLocalWatched({
    int? aid,
    String? bvid,
    int? cid,
    String? title,
    String? cover,
    String? authorName,
    int? authorMid,
    int? duration,
    bool completed = true,
  }) {
    _setWatchStatus('watched', aid: aid, bvid: bvid);
    final u = Set<String>.from(localUnwatched);
    if (bvid != null && bvid.isNotEmpty) {
      u.remove(bvid);
      u.remove(bvid.toLowerCase());
    }
    if (aid != null) {
      u.remove('av$aid');
      u.remove('$aid');
    }
    localUnwatched = u;

    final dur = duration ?? 0;
    addLocalHistory(
      aid: aid,
      bvid: bvid,
      cid: cid,
      title: title,
      cover: cover,
      authorName: authorName,
      authorMid: authorMid,
      progress: completed ? -1 : (dur > 0 ? 1 : 0),
      duration: dur,
    );
  }

  /// 手动标为未看
  static void markLocalUnwatched({int? aid, String? bvid}) {
    _setWatchStatus('unwatched', aid: aid, bvid: bvid);

    final list = List<Map>.from(localHistory);
    list.removeWhere((e) {
      final eb = e['bvid']?.toString() ?? '';
      final ea = e['aid'];
      if (bvid != null && bvid.isNotEmpty && eb == bvid) return true;
      if (aid != null && ea != null && (ea == aid || ea.toString() == '$aid')) {
        return true;
      }
      return false;
    });
    localHistory = list;
    GlobalData().localHistoryList = list;

    final keys = <String>{};
    if (bvid != null && bvid.isNotEmpty) {
      keys.add(bvid);
      keys.add(bvid.toLowerCase());
    }
    if (aid != null) {
      keys.add('av$aid');
      keys.add('$aid');
    }
    localUnwatched = Set<String>.from(localUnwatched)..addAll(keys);
  }

  /// 本地稍后再看
  static List<Map> get localLater {
    final raw = _localCache.get(LocalCacheKey.localLater, defaultValue: <dynamic>[]);
    if (raw is! List) return <Map>[];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static set localLater(List<Map> list) =>
      _localCache.put(LocalCacheKey.localLater, list);

  static bool isLocalLater({int? aid, String? bvid}) {
    final key = bvid ?? (aid != null ? 'av$aid' : null);
    if (key == null) return false;
    return GlobalData().localLaterList.any(
      (e) => (e['bvid'] ?? 'av${e['aid']}') == key,
    );
  }

  static void addLocalLater({
    int? aid,
    String? bvid,
    int? cid,
    String? title,
    String? cover,
    String? authorName,
    int? authorMid,
    int? duration,
  }) {
    if ((bvid == null || bvid.isEmpty) && aid == null) return;
    final list = List<Map>.from(localLater);
    final key = bvid ?? 'av$aid';
    list.removeWhere((e) => (e['bvid'] ?? 'av${e['aid']}') == key);
    list.insert(0, {
      'aid': aid,
      'bvid': bvid,
      'cid': cid,
      'title': title ?? '',
      'cover': cover ?? '',
      'authorName': authorName ?? '',
      'authorMid': authorMid,
      'duration': duration ?? 0,
      'addedAt': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    });
    localLater = list;
    GlobalData().localLaterList = list;
  }

  static void removeLocalLater({int? aid, String? bvid}) {
    final key = bvid ?? (aid != null ? 'av$aid' : null);
    if (key == null) return;
    final list = List<Map>.from(localLater)
      ..removeWhere((e) => (e['bvid'] ?? 'av${e['aid']}') == key);
    localLater = list;
    GlobalData().localLaterList = list;
  }

  static void clearLocalLater() {
    localLater = [];
    GlobalData().localLaterList = [];
  }

  static void replaceLocalHistory(List<Map> list) {
    // 最多 500
    final trimmed = list.length > 500 ? list.sublist(0, 500) : list;
    localHistory = trimmed;
    GlobalData().localHistoryList = trimmed;
  }

  static void mergeLocalHistory(List<Map> incoming) {
    // 统一按视频归并，避免 bvid / av{aid} 分裂；进度取优，禁止差进度覆盖已看完
    final byBvid = <String, Map>{};
    final byAid = <String, Map>{};

    void indexPut(Map e) {
      final b = e['bvid']?.toString();
      final a = e['aid'];
      final aidKey = a == null ? null : '$a';
      Map? prev;
      if (b != null && b.isNotEmpty) prev = byBvid[b];
      if (prev == null && aidKey != null) prev = byAid[aidKey];

      if (prev == null) {
        final m = Map<String, dynamic>.from(e);
        if (b != null && b.isNotEmpty) byBvid[b] = m;
        if (aidKey != null) byAid[aidKey] = m;
        return;
      }
      final merged = Map<String, dynamic>.from(prev);
      // 先铺旧再铺新字段，但 progress 单独取优
      final newProg = _asProgress(e['progress']);
      final oldProg = _asProgress(prev['progress']);
      for (final entry in e.entries) {
        if (entry.key == 'progress') continue;
        if (entry.value != null && '${entry.value}'.isNotEmpty) {
          merged[entry.key] = entry.value;
        }
      }
      merged['progress'] = _pickBetterProgress(oldProg, newProg);
      if (merged['progress'] is int && (merged['progress'] as int) < 0) {
        _setWatchStatus(
          'watched',
          aid: merged['aid'] is int
              ? merged['aid'] as int
              : int.tryParse('${merged['aid']}'),
          bvid: merged['bvid']?.toString(),
        );
      }
      final nb = merged['bvid']?.toString();
      final na = merged['aid'];
      if (nb != null && nb.isNotEmpty) byBvid[nb] = merged;
      if (na != null) byAid['$na'] = merged;
    }

    for (final e in localHistory) {
      indexPut(Map<String, dynamic>.from(e));
    }
    for (final e in incoming) {
      final b = e['bvid']?.toString();
      final a = e['aid'];
      if ((b == null || b.isEmpty) && a == null) continue;
      indexPut(Map<String, dynamic>.from(e));
    }

    final ordered = <Map>[];
    final seen = <String>{};
    void addUnique(Map e) {
      final b = e['bvid']?.toString();
      final a = e['aid'];
      if (b != null && b.isNotEmpty) {
        if (!seen.add(b)) return;
        if (a != null) seen.add('aid:$a');
      } else if (a != null) {
        if (!seen.add('aid:$a')) return;
      } else {
        return;
      }
      ordered.add(e);
    }

    for (final e in incoming) {
      final b = e['bvid']?.toString();
      final a = e['aid'];
      Map? m;
      if (b != null && b.isNotEmpty) m = byBvid[b];
      m ??= a != null ? byAid['$a'] : null;
      if (m != null) addUnique(m);
    }
    for (final m in {...byBvid.values, ...byAid.values}) {
      addUnique(m);
    }
    replaceLocalHistory(ordered);
  }

  static void replaceLocalLater(List<Map> list) {
    localLater = list;
    GlobalData().localLaterList = list;
  }

  static void mergeLocalLater(List<Map> incoming) {
    final map = <String, Map>{};
    for (final e in localLater) {
      final key = e['bvid'] as String? ?? 'av${e['aid']}';
      map[key] = e;
    }
    for (final e in incoming) {
      final key = e['bvid'] as String? ?? 'av${e['aid']}';
      if (key == 'avnull' || key == 'av') continue;
      map[key] = {...?map[key], ...e};
    }
    final ordered = <Map>[];
    final seen = <String>{};
    for (final e in incoming) {
      final key = e['bvid'] as String? ?? 'av${e['aid']}';
      if (key == 'avnull' || key == 'av' || !seen.add(key)) continue;
      ordered.add(map[key]!);
    }
    for (final e in localLater) {
      final key = e['bvid'] as String? ?? 'av${e['aid']}';
      if (seen.add(key)) ordered.add(e);
    }
    replaceLocalLater(ordered);
  }



  static void replaceLocalFollows(List<Map> list) {
    localFollows = list;
    GlobalData().localFollowList = list;
    GlobalData().localFollowMids
      ..clear()
      ..addAll({
        for (final e in list)
          if (e['mid'] is int) e['mid'] as int
          else int.tryParse('${e['mid']}') ?? 0,
      }..remove(0));
  }

  static void mergeLocalFollows(List<Map> incoming) {
    final map = <int, Map>{
      for (final e in localFollows)
        if (e['mid'] != null)
          (e['mid'] is int ? e['mid'] as int : int.tryParse('${e['mid']}') ?? 0): e,
    }..remove(0);
    for (final e in incoming) {
      final mid = e['mid'] is int ? e['mid'] as int : int.tryParse('${e['mid']}') ?? 0;
      if (mid == 0) continue;
      map[mid] = {
        'mid': mid,
        'name': e['name'] ?? map[mid]?['name'] ?? '',
        'face': e['face'] ?? map[mid]?['face'] ?? '',
      };
    }
    replaceLocalFollows(map.values.toList());
  }

  static void replaceLocalPlaylists(List<Map> list) {
    localPlaylists = list;
    GlobalData().localPlaylistList = list;
    GlobalData().localPlaylistIds
      ..clear()
      ..addAll({
        for (final e in list)
          if (e['mediaId'] is int) e['mediaId'] as int
          else int.tryParse('${e['mediaId']}') ?? 0,
      }..remove(0));
  }

  static void mergeLocalPlaylists(List<Map> incoming) {
    final map = <int, Map>{
      for (final e in localPlaylists)
        if (e['mediaId'] != null)
          (e['mediaId'] is int ? e['mediaId'] as int : int.tryParse('${e['mediaId']}') ?? 0): e,
    }..remove(0);
    for (final e in incoming) {
      final id = e['mediaId'] is int
          ? e['mediaId'] as int
          : int.tryParse('${e['mediaId']}') ?? 0;
      if (id == 0) continue;
      final old = map[id];
      map[id] = {
        'mediaId': id,
        'title': e['title'] ?? old?['title'] ?? '',
        'cover': e['cover'] ?? old?['cover'] ?? '',
        'mediaCount': e['mediaCount'] ?? old?['mediaCount'] ?? 0,
        'upperName': e['upperName'] ?? old?['upperName'] ?? '',
      };
    }
    replaceLocalPlaylists(map.values.toList());
  }






  static MemberTabType get memberTab =>
      MemberTabType.values[_setting.get(
        SettingBoxKey.memberTab,
        defaultValue: 0,
      )];

  static int get _themeTypeInt => _setting.get(
    SettingBoxKey.themeMode,
    defaultValue: ThemeType.system.index,
  );

  static ThemeType get themeType => ThemeType.values[_themeTypeInt];

  static ThemeMode get themeMode => switch (_themeTypeInt) {
    0 => ThemeMode.light,
    1 => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static List<double> get springDescription => List<double>.from(
    _setting.get(SettingBoxKey.springDescription) ??
        // duration: 0.3, bounce: 0.0
        const [1.0, 438.64908449286037, 41.88790204786391],
  );
  //   [0.5, 100.0, 2.2 * math.sqrt(50)], // [mass, stiffness, damping]

  static List<double> get speedList => List<double>.from(
    _video.get(
      VideoBoxKey.speedsList,
      defaultValue: const [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0],
    ),
  );

  static List<Pair<SegmentType, SkipType>> get blockSettings {
    final list = _setting.get(SettingBoxKey.blockSettings) as List?;
    if (list == null || list.length > SegmentType.values.length) {
      return SegmentType.values
          .map((i) => Pair(first: i, second: SkipType.skipOnce))
          .toList();
    }
    return SegmentType.values
        .map(
          (item) => Pair<SegmentType, SkipType>(
            first: item,
            second: item.index < list.length
                ? .values[list[item.index]]
                : .skipOnce,
          ),
        )
        .toList();
  }

  static List<Color> get blockColor {
    final list = _setting.get(SettingBoxKey.blockColor) as List?;
    if (list == null || list.length != SegmentType.values.length) {
      return SegmentType.values.map((i) => i.color).toList();
    }
    return SegmentType.values.map(
      (item) {
        final String e = list[item.index];
        final color = e.isNotEmpty ? int.tryParse('FF$e', radix: 16) : null;
        return color != null ? Color(color) : item.color;
      },
    ).toList();
  }

  static bool get feedBackEnable =>
      _setting.get(SettingBoxKey.feedBackEnable, defaultValue: false);

  static int get picQuality =>
      _setting.get(SettingBoxKey.defaultPicQa, defaultValue: 10);

  static DynamicBadgeMode get dynamicBadgeType =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.dynamicBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static DynamicBadgeMode get msgBadgeMode =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.msgBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static Set<MsgUnReadType> get msgUnReadTypeV2 =>
      (_setting.get(SettingBoxKey.msgUnReadTypeV2) as List?)
          ?.map((index) => MsgUnReadType.values[index])
          .toSet() ??
      MsgUnReadType.values.toSet();

  static NavigationBarType get defaultHomePage =>
      NavigationBarType.values[defaultHomePageIndex];

  static int get defaultHomePageIndex => _setting.get(
    SettingBoxKey.defaultHomePage,
    defaultValue: NavigationBarType.home.index,
  );

  static int get previewQ =>
      _setting.get(SettingBoxKey.previewQuality, defaultValue: 100);

  static double get smallCardWidth =>
      _setting.get(SettingBoxKey.smallCardWidth, defaultValue: 240.0);

  static double get recommendCardWidth =>
      _setting.get(SettingBoxKey.recommendCardWidth, defaultValue: 240.0);

  static UpPanelPosition get upPanelPosition =>
      UpPanelPosition.values[_setting.get(
        SettingBoxKey.upPanelPosition,
        defaultValue: UpPanelPosition.leftFixed.index,
      )];

  static FullScreenMode get fullScreenMode {
    int? index = _setting.get(SettingBoxKey.fullScreenMode);
    if (index == null) {
      final FullScreenMode mode = horizontalScreen && DeviceUtils.isTablet
          ? .none
          : .auto;
      _setting.put(SettingBoxKey.fullScreenMode, mode.index);
      return mode;
    }
    return FullScreenMode.values[index];
  }

  static BtmProgressBehavior get btmProgressBehavior =>
      BtmProgressBehavior.values[_setting.get(
        SettingBoxKey.btmProgressBehavior,
        defaultValue: BtmProgressBehavior.alwaysShow.index,
      )];

  static SubtitlePrefType get subtitlePreferenceV2 =>
      SubtitlePrefType.values[_setting.get(
        SettingBoxKey.subtitlePreferenceV2,
        defaultValue: SubtitlePrefType.off.index,
      )];

  static bool get useRelativeSlide =>
      _setting.get(SettingBoxKey.useRelativeSlide, defaultValue: false);

  static int get sliderDuration =>
      _setting.get(SettingBoxKey.sliderDuration, defaultValue: 90);

  static int get defaultVideoQa => _setting.get(
    SettingBoxKey.defaultVideoQa,
    defaultValue: VideoQuality.super8k.code,
  );

  static int get defaultVideoQaCellular => _setting.get(
    SettingBoxKey.defaultVideoQaCellular,
    defaultValue: VideoQuality.high1080.code,
  );

  static int get defaultAudioQa => _setting.get(
    SettingBoxKey.defaultAudioQa,
    defaultValue: AudioQuality.hiRes.code,
  );

  static int get defaultAudioQaCellular => _setting.get(
    SettingBoxKey.defaultAudioQaCellular,
    defaultValue: AudioQuality.k192.code,
  );

  static List<VideoDecodeFormatType> get preferCodecs {
    final codecs = _setting.get(SettingBoxKey.preferCodecs);
    if (codecs is List) {
      return codecs.map((i) => VideoDecodeFormatType.values.byName(i)).toList();
    }
    return const <VideoDecodeFormatType>[.AVC, .AV1];
  }

  static List<VideoDecodeFormatType> get preferCodecsCellular {
    final codecs = _setting.get(SettingBoxKey.preferCodecsCellular);
    if (codecs is List) {
      return codecs.map((i) => VideoDecodeFormatType.values.byName(i)).toList();
    }
    return preferCodecs;
  }

  static String get hardwareDecoding => _setting.get(
    SettingBoxKey.hardwareDecoding,
    defaultValue: HwDecType.kHwdec,
  );

  static String get videoSync =>
      _setting.get(SettingBoxKey.videoSync, defaultValue: 'display-resample');

  static String get autosync => _setting.get(
    SettingBoxKey.autosync,
    defaultValue: Platform.isAndroid ? '30' : '0',
  );

  static CDNService get defaultCDNService {
    if (_setting.get(SettingBoxKey.CDNService) case final String cdnName) {
      return CDNService.values.byName(cdnName);
    }
    return CDNService.backupUrl;
  }

  static String get banWordForRecommend =>
      _setting.get(SettingBoxKey.banWordForRecommend, defaultValue: '');

  static String get banWordForReply =>
      _setting.get(SettingBoxKey.banWordForReply, defaultValue: '');

  static String get banWordForZone =>
      _setting.get(SettingBoxKey.banWordForZone, defaultValue: '');

  static bool get appRcmd =>
      _setting.get(SettingBoxKey.appRcmd, defaultValue: true);

  /// 首页推荐来源。新键优先，旧版本只存了 [appRcmd] 布尔值，按原语义映射。
  static RcmdSource get rcmdSource {
    final index = _setting.get(
      SettingBoxKey.rcmdSource,
      defaultValue: -1,
    );
    if (index >= 0 && index < RcmdSource.values.length) {
      return RcmdSource.values[index];
    }
    return appRcmd ? RcmdSource.app : RcmdSource.web;
  }

  static String get systemProxyHost =>
      _setting.get(SettingBoxKey.systemProxyHost, defaultValue: '');

  static String get systemProxyPort =>
      _setting.get(SettingBoxKey.systemProxyPort, defaultValue: '');

  static DynamicsTabType get defaultDynamicType =>
      DynamicsTabType.values[defaultDynamicTypeIndex];

  static int get defaultDynamicTypeIndex => _setting.get(
    SettingBoxKey.defaultDynamicType,
    defaultValue: DynamicsTabType.all.index,
  );

  static bool get showDynInteraction =>
      _setting.get(SettingBoxKey.showDynInteraction, defaultValue: true);

  static double get blockLimit =>
      _setting.get(SettingBoxKey.blockLimit, defaultValue: 0.0);

  static double get refreshDisplacement => _setting.get(
    SettingBoxKey.refreshDisplacement,
    defaultValue: PlatformUtils.isMobile ? 20.0 : 40.0,
  );

  static String get blockUserID {
    String? blockUserID = _setting.get(SettingBoxKey.blockUserID);
    if (blockUserID == null || blockUserID.isEmpty) {
      blockUserID = Digest(
        List.generate(16, (_) => Utils.random.nextInt(256)),
      ).toString();
      _setting.put(SettingBoxKey.blockUserID, blockUserID);
    }
    return blockUserID;
  }

  static bool get blockToast =>
      _setting.get(SettingBoxKey.blockToast, defaultValue: true);

  static String get blockServer => _setting.get(
    SettingBoxKey.blockServer,
    defaultValue: SponsorBlockApi.server,
  );

  static bool get blockTrack =>
      _setting.get(SettingBoxKey.blockTrack, defaultValue: !kDebugMode);

  static bool get checkDynamic =>
      _setting.get(SettingBoxKey.checkDynamic, defaultValue: true);

  static int get dynamicPeriod =>
      _setting.get(SettingBoxKey.dynamicPeriod, defaultValue: 5);

  static FlexSchemeVariant get schemeVariant =>
      FlexSchemeVariant.values[_setting.get(
        SettingBoxKey.schemeVariant,
        defaultValue: FlexSchemeVariant.material3Legacy.index,
      )];

  static double get danmakuFontScaleFS => _setting.get(
    SettingBoxKey.danmakuFontScaleFS,
    defaultValue: PlatformUtils.isMobile ? 1.2 : 1.7,
  );

  static bool get danmakuMassiveMode =>
      _setting.get(SettingBoxKey.danmakuMassiveMode, defaultValue: false);

  static bool get danmakuFixedV =>
      _setting.get(SettingBoxKey.danmakuFixedV, defaultValue: false);

  static bool get danmakuStatic2Scroll =>
      _setting.get(SettingBoxKey.danmakuStatic2Scroll, defaultValue: false);

  static double get subtitleFontScale =>
      _setting.get(SettingBoxKey.subtitleFontScale, defaultValue: 1.0);

  static double get subtitleFontScaleFS =>
      _setting.get(SettingBoxKey.subtitleFontScaleFS, defaultValue: 1.5);

  static bool get showViewPoints =>
      _setting.get(SettingBoxKey.showViewPoints, defaultValue: true);

  static bool get showRelatedVideo =>
      _setting.get(SettingBoxKey.showRelatedVideo, defaultValue: true);

  static bool get showVideoReply =>
      _setting.get(SettingBoxKey.showVideoReply, defaultValue: true);

  static bool get showBangumiReply =>
      _setting.get(SettingBoxKey.showBangumiReply, defaultValue: true);

  static bool get alwaysExpandIntroPanel =>
      _setting.get(SettingBoxKey.alwaysExpandIntroPanel, defaultValue: false);

  static bool get expandIntroPanelH =>
      _setting.get(SettingBoxKey.expandIntroPanelH, defaultValue: false);

  static bool get horizontalSeasonPanel => _setting.get(
    SettingBoxKey.horizontalSeasonPanel,
    defaultValue: horizontalScreen,
  );

  static bool get horizontalMemberPage => _setting.get(
    SettingBoxKey.horizontalMemberPage,
    defaultValue: horizontalScreen,
  );

  static int? get replyLengthLimit {
    int length = _setting.get(SettingBoxKey.replyLengthLimit, defaultValue: 6);
    if (length <= 0) {
      return null;
    }
    return length;
  }

  static int get defaultPicQa =>
      _setting.get(SettingBoxKey.defaultPicQa, defaultValue: 10);

  static double get danmakuLineHeight =>
      _setting.get(SettingBoxKey.danmakuLineHeight, defaultValue: 1.6);

  static bool get showArgueMsg =>
      _setting.get(SettingBoxKey.showArgueMsg, defaultValue: true);

  static bool get reverseFromFirst =>
      _setting.get(SettingBoxKey.reverseFromFirst, defaultValue: true);

  static int get subtitlePaddingH =>
      _setting.get(SettingBoxKey.subtitlePaddingH, defaultValue: 24);

  static int get subtitlePaddingB =>
      _setting.get(SettingBoxKey.subtitlePaddingB, defaultValue: 24);

  static double get subtitleBgOpacity =>
      _setting.get(SettingBoxKey.subtitleBgOpacity, defaultValue: 0.67);

  static double get subtitleStrokeWidth =>
      _setting.get(SettingBoxKey.subtitleStrokeWidth, defaultValue: 2.0);

  static int get subtitleFontWeight =>
      _setting.get(SettingBoxKey.subtitleFontWeight, defaultValue: 5);

  static bool get badCertificateCallback =>
      _setting.get(SettingBoxKey.badCertificateCallback, defaultValue: false);

  static bool get continuePlayingPart =>
      _setting.get(SettingBoxKey.continuePlayingPart, defaultValue: true);

  static bool get cdnSpeedTest =>
      _setting.get(SettingBoxKey.cdnSpeedTest, defaultValue: true);

  static bool get autoUpdate =>
      _setting.get(SettingBoxKey.autoUpdate, defaultValue: true);

  static bool get horizontalPreview =>
      _setting.get(SettingBoxKey.horizontalPreview, defaultValue: false);

  static bool get openInBrowser =>
      _setting.get(SettingBoxKey.openInBrowser, defaultValue: false);

  static bool get savedRcmdTip =>
      _setting.get(SettingBoxKey.savedRcmdTip, defaultValue: true);

  static bool get showVipDanmaku =>
      _setting.get(SettingBoxKey.showVipDanmaku, defaultValue: true);

  static bool get mergeDanmaku =>
      _setting.get(SettingBoxKey.mergeDanmaku, defaultValue: false);

  static bool get showHotRcmd =>
      _setting.get(SettingBoxKey.showHotRcmd, defaultValue: false);

  static String get audioNormalization =>
      _setting.get(SettingBoxKey.audioNormalization, defaultValue: '0');

  static String get fallbackNormalization =>
      _setting.get(SettingBoxKey.fallbackNormalization, defaultValue: '0');

  static SuperResolutionType get superResolutionType {
    SuperResolutionType? superResolutionType;
    final index = _setting.get(SettingBoxKey.superResolutionType);
    if (index != null) {
      superResolutionType = SuperResolutionType.values.elementAtOrNull(index);
    }
    return superResolutionType ?? SuperResolutionType.disable;
  }

  static bool get preInitPlayer =>
      _setting.get(SettingBoxKey.preInitPlayer, defaultValue: false);

  static bool get mainTabBarView =>
      _setting.get(SettingBoxKey.mainTabBarView, defaultValue: false);

  static bool get searchSuggestion =>
      _setting.get(SettingBoxKey.searchSuggestion, defaultValue: true);

  static bool get showDecorate =>
      _setting.get(SettingBoxKey.showDecorate, defaultValue: true);

  static bool get showMedal =>
      _setting.get(SettingBoxKey.showMedal, defaultValue: true);

  static bool get enableLivePhoto =>
      _setting.get(SettingBoxKey.enableLivePhoto, defaultValue: true);

  static bool get showSeekPreview =>
      _setting.get(SettingBoxKey.showSeekPreview, defaultValue: true);

  static bool get showDmChart =>
      _setting.get(SettingBoxKey.showDmChart, defaultValue: false);

  static bool get enableCommAntifraud =>
      _setting.get(SettingBoxKey.enableCommAntifraud, defaultValue: false);

  static bool get biliSendCommAntifraud =>
      Platform.isAndroid &&
      _setting.get(SettingBoxKey.biliSendCommAntifraud, defaultValue: false);

  static bool get enableCreateDynAntifraud =>
      _setting.get(SettingBoxKey.enableCreateDynAntifraud, defaultValue: false);

  static bool get coinWithLike =>
      _setting.get(SettingBoxKey.coinWithLike, defaultValue: false);

  static bool get isPureBlackTheme =>
      _setting.get(SettingBoxKey.isPureBlackTheme, defaultValue: false);

  static bool get antiGoodsDyn =>
      _setting.get(SettingBoxKey.antiGoodsDyn, defaultValue: false);

  static bool get antiGoodsReply =>
      _setting.get(SettingBoxKey.antiGoodsReply, defaultValue: false);

  static bool get expandDynLivePanel =>
      _setting.get(SettingBoxKey.expandDynLivePanel, defaultValue: false);

  static bool get slideDismissReplyPage => _setting.get(
    SettingBoxKey.slideDismissReplyPage,
    defaultValue: Platform.isIOS,
  );

  static bool get showFSActionItem =>
      _setting.get(SettingBoxKey.showFSActionItem, defaultValue: true);

  static bool get enableShrinkVideoSize =>
      _setting.get(SettingBoxKey.enableShrinkVideoSize, defaultValue: true);

  static bool get showDynActionBar =>
      _setting.get(SettingBoxKey.showDynActionBar, defaultValue: true);

  static bool get darkVideoPage =>
      _setting.get(SettingBoxKey.darkVideoPage, defaultValue: false);

  static bool get enableSlideVolumeBrightness => _setting.get(
    SettingBoxKey.enableSlideVolumeBrightness,
    defaultValue: true,
  );

  static bool get enableScrollVolume =>
      _setting.get(SettingBoxKey.enableScrollVolume, defaultValue: true);

  static bool get enableSlideFS =>
      _setting.get(SettingBoxKey.enableSlideFS, defaultValue: true);

  static int get retryCount =>
      _setting.get(SettingBoxKey.retryCount, defaultValue: 2);

  static int get retryDelay =>
      _setting.get(SettingBoxKey.retryDelay, defaultValue: 500);

  static int get liveQuality => _setting.get(
    SettingBoxKey.liveQuality,
    defaultValue: LiveQuality.origin.code,
  );

  static int get liveQualityCellular => _setting.get(
    SettingBoxKey.liveQualityCellular,
    defaultValue: LiveQuality.superHD.code,
  );

  static FontWeight get appFontWeight {
    // TODO: remove next 2 version
    const appFontWeightV1 = 'appFontWeight';
    final int? valV1 = _setting.get(appFontWeightV1);
    if (valV1 != null) {
      _setting.delete(appFontWeightV1);
      if (valV1 == -1) {
        return .normal;
      } else {
        _setting.put(SettingBoxKey.appFontWeightV2, valV1);
        return .values[valV1];
      }
    }

    final int? val = _setting.get(SettingBoxKey.appFontWeightV2);
    if (val == null) {
      return .normal;
    }
    return .values[val];
  }

  static bool get enableDragSubtitle =>
      _setting.get(SettingBoxKey.enableDragSubtitle, defaultValue: false);

  static int get fastForBackwardDuration =>
      _setting.get(SettingBoxKey.fastForBackwardDuration, defaultValue: 10);

  static bool get recordSearchHistory =>
      _setting.get(SettingBoxKey.recordSearchHistory, defaultValue: true);

  static String get webdavUri =>
      _setting.get(SettingBoxKey.webdavUri, defaultValue: '');

  static String get webdavUsername =>
      _setting.get(SettingBoxKey.webdavUsername, defaultValue: '');

  static String get webdavPassword =>
      _setting.get(SettingBoxKey.webdavPassword, defaultValue: '');

  static String get webdavDirectory =>
      _setting.get(SettingBoxKey.webdavDirectory, defaultValue: '/');

  static bool get showPgcTimeline =>
      _setting.get(SettingBoxKey.showPgcTimeline, defaultValue: true);

  static num get maxCacheSize =>
      _setting.get(SettingBoxKey.maxCacheSize) ?? 1 << 30;

  static bool get optTabletNav =>
      _setting.get(SettingBoxKey.optTabletNav, defaultValue: true);

  static bool get horizontalScreen {
    bool? horizontalScreen = _setting.get(SettingBoxKey.horizontalScreen);
    if (horizontalScreen == null) {
      final isTablet = DeviceUtils.isTablet;
      _setting.put(SettingBoxKey.horizontalScreen, isTablet);
      return isTablet;
    }
    return horizontalScreen;
  }

  static String get banWordForDyn =>
      _setting.get(SettingBoxKey.banWordForDyn, defaultValue: '');

  static bool get enableLog =>
      _setting.get(SettingBoxKey.enableLog, defaultValue: true);

  static bool get disableAudioCDN =>
      _setting.get(SettingBoxKey.disableAudioCDN, defaultValue: false);

  static int get minDurationForRcmd =>
      _setting.get(SettingBoxKey.minDurationForRcmd, defaultValue: 0);

  static int get minPlayForRcmd =>
      _setting.get(SettingBoxKey.minPlayForRcmd, defaultValue: 0);

  static int get minLikeRatioForRecommend =>
      _setting.get(SettingBoxKey.minLikeRatioForRecommend, defaultValue: 0);

  static bool get exemptFilterForFollowed =>
      _setting.get(SettingBoxKey.exemptFilterForFollowed, defaultValue: true);

  static bool get applyFilterToRelatedVideos => _setting.get(
    SettingBoxKey.applyFilterToRelatedVideos,
    defaultValue: true,
  );

  static bool get enableBackgroundPlay =>
      _setting.get(SettingBoxKey.enableBackgroundPlay, defaultValue: true);

  static bool get disableLikeMsg =>
      _setting.get(SettingBoxKey.disableLikeMsg, defaultValue: false);

  static bool get enableWordRe =>
      _setting.get(SettingBoxKey.enableWordRe, defaultValue: false);

  static bool get autoExitFullscreen =>
      _setting.get(SettingBoxKey.enableAutoExit, defaultValue: true);

  static bool get autoPlayEnable =>
      _setting.get(SettingBoxKey.autoPlayEnable, defaultValue: false);

  static bool get pipNoDanmaku =>
      _setting.get(SettingBoxKey.pipNoDanmaku, defaultValue: false);

  static bool get enableVerticalExpand =>
      _setting.get(SettingBoxKey.enableVerticalExpand, defaultValue: false);

  static double get defaultTextScale =>
      _setting.get(SettingBoxKey.defaultTextScale, defaultValue: 1.0);

  static double get uiScale =>
      _setting.get(SettingBoxKey.uiScale, defaultValue: 1.0);

  static bool get dynamicsWaterfallFlow => _setting.get(
    SettingBoxKey.dynamicsWaterfallFlow,
    defaultValue: horizontalScreen,
  );

  static bool get hideTopBar => _setting.get(
    SettingBoxKey.hideTopBar,
    defaultValue: PlatformUtils.isMobile,
  );

  static bool get hideBottomBar => _setting.get(
    SettingBoxKey.hideBottomBar,
    defaultValue: PlatformUtils.isMobile,
  );

  static BarHideType get barHideType =>
      BarHideType.values[_setting.get(
        SettingBoxKey.barHideType,
        defaultValue: BarHideType.sync.index,
      )];

  static bool get enableSearchWord =>
      _setting.get(SettingBoxKey.enableSearchWord, defaultValue: false);

  static bool get useSideBar =>
      _setting.get(SettingBoxKey.useSideBar, defaultValue: false);

  static bool get hideSideBarLabel =>
      _setting.get(SettingBoxKey.hideSideBarLabel, defaultValue: false);

  static bool get dynamicsShowAllFollowedUp => _setting.get(
    SettingBoxKey.dynamicsShowAllFollowedUp,
    defaultValue: false,
  );

  static bool get enableShowDanmaku =>
      _setting.get(SettingBoxKey.enableShowDanmaku, defaultValue: true);

  static bool get enableShowLiveDanmaku =>
      _setting.get(SettingBoxKey.enableShowLiveDanmaku, defaultValue: true);

  static bool get enableQuickFav =>
      _setting.get(SettingBoxKey.enableQuickFav, defaultValue: false);

  static bool get p1080 =>
      _setting.get(SettingBoxKey.p1080, defaultValue: true);

  static int get customColor =>
      _setting.get(SettingBoxKey.customColor, defaultValue: 0);

  static bool get dynamicColor =>
      !Platform.isIOS &&
      _setting.get(SettingBoxKey.dynamicColor, defaultValue: true);

  static bool get enableSystemProxy =>
      _setting.get(SettingBoxKey.enableSystemProxy, defaultValue: false);

  static bool get enableHttp2 =>
      _setting.get(SettingBoxKey.enableHttp2, defaultValue: false);

  static ReplySortType get replySortType =>
      ReplySortType.values[_setting.get(
        SettingBoxKey.replySortType,
        defaultValue: ReplySortType.hot.index,
      )];

  static ReplySortType get reply2SortType =>
      ReplySortType.values[_setting.get(
        SettingBoxKey.reply2SortType,
        defaultValue: ReplySortType.time.index,
      )];

  static DynamicBadgeMode get dynamicBadgeMode =>
      DynamicBadgeMode.values[_setting.get(
        SettingBoxKey.dynamicBadgeMode,
        defaultValue: DynamicBadgeMode.number.index,
      )];

  static bool get enableMYBar =>
      _setting.get(SettingBoxKey.enableMYBar, defaultValue: true);

  static Transition get pageTransition =>
      Transition.values[_setting.get(
        SettingBoxKey.pageTransition,
        defaultValue: Transition.native.index,
      )];

  static bool get enableQuickDouble =>
      _setting.get(SettingBoxKey.enableQuickDouble, defaultValue: true);

  static bool get fullScreenGestureReverse =>
      _setting.get(SettingBoxKey.fullScreenGestureReverse, defaultValue: false);

  static bool get autoPiP =>
      _setting.get(SettingBoxKey.autoPiP, defaultValue: false);

  static bool get enableSponsorBlock =>
      _setting.get(SettingBoxKey.enableSponsorBlock, defaultValue: false);

  static bool get enableHA =>
      _setting.get(SettingBoxKey.enableHA, defaultValue: true);

  static Set<int> get danmakuBlockType => Set<int>.from(
    _setting.get(SettingBoxKey.danmakuBlockType, defaultValue: const <int>{}),
  );

  static int get danmakuWeight =>
      _setting.get(SettingBoxKey.danmakuWeight, defaultValue: 0);

  static double get danmakuShowArea =>
      _setting.get(SettingBoxKey.danmakuShowArea, defaultValue: 0.5);

  static double get danmakuOpacity =>
      _setting.get(SettingBoxKey.danmakuOpacity, defaultValue: 1.0);

  static double get danmakuFontScale => _setting.get(
    SettingBoxKey.danmakuFontScale,
    defaultValue: PlatformUtils.isMobile ? 1.0 : 1.4,
  );

  static double get danmakuDuration =>
      _setting.get(SettingBoxKey.danmakuDuration, defaultValue: 7.0);

  static double get danmakuStaticDuration =>
      _setting.get(SettingBoxKey.danmakuStaticDuration, defaultValue: 4.0);

  static double get danmakuStrokeWidth => _setting.get(
    SettingBoxKey.danmakuStrokeWidth,
    defaultValue: PlatformUtils.isMobile ? 1.5 : 2.5,
  );

  static int get danmakuFontWeight => _setting.get(
    SettingBoxKey.danmakuFontWeight,
    defaultValue: PlatformUtils.isMobile ? 5 : 6,
  );

  static bool get enableLongShowControl =>
      _setting.get(SettingBoxKey.enableLongShowControl, defaultValue: false);

  static double get bufferSize =>
      _setting.get(SettingBoxKey.bufferSize, defaultValue: 4.0);

  static double get bufferSec =>
      _setting.get(SettingBoxKey.bufferSec, defaultValue: 16.0);

  /// 直播流前向缓冲区大小（MB），0 表示跟随 [bufferSize] 的两倍
  static double get liveBufferSize =>
      _setting.get(SettingBoxKey.liveBufferSize, defaultValue: 0.0);

  /// 直播流缓冲时长上限（s），0 表示不限制
  static double get liveBufferSec =>
      _setting.get(SettingBoxKey.liveBufferSec, defaultValue: 0.0);

  static Map<String, String> initBuffer([double playbackSpeed = 1.0]) {
    final bufSec = Pref.bufferSec * playbackSpeed;
    final bufSiz = (Pref.bufferSize * 0x100000).toStringAsFixed(0);
    return {
      'cache': 'yes',
      'cache-secs': bufSec.toStringAsFixed(3),
      'demuxer-hysteresis-secs': (bufSec / 1.5).toStringAsFixed(3),
      'demuxer-max-bytes': bufSiz,
      'demuxer-max-back-bytes': bufSiz,
    };
  }

  static Map<String, String> initLiveBuffer() {
    final liveBufMb = liveBufferSize;
    final effectiveSizeMb = liveBufMb > 0 ? liveBufMb : bufferSize * 2;
    final buffer = {
      'cache': 'yes',
      'demuxer-max-bytes': (effectiveSizeMb * 0x100000).toStringAsFixed(0),
      'demuxer-max-back-bytes': '0',
    };
    final sec = Pref.liveBufferSec;
    if (sec > 0) {
      buffer['cache-secs'] = sec.toStringAsFixed(3);
      buffer['demuxer-hysteresis-secs'] = (sec / 1.5).toStringAsFixed(3);
    }
    return buffer;
  }

  static String get audioOutput => _setting.get(
    SettingBoxKey.audioOutput,
    defaultValue: AudioOutput.defaultValue,
  );

  static bool get enableAi =>
      _setting.get(SettingBoxKey.enableAi, defaultValue: false);

  static bool get enableOnlineTotal =>
      _setting.get(SettingBoxKey.enableOnlineTotal, defaultValue: false);

  static bool get autoEnterFullScreen =>
      _setting.get(SettingBoxKey.enableAutoEnter, defaultValue: false);

  static bool get enableAutoLongPressSpeed =>
      _setting.get(SettingBoxKey.enableAutoLongPressSpeed, defaultValue: false);

  static double get playSpeedDefault =>
      _video.get(VideoBoxKey.playSpeedDefault, defaultValue: 1.0);

  static double get longPressSpeedDefault =>
      _video.get(VideoBoxKey.longPressSpeedDefault, defaultValue: 3.0);

  static bool get defaultShowComment =>
      _setting.get(SettingBoxKey.defaultShowComment, defaultValue: false);

  static bool get enableTrending =>
      _setting.get(SettingBoxKey.enableHotKey, defaultValue: true);

  static bool get enableSearchRcmd =>
      _setting.get(SettingBoxKey.enableSearchRcmd, defaultValue: true);

  static bool get enableSaveLastData =>
      _setting.get(SettingBoxKey.enableSaveLastData, defaultValue: true);

  static double get defaultToastOp =>
      _setting.get(SettingBoxKey.defaultToastOp, defaultValue: 1.0);

  static PlayRepeat get playRepeat =>
      PlayRepeat.values[_video.get(
        VideoBoxKey.playRepeat,
        defaultValue: PlayRepeat.pause.index,
      )];

  static int get cacheVideoFit =>
      _video.get(VideoBoxKey.cacheVideoFit, defaultValue: 1);

  static bool get continuePlayInBackground =>
      _setting.get(SettingBoxKey.continuePlayInBackground, defaultValue: false);

  static bool get directExitOnBack =>
      _setting.get(SettingBoxKey.directExitOnBack, defaultValue: false);

  static bool get historyPause =>
      _localCache.get(LocalCacheKey.historyPause, defaultValue: false);

  static int? get quickFavId => _setting.get(SettingBoxKey.quickFavId);

  static bool get tempPlayerConf =>
      _setting.get(SettingBoxKey.tempPlayerConf, defaultValue: false);

  static Color? get reduceLuxColor {
    final int? color = _setting.get(SettingBoxKey.reduceLuxColor);
    if (color != null && color != 0xFFFFFFFF) {
      return Color(color);
    }
    return null;
  }

  static bool get showFsScreenshotBtn =>
      _setting.get(SettingBoxKey.showFsScreenshotBtn, defaultValue: true);

  static bool get showFsLockBtn =>
      _setting.get(SettingBoxKey.showFsLockBtn, defaultValue: true);

  static bool get silentDownImg =>
      _setting.get(SettingBoxKey.silentDownImg, defaultValue: false);

  static String get buvid {
    String? value = _setting.get(SettingBoxKey.buvid);
    if (value != null) return value;

    value = _localCache.get(SettingBoxKey.buvid);
    if (value != null) {
      _setting.put(SettingBoxKey.buvid, value);
      _localCache.delete(SettingBoxKey.buvid);
    } else {
      value = LoginUtils.generateBuvid();
      GStorage.setting.put(SettingBoxKey.buvid, value);
    }

    return value;
  }

  static bool get showMemberShop =>
      _setting.get(SettingBoxKey.showMemberShop, defaultValue: false);

  static SuperChatType get superChatType =>
      SuperChatType.values[_setting.get(
        SettingBoxKey.superChatType,
        defaultValue: SuperChatType.valid.index,
      )];

  static double get fullScreenSCWidth => _setting.get(
    SettingBoxKey.fullScreenSCWidth,
    defaultValue: kFullScreenSCWidth,
  );

  static bool get enableFullScreenSC =>
      _setting.get(SettingBoxKey.enableFullScreenSC, defaultValue: true);

  static double get fullScreenSCOpacity =>
      _setting.get(SettingBoxKey.fullScreenSCOpacity, defaultValue: 1.0);

  static double get fullScreenSCScale =>
      _setting.get(SettingBoxKey.fullScreenSCScale, defaultValue: 1.0);

  static bool get minimizeOnExit =>
      _setting.get(SettingBoxKey.minimizeOnExit, defaultValue: true);

  static Size get windowSize {
    final List<double>? size = (_setting.get(SettingBoxKey.windowSize) as List?)
        ?.fromCast<double>();
    return size == null ? const Size(1180.0, 720.0) : Size(size[0], size[1]);
  }

  static List<double>? get windowPosition =>
      (_setting.get(SettingBoxKey.windowPosition) as List?)?.fromCast<double>();

  static bool get isWindowMaximized =>
      _setting.get(SettingBoxKey.isWindowMaximized, defaultValue: false);

  static bool get keyboardControl =>
      _setting.get(SettingBoxKey.keyboardControl, defaultValue: true);

  static bool get pauseOnMinimize =>
      _setting.get(SettingBoxKey.pauseOnMinimize, defaultValue: false);

  static bool get showWindowTitleBar =>
      _setting.get(SettingBoxKey.showWindowTitleBar, defaultValue: true);

  static double get desktopVolume =>
      _setting.get(SettingBoxKey.desktopVolume, defaultValue: 1.0);

  static SkipType get pgcSkipType =>
      SkipType.values[_setting.get(SettingBoxKey.pgcSkipType) ??
          SkipType.skipOnce.index];

  static PlayRepeat get audioPlayMode =>
      PlayRepeat.values[_setting.get(SettingBoxKey.audioPlayMode) ??
          PlayRepeat.listOrder.index];

  static bool get enablePlayAll =>
      _setting.get(SettingBoxKey.enablePlayAll, defaultValue: true);

  static bool get enableTapDm =>
      _setting.get(SettingBoxKey.enableTapDm, defaultValue: true);

  static bool get enableTwoFingerDoubleTapDm => _setting.get(
    SettingBoxKey.enableTwoFingerDoubleTapDm,
    defaultValue: true,
  );

  static bool get showTrayIcon =>
      _setting.get(SettingBoxKey.showTrayIcon, defaultValue: true);

  static bool get setSystemBrightness =>
      _setting.get(SettingBoxKey.setSystemBrightness, defaultValue: false);

  static String? get downloadPath => _setting.get(SettingBoxKey.downloadPath);

  static String? get imageSavePath => _setting.get(SettingBoxKey.imageSavePath);

  static String? get liveCdnUrl => _setting.get(SettingBoxKey.liveCdnUrl);

  static bool get showBatteryLevel => _setting.get(
    SettingBoxKey.showBatteryLevel,
    defaultValue: PlatformUtils.isMobile,
  );

  static FollowOrderType get followOrderType =>
      FollowOrderType.values[_setting.get(
        SettingBoxKey.followOrderType,
        defaultValue: FollowOrderType.def.index,
      )];

  static bool get enableImgMenu =>
      _setting.get(SettingBoxKey.enableImgMenu, defaultValue: false);

  static bool get showDynDispute =>
      _setting.get(SettingBoxKey.showDynDispute, defaultValue: false);

  static double get touchSlopH => _setting.get(
    SettingBoxKey.touchSlopH,
    defaultValue: deviceTouchSlop + 6.0,
  );

  static bool get saveReply =>
      _setting.get(SettingBoxKey.saveReply, defaultValue: true);

  static bool get floatingNavBar =>
      _setting.get(SettingBoxKey.floatingNavBar, defaultValue: false);

  static bool get removeSafeArea =>
      _setting.get(SettingBoxKey.removeSafeArea, defaultValue: false);

  static int get angleDegrees =>
      _setting.get(SettingBoxKey.angleDegrees, defaultValue: 30);

  static double get playerVolume => // mobile
      _setting.get(SettingBoxKey.playerVolume, defaultValue: 100.0);

  static double get maxVolume => // desktop
      _setting.get(SettingBoxKey.maxVolume, defaultValue: 2.0);

  static List? get liveStream => _setting.get(SettingBoxKey.liveStream);

  static bool get enableDocProvider =>
      _setting.get(SettingBoxKey.enableDocProvider, defaultValue: false);

  static bool get enableEmoteTooltip =>
      _setting.get(SettingBoxKey.enableEmoteTooltip, defaultValue: false);

  static Set<MineTabType> get mineTabs =>
      (_setting.get(SettingBoxKey.mineTabs) as List?)
          ?.map<MineTabType>((index) => .values[index])
          .toSet() ??
      MineTabType.kDefault;

  static bool get blockAtOnlyReply =>
      _setting.get(SettingBoxKey.blockAtOnlyReply, defaultValue: false);

  static int? get blockReplyAtCount =>
      _setting.get(SettingBoxKey.blockReplyAtCount);

  static bool get filterIntro =>
      _setting.get(SettingBoxKey.filterIntro, defaultValue: false);

  static int get foldDepth =>
      _setting.get(SettingBoxKey.foldDepth, defaultValue: 0);

  static bool get showRefreshFAB =>
      _setting.get(SettingBoxKey.showRefreshFAB, defaultValue: true);

  static bool get cachePlayInfo =>
      _setting.get(SettingBoxKey.cachePlayInfo, defaultValue: true);

  static bool get autoWearMedal =>
      _setting.get(SettingBoxKey.autoWearMedal, defaultValue: false);
}

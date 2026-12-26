import 'package:PiliPlus/common/widgets/icon/custom_icons.dart';
import 'package:PiliPlus/models/common/enum_with_label.dart';
import 'package:PiliPlus/pages/dynamics/view.dart';
import 'package:PiliPlus/pages/local_follow/view.dart';
import 'package:PiliPlus/pages/local_season/view.dart';
import 'package:PiliPlus/pages/local_video_playlist/view.dart';
import 'package:PiliPlus/pages/home/view.dart';
import 'package:PiliPlus/pages/mine/view.dart';
import 'package:material_ui/material_ui.dart';

enum NavigationBarType implements EnumWithLabel {
  home(
    '首页',
    Icon(Icons.home_outlined),
    Icon(Icons.home),
    HomePage(),
  ),
  follow(
    '关注',
    Icon(Icons.favorite_border),
    Icon(Icons.favorite),
    LocalFollowPage(),
  ),
  dynamics(
    '动态',
    Icon(CustomIcons.motion_photos_on_outlined),
    Icon(CustomIcons.motion_photos_on),
    DynamicsPage(),
  ),
  mine(
    '我的',
    Icon(Icons.person_outline),
    Icon(Icons.person),
    MinePage(),
  ),
  season(
    '合集',
    Icon(Icons.video_library_outlined),
    Icon(Icons.video_library),
    LocalSeasonPage(),
  ),
  playlist(
    '播单',
    Icon(Icons.playlist_play_outlined),
    Icon(Icons.playlist_play),
    LocalVideoPlaylistPage(),
  ),
  ;

  @override
  final String label;
  final Icon icon;
  final Icon selectIcon;
  final Widget page;

  const NavigationBarType(this.label, this.icon, this.selectIcon, this.page);
}

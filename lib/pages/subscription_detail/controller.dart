import 'package:PiliPlus/http/fav.dart';
import 'package:PiliPlus/http/loading_state.dart';
import 'package:PiliPlus/models_new/sub/sub/list.dart';
import 'package:PiliPlus/models_new/sub/sub_detail/data.dart';
import 'package:PiliPlus/models_new/sub/sub_detail/media.dart';
import 'package:PiliPlus/pages/common/common_list_controller.dart';
import 'package:PiliPlus/pages/common/page_order/page_order_mixin.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';

class SubDetailController
    extends CommonListController<SubDetailData, SubDetailItemModel>
    with PageOrderMixin {
  late int id;
  String? heroTag;
  SubItemModel? subInfo;

  @override
  int get count => subInfo?.mediaCount ?? 0;

  @override
  int get ps => _ps;
  static const _ps = 20;

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    id = args['id'];
    subInfo = args['subInfo'];
    heroTag = args['heroTag'];

    if (count != 0) {
      updatePageOrderOnly(true);
      page = 1;
    }
    queryData();
  }


  @override
  bool customHandleResponse(bool isRefresh, Success<SubDetailData> response) {
    subInfo = response.response.info;
    var medias = response.response.medias;
    if (medias == null) {
      isEnd = true;
      if (isRefresh) loadingState.value = const Success(null);
      return true;
    }
    if (Pref.hideFavByKeywords) {
      medias = [
        for (final e in medias)
          if (!Pref.shouldHideByKeyword(e.title)) e,
      ];
    }
    String keyOf(SubDetailItemModel e) =>
        (e.bvid != null && e.bvid!.isNotEmpty) ? e.bvid! : 'id:${e.id}';

    if (isRefresh) {
      final seen = <String>{};
      final list = <SubDetailItemModel>[
        for (final e in medias)
          if (seen.add(keyOf(e))) e,
      ];
      checkIsEnd(list.length);
      if (list.isEmpty) isEnd = true;
      loadingState.value = Success(list);
    } else if (loadingState.value case Success(:final response)) {
      final list = response ?? <SubDetailItemModel>[];
      final seen = {for (final e in list) keyOf(e)};
      for (final e in medias) {
        if (seen.add(keyOf(e))) list.add(e);
      }
      checkIsEnd(list.length);
      loadingState
        ..value = Success(list)
        ..refresh();
    }
    return true;
  }

  @override
  List<SubDetailItemModel>? getDataList(SubDetailData response) {
    subInfo = response.info;
    final medias = response.medias;
    if (medias == null) return null;
    if (!Pref.hideFavByKeywords) return medias;
    return [
      for (final e in medias)
        if (!Pref.shouldHideByKeyword(e.title)) e,
    ];
  }

  @override
  void checkIsEnd(int length) {
    if (pageDesc) {
      if (page == 1) isEnd = true;
    } else {
      final count = subInfo?.mediaCount;
      if (count != null && length >= count) {
        isEnd = true;
      }
    }
  }

  @override
  Future<LoadingState<SubDetailData>> customGetData() => FavHttp.favSeasonList(
    id: id,
    ps: _ps,
    pn: page,
    pageDesc: pageDesc,
  );
}

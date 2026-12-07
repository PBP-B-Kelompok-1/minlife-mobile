import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';

class AnnouncementsRepository {
  AnnouncementsRepository(this._api);

  static const path = '/api/v1/announcements/';
  static const pageSize = 5;
  final ApiClient _api;

  String _detailPath(String id) => '$path${Uri.encodeComponent(id)}/';

  Future<AnnouncementPage> list({
    String query = '',
    AnnouncementSort sort = AnnouncementSort.newest,
    int page = 1,
  }) async => AnnouncementPage.fromJson(
    await _api.getJson(
      path,
      queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'sort': sort.name,
        'page': '$page',
        'page_size': '$pageSize',
      },
    ),
  );

  Future<Announcement> detail(String id) async =>
      Announcement.fromJson(await _api.getJson(_detailPath(id)));

  Future<AnnouncementCapabilities> capabilities() async =>
      AnnouncementCapabilities.fromJson(
        await _api.getJson('${path}capabilities/'),
      );
}

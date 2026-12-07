import 'package:minlife_mobile/app/api/api_client.dart';
import 'package:minlife_mobile/modules/announcements/models/announcement.dart';

class AnnouncementsRepository {
  AnnouncementsRepository(this._api, {this.sessionHeaders});

  static const path = '/api/v1/announcements/';
  static const pageSize = 5;
  final ApiClient _api;
  final Map<String, String> Function()? sessionHeaders;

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
        await _api.getJson(
          '${path}capabilities/',
          headers: sessionHeaders?.call(),
        ),
      );

  Future<Announcement> create(String title, String content) async =>
      Announcement.fromJson(
        await _api.postJson(
          path,
          headers: sessionHeaders?.call(),
          body: {'title': title, 'content': content},
        ),
      );

  Future<Announcement> update(String id, String title, String content) async =>
      Announcement.fromJson(
        await _api.patchJson(
          _detailPath(id),
          headers: sessionHeaders?.call(),
          body: {'title': title, 'content': content},
        ),
      );

  Future<void> delete(String id) async {
    await _api.deleteJson(_detailPath(id), headers: sessionHeaders?.call());
  }

  String get origin => _api.baseUri.origin;

  Future<void> subscribe(String installationId) =>
      _changeSubscription('subscribe', installationId);

  Future<void> unsubscribe(String installationId) =>
      _changeSubscription('unsubscribe', installationId);

  Future<void> _changeSubscription(String action, String installationId) async {
    await _api.postJson(
      '${path}notifications/$action/',
      headers: sessionHeaders?.call(),
      body: {'installation_id': installationId},
    );
  }
}

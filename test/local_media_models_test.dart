import 'package:flutter_test/flutter_test.dart';
import 'package:musicapp/models/local_video_model.dart';
import 'package:musicapp/models/playlist_model.dart';
import 'package:musicapp/provider/home_provider.dart';
import 'package:photo_manager/photo_manager.dart';

LocalVideoModel _fakeMedia({
  required String id,
  required LocalMediaType type,
  required DateTime date,
}) {
  return LocalVideoModel(
    id: id,
    title: id,
    folderName: 'Camera',
    type: type,
    durationMs: type == LocalMediaType.video ? 15000 : 0,
    width: 1920,
    height: 1080,
    dateAdded: date,
    dateModified: date,
    asset: AssetEntity(
      id: id,
      typeInt: type == LocalMediaType.video ? 2 : 1,
      width: 1920,
      height: 1080,
    ),
  );
}

void main() {
  group('Media date grouping & formatting', () {
    final now = DateTime(2026, 12, 13, 16, 0);

    test('formats Today, Yesterday, same-year and prior-year dates', () {
      expect(formatMediaSectionDate(DateTime(2026, 12, 13, 9, 0), now: now), 'Today');
      expect(formatMediaSectionDate(DateTime(2026, 12, 12, 22, 0), now: now), 'Yesterday');
      expect(formatMediaSectionDate(DateTime(2026, 12, 11, 14, 0), now: now), '11 Dec');
      expect(formatMediaSectionDate(DateTime(2026, 11, 28, 10, 0), now: now), '28 Nov');
      expect(formatMediaSectionDate(DateTime(2025, 12, 11, 10, 0), now: now), '11 Dec 2025');
    });

    test('groups items newest-first and computes dynamic count summaries', () {
      final items = [
        _fakeMedia(id: 'old', type: LocalMediaType.photo, date: DateTime(2025, 12, 11, 8, 0)),
        _fakeMedia(id: 'today_vid', type: LocalMediaType.video, date: DateTime(2026, 12, 13, 15, 0)),
        _fakeMedia(id: 'yest_pic', type: LocalMediaType.photo, date: DateTime(2026, 12, 12, 11, 0)),
        _fakeMedia(id: 'today_pic_1', type: LocalMediaType.photo, date: DateTime(2026, 12, 13, 12, 0)),
        _fakeMedia(id: 'today_pic_2', type: LocalMediaType.photo, date: DateTime(2026, 12, 13, 10, 0)),
      ];

      final sections = groupMediaByDate(items, now: now);
      expect(sections.length, 3);

      expect(sections[0].title, 'Today');
      expect(sections[0].items.map((e) => e.id).toList(), ['today_vid', 'today_pic_1', 'today_pic_2']);
      expect(sections[0].countSummary, '1 video, 2 photos');

      expect(sections[1].title, 'Yesterday');
      expect(sections[1].countSummary, '1 photo');

      expect(sections[2].title, '11 Dec 2025');
      expect(sections[2].countSummary, '1 photo');
    });
  });

  group('HomeNotifier Videos & Photos independent toggles', () {
    test('defaults to both Videos and Photos active', () {
      final notifier = HomeNotifier();
      expect(notifier.state.showVideos, isTrue);
      expect(notifier.state.showPhotos, isTrue);
      expect(notifier.state.itemCountLabel, '0 items');
    });

    test('toggles Videos and Photos independently and prevents both off', () {
      final notifier = HomeNotifier();

      // Deselect Photos -> only Videos active
      notifier.togglePhotos();
      expect(notifier.state.showVideos, isTrue);
      expect(notifier.state.showPhotos, isFalse);

      // Tapping Videos while it is the only active filter keeps it active
      notifier.toggleVideos();
      expect(notifier.state.showVideos, isTrue);
      expect(notifier.state.showPhotos, isFalse);

      // Re-enable Photos -> both active
      notifier.togglePhotos();
      expect(notifier.state.showVideos, isTrue);
      expect(notifier.state.showPhotos, isTrue);

      // Deselect Videos -> only Photos active
      notifier.toggleVideos();
      expect(notifier.state.showVideos, isFalse);
      expect(notifier.state.showPhotos, isTrue);

      // Tapping Photos while it is the only active filter keeps it active
      notifier.togglePhotos();
      expect(notifier.state.showVideos, isFalse);
      expect(notifier.state.showPhotos, isTrue);
    });
  });

  group('PlaylistModel local media support', () {
    test('supports legacy JSON without videoIds field', () {
      final legacyJson = {
        'id': '123',
        'name': 'Favorites',
        'songIds': [1, 2, 3],
        'createdAt': '2026-01-01T00:00:00.000',
        'updatedAt': '2026-01-01T00:00:00.000',
      };

      final playlist = PlaylistModel.fromJson(legacyJson);
      expect(playlist.id, '123');
      expect(playlist.name, 'Favorites');
      expect(playlist.songIds, [1, 2, 3]);
      expect(playlist.videoIds, isEmpty);
      expect(playlist.itemCount, 3);
      expect(playlist.itemCountLabel, '3 Songs');
    });

    test('serializes and formats mixed songs and videos cleanly', () {
      final created = PlaylistModel.create(name: 'Road Trip').copyWith(
        songIds: [10, 20],
        videoIds: ['vid-1'],
      );

      final roundTripped = PlaylistModel.fromJson(created.toJson());
      expect(roundTripped.songCount, 2);
      expect(roundTripped.videoCount, 1);
      expect(roundTripped.itemCount, 3);
      expect(roundTripped.itemCountLabel, '2 Songs • 1 Video');
    });

    test('formats video-only playlist count label', () {
      final videoOnly = PlaylistModel.create(name: 'Clips').copyWith(
        videoIds: ['v1', 'v2'],
      );
      expect(videoOnly.itemCountLabel, '2 Videos');
    });
  });
}

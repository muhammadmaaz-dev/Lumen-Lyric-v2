import 'package:flutter_test/flutter_test.dart';
import 'package:musicapp/models/playlist_model.dart';
import 'package:musicapp/provider/home_provider.dart';

void main() {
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

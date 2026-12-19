import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexora/core/feature_flags.dart';
import 'package:nexora/core/miniapp_runtime/declarative_ui_engine.dart';
import 'package:nexora/features/social/bluesky_client.dart';

void main() {
  test('v0.2 feature flags default to OFF and expose catalog entries', () {
    const flags = FeatureFlags();
    expect(flags.blueskyNative, isFalse);
    expect(flags.declarativeApps, isFalse);
    expect(
      FeatureFlags.catalog.any((e) => e.key == FeatureFlags.keyBlueskyNative),
      isTrue,
    );
    expect(
      FeatureFlags.catalog.any((e) => e.key == FeatureFlags.keyDeclarativeApps),
      isTrue,
    );
  });

  test('Bluesky post & session parsers enforce HTTPS and parse embeds', () {
    final post = BskyPost.fromFeedViewItem({
      'reason': {
        '\$type': 'app.bsky.feed.defs#reasonRepost',
        'by': {'displayName': 'Alice', 'handle': 'alice.bsky.social'},
      },
      'post': {
        'uri': 'at://did:plc:123/app.bsky.feed.post/abc',
        'cid': 'bafy123',
        'author': {
          'did': 'did:plc:456',
          'handle': 'bob.bsky.social',
          'displayName': 'Bob',
          'avatar': 'http://insecure.example/avatar.jpg',
        },
        'record': {
          'text': 'Hello AT Protocol!',
          'createdAt': '2026-12-20T00:00:00Z',
        },
        'embed': {
          'images': [
            {'thumb': 'https://cdn.bsky.app/img/safe.jpg'},
            {'thumb': 'http://insecure.example/blocked.jpg'},
          ],
        },
        'likeCount': 12,
        'repostCount': 3,
        'replyCount': 1,
      },
    });

    expect(post, isNotNull);
    expect(post!.repostedBy, 'Alice');
    expect(post.authorAvatarUrl, isNull); // HTTP avatar rejected
    expect(post.imageUrls, ['https://cdn.bsky.app/img/safe.jpg']);
    expect(post.likeCount, 12);

    final session = BskySession.fromJson({
      'did': 'did:plc:me',
      'handle': 'me.bsky.social',
      'accessJwt': 'tok',
      'refreshJwt': 'ref',
      'pdsUrl': 'http://evil.example',
    });
    expect(session!.pdsUrl, 'https://bsky.social');
  });

  test('DeclarativeUiSpec validates bounds and rejects unsafe node types', () {
    final spec = DeclarativeUiSpec.parseAndValidate(
      DeclarativeUiSpec.sampleHabitTrackerJson,
    );
    expect(spec.id, 'nexora.native.habit-tracker');
    expect(
      DeclarativeUiSpec.interpolate('Water: {{water}}/{{goal}}', {
        'water': 4,
        'goal': 8,
      }),
      'Water: 4/8',
    );

    expect(
      () => DeclarativeUiSpec.parseAndValidate(jsonEncode({
        'id': 'bad',
        'title': 'Bad',
        'root': {'type': 'webview_eval'},
      })),
      throwsFormatException,
    );

    Map<String, dynamic> deep = {'type': 'text', 'value': 'leaf'};
    for (var i = 0; i < 15; i++) {
      deep = {'type': 'card', 'child': deep};
    }
    expect(
      () => DeclarativeUiSpec.parseAndValidate(jsonEncode({
        'id': 'too.deep',
        'title': 'Deep',
        'root': deep,
      })),
      throwsFormatException,
    );
  });

  testWidgets('DeclarativeNodeRenderer updates water counter and custom list',
      (tester) async {
    final spec = DeclarativeUiSpec.parseAndValidate(
      DeclarativeUiSpec.sampleHabitTrackerJson,
    );
    var state = Map<String, dynamic>.from(spec.initialState);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: DeclarativeNodeRenderer(
                spec: spec,
                state: state,
                onStateChanged: (next) => setState(() => state = next),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Water: 3 / 8 glasses'), findsOneWidget);
    await tester.tap(find.text('+1 Glass'));
    await tester.pump();
    expect(find.text('Water: 4 / 8 glasses'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Evening walk');
    await tester.tap(find.text('Add Habit'));
    await tester.pump();
    expect(find.text('Evening walk'), findsOneWidget);
  });

  test('bundled assets/registry/apps.json retains all 11 social web-shells',
      () {
    final raw = File('assets/registry/apps.json').readAsStringSync();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final apps = (json['apps'] as List).cast<Map<String, dynamic>>();
    final social = apps.where((a) => a['category'] == 'social').toList();
    expect(social.length, 11);
  });
}

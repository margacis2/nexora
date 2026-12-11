import 'dart:convert';

import '../../core/miniapp_installer/miniapp_manifest.dart';

enum StudioMode { beginner, advanced }

enum VisualBlockType {
  heading,
  text,
  card,
  button,
  input,
  list,
  image,
  navbar,
}

enum VisualButtonAction {
  showAlert,
  saveStorage,
  navigatePage,
  openUrl,
}

class VisualBlock {
  const VisualBlock({
    required this.id,
    required this.type,
    required this.label,
    this.body = '',
    this.action = VisualButtonAction.showAlert,
    this.actionTarget = '',
    this.storageKey = 'note',
  });

  final String id;
  final VisualBlockType type;
  final String label;
  final String body;
  final VisualButtonAction action;
  final String actionTarget;
  final String storageKey;

  VisualBlock copyWith({
    String? id,
    VisualBlockType? type,
    String? label,
    String? body,
    VisualButtonAction? action,
    String? actionTarget,
    String? storageKey,
  }) {
    return VisualBlock(
      id: id ?? this.id,
      type: type ?? this.type,
      label: label ?? this.label,
      body: body ?? this.body,
      action: action ?? this.action,
      actionTarget: actionTarget ?? this.actionTarget,
      storageKey: storageKey ?? this.storageKey,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'label': label,
        'body': body,
        'action': action.name,
        'actionTarget': actionTarget,
        'storageKey': storageKey,
      };

  factory VisualBlock.fromJson(Map<String, dynamic> json) {
    return VisualBlock(
      id: (json['id'] as String?) ?? 'blk',
      type: VisualBlockType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => VisualBlockType.text,
      ),
      label: (json['label'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      action: VisualButtonAction.values.firstWhere(
        (e) => e.name == json['action'],
        orElse: () => VisualButtonAction.showAlert,
      ),
      actionTarget: (json['actionTarget'] as String?) ?? '',
      storageKey: (json['storageKey'] as String?) ?? 'note',
    );
  }
}

class StudioPage {
  const StudioPage({
    required this.id,
    required this.title,
    this.blocks = const [],
  });

  final String id;
  final String title;
  final List<VisualBlock> blocks;

  StudioPage copyWith({
    String? id,
    String? title,
    List<VisualBlock>? blocks,
  }) {
    return StudioPage(
      id: id ?? this.id,
      title: title ?? this.title,
      blocks: blocks ?? this.blocks,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'blocks': blocks.map((b) => b.toJson()).toList(),
      };

  factory StudioPage.fromJson(Map<String, dynamic> json) {
    return StudioPage(
      id: (json['id'] as String?) ?? 'home',
      title: (json['title'] as String?) ?? 'Home',
      blocks: ((json['blocks'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(VisualBlock.fromJson)
          .toList(),
    );
  }
}

class StudioProject {
  const StudioProject({
    required this.id,
    required this.name,
    required this.description,
    this.developer = 'NEXORA Creator',
    this.version = '1.0.0',
    this.category = 'utilities',
    this.appType = MiniAppType.web,
    this.themeColorHex = '#4F46E5',
    this.fontSizePx = 16,
    this.spacingPx = 14,
    this.borderRadiusPx = 16,
    this.darkMode = true,
    this.networkAllowed = false,
    this.permissions = const ['storage'],
    this.mode = StudioMode.beginner,
    this.pages = const [],
    this.files = const {},
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String description;
  final String developer;
  final String version;
  final String category;
  final MiniAppType appType;
  final String themeColorHex;
  final int fontSizePx;
  final int spacingPx;
  final int borderRadiusPx;
  final bool darkMode;
  final bool networkAllowed;
  final List<String> permissions;
  final StudioMode mode;
  final List<StudioPage> pages;
  final Map<String, String> files;
  final DateTime updatedAt;

  StudioProject copyWith({
    String? id,
    String? name,
    String? description,
    String? developer,
    String? version,
    String? category,
    MiniAppType? appType,
    String? themeColorHex,
    int? fontSizePx,
    int? spacingPx,
    int? borderRadiusPx,
    bool? darkMode,
    bool? networkAllowed,
    List<String>? permissions,
    StudioMode? mode,
    List<StudioPage>? pages,
    Map<String, String>? files,
    DateTime? updatedAt,
  }) {
    return StudioProject(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      developer: developer ?? this.developer,
      version: version ?? this.version,
      category: category ?? this.category,
      appType: appType ?? this.appType,
      themeColorHex: themeColorHex ?? this.themeColorHex,
      fontSizePx: fontSizePx ?? this.fontSizePx,
      spacingPx: spacingPx ?? this.spacingPx,
      borderRadiusPx: borderRadiusPx ?? this.borderRadiusPx,
      darkMode: darkMode ?? this.darkMode,
      networkAllowed: networkAllowed ?? this.networkAllowed,
      permissions: permissions ?? this.permissions,
      mode: mode ?? this.mode,
      pages: pages ?? this.pages,
      files: files ?? this.files,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Generates `manifest.json`, `index.html`, `styles.css`, and `app.js` from
  /// the Beginner Mode visual structure and theme settings.
  Map<String, String> generateFromVisualDesign() {
    final effectivePages = pages.isEmpty
        ? const [
            StudioPage(
              id: 'home',
              title: 'Home',
              blocks: [
                VisualBlock(
                  id: 'b1',
                  type: VisualBlockType.heading,
                  label: 'Welcome',
                ),
                VisualBlock(
                  id: 'b2',
                  type: VisualBlockType.text,
                  label: 'Built with NEXORA Studio',
                ),
              ],
            ),
          ]
        : pages;

    final manifest = const JsonEncoder.withIndent('  ').convert({
      'id': id,
      'name': name,
      'version': version,
      'developer': developer,
      'description': description.isEmpty ? '$name mini-app' : description,
      'type': appType.serializedName,
      'entry': 'index.html',
      'minimumHostVersion': MiniAppManifest.currentHostVersion,
      'permissions': permissions,
      'network': networkAllowed,
      'offline': !networkAllowed,
      'category': category,
      'themeColor': themeColorHex,
      'license': 'MIT',
    });

    final pageHtmlBuf = StringBuffer();
    for (var i = 0; i < effectivePages.length; i++) {
      final page = effectivePages[i];
      pageHtmlBuf.writeln(
        '    <section class="nx-page${i == 0 ? ' active' : ''}" data-page="${_esc(page.id)}">',
      );
      for (final b in page.blocks) {
        pageHtmlBuf.writeln('      ${_renderBlockHtml(b, effectivePages)}');
      }
      pageHtmlBuf.writeln('    </section>');
    }

    final navHtml = effectivePages.length > 1
        ? '  <nav class="nx-nav">${effectivePages.map((p) => '<button class="nx-nav-btn" onclick="nxGo(\'${_esc(p.id)}\')">${_esc(p.title)}</button>').join()}</nav>'
        : '';

    final html = '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>${_esc(name)}</title>
  <link rel="stylesheet" href="styles.css" />
</head>
<body>
  <header class="nx-header">
    <h1>${_esc(name)}</h1>
  </header>
  <main class="nx-main">
$pageHtmlBuf  </main>
$navHtml
  <div id="nx-toast" class="nx-toast" aria-live="polite"></div>
  <script src="app.js"></script>
</body>
</html>
''';

    final bg = darkMode ? '#0B0D14' : '#F6F7FB';
    final card = darkMode ? '#141826' : '#FFFFFF';
    final fg = darkMode ? '#F3F4F8' : '#111827';
    final muted = darkMode ? '#9CA3AF' : '#4B5563';

    final css = ''':root {
  --nx-accent: $themeColorHex;
  --nx-bg: $bg;
  --nx-card: $card;
  --nx-fg: $fg;
  --nx-muted: $muted;
  --nx-radius: ${borderRadiusPx}px;
  --nx-gap: ${spacingPx}px;
  --nx-font: ${fontSizePx}px;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  font-family: system-ui, -apple-system, sans-serif;
  font-size: var(--nx-font);
  background: var(--nx-bg);
  color: var(--nx-fg);
  min-height: 100dvh;
  display: flex;
  flex-direction: column;
}
.nx-header {
  padding: 16px var(--nx-gap);
  background: linear-gradient(135deg, var(--nx-accent), #7C3AED);
  color: #fff;
}
.nx-header h1 { margin: 0; font-size: 1.25em; }
.nx-main {
  flex: 1;
  padding: var(--nx-gap);
  display: flex;
  flex-direction: column;
  gap: var(--nx-gap);
}
.nx-page { display: none; flex-direction: column; gap: var(--nx-gap); }
.nx-page.active { display: flex; }
.nx-card {
  background: var(--nx-card);
  border-radius: var(--nx-radius);
  padding: 16px;
  border: 1px solid rgba(128,128,128,0.18);
}
.nx-btn {
  background: var(--nx-accent);
  color: #fff;
  border: none;
  border-radius: var(--nx-radius);
  padding: 12px 18px;
  font-size: 1em;
  font-weight: 600;
  cursor: pointer;
}
.nx-input {
  width: 100%;
  padding: 12px;
  border-radius: var(--nx-radius);
  border: 1px solid rgba(128,128,128,0.3);
  background: var(--nx-card);
  color: var(--nx-fg);
  font-size: 1em;
}
.nx-list { list-style: none; padding: 0; margin: 0; display: grid; gap: 8px; }
.nx-list li {
  background: var(--nx-card);
  padding: 12px;
  border-radius: calc(var(--nx-radius) * 0.7);
  border: 1px solid rgba(128,128,128,0.16);
}
.nx-img { width: 100%; max-height: 220px; object-fit: cover; border-radius: var(--nx-radius); }
.nx-nav {
  display: flex;
  gap: 8px;
  padding: 10px var(--nx-gap);
  background: var(--nx-card);
  border-top: 1px solid rgba(128,128,128,0.2);
}
.nx-nav-btn {
  flex: 1;
  padding: 10px;
  border-radius: var(--nx-radius);
  border: none;
  background: rgba(128,128,128,0.14);
  color: var(--nx-fg);
  font-weight: 600;
}
.nx-toast {
  position: fixed;
  bottom: 72px;
  left: 50%;
  transform: translateX(-50%);
  background: #111827;
  color: #fff;
  padding: 10px 16px;
  border-radius: 999px;
  opacity: 0;
  pointer-events: none;
  transition: opacity 0.2s ease;
}
.nx-toast.show { opacity: 1; }
''';

    final js = '''function nxToast(msg) {
  var el = document.getElementById('nx-toast');
  if (!el) return;
  el.textContent = msg;
  el.classList.add('show');
  setTimeout(function() { el.classList.remove('show'); }, 2200);
}
function nxGo(pageId) {
  var pages = document.querySelectorAll('.nx-page');
  for (var i = 0; i < pages.length; i++) {
    pages[i].classList.toggle('active', pages[i].getAttribute('data-page') === pageId);
  }
}
async function nxSaveKey(key, inputId) {
  var input = document.getElementById(inputId);
  var val = input ? input.value : '';
  try {
    if (window.Nexora && Nexora.storage) {
      await Nexora.storage.set(key, val);
    } else {
      localStorage.setItem('nx_' + key, val);
    }
    nxToast('Saved ' + key);
  } catch (e) {
    nxToast('Save failed: ' + e);
  }
}
async function nxOpenUrl(url) {
  if (!url) return;
  if (window.Nexora && Nexora.navigation) {
    await Nexora.navigation.open(url);
  } else {
    window.open(url, '_blank');
  }
}
''';

    return {
      'manifest.json': manifest,
      'index.html': html,
      'styles.css': css,
      'app.js': js,
    };
  }

  String _renderBlockHtml(VisualBlock b, List<StudioPage> allPages) {
    switch (b.type) {
      case VisualBlockType.heading:
        return '<h2>${_esc(b.label)}</h2>';
      case VisualBlockType.text:
        return '<p>${_esc(b.label)}</p>';
      case VisualBlockType.card:
        return '<div class="nx-card"><strong>${_esc(b.label)}</strong><p>${_esc(b.body)}</p></div>';
      case VisualBlockType.input:
        return '<input id="input_${_esc(b.id)}" class="nx-input" placeholder="${_esc(b.label)}" />';
      case VisualBlockType.list:
        final items = b.body
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .map((e) => '<li>${_esc(e)}</li>')
            .join();
        return '<ul class="nx-list">$items</ul>';
      case VisualBlockType.image:
        final src = b.body.trim();
        if (src.startsWith('https://')) {
          return '<img class="nx-img" src="${_esc(src)}" alt="${_esc(b.label)}" />';
        }
        return '<div class="nx-card">${_esc(b.label)}</div>';
      case VisualBlockType.navbar:
        return '<div class="nx-nav">${allPages.map((p) => '<button class="nx-nav-btn" onclick="nxGo(\'${_esc(p.id)}\')">${_esc(p.title)}</button>').join()}</div>';
      case VisualBlockType.button:
        switch (b.action) {
          case VisualButtonAction.navigatePage:
            final target = b.actionTarget.isNotEmpty
                ? b.actionTarget
                : allPages.first.id;
            return '<button class="nx-btn" onclick="nxGo(\'${_esc(target)}\')">${_esc(b.label)}</button>';
          case VisualButtonAction.saveStorage:
            return '<button class="nx-btn" onclick="nxSaveKey(\'${_esc(b.storageKey)}\', \'input_${_esc(b.actionTarget)}\')">${_esc(b.label)}</button>';
          case VisualButtonAction.openUrl:
            return '<button class="nx-btn" onclick="nxOpenUrl(\'${_esc(b.actionTarget)}\')">${_esc(b.label)}</button>';
          case VisualButtonAction.showAlert:
            final msg = b.body.isNotEmpty ? b.body : b.label;
            return '<button class="nx-btn" onclick="nxToast(\'${_esc(msg)}\')">${_esc(b.label)}</button>';
        }
    }
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'developer': developer,
        'version': version,
        'category': category,
        'appType': appType.serializedName,
        'themeColorHex': themeColorHex,
        'fontSizePx': fontSizePx,
        'spacingPx': spacingPx,
        'borderRadiusPx': borderRadiusPx,
        'darkMode': darkMode,
        'networkAllowed': networkAllowed,
        'permissions': permissions,
        'mode': mode.name,
        'pages': pages.map((p) => p.toJson()).toList(),
        'files': files,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory StudioProject.fromJson(Map<String, dynamic> json) {
    return StudioProject(
      id: (json['id'] as String?) ?? 'com.user.myapp',
      name: (json['name'] as String?) ?? 'My Mini-App',
      description: (json['description'] as String?) ?? '',
      developer: (json['developer'] as String?) ?? 'NEXORA Creator',
      version: (json['version'] as String?) ?? '1.0.0',
      category: (json['category'] as String?) ?? 'utilities',
      appType: MiniAppType.parse((json['appType'] as String?) ?? 'web'),
      themeColorHex: (json['themeColorHex'] as String?) ?? '#4F46E5',
      fontSizePx: (json['fontSizePx'] as int?) ?? 16,
      spacingPx: (json['spacingPx'] as int?) ?? 14,
      borderRadiusPx: (json['borderRadiusPx'] as int?) ?? 16,
      darkMode: (json['darkMode'] as bool?) ?? true,
      networkAllowed: (json['networkAllowed'] as bool?) ?? false,
      permissions: ((json['permissions'] as List<dynamic>?) ?? const ['storage'])
          .whereType<String>()
          .toList(),
      mode: StudioMode.values.firstWhere(
        (m) => m.name == json['mode'],
        orElse: () => StudioMode.beginner,
      ),
      pages: ((json['pages'] as List<dynamic>?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(StudioPage.fromJson)
          .toList(),
      files: ((json['files'] as Map<String, dynamic>?) ?? const {}).map(
        (k, v) => MapEntry(k, v.toString()),
      ),
      updatedAt:
          DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}

class StudioTemplates {
  const StudioTemplates._();

  static StudioProject blankWebApp() {
    final base = StudioProject(
      id: 'com.creator.blank_${DateTime.now().millisecondsSinceEpoch % 10000}',
      name: 'My First App',
      description: 'Created offline with NEXORA Mini-App Studio.',
      pages: const [
        StudioPage(
          id: 'home',
          title: 'Home',
          blocks: [
            VisualBlock(
              id: 'h1',
              type: VisualBlockType.heading,
              label: 'Hello NEXORA!',
            ),
            VisualBlock(
              id: 'c1',
              type: VisualBlockType.card,
              label: 'Offline Ready',
              body: 'Tap Edit to add buttons, inputs, lists, or pages.',
            ),
            VisualBlock(
              id: 'btn1',
              type: VisualBlockType.button,
              label: 'Say Hi',
              body: 'Welcome to your custom mini-app!',
            ),
          ],
        ),
      ],
      updatedAt: DateTime.now(),
    );
    return base.copyWith(files: base.generateFromVisualDesign());
  }

  static StudioProject noteSaverApp() {
    final base = StudioProject(
      id: 'com.creator.notes_${DateTime.now().millisecondsSinceEpoch % 10000}',
      name: 'Quick Note Saver',
      description: 'Offline note taker using NEXORA private storage.',
      pages: const [
        StudioPage(
          id: 'home',
          title: 'Notes',
          blocks: [
            VisualBlock(
              id: 'h1',
              type: VisualBlockType.heading,
              label: 'Quick Note',
            ),
            VisualBlock(
              id: 'in1',
              type: VisualBlockType.input,
              label: 'Write a quick thought...',
            ),
            VisualBlock(
              id: 'btn1',
              type: VisualBlockType.button,
              label: 'Save to Private Storage',
              action: VisualButtonAction.saveStorage,
              actionTarget: 'in1',
              storageKey: 'quick_note',
            ),
          ],
        ),
      ],
      updatedAt: DateTime.now(),
    );
    return base.copyWith(files: base.generateFromVisualDesign());
  }

  static StudioProject arcadeGameStarter() {
    final now = DateTime.now();
    final id = 'com.creator.game_${now.millisecondsSinceEpoch % 10000}';
    final manifest = const JsonEncoder.withIndent('  ').convert({
      'id': id,
      'name': 'Tap Dodger',
      'version': '1.0.0',
      'developer': 'NEXORA Creator',
      'description': 'HTML5 Canvas starter game built in NEXORA Studio.',
      'type': 'game',
      'entry': 'index.html',
      'minimumHostVersion': MiniAppManifest.currentHostVersion,
      'permissions': ['storage'],
      'network': false,
      'offline': true,
      'category': 'games',
      'themeColor': '#EC4899',
      'license': 'MIT',
    });
    return StudioProject(
      id: id,
      name: 'Tap Dodger',
      description: 'HTML5 Canvas starter game built in NEXORA Studio.',
      category: 'games',
      appType: MiniAppType.game,
      themeColorHex: '#EC4899',
      mode: StudioMode.advanced,
      files: {
        'manifest.json': manifest,
        'index.html': '''<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, user-scalable=no" />
  <title>Tap Dodger</title>
  <link rel="stylesheet" href="styles.css" />
</head>
<body>
  <div class="hud"><span id="score">Score: 0</span><button id="pauseBtn">Pause</button></div>
  <canvas id="c"></canvas>
  <script src="app.js"></script>
</body>
</html>''',
        'styles.css': '''body{margin:0;background:#0B0D14;color:#fff;font-family:system-ui;overflow:hidden}
.hud{position:fixed;top:12px;left:12px;right:12px;display:flex;justify-content:space-between;z-index:2}
button{background:#EC4899;color:#fff;border:none;padding:8px 14px;border-radius:10px;font-weight:700}
canvas{display:block;width:100vw;height:100dvh}''',
        'app.js': '''const c=document.getElementById('c'),x=c.getContext('2d');
let w,h,px=0.5,score=0,paused=false,obs=[];
function resize(){w=c.width=innerWidth;h=c.height=innerHeight;}
addEventListener('resize',resize);resize();
document.getElementById('pauseBtn').onclick=()=>{paused=!paused;};
c.addEventListener('pointerdown',e=>{px=e.clientX/w;});
setInterval(()=>{if(!paused)obs.push({x:Math.random()*w,y:-20,r:16+Math.random()*14});},650);
function loop(){
  requestAnimationFrame(loop);
  if(paused)return;
  x.fillStyle='#0B0D14';x.fillRect(0,0,w,h);
  const playerX=px*w,playerY=h-80;
  x.fillStyle='#06B6D4';x.beginPath();x.arc(playerX,playerY,20,0,Math.PI*2);x.fill();
  x.fillStyle='#FF6B6B';
  for(let i=obs.length-1;i>=0;i--){
    const o=obs[i];o.y+=4.2;
    x.beginPath();x.arc(o.x,o.y,o.r,0,Math.PI*2);x.fill();
    if(Math.hypot(o.x-playerX,o.y-playerY)<o.r+18){score=0;obs=[];}
    else if(o.y>h+30){obs.splice(i,1);score++;}
  }
  document.getElementById('score').textContent='Score: '+score;
}
loop();''',
      },
      updatedAt: now,
    );
  }
}

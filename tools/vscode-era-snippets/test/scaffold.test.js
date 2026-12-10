const assert = require('node:assert/strict');
const test = require('node:test');
const { buildScaffold, libraryInsertions, validateGameId } = require('../scaffold');

function applyInsertions(source, insertions) {
  for (const [offset, text] of insertions.toSorted(([left], [right]) => right - left)) {
    source = source.slice(0, offset) + text + source.slice(offset);
  }
  return source;
}

test('generates separate role content and escapes Dart title interpolation', async () => {
  const { entry, files } = await buildScaffold('mist_harbor', '港口 "$dock" \\');
  assert.equal(entry, 'mistHarborGame');
  const byPath = new Map(files);
  assert.equal(byPath.size, 4);
  assert.ok(byPath.get('mist_harbor.dart').includes(String.raw`"港口 \"\$dock\" \\"`));
  assert.ok(byPath.get('mist_harbor.dart').includes('registerGuide(reg);'));
  assert.ok(byPath.get('characters/guide.dart').includes('reg.registerStory('));
});

test('adds import, export and entry without replacing existing registry lines', () => {
  const source = [
    "import 'old_game/old_game.dart';",
    "export 'old_game/old_game.dart';",
    'List<GameEntry> get installedGames => <GameEntry>[',
    '  oldGame, // keep this',
    '];',
    '',
  ].join('\r\n');
  const updated = applyInsertions(source, libraryInsertions(source, 'mist_harbor', 'mistHarborGame'));
  assert.ok(updated.includes("\r\nimport 'mist_harbor/mist_harbor.dart';\r\n"));
  assert.ok(updated.includes("\r\nexport 'mist_harbor/mist_harbor.dart';\r\n"));
  assert.ok(updated.includes('  mistHarborGame,\r\n  oldGame, // keep this'));
  assert.throws(() => libraryInsertions(updated, 'mist_harbor', 'mistHarborGame'), /同名/);
});

test('registers into an empty inline list and rejects an unrecognized registry', () => {
  const source = "import '../core/game_entry.dart';\n\nList<GameEntry> get installedGames => [];";
  const updated = applyInsertions(source, libraryInsertions(source, 'mist_harbor', 'mistHarborGame'));
  assert.ok(updated.includes('=> [\n  mistHarborGame,\n];'));
  assert.throws(() => libraryInsertions('final library = {};', 'mist_harbor', 'mistHarborGame'), /无法识别/);
});

test('rejects traversal and nonportable game IDs', () => {
  assert.equal(validateGameId('mist_harbor_2'), undefined);
  for (const value of ['../mist', 'Mist', 'mist-harbor', 'aux', 'com1', 'a'.repeat(49)]) {
    assert.ok(validateGameId(value), value);
  }
});

const fs = require('node:fs/promises');
const path = require('node:path');

function validateGameId(id) {
  if (id.length > 48 || !/^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$/.test(id)) {
    return '请输入小写 snake_case 游戏 ID，例如 mist_harbor，最长 48 个字符。';
  }
  if (/^(?:aux|con|nul|prn|com[1-9]|lpt[1-9])$/.test(id)) {
    return '这个 ID 是 Windows 保留文件名，请换一个。';
  }
  return undefined;
}

async function buildScaffold(id, title) {
  const invalid = validateGameId(id);
  if (invalid) throw new Error(invalid);
  const className = id.split('_').map((word) => word[0].toUpperCase() + word.slice(1)).join('');
  const camelName = id[0] + className.slice(1);
  const entry = camelName.endsWith('Game') || camelName === 'game' ? camelName : `${camelName}Game`;
  const values = {
    GAME_ID: id,
    GAME_CLASS: className,
    GAME_ENTRY: entry,
    GAME_TITLE: JSON.stringify(title).replace(/\$/g, '\\$'),
  };
  const templates = [
    ['game.dart.tmpl', `${id}.dart`],
    ['world.dart.tmpl', 'world.dart'],
    ['commands.dart.tmpl', 'commands.dart'],
    ['guide.dart.tmpl', 'characters/guide.dart'],
  ];
  const files = await Promise.all(templates.map(async ([template, filename]) => {
    const source = await fs.readFile(path.join(__dirname, 'templates', template), 'utf8');
    return [filename, source.replace(/@@([A-Z_]+)@@/g, (_, key) => values[key])];
  }));
  return { entry, files };
}

function libraryInsertions(source, id, entry) {
  const newline = source.includes('\r\n') ? '\r\n' : '\n';
  const modulePath = `${id}/${id}.dart`;
  if (source.includes(`'${modulePath}'`) || source.includes(`"${modulePath}"`) ||
      new RegExp(`\\b${entry}\\b`).test(source)) {
    throw new Error(`游戏库里已有 ${id} 或同名的 Dart 入口。`);
  }

  const imports = [...source.matchAll(/^import\b[^\r\n]+;[^\r\n]*/gm)];
  const exports = [...source.matchAll(/^export\b[^\r\n]+;[^\r\n]*/gm)];
  const list = /^[ \t]*List<GameEntry>\s+get\s+installedGames\s*=>\s*(?:<GameEntry>\s*)?\[/m.exec(source);
  const lastImport = imports.at(-1);
  if (!list || !lastImport) {
    throw new Error('无法识别 games.dart 中的 installedGames 清单。');
  }

  const lastExport = exports.at(-1);
  const importText = `${newline}import '${modulePath}';`;
  const exportText = `${newline}export '${modulePath}';`;
  const listStart = list.index + list[0].length;
  return [
    [lastImport.index + lastImport[0].length, lastExport ? importText : importText + newline + exportText],
    ...(lastExport ? [[lastExport.index + lastExport[0].length, exportText]] : []),
    [listStart, `${newline}  ${entry},${/^[\t ]*\r?\n/.test(source.slice(listStart)) ? '' : newline}`],
  ];
}

module.exports = { buildScaffold, libraryInsertions, validateGameId };

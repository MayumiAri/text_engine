const vscode = require('vscode');
const { buildScaffold, libraryInsertions, validateGameId } = require('./scaffold');

const { Uri, window, workspace } = vscode;

async function exists(uri) {
  try {
    await workspace.fs.stat(uri);
    return true;
  } catch (error) {
    if (error.code === 'FileNotFound') return false;
    throw error;
  }
}

async function pickProject() {
  const candidates = [];
  for (const folder of workspace.workspaceFolders ?? []) {
    if (await exists(Uri.joinPath(folder.uri, 'lib/core/era_core.dart')) &&
        await exists(Uri.joinPath(folder.uri, 'lib/games/games.dart'))) {
      candidates.push({ label: folder.name, description: folder.uri.fsPath, uri: folder.uri });
    }
  }
  if (candidates.length === 0) {
    throw new Error('请在 VS Code 中打开 text_engine 项目根目录。');
  }
  if (candidates.length === 1) return candidates[0].uri;
  const selected = await window.showQuickPick(candidates, { placeHolder: '选择游戏引擎项目' });
  return selected?.uri;
}

async function createGame() {
  const root = await pickProject();
  if (!root) return;
  const id = await window.showInputBox({
    title: '游戏 ID',
    prompt: '用作文件夹名和存档命名空间',
    placeHolder: 'mist_harbor',
    validateInput: async (value) => {
      const invalid = validateGameId(value);
      if (invalid) return invalid;
      if (await exists(Uri.joinPath(root, 'lib/games', value))) return '已存在同名游戏目录。';
      return undefined;
    },
  });
  if (id === undefined) return;
  const title = await window.showInputBox({
    title: '游戏标题',
    placeHolder: '迷雾港',
    validateInput: (value) => value.trim() ? undefined : '请输入游戏标题。',
  });
  if (title === undefined) return;

  const { entry, files } = await buildScaffold(id, title.trim());
  const directory = Uri.joinPath(root, 'lib/games', id);
  if (await exists(directory)) throw new Error(`已存在 lib/games/${id}。`);
  const registry = await workspace.openTextDocument(Uri.joinPath(root, 'lib/games/games.dart'));
  const wasDirty = registry.isDirty;
  const insertions = libraryInsertions(registry.getText(), id, entry);
  const edit = new vscode.WorkspaceEdit();
  for (const [filename, source] of files) {
    edit.createFile(Uri.joinPath(directory, filename), { contents: Buffer.from(source, 'utf8') });
  }
  for (const [offset, text] of insertions) {
    edit.insert(registry.uri, registry.positionAt(offset), text);
  }
  if (!await workspace.applyEdit(edit)) {
    throw new Error(`编辑器未能完成写入，请检查 lib/games/${id} 和 games.dart。`);
  }

  const registered = !wasDirty && await registry.save();
  await window.showTextDocument(Uri.joinPath(directory, `${id}.dart`));
  if (registered) {
    window.showInformationMessage(`已创建《${title.trim()}》并加入游戏库。`);
  } else {
    window.showInformationMessage(`已创建《${title.trim()}》。保存 games.dart 后即可从游戏库启动。`);
  }
}

function activate(context) {
  context.subscriptions.push(vscode.commands.registerCommand('era.newGame', async () => {
    try {
      await createGame();
    } catch (error) {
      window.showErrorMessage(`ERA：${error.message}`);
    }
  }));
}

module.exports = { activate };

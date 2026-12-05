import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { stripTypeScriptTypes } from 'node:module';
import test from 'node:test';

const source = await readFile(new URL('../entry/src/main/ets/editor/PixelEditor.ets', import.meta.url), 'utf8');
const js = stripTypeScriptTypes(source, { mode: 'strip' });
const { GRID, PixelEditor, emptyPixels, starterPixels, validPixels } =
  await import('data:text/javascript;base64,' + Buffer.from(js).toString('base64'));

test('连续拖绘插补缺失的触摸点，整笔支持撤销和重做', () => {
  const editor = new PixelEditor(emptyPixels());
  assert.equal(editor.beginStroke(2, 2, 3, false), true);
  assert.equal(editor.extendStroke(8, 2), true);
  assert.equal(editor.endStroke(), true);
  assert.deepEqual(editor.snapshot().slice(2 * GRID + 1, 2 * GRID + 10), [0, 3, 3, 3, 3, 3, 3, 3, 0]);
  assert.equal(editor.undo(), true);
  assert.deepEqual(editor.snapshot(), emptyPixels());
  assert.equal(editor.redo(), true);
  assert.equal(editor.snapshot()[2 * GRID + 8], 3);
});

test('角落镜像绘制和擦除，撤销时同时恢复两侧', () => {
  const editor = new PixelEditor(emptyPixels());
  assert.equal(editor.beginStroke(0, 15, 6, true), true);
  editor.endStroke();
  assert.equal(editor.snapshot()[240], 6);
  assert.equal(editor.snapshot()[255], 6);
  editor.beginStroke(15, 15, 0, true);
  editor.endStroke();
  assert.deepEqual(editor.snapshot(), emptyPixels());
  assert.equal(editor.undo(), true);
  assert.equal(editor.snapshot()[240], 6);
  assert.equal(editor.snapshot()[255], 6);
});

test('油漆桶只更新轮廓内的四连通区域', () => {
  const frame = emptyPixels();
  for (let row = 2; row <= 5; row++) {
    for (let col = 3; col <= 6; col++) {
      if (row === 2 || row === 5 || col === 3 || col === 6) frame[row * GRID + col] = 1;
    }
  }
  const editor = new PixelEditor(frame);
  assert.equal(editor.fill(4, 3, 9), true);
  const colored = editor.snapshot();
  assert.equal(colored.filter((cell) => cell === 9).length, 4);
  assert.equal(colored[2 * GRID + 4], 1);
  assert.equal(colored[3 * GRID + 2], 0);
  assert.equal(editor.fill(4, 3, 9), false);
  editor.undo();
  assert.deepEqual(editor.snapshot(), frame);
  assert.equal(editor.canUndo(), false);
});

test('填充不会跨行连接右端和下一行左端', () => {
  const pixels = new Array(GRID * GRID).fill(1);
  pixels[15] = 0;
  pixels[16] = 0;
  const editor = new PixelEditor(pixels);
  assert.equal(editor.fill(15, 0, 5), true);
  assert.equal(editor.snapshot()[15], 5);
  assert.equal(editor.snapshot()[16], 0);
});

test('越界、非整数坐标和无效颜色不修改像素或历史', () => {
  const editor = new PixelEditor(emptyPixels());
  assert.equal(editor.beginStroke(-1, 0, 3, true), false);
  assert.equal(editor.beginStroke(0, 0, 99, false), false);
  assert.equal(editor.fill(16, 1, 3), false);
  assert.equal(editor.fill(0.5, 0, 3), false);
  assert.deepEqual(editor.snapshot(), emptyPixels());
  assert.equal(editor.canUndo(), false);
});

test('撤销后再次编辑会清空重做记录', () => {
  const editor = new PixelEditor(starterPixels());
  assert.equal(validPixels(editor.snapshot()), true);
  editor.beginStroke(0, 0, 2, false);
  editor.endStroke();
  editor.undo();
  assert.equal(editor.canRedo(), true);
  editor.beginStroke(0, 0, 3, false);
  editor.endStroke();
  assert.equal(editor.canRedo(), false);
});

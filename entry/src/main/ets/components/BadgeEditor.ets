import { BadgeWork, COLORS, GRID, MAX_NAME, PixelEditor, emptyPixels } from '../editor/PixelEditor';
import { INK, LINE, MINT, MUTED, PAPER, PixelCanvas, PixelInput, WHITE } from './PixelCanvas';

const SWATCHES: number[] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];

enum Tool {
  Brush,
  Eraser,
  Bucket
}

@Component
export struct BadgeEditor {
  pathStack: NavPathStack = new NavPathStack();
  work: BadgeWork = { id: '', name: '', updatedAt: 0, cells: emptyPixels() };
  onSave: (work: BadgeWork) => Promise<void> = async () => {};
  onDelete: (id: string) => Promise<void> = async () => {};
  @State name: string = '';
  @State cells: number[] = emptyPixels();
  @State undoAvailable: boolean = false;
  @State redoAvailable: boolean = false;
  @State tool: Tool = Tool.Brush;
  @State color: number = 3;
  @State mirror: boolean = false;
  @State saving: boolean = false;
  @State hasSaved: boolean = false;
  @State feedback: string = '';
  @State failed: boolean = false;
  @State showPreview: boolean = false;
  @State tone: number = 0;
  @State boardSide: number = 276;
  private editor?: PixelEditor;
  private savedName: string = '';
  private savedCells: number[] = emptyPixels();
  private pointer: number = -1;

  aboutToAppear(): void {
    this.name = this.work.name;
    this.editor = new PixelEditor(this.work.cells);
    this.cells = this.editor.snapshot();
    this.savedCells = this.cells;
    this.savedName = this.name;
    this.hasSaved = this.work.updatedAt > 0;
  }

  private sync(): void {
    if (!this.editor) {
      return;
    }
    this.cells = this.editor.snapshot();
    this.undoAvailable = this.editor.canUndo();
    this.redoAvailable = this.editor.canRedo();
    this.feedback = '';
  }

  private input(input: PixelInput): void {
    if (!this.editor || this.saving) {
      return;
    }
    if (input.type === TouchType.Down && this.pointer < 0) {
      if (input.x < 0 || input.y < 0 || input.x >= GRID || input.y >= GRID) {
        return;
      }
      this.pointer = input.id;
      if (this.tool === Tool.Bucket) {
        if (this.editor.fill(input.x, input.y, this.color)) {
          this.sync();
        }
      } else if (this.editor.beginStroke(input.x, input.y, this.tool === Tool.Eraser ? 0 : this.color, this.mirror)) {
        this.sync();
      }
    } else if (input.id === this.pointer && input.type === TouchType.Move) {
      if (this.tool !== Tool.Bucket && this.editor.extendStroke(input.x, input.y)) {
        this.sync();
      }
    } else if (input.id === this.pointer && (input.type === TouchType.Up || input.type === TouchType.Cancel)) {
      this.pointer = -1;
      if (this.editor.endStroke()) {
        this.sync();
      }
    }
  }

  private isDirty(): boolean {
    return this.name !== this.savedName ||
      this.cells.some((cell: number, index: number) => cell !== this.savedCells[index]);
  }

  private async save(): Promise<void> {
    if (this.saving) {
      return;
    }
    if (this.name.trim().length === 0) {
      this.failed = true;
      this.feedback = '请先填写作品名称';
      return;
    }
    this.pointer = -1;
    if (this.editor?.endStroke()) {
      this.sync();
    }
    const saved: BadgeWork = {
      id: this.work.id, name: this.name.trim(), updatedAt: Date.now(), cells: this.cells.slice()
    };
    this.saving = true;
    try {
      await this.onSave(saved);
      this.savedName = saved.name;
      this.savedCells = saved.cells;
      this.name = saved.name;
      this.hasSaved = true;
      this.failed = false;
      this.feedback = '已保存到作品库';
    } catch {
      this.failed = true;
      this.feedback = '保存失败，请重试';
    } finally {
      this.saving = false;
    }
  }

  private goBack(): void {
    if (this.saving) {
      return;
    }
    if (this.showPreview) {
      this.showPreview = false;
      return;
    }
    if (!this.isDirty()) {
      this.pathStack.pop();
      return;
    }
    AlertDialog.show({
      title: '退出编辑？',
      message: '当前修改还未保存。',
      primaryButton: { value: '继续编辑', action: () => {} },
      secondaryButton: { value: '退出', action: () => { this.pathStack.pop(); } }
    });
  }

  private confirmDelete(): void {
    AlertDialog.show({
      title: '删除作品？',
      message: '「' + this.savedName + '」将从作品库移除。',
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: { value: '删除', action: () => { void this.remove(); } }
    });
  }

  private async remove(): Promise<void> {
    if (this.saving) {
      return;
    }
    this.saving = true;
    try {
      await this.onDelete(this.work.id);
      this.pathStack.pop();
    } catch {
      this.failed = true;
      this.feedback = '删除失败，请重试';
    } finally {
      this.saving = false;
    }
  }

  @Builder
  toolButton(label: string, value: Tool) {
    Button(label, { type: ButtonType.Normal })
      .layoutWeight(1).height(42).fontSize(14).borderRadius(9)
      .fontColor(this.tool === value ? '#FFFFFF' : INK)
      .backgroundColor(this.tool === value ? INK : WHITE)
      .border({ width: 1, color: LINE })
      .onClick(() => { this.tool = value; })
  }

  @Builder
  swatch(index: number) {
    Button({ type: ButtonType.Normal }) {
      Column()
        .width(24).height(24).borderRadius(5)
        .backgroundColor(COLORS[index]).border({ width: 1, color: LINE })
    }
    .width('15%').height(36).padding(0).borderRadius(7)
    .backgroundColor(this.color === index ? MINT : Color.Transparent)
    .border({ width: this.color === index ? 1 : 0, color: INK })
    .accessibilityText('颜色 ' + index)
    .onClick(() => { this.color = index; })
  }

  @Builder
  studio() {
    Column({ space: 8 }) {
      TextInput({ text: this.name, placeholder: '作品名称' })
        .fontColor(INK).height(42).backgroundColor(WHITE).maxLength(MAX_NAME)
        .enabled(!this.saving).border({ width: 1, color: LINE })
        .onChange((value: string) => { this.name = value; this.feedback = ''; })
      Column() {
        Stack() {
          PixelCanvas({
            cells: this.cells, grid: true, interactive: true,
            onInput: (point: PixelInput) => this.input(point)
          })
        }.width(this.boardSide).height(this.boardSide)
          .border({ width: 1, color: LINE }).clip(true)
      }.layoutWeight(1).width('100%').justifyContent(FlexAlign.Center)
        .onAreaChange((_old: Area, area: Area) => {
          const side: number = Math.floor(Math.min(Number(area.width), Number(area.height), 456));
          if (side > 0 && side !== this.boardSide) {
            this.boardSide = side;
          }
        })
      Row({ space: 10 }) {
        Button({ type: ButtonType.Normal }) {
          Row({ space: 8 }) {
            Stack() {
              PixelCanvas({ cells: this.cells })
            }.height(36).width(36).border({ width: 1, color: LINE }).clip(true)
            Text('预览').fontSize(13).fontColor(INK)
          }
        }.height(44).padding({ left: 6, right: 9 }).borderRadius(9).backgroundColor(WHITE)
          .onClick(() => { this.showPreview = true; })
        Button('撤销', { type: ButtonType.Normal })
          .height(44).fontSize(13).fontColor(INK).backgroundColor(WHITE).borderRadius(9)
          .enabled(this.undoAvailable && !this.saving).opacity(this.undoAvailable ? 1 : 0.45)
          .onClick(() => { if (this.editor?.undo()) { this.sync(); } })
        Button('重做', { type: ButtonType.Normal })
          .height(44).fontSize(13).fontColor(INK).backgroundColor(WHITE).borderRadius(9)
          .enabled(this.redoAvailable && !this.saving).opacity(this.redoAvailable ? 1 : 0.45)
          .onClick(() => { if (this.editor?.redo()) { this.sync(); } })
        Blank()
        if (this.hasSaved) {
          Button('删除', { type: ButtonType.Normal })
            .height(44).fontSize(13).fontColor('#8E392E').backgroundColor(Color.Transparent)
            .enabled(!this.saving).onClick(() => this.confirmDelete())
        }
      }.width('100%')
      Row({ space: 8 }) {
        this.toolButton('画笔', Tool.Brush)
        this.toolButton('橡皮', Tool.Eraser)
        this.toolButton('填色', Tool.Bucket)
        Button(this.mirror ? '镜像 开' : '镜像 关', { type: ButtonType.Normal })
          .width(78).height(42).fontSize(13).borderRadius(9)
          .fontColor(INK).backgroundColor(this.mirror ? MINT : WHITE)
          .border({ width: 1, color: LINE }).enabled(this.tool !== Tool.Bucket)
          .opacity(this.tool !== Tool.Bucket ? 1 : 0.45)
          .onClick(() => { this.mirror = !this.mirror; })
      }.width('100%')
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(SWATCHES, (index: number) => {
          this.swatch(index)
        }, (index: number) => index.toString())
      }.width('100%').height(74)
    }.width('100%').layoutWeight(1)
  }

  @Builder
  fullPreview() {
    Column({ space: 18 }) {
      Text(this.name.trim() || '未命名徽章').fontSize(22).fontWeight(FontWeight.Bold).fontColor(INK)
      Stack() {
        PixelCanvas({ cells: this.cells, tone: this.tone })
      }.width('86%').aspectRatio(1).constraintSize({ maxWidth: 368, maxHeight: 368 })
        .border({ width: 1, color: LINE }).borderRadius(14).clip(true)
      Row({ space: 8 }) {
        ForEach(['透明', '浅色', '深色'], (label: string, index: number) => {
          Button(label)
            .height(40).fontSize(14).fontColor(INK)
            .backgroundColor(this.tone === index ? MINT : WHITE)
            .onClick(() => { this.tone = index; })
        }, (label: string) => label)
      }
    }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
  }

  build() {
    NavDestination() {
      Column({ space: 8 }) {
        Row({ space: 10 }) {
          Button('‹', { type: ButtonType.Normal })
            .height(44).width(44).padding(0).borderRadius(11).fontSize(28)
            .backgroundColor(WHITE).fontColor(INK).accessibilityText('返回')
            .onClick(() => this.goBack())
          Text(this.showPreview ? '作品预览' : '编辑徽章')
            .fontWeight(FontWeight.Bold).fontSize(21).fontColor(INK)
          Blank()
          if (!this.showPreview) {
            Button(this.saving ? '保存中' : '保存作品')
              .height(42).fontColor(INK).fontSize(14).backgroundColor(MINT)
              .enabled(!this.saving).onClick(() => { void this.save(); })
          }
        }.width('100%')
        if (this.showPreview) {
          this.fullPreview()
        } else {
          this.studio()
          Text(this.feedback || '16 × 16 像素')
            .fontSize(12).fontColor(this.failed && this.feedback ? '#9B3427' : MUTED).height(18)
        }
      }.padding({ left: 16, right: 16, top: 12, bottom: 10 })
        .width('100%').height('100%').constraintSize({ maxWidth: 560 }).backgroundColor(PAPER)
    }.hideTitleBar(true).backgroundColor(PAPER).onBackPressed(() => {
      this.goBack();
      return true;
    })
  }
}

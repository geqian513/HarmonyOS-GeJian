import { BadgeEditor } from '../components/BadgeEditor';
import { INK, LINE, MINT, MUTED, PAPER, PixelCanvas, WHITE } from '../components/PixelCanvas';
import { BadgeWork, MAX_WORKS, emptyPixels, starterPixels, wolfPixels } from '../editor/PixelEditor';
import { BadgeRepository } from '../store/BadgeRepository';

@Entry
@Component
struct Index {
  @State works: BadgeWork[] = [];
  @State loading: boolean = true;
  @State loadFailed: boolean = false;
  private stack: NavPathStack = new NavPathStack();
  private repository?: BadgeRepository;
  private active: BadgeWork = { id: '', name: '', updatedAt: 0, cells: emptyPixels() };
  private example: number[] = starterPixels();
  private nextId: number = 0;

  aboutToAppear(): void {
    void this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.loadFailed = false;
    try {
      const context = this.getUIContext().getHostContext();
      if (!context) {
        throw new Error('找不到应用上下文');
      }
      this.repository = new BadgeRepository(context);
      this.works = this.byDate(await this.repository.load());
    } catch {
      this.loadFailed = true;
    } finally {
      this.loading = false;
    }
  }

  private byDate(works: BadgeWork[]): BadgeWork[] {
    return works.sort((a: BadgeWork, b: BadgeWork): number => b.updatedAt - a.updatedAt);
  }

  private open(work: BadgeWork): void {
    this.active = work;
    this.stack.pushPath({ name: 'editor' });
  }

  private create(name: string = '未命名徽章', cells: number[] = emptyPixels()): void {
    if (this.loading || this.loadFailed || this.works.length >= MAX_WORKS) {
      return;
    }
    this.nextId++;
    this.open({
      id: Date.now().toString() + '-' + this.nextId.toString(),
      name: name,
      updatedAt: 0,
      cells: cells
    });
  }

  private async saveWork(work: BadgeWork): Promise<void> {
    const next: BadgeWork[] = this.works.filter((item: BadgeWork) => item.id !== work.id);
    next.push(work);
    await this.persist(next);
  }

  private async deleteWork(id: string): Promise<void> {
    await this.persist(this.works.filter((item: BadgeWork) => item.id !== id));
  }

  private async persist(works: BadgeWork[]): Promise<void> {
    if (!this.repository || this.loadFailed || works.length > MAX_WORKS) {
      throw new Error('无法更新作品库');
    }
    await this.repository.save(works);
    this.works = this.byDate(works);
  }

  private dateLabel(timestamp: number): string {
    const date: Date = new Date(timestamp);
    const month: string = (date.getMonth() + 1).toString().padStart(2, '0');
    const day: string = date.getDate().toString().padStart(2, '0');
    return date.getFullYear() + '.' + month + '.' + day;
  }

  @Builder
  destination(name: string) {
    if (name === 'editor') {
      BadgeEditor({
        work: this.active,
        pathStack: this.stack,
        onSave: (work: BadgeWork): Promise<void> => this.saveWork(work),
        onDelete: (id: string): Promise<void> => this.deleteWork(id)
      })
    }
  }

  @Builder
  emptyLibrary() {
    Column({ space: 12 }) {
      Stack() {
        PixelCanvas({ cells: this.example, tone: 1 })
      }.width(142).height(142).borderRadius(15).clip(true)
      Text('还没有作品').fontSize(21).fontColor(INK).fontWeight(FontWeight.Bold)
      Text('从空白画布开始，或打开示例来试试工具。').fontSize(14).fontColor(MUTED)
        .textAlign(TextAlign.Center)
      Button('打开示例').height(44).fontSize(14).fontColor(INK).backgroundColor(MINT)
        .onClick(() => this.create('森林徽章', starterPixels()))
    }.width('100%').padding({ left: 18, right: 18, top: 26, bottom: 26 })
      .backgroundColor(WHITE).borderRadius(18).border({ width: 1, color: LINE })
  }

  @Builder
  workCard(work: BadgeWork) {
    Button({ type: ButtonType.Normal }) {
      Column({ space: 8 }) {
        Stack() {
          PixelCanvas({ cells: work.cells })
        }.width('100%').aspectRatio(1).clip(true).borderRadius(10)
        Text(work.name).width('100%').fontSize(15).fontWeight(FontWeight.Bold).fontColor(INK)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.dateLabel(work.updatedAt)).width('100%').fontSize(12).fontColor(MUTED)
      }.width('100%')
    }.width('100%').padding(10).backgroundColor(WHITE).borderRadius(13)
      .border({ width: 1, color: LINE }).accessibilityText('打开 ' + work.name)
      .onClick(() => this.open(work))
  }

  build() {
    Navigation(this.stack) {
      Scroll() {
        Column({ space: 18 }) {
          Row({ space: 10 }) {
            Image($r('app.media.badge_icon')).width(34).height(34).borderRadius(8)
            Text('格间').fontSize(20).fontWeight(FontWeight.Bold).fontColor(INK)
            Blank()
            Button('＋ 新建作品')
              .height(44).fontSize(14).fontColor('#FFFFFF').backgroundColor(INK)
              .enabled(!this.loading && !this.loadFailed && this.works.length < MAX_WORKS)
              .onClick(() => this.create())
          }.width('100%')
          Column({ space: 4 }) {
            Text('像素徽章工坊').fontSize(30).fontColor(INK).fontWeight(FontWeight.Bold)
            Row() {
              Text('作品库 · ' + this.works.length + ' 件').fontSize(14).fontColor(MUTED)
              Blank()
              Button('狼首示例')
                .height(36).fontSize(13).backgroundColor(WHITE).fontColor(INK)
                .enabled(!this.loading && !this.loadFailed && this.works.length < MAX_WORKS)
                .onClick(() => this.create('狼首徽章', wolfPixels()))
            }.width('100%')
          }.width('100%').alignItems(HorizontalAlign.Start)
            .padding({ left: 18, top: 19, bottom: 19, right: 18 })
            .backgroundColor(MINT).borderRadius(16)

          if (this.loading) {
            LoadingProgress().width(32).height(32).color(INK)
          } else if (this.loadFailed) {
            Text('作品库读取失败。').fontSize(16).fontColor(INK)
            Button('重试').height(44).fontColor(INK).backgroundColor(MINT).onClick(() => { void this.load(); })
          } else if (this.works.length === 0) {
            this.emptyLibrary()
          } else {
            if (this.works.length >= MAX_WORKS) {
              Text('作品库已满，请先删除一件作品。').fontSize(14).fontColor(MUTED)
            }
            GridRow({ columns: 2, gutter: 12 }) {
              ForEach(this.works, (work: BadgeWork) => {
                GridCol({ span: 1 }) {
                  this.workCard(work)
                }
              }, (work: BadgeWork) => work.id + '-' + work.updatedAt)
            }.width('100%')
          }
        }.width('100%').constraintSize({ maxWidth: 620 })
          .padding({ left: 16, top: 14, right: 16, bottom: 20 })
      }.width('100%').height('100%').align(Alignment.Top)
    }.hideTitleBar(true).mode(NavigationMode.Stack).backgroundColor(PAPER)
      .navDestination(this.destination)
  }
}

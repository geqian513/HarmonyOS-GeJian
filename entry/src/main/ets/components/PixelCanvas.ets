import { COLORS, GRID, emptyPixels } from '../editor/PixelEditor';

export const PAPER: string = '#F7F4ED';
export const INK: string = '#232E2A';
export const MUTED: string = '#505F55';
export const LINE: string = '#DCDDD2';
export const MINT: string = '#D7EBA9';
export const WHITE: string = '#FFFEF9';

export interface PixelInput {
  type: TouchType;
  id: number;
  x: number;
  y: number;
}

@Component
export struct PixelCanvas {
  @Prop @Watch('redraw') cells: number[] = emptyPixels();
  @Prop @Watch('redraw') grid: boolean = false;
  @Prop @Watch('redraw') tone: number = 0;
  interactive: boolean = false;
  onInput: (input: PixelInput) => void = () => {};
  private settings: RenderingContextSettings = new RenderingContextSettings(false);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);

  private redraw(): void {
    const width: number = this.context.width;
    const height: number = this.context.height;
    if (width <= 0 || height <= 0) {
      return;
    }
    const stepX: number = width / GRID;
    const stepY: number = height / GRID;
    for (let y = 0; y < GRID; y++) {
      for (let x = 0; x < GRID; x++) {
        const color: number = this.cells[y * GRID + x];
        if (color > 0) {
          this.context.fillStyle = COLORS[color];
        } else if (this.tone === 2) {
          this.context.fillStyle = '#232E2A';
        } else if (this.tone === 1) {
          this.context.fillStyle = '#FFFFFF';
        } else {
          this.context.fillStyle = (x + y) % 2 === 0 ? '#FFFEF9' : '#E9EBE2';
        }
        this.context.fillRect(x * stepX, y * stepY, stepX, stepY);
      }
    }
    if (this.grid) {
      this.context.strokeStyle = '#351E3026';
      this.context.lineWidth = 0.5;
      this.context.beginPath();
      for (let i = 1; i < GRID; i++) {
        this.context.moveTo(i * stepX, 0);
        this.context.lineTo(i * stepX, height);
        this.context.moveTo(0, i * stepY);
        this.context.lineTo(width, i * stepY);
      }
      this.context.stroke();
    }
  }

  build() {
    Canvas(this.context)
      .width('100%')
      .height('100%')
      .onReady(() => this.redraw())
      .onTouch((event: TouchEvent) => {
        if (!this.interactive || this.context.width <= 0 || this.context.height <= 0) {
          return;
        }
        event.stopPropagation();
        for (const point of event.changedTouches) {
          this.onInput({
            type: event.type, id: point.id,
            x: Math.floor(point.x * GRID / this.context.width),
            y: Math.floor(point.y * GRID / this.context.height)
          });
        }
      })
  }
}

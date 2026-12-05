export const GRID: number = 16;
export const CELL_COUNT: number = GRID * GRID;
export const MAX_WORKS: number = 30;
export const MAX_NAME: number = 24;
const HISTORY_LIMIT: number = 40;
// 0 is transparent.
export const COLORS: string[] = [
  '#FFFFFF00', '#232E2A', '#FFFBEE', '#2D7054', '#9BBD81', '#D7EBA9', '#F9CB67',
  '#EF834F', '#CD5349', '#E490AB', '#775A9D', '#3D72A5', '#87BFC7'
];

export interface BadgeWork {
  id: string;
  name: string;
  updatedAt: number;
  cells: number[];
}

export function emptyPixels(): number[] {
  return new Array<number>(CELL_COUNT).fill(0);
}

export function starterPixels(): number[] {
  const rows: string[] = [
    '0000000000000000', '0000000000000000', '0000011111100000', '0001144444411000',
    '0014444554444100', '0144445555444410', '0144455555544410', '0144515551544410',
    '0144555555544410', '0014455115444100', '0001445555441000', '0000144444410000',
    '0000014444100000', '0000001111000000', '0000000000000000', '0000000000000000'
  ];
  const cells: number[] = emptyPixels();
  for (let y = 0; y < GRID; y++) {
    for (let x = 0; x < GRID; x++) {
      cells[y * GRID + x] = Number(rows[y][x]);
    }
  }
  return cells;
}

export function validPixels(cells: number[]): boolean {
  return Array.isArray(cells) && cells.length === CELL_COUNT &&
    cells.every((cell: number) => validColor(cell));
}

export function wolfPixels(): number[] {
  // Each row stores the left half of the wolf; reflect it across the center.
  const rows: string[] = [
    '00000000', '00100000', '00110000', '01B11000',
    '01BC1100', '01BCC111', '01BBCCBB', '001BCCCC',
    '01BBCCB2', '1BB1166C', '01BBC16C', '001BCC22',
    '0001C221', '00001C11', '000001B2', '00000011'
  ];
  const cells: number[] = emptyPixels();
  for (let y = 0; y < GRID; y++) {
    for (let x = 0; x < GRID / 2; x++) {
      const color: number = parseInt(rows[y][x], 16);
      cells[y * GRID + x] = color;
      cells[y * GRID + GRID - 1 - x] = color;
    }
  }
  return cells;
}

function validColor(color: number): boolean {
  return Number.isInteger(color) && color >= 0 && color < COLORS.length;
}

function inBounds(x: number, y: number): boolean {
  return Number.isInteger(x) && Number.isInteger(y) && x >= 0 && y >= 0 && x < GRID && y < GRID;
}

export class PixelEditor {
  private cells: number[];
  private past: number[][] = [];
  private future: number[][] = [];
  private strokeBefore: number[] | undefined = undefined;
  private lastX: number = -1;
  private lastY: number = -1;
  private strokeColor: number = 0;
  private mirrored: boolean = false;
  private strokeChanged: boolean = false;

  constructor(cells: number[]) {
    this.cells = validPixels(cells) ? cells.slice() : emptyPixels();
  }

  snapshot(): number[] {
    return this.cells.slice();
  }

  canUndo(): boolean {
    return this.past.length > 0;
  }

  canRedo(): boolean {
    return this.future.length > 0;
  }

  beginStroke(x: number, y: number, color: number, mirror: boolean): boolean {
    if (!inBounds(x, y) || !validColor(color)) {
      return false;
    }
    this.endStroke();
    this.strokeBefore = this.snapshot();
    this.lastX = x;
    this.lastY = y;
    this.strokeColor = color;
    this.mirrored = mirror;
    this.strokeChanged = this.paint(x, y);
    return this.strokeChanged;
  }

  extendStroke(x: number, y: number): boolean {
    if (this.strokeBefore === undefined) {
      return false;
    }
    if (!inBounds(x, y)) {
      this.lastX = -1;
      this.lastY = -1;
      return false;
    }
    let currentX: number = this.lastX < 0 ? x : this.lastX;
    let currentY: number = this.lastY < 0 ? y : this.lastY;
    const dx: number = Math.abs(x - currentX);
    const dy: number = -Math.abs(y - currentY);
    const stepX: number = currentX < x ? 1 : -1;
    const stepY: number = currentY < y ? 1 : -1;
    let error: number = dx + dy;
    let changed: boolean = false;
    // Connect sparse touch samples so fast strokes do not leave gaps.
    while (true) {
      if (this.paint(currentX, currentY)) {
        changed = true;
      }
      if (currentX === x && currentY === y) {
        break;
      }
      const doubled: number = 2 * error;
      if (doubled >= dy) {
        error += dy;
        currentX += stepX;
      }
      if (doubled <= dx) {
        error += dx;
        currentY += stepY;
      }
    }
    this.lastX = x;
    this.lastY = y;
    this.strokeChanged = this.strokeChanged || changed;
    return changed;
  }

  endStroke(): boolean {
    const before: number[] | undefined = this.strokeBefore;
    const changed: boolean = this.strokeChanged;
    this.strokeBefore = undefined;
    this.strokeChanged = false;
    if (before !== undefined && changed) {
      this.record(before);
      return true;
    }
    return false;
  }

  fill(x: number, y: number, color: number): boolean {
    if (!inBounds(x, y) || !validColor(color)) {
      return false;
    }
    this.endStroke();
    const first: number = y * GRID + x;
    const original: number = this.cells[first];
    if (original === color) {
      return false;
    }
    const before: number[] = this.snapshot();
    const queue: number[] = [];
    this.enqueue(first, original, color, queue);
    for (let i = 0; i < queue.length; i++) {
      const index: number = queue[i];
      const column: number = index % GRID;
      if (column > 0) {
        this.enqueue(index - 1, original, color, queue);
      }
      if (column < GRID - 1) {
        this.enqueue(index + 1, original, color, queue);
      }
      if (index >= GRID) {
        this.enqueue(index - GRID, original, color, queue);
      }
      if (index < CELL_COUNT - GRID) {
        this.enqueue(index + GRID, original, color, queue);
      }
    }
    this.record(before);
    return true;
  }

  undo(): boolean {
    this.endStroke();
    const previous: number[] | undefined = this.past.pop();
    if (previous === undefined) {
      return false;
    }
    this.future.push(this.cells);
    this.cells = previous;
    return true;
  }

  redo(): boolean {
    this.endStroke();
    const next: number[] | undefined = this.future.pop();
    if (next === undefined) {
      return false;
    }
    this.past.push(this.cells);
    this.cells = next;
    return true;
  }

  private enqueue(index: number, original: number, color: number, queue: number[]): void {
    if (this.cells[index] === original) {
      this.cells[index] = color;
      queue.push(index);
    }
  }

  private paint(x: number, y: number): boolean {
    const index: number = y * GRID + x;
    const mirrorIndex: number = y * GRID + (GRID - 1 - x);
    const changed: boolean = this.cells[index] !== this.strokeColor ||
      (this.mirrored && this.cells[mirrorIndex] !== this.strokeColor);
    this.cells[index] = this.strokeColor;
    if (this.mirrored) {
      this.cells[mirrorIndex] = this.strokeColor;
    }
    return changed;
  }

  private record(before: number[]): void {
    this.past.push(before);
    if (this.past.length > HISTORY_LIMIT) {
      this.past.shift();
    }
    this.future = [];
  }
}

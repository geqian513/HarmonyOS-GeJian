import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BadgeWork, MAX_NAME, MAX_WORKS, validPixels } from '../editor/PixelEditor';

const STORE_NAME: string = 'badge_library';
const STORE_KEY: string = 'library';
const CURRENT_VERSION: number = 1;

interface SavedLibrary {
  version: number;
  works: BadgeWork[];
}

export class BadgeRepository {
  private context: common.Context;

  constructor(context: common.Context) {
    this.context = context;
  }

  async load(): Promise<BadgeWork[]> {
    const store: preferences.Preferences = await preferences.getPreferences(this.context, { name: STORE_NAME });
    const stored: preferences.ValueType = await store.get(STORE_KEY, '');
    if (stored === '') {
      return [];
    }
    if (typeof stored !== 'string') {
      throw new Error('存档类型无效');
    }
    const library: SavedLibrary = JSON.parse(stored) as SavedLibrary;
    if (!library || library.version !== CURRENT_VERSION || !Array.isArray(library.works) ||
      library.works.length > MAX_WORKS) {
      throw new Error('存档版本或格式无效');
    }
    const ids: Set<string> = new Set<string>();
    for (const work of library.works) {
      if (!work || typeof work.id !== 'string' || work.id.length === 0 || ids.has(work.id) ||
        typeof work.name !== 'string' || work.name.trim().length === 0 || work.name.length > MAX_NAME ||
        !Number.isFinite(work.updatedAt) || !validPixels(work.cells)) {
        throw new Error('存档包含无效作品');
      }
      ids.add(work.id);
    }
    return library.works;
  }

  async save(works: BadgeWork[]): Promise<void> {
    const library: SavedLibrary = { version: CURRENT_VERSION, works: works };
    const store: preferences.Preferences = await preferences.getPreferences(this.context, { name: STORE_NAME });
    // Restore the in-memory value if flush fails so a retry starts from the prior snapshot.
    const previous: preferences.ValueType = await store.get(STORE_KEY, '');
    await store.put(STORE_KEY, JSON.stringify(library));
    try {
      await store.flush();
    } catch {
      await store.put(STORE_KEY, previous);
      throw new Error('作品写入失败');
    }
  }
}

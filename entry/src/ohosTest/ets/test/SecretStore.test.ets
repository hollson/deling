import { describe, it, expect } from '@ohos/hypium';
import { fileIo as fs } from '@kit.CoreFileKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { DuplicateMatch, ISecretItem, SecretStore, findSameAccount, sortItems } from 'utils';

// 每个用例用独立子目录，避免落到应用的 secret.json 上
const BASE_DIR: string = abilityDelegatorRegistry.getAbilityDelegator().getAppContext().filesDir;
const FILES: string[] = ['/secret.json', '/secret.json.bak', '/secret.json.tmp'];

async function prepare(name: string): Promise<string> {
  const dir: string = `${BASE_DIR}/ut_${name}`;
  try {
    if (!(await fs.access(dir))) {
      await fs.mkdir(dir);
    }
    for (const file of FILES) {
      const path: string = dir + file;
      if (await fs.access(path)) {
        await fs.unlink(path);
      }
    }
    return dir;
  } catch (e) {
    throw new Error(`prepare(${name}) failed: ${e}`);
  }
}

async function writeRaw(filePath: string, content: string): Promise<void> {
  try {
    const fd: number = (await fs.open(filePath, fs.OpenMode.READ_WRITE | fs.OpenMode.CREATE | fs.OpenMode.TRUNC)).fd;
    await fs.write(fd, content);
    fs.closeSync(fd);
  } catch (e) {
    throw new Error(`writeRaw failed: ${e}`);
  }
}

function buildItem(secret: string, note: string): ISecretItem {
  return {
    type: 'normal',
    issuer: 'Google',
    account: 'example@gmail.com',
    note: note,
    secret: secret,
    digit: 6,
    timeStep: 30,
    algorithm: 'SHA1',
    raw: '',
    source: 'manual',
    sort: 0
  };
}

export default function secretStoreTest() {
  describe('SecretStore', () => {
    it('addAndList', 0, async (done: Function) => {
      const dir: string = await prepare('add');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'primary'));
      const list: ISecretItem[] = await store.list();
      expect(list.length).assertEqual(1);
      expect(list[0].note).assertEqual('primary');
      expect(await store.exists('JBSWY3DPEHPK3PXP')).assertTrue();
      done();
    })

    // 排序值由仓库分配：新增按顺序追加；resort 整表重编后显示顺序随 sort 走
    it('resortReassignsSort', 0, async (done: Function) => {
      const dir: string = await prepare('resort');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'a'));
      await store.add(buildItem('GEZDGNBVGY3TQOJQ', 'b'));
      await store.resort(['GEZDGNBVGY3TQOJQ', 'JBSWY3DPEHPK3PXP']);
      const sorted: ISecretItem[] = sortItems(await store.list());
      expect(sorted.length).assertEqual(2);
      expect(sorted[0].note).assertEqual('b');
      expect(sorted[1].note).assertEqual('a');
      done();
    })

    // 判重按规范化后的密钥比较：空格与大小写不影响判定
    it('rejectDuplicate', 0, async (done: Function) => {
      const dir: string = await prepare('dup');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'first'));
      let rejected: boolean = false;
      try {
        await store.add(buildItem('jbswy3dpehpk3pxp', 'second'));
      } catch (e) {
        rejected = true;
      }
      expect(rejected).assertTrue();
      const list: ISecretItem[] = await store.list();
      expect(list.length).assertEqual(1);
      expect(list[0].note).assertEqual('first');
      done();
    })

    it('updateKeepsCreatedAt', 0, async (done: Function) => {
      const dir: string = await prepare('update');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'old'));
      const before: ISecretItem = (await store.get('JBSWY3DPEHPK3PXP')) as ISecretItem;
      const next: ISecretItem = buildItem('JBSWY3DPEHPK3PXP', 'new');
      next.createdAt = before.createdAt;
      await store.update(next);
      const after: ISecretItem = (await store.get('JBSWY3DPEHPK3PXP')) as ISecretItem;
      expect(after.note).assertEqual('new');
      expect(after.createdAt).assertEqual(before.createdAt);
      done();
    })

    // 删除幂等：不存在的密钥重复删除不报错，也不产生新写入
    it('removeIsIdempotent', 0, async (done: Function) => {
      const dir: string = await prepare('remove');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'only'));
      await store.remove('JBSWY3DPEHPK3PXP');
      expect((await store.list()).length).assertEqual(0);
      await store.remove('JBSWY3DPEHPK3PXP');
      expect((await store.list()).length).assertEqual(0);
      done();
    })

    // 整份文件损坏时必须拒写，避免用内存空数组覆盖用户数据
    it('rejectWriteOnCorruptFile', 0, async (done: Function) => {
      const dir: string = await prepare('corrupt');
      const filePath: string = dir + '/secret.json';
      await writeRaw(filePath, '{broken json');
      const store: SecretStore = new SecretStore(dir);
      let rejected: boolean = false;
      try {
        await store.add(buildItem('JBSWY3DPEHPK3PXP', 'x'));
      } catch (e) {
        rejected = true;
      }
      expect(rejected).assertTrue();
      const text: string = await fs.readText(filePath);
      expect(text).assertEqual('{broken json');
      done();
    })

    // 写入失败或中断后，主文件仍可被下一次启动完整读出；落盘是密文，明文不出现在文件里
    it('keepBackupOfPreviousVersion', 0, async (done: Function) => {
      const dir: string = await prepare('backup');
      const store: SecretStore = new SecretStore(dir);
      await store.add(buildItem('JBSWY3DPEHPK3PXP', 'v1'));
      expect(await fs.access(dir + '/secret.json')).assertTrue();
      await store.add(buildItem('GEZDGNBVGY3TQOJQ', 'v2'));
      expect(await fs.access(dir + '/secret.json.bak')).assertTrue();

      const raw: string = await fs.readText(dir + '/secret.json');
      expect(raw.indexOf('v1') === -1).assertTrue();
      expect(await fs.access(dir + '/secret.json.tmp')).assertFalse();

      const reopened: SecretStore = new SecretStore(dir);
      expect((await reopened.list()).length).assertEqual(2);
      done();
    })

    // 密文解不开（换机、密钥被清）时必须拒写，且原文件保持原样留给用户取证
    it('rejectWriteOnUndecryptableFile', 0, async (done: Function) => {
      const dir: string = await prepare('undecryptable');
      const filePath: string = dir + '/secret.json';
      const fake: string = '{"version":2,"iv":"AAAA","cipher":"BBBB","mac":"CCCC"}';
      await writeRaw(filePath, fake);
      const store: SecretStore = new SecretStore(dir);

      let readable: boolean = true;
      try {
        await store.list();
      } catch (e) {
        readable = false;
      }
      expect(readable).assertFalse();
      expect(store.isUnreadable()).assertTrue();

      let rejected: boolean = false;
      try {
        await store.add(buildItem('JBSWY3DPEHPK3PXP', 'x'));
      } catch (e) {
        rejected = true;
      }
      expect(rejected).assertTrue();
      expect(await fs.readText(filePath)).assertEqual(fake);
      done();
    })
  })

  describe('findSameAccount', () => {
    // issuer 忽略大小写、account 精确匹配：命中即同一账号
    it('sameIssuerAndAccount', 0, () => {
      const existing: ISecretItem = buildItem('AAA', 'work');
      const match: DuplicateMatch = findSameAccount([existing], buildItem('BBB', 'other'));
      expect(match.ambiguous).assertFalse();
      expect(match.item === existing).assertTrue();
    })

    // issuer 不同：即便 account 相同也不是同一账号
    it('differentIssuer', 0, () => {
      const existing: ISecretItem = buildItem('AAA', 'work');
      const other: ISecretItem = buildItem('BBB', 'other');
      other.issuer = 'GitHub';
      const match: DuplicateMatch = findSameAccount([existing], other);
      expect(match.ambiguous).assertFalse();
      expect(match.item === undefined).assertTrue();
    })

    // issuer 缺失：title 相同且非空 → 同一账号；title 不同 → 不同账号
    it('titleFallbackWhenIssuerMissing', 0, () => {
      const existing: ISecretItem = buildItem('AAA', 'work');
      existing.issuer = '';
      const same: ISecretItem = buildItem('BBB', 'work');
      same.issuer = '';
      const hit: DuplicateMatch = findSameAccount([existing], same);
      expect(hit.ambiguous).assertFalse();
      expect(hit.item === existing).assertTrue();

      const different: ISecretItem = buildItem('BBB', 'personal');
      different.issuer = '';
      const miss: DuplicateMatch = findSameAccount([existing], different);
      expect(miss.ambiguous).assertFalse();
      expect(miss.item === undefined).assertTrue();
    })

    // issuer 与 title 都为空：证据不足，必须拒绝添加而不是猜测覆盖
    it('ambiguousWhenTitleMissing', 0, () => {
      const existing: ISecretItem = buildItem('AAA', '');
      existing.issuer = '';
      const candidate: ISecretItem = buildItem('BBB', '');
      candidate.issuer = '';
      const match: DuplicateMatch = findSameAccount([existing], candidate);
      expect(match.ambiguous).assertTrue();
      expect(match.item === undefined).assertTrue();
    })

    // candidate 的 issuer 与已有条目一方缺失：不属于同一账号，不做 title 兜底
    it('issuerPresenceMismatch', 0, () => {
      const existing: ISecretItem = buildItem('AAA', 'work');
      const noIssuer: ISecretItem = buildItem('BBB', 'work');
      noIssuer.issuer = '';
      const miss: DuplicateMatch = findSameAccount([existing], noIssuer);
      expect(miss.ambiguous).assertFalse();
      expect(miss.item === undefined).assertTrue();
    })
  })
}

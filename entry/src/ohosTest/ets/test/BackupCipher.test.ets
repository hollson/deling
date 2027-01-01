import { describe, it, expect } from '@ohos/hypium';
import { decryptBackup, encryptBackup, isEncryptedBackup, passphraseIssue } from 'utils';

const PLAIN: string = '[{"secret":"JBSWY3DPEHPK3PXP","issuer":"Google","account":"a@b.com"}]';
const PASS: string = 'correct horse battery';

export default function backupCipherTest() {
  describe('BackupCipher', () => {
    it('roundTrip', 0, async (done: Function) => {
      const encrypted: string = await encryptBackup(PLAIN, PASS);
      expect(isEncryptedBackup(encrypted)).assertTrue();
      expect(encrypted.includes('JBSWY3DPEHPK3PXP')).assertFalse();
      expect(encrypted.includes('"appName": "Deling Authenticator"')).assertTrue();
      expect(await decryptBackup(encrypted, PASS)).assertEqual(PLAIN);
      done();
    })

    it('rejectWrongPassphrase', 0, async (done: Function) => {
      const encrypted: string = await encryptBackup(PLAIN, PASS);
      let failed: boolean = false;
      try {
        await decryptBackup(encrypted, `${PASS}x`);
      } catch (e) {
        failed = true;
      }
      expect(failed).assertTrue();
      done();
    })

    // 文件头参与 AAD 也参与派生：任一字段被改都解不开
    it('rejectTamperedHeader', 0, async (done: Function) => {
      const encrypted: string = await encryptBackup(PLAIN, PASS);
      let failed: boolean = false;
      try {
        await decryptBackup(encrypted.replace('"iter": 600000', '"iter": 610000'), PASS);
      } catch (e) {
        failed = true;
      }
      expect(failed).assertTrue();
      done();
    })

    it('rejectLoweredIterations', 0, async (done: Function) => {
      const encrypted: string = await encryptBackup(PLAIN, PASS);
      let failed: boolean = false;
      try {
        // 降到下限以下：即使口令正确也直接拒绝
        await decryptBackup(encrypted.replace('"iter": 600000', '"iter": 1000'), PASS);
      } catch (e) {
        failed = true;
      }
      expect(failed).assertTrue();
      done();
    })

    // 数组不是本应用产物，不能被误判成加密格式
    it('plainArrayIsNotEncrypted', 0, () => {
      expect(isEncryptedBackup(PLAIN)).assertFalse();
      expect(isEncryptedBackup('not json')).assertFalse();
    })

    it('passphraseIssue', 0, () => {
      expect(passphraseIssue('abc')).assertEqual('short');
      expect(passphraseIssue('12345678')).assertEqual('digits');
      expect(passphraseIssue('aaaaaaaa')).assertEqual('repeat');
      expect(passphraseIssue(PASS)).assertEqual('');
    })
  })
}

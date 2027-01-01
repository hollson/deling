import { describe, it, expect } from '@ohos/hypium';
import { AccountFormModel, isBase32 } from 'accounts';
import { ISecretItem } from 'utils';

function buildItem(): ISecretItem {
  return {
    type: 'normal',
    issuer: 'Google',
    account: 'example@gmail.com',
    note: 'old note',
    secret: 'JBSWY3DPEHPK3PXP',
    digit: 8,
    timeStep: 60,
    algorithm: 'SHA256',
    raw: 'otpauth://totp/Google:example@gmail.com?secret=JBSWY3DPEHPK3PXP',
    createdAt: 1700000000000,
    remark: 'old remark',
    source: 'scan',
    sort: 7
  };
}

export default function accountFormModelTest() {
  describe('AccountFormModel', () => {
    it('manualCreateRequiresIdentity', 0, () => {
      const model = new AccountFormModel('add', 'manual');
      expect(model.validateIdentity()).assertFalse();
      expect(model.issuerMissing).assertTrue();
      expect(model.accountMissing).assertTrue();

      model.onIssuerInput('Google');
      model.onAccountInput('example@gmail.com');
      expect(model.validateIdentity()).assertTrue();
    });

    it('editModeSkipsIdentityCheck', 0, () => {
      const model = new AccountFormModel('edit', 'scan');
      expect(model.validateIdentity()).assertTrue();
      expect(model.issuerMissing).assertFalse();
      expect(model.accountMissing).assertFalse();
    });

    it('secretInputValidatesBase32', 0, () => {
      expect(isBase32('JBSWY3DPEHPK3PXP')).assertTrue();
      expect(isBase32('not base32!!')).assertFalse();

      const model = new AccountFormModel('add', 'manual');
      model.onSecretInput('JBSWY3DPEHPK3PXP');
      expect(model.secret).assertEqual('JBSWY3DPEHPK3PXP');
      expect(model.secretInvalid).assertFalse();

      model.onSecretInput('not base32!!');
      expect(model.secretInvalid).assertTrue();

      model.onSecretInput('');
      expect(model.secret).assertEqual('');
      expect(model.secretInvalid).assertFalse();
    });

    it('loadOriginFillsSecretOnlyForScan', 0, () => {
      const scan = new AccountFormModel('add', 'scan');
      scan.loadOrigin(buildItem());
      expect(scan.secret).assertEqual('JBSWY3DPEHPK3PXP');
      expect(scan.digit).assertEqual(8);

      const manual = new AccountFormModel('add', 'manual');
      manual.loadOrigin(buildItem());
      expect(manual.secret).assertEqual('');
    });

    it('buildNewItemUsesOriginForScan', 0, () => {
      const model = new AccountFormModel('add', 'scan');
      model.loadOrigin(buildItem());
      model.onNoteInput('new note');
      model.onRemarkInput('new remark');
      const item = model.buildNewItem(buildItem());
      expect(item.issuer).assertEqual('Google');
      expect(item.account).assertEqual('example@gmail.com');
      expect(item.raw).assertEqual('otpauth://totp/Google:example@gmail.com?secret=JBSWY3DPEHPK3PXP');
      expect(item.note).assertEqual('new note');
      expect(item.source).assertEqual('scan');
      expect(item.sort).assertEqual(0);
    });

    it('buildEditedItemKeepsIdentityAndSort', 0, () => {
      const origin = buildItem();
      const model = new AccountFormModel('edit', 'scan');
      model.loadOrigin(origin);
      model.onNoteInput('new note');
      model.onRemarkInput('new remark');
      const item = model.buildEditedItem(origin);
      expect(item.issuer).assertEqual('Google');
      expect(item.secret).assertEqual('JBSWY3DPEHPK3PXP');
      expect(item.digit).assertEqual(8);
      expect(item.sort).assertEqual(7);
      expect(item.note).assertEqual('new note');
      expect(item.remark).assertEqual('new remark');
    });
  });
}

import { describe, it, expect } from '@ohos/hypium';
import { JSON } from '@kit.ArkTS';
import { isValidImportItem, parseImportRows } from 'utils';

function validRow(): Record<string, Object> {
  return {
    secret: 'JBSWY3DPEHPK3PXP',
    digit: 6,
    timeStep: 30,
    algorithm: 'SHA1',
    note: 'primary'
  };
}

function rowsJson(rows: Record<string, Object>[]): string {
  return JSON.stringify(rows);
}

export default function importRulesTest() {
  describe('ImportRules', () => {
    it('validRowPasses', 0, () => {
      expect(isValidImportItem(validRow())).assertTrue();
    });

    it('rejectsMissingSecretAndOutOfRangeParams', 0, () => {
      const missingSecret: Record<string, Object> = { digit: 6, timeStep: 30, algorithm: 'SHA1' };
      expect(isValidImportItem(missingSecret)).assertFalse();

      const badDigit: Record<string, Object> = { secret: 'AAA', digit: 7, timeStep: 30, algorithm: 'SHA1' };
      expect(isValidImportItem(badDigit)).assertFalse();

      const badPeriod: Record<string, Object> = { secret: 'AAA', digit: 6, timeStep: 45, algorithm: 'SHA1' };
      expect(isValidImportItem(badPeriod)).assertFalse();

      const badAlgorithm: Record<string, Object> = { secret: 'AAA', digit: 6, timeStep: 30, algorithm: 'MD5' };
      expect(isValidImportItem(badAlgorithm)).assertFalse();
    });

    it('parseRowsAcceptsWellFormedFile', 0, () => {
      const rows = parseImportRows(rowsJson([validRow(), validRow()]));
      expect(rows.length).assertEqual(2);
    });

    it('parseRowsRejectsNonArrayAndEmptyAndInvalid', 0, () => {
      let thrown = false;
      try {
        parseImportRows('{"not":"an array"}');
      } catch (e) {
        thrown = true;
      }
      expect(thrown).assertTrue();

      thrown = false;
      try {
        parseImportRows('[]');
      } catch (e) {
        thrown = true;
      }
      expect(thrown).assertTrue();

      thrown = false;
      const bad: Record<string, Object> = { secret: '', digit: 6, timeStep: 30, algorithm: 'SHA1' };
      try {
        parseImportRows(rowsJson([validRow(), bad]));
      } catch (e) {
        thrown = true;
      }
      expect(thrown).assertTrue();
    });
  });
}

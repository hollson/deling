import secretStoreTest from './SecretStore.test';
import backupCipherTest from './BackupCipher.test';
import accountFormModelTest from './AccountFormModel.test';
import importRulesTest from './ImportRules.test';

export default function testsuite() {
  secretStoreTest();
  backupCipherTest();
  accountFormModelTest();
  importRulesTest();
}

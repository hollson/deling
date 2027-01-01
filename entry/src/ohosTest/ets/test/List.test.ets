import secretStoreTest from './SecretStore.test';
import backupCipherTest from './BackupCipher.test';
import accountFormModelTest from './AccountFormModel.test';

export default function testsuite() {
  secretStoreTest();
  backupCipherTest();
  accountFormModelTest();
}

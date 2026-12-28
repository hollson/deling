import secretStoreTest from './SecretStore.test';
import backupCipherTest from './BackupCipher.test';

export default function testsuite() {
  secretStoreTest();
  backupCipherTest();
}

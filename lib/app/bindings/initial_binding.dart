import 'package:get/get.dart';

import '../../controllers/hojreh_controller.dart';
import '../../data/db/app_database.dart';
import '../../data/repositories/hojreh_repository.dart';
import '../../services/accounting_service.dart';
import '../../services/backup_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final db = Get.put<AppDatabase>(AppDatabase(), permanent: true);
    final repo = Get.put<HojrehRepository>(HojrehRepository(db), permanent: true);
    final accounting = Get.put<AccountingService>(
      AccountingService(repo),
      permanent: true,
    );
    final backup = Get.put<BackupService>(BackupService(db), permanent: true);

    Get.put<HojrehController>(
      HojrehController(
        repo: repo,
        accounting: accounting,
        backup: backup,
      ),
      permanent: true,
    );
  }
}

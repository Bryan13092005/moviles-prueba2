import 'package:get_it/get_it.dart';

import '../../features/andinista/presentation/pages/andinista_page.dart';
import '../../features/rescatista/presentation/pages/rescatista_page.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  if (!getIt.isRegistered<AndinistaPage>()) {
    getIt.registerFactory<AndinistaPage>(() => const AndinistaPage());
  }
  if (!getIt.isRegistered<RescatistaPage>()) {
    getIt.registerFactory<RescatistaPage>(() => const RescatistaPage());
  }
}

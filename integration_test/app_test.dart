import 'package:integration_test/integration_test.dart';

import '../test/flows/all_flows.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  registerAllFlowTests();
}

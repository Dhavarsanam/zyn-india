import 'dart:async';

import 'package:zyn/widgets/premium.dart';

/// Runs before every test file: no endless animations, so pumpAndSettle
/// can settle.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  loopingMotion = false;
  await testMain();
}

import 'package:ads/contracts/ads_clock.dart';
import 'package:ads/implementations/system_ads_clock.dart';
import 'package:core/core.dart';

part 'ads_clock.g.dart';

@Riverpod(keepAlive: true)
AdsClock adsClock(Ref ref) => SystemAdsClock();

import 'package:dav_flutter_sdk/data/enums/environment.dart';
import 'package:get_it/get_it.dart';
import 'package:dav_flutter_sdk/services/database.dart';

class DependencyInjection {
  static final GetIt _get = GetIt.instance;
  static late final Environment _environment;

  static const _defaultEnvironment = Environment.test;

  static void registerDependencies({
    Environment? environment,
  }) {
    _environment = environment ?? _defaultEnvironment;

    if (!_get.isRegistered<Environment>()) {
      _get.registerSingleton<Environment>(_environment);
    } else {
      _get.unregister<Environment>(disposingFunction: (_) {});
      _get.registerSingleton<Environment>(_environment);
    }

    if (!_get.isRegistered<Database>()) {
      _get.registerSingleton<Database>(Database());
    }
  }

  static GetIt get getIt => _get;
  static Environment get environment => _environment;
}

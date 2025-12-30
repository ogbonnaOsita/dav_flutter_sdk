import 'package:dav_flutter_sdk/constant/configurations/client_config.dart';
import 'package:dav_flutter_sdk/constant/configurations/map_screen_config.dart';
import 'package:dav_flutter_sdk/constant/configurations/plugin_theme_builder.dart';
import 'package:dav_flutter_sdk/constant/configurations/id_fields_config.dart';

class PluginConfiguration {
  final ClientConfig clientConfig;
  final MapScreenConfig mapScreenConfig;
  final PluginThemeBuilder themeBuilder;
  final IdFieldsConfig? idFieldsConfig;

  const PluginConfiguration({
    required this.clientConfig,
    required this.mapScreenConfig,
    required this.themeBuilder,
    this.idFieldsConfig,
  });

  PluginConfiguration copyWith({
    ClientConfig? clientConfig,
    MapScreenConfig? mapScreenConfig,
    PluginThemeBuilder? themeBuilder,
    IdFieldsConfig? idFieldsConfig,
  }) {
    return PluginConfiguration(
      clientConfig: clientConfig ?? this.clientConfig,
      mapScreenConfig: mapScreenConfig ?? this.mapScreenConfig,
      themeBuilder: themeBuilder ?? this.themeBuilder,
      idFieldsConfig: idFieldsConfig ?? this.idFieldsConfig,
    );
  }

  Map<String, dynamic> toJson() => {
        'clientConfig': clientConfig.toJson(),
        'mapScreenConfig': mapScreenConfig.toJson(),
        'themeBuilder': themeBuilder.toJson(),
        'idFieldsConfig': idFieldsConfig?.toJson(),
      };

  factory PluginConfiguration.fromJson(Map<String, dynamic> json) {
    return PluginConfiguration(
      clientConfig: ClientConfig.fromJson(json['clientConfig']),
      mapScreenConfig: MapScreenConfig.fromJson(json['mapScreenConfig']),
      // 'toJson' serializes using the key 'themeBuilder', so we must read the same key here.
      themeBuilder: PluginThemeBuilder.fromJson(json['themeBuilder']),
      idFieldsConfig: _parseIdFieldsConfig(json['idFieldsConfig']),
    );
  }

  static IdFieldsConfig? _parseIdFieldsConfig(dynamic json) {
    if (json is Map<String, dynamic>) {
      try {
        return IdFieldsConfig.fromJson(json);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}

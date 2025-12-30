// import 'package:flutter_test/flutter_test.dart';
// import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
// import 'package:dav_flutter_sdk/dav_flutter_sdk_platform_interface.dart';
// import 'package:dav_flutter_sdk/dav_flutter_sdk_method_channel.dart';
// import 'package:plugin_platform_interface/plugin_platform_interface.dart';

// class MockDavFlutterSdkPlatform
//     with MockPlatformInterfaceMixin
//     implements DavFlutterSdkPlatform {

//   @override
//   Future<String?> getPlatformVersion() => Future.value('42');
// }

// void main() {
//   final DavFlutterSdkPlatform initialPlatform = DavFlutterSdkPlatform.instance;

//   test('$MethodChannelDavFlutterSdk is the default instance', () {
//     expect(initialPlatform, isInstanceOf<MethodChannelDavFlutterSdk>());
//   });

//   test('getPlatformVersion', () async {
//     DavFlutterSdk davFlutterSdkPlugin = DavFlutterSdk();
//     MockDavFlutterSdkPlatform fakePlatform = MockDavFlutterSdkPlatform();
//     DavFlutterSdkPlatform.instance = fakePlatform;

//     expect(await davFlutterSdkPlugin.getPlatformVersion(), '42');
//   });
// }

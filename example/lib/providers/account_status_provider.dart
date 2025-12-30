import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'user_ref_id_provider.dart';

final accountStatusProvider = AutoDisposeAsyncNotifierProvider<
    AccountStatusNotifier, VerificationStatus?>(() {
  return AccountStatusNotifier();
});

class AccountStatusNotifier
    extends AutoDisposeAsyncNotifier<VerificationStatus?> {
  @override
  Future<VerificationStatus?> build() async {
    final userRefId = ref.watch(userRefIdProvider);
    try {
      final status = await DavFlutterSdk.getUserAccountStatus(userRefId);
      return status;

    } catch (e) {
      rethrow;
    }
  }
}

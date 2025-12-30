import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:fintech_app/providers/supabase_user_provider.dart';
import 'package:fintech_app/utils/dav_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final accountStatusProvider = AutoDisposeAsyncNotifierProvider<
    AccountStatusNotifier, VerificationStatus?>(() {
  return AccountStatusNotifier();
});

class AccountStatusNotifier
    extends AutoDisposeAsyncNotifier<VerificationStatus?> {
  @override
  Future<VerificationStatus?> build() async {
    final userData = ref.watch(currentUserProvider);

    return userData.whenData((user) async {
      if (user == null) {
        return null;
      }

      try {
        final davConfig = ref.read(davConfigProvider);
        if (!davConfig.isInitialized) {
          return VerificationStatus.NOT_STARTED;
        }
        final status = await DavFlutterSdk.getUserAccountStatus(user.userRefId);
        return status;
      } catch (e) {
        debugPrint('Error checking status in build: $e');
        return VerificationStatus.NOT_STARTED;
      }
    }).value;
  }

  Future<void> checkStatus() async {
    state = const AsyncValue.loading();
    final userData = await ref.read(currentUserProvider.future);

    if (userData == null) {
      state = const AsyncValue.data(null);
      return;
    }

    try {
      final davConfig = ref.read(davConfigProvider);
      if (!davConfig.isInitialized) {
        state = const AsyncValue.data(VerificationStatus.NOT_STARTED);
        return;
      }

      final status =
          await DavFlutterSdk.getUserAccountStatus(userData.userRefId);
      state = AsyncValue.data(status);
    } catch (e) {
      debugPrint('Error checking status: $e');
      // Provide fallback status instead of error
      state = const AsyncValue.data(VerificationStatus.NOT_STARTED);
    }
  }
}

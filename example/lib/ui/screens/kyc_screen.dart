import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:line_awesome_flutter/line_awesome_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dav_plugin_example/providers/account_status_provider.dart';

class KYCScreen extends ConsumerWidget {
  const KYCScreen({super.key});

  String _getStatusText(VerificationStatus status) {
    switch (status) {
      case VerificationStatus.NOT_STARTED:
        return "Verify your address in a few steps";
      case VerificationStatus.PENDING:
        return "Address verification in progress";
      case VerificationStatus.VERIFIED:
        return "Verify your address in a few steps";
      case VerificationStatus.FAILED:
        return "Address verification failed, click to retry";
    }
  }

  Future<void> _startVerification(BuildContext context) async {
    try {
      await DavFlutterSdk().startScreen(context);
    } catch (e) {
      debugPrint('Error starting verification: $e');
    }
  }

  Widget _buildVerificationItem({
    required String title,
    required String subtitle,
    required VerificationStatus status,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final IconData statusIcon;
    final Color color;

    switch (status) {
      case VerificationStatus.NOT_STARTED:
        statusIcon = LineAwesomeIcons.angle_right_solid;
        color = Colors.grey;
        break;
      case VerificationStatus.PENDING:
        statusIcon = CupertinoIcons.hourglass;
        color = Color(0xFFDC9704);
        break;
      case VerificationStatus.VERIFIED:
        statusIcon = Icons.check_circle;
        color = Colors.green;
        break;
      case VerificationStatus.FAILED:
        statusIcon = Icons.error;
        color = Colors.red;
        break;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: const Color(0xFF283172).withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
        child: ListTile(
          leading: Icon(
            icon,
            size: 30,
            color: const Color(0xFF262A61),
          ),
          trailing: Icon(statusIcon, color: color),
          title: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountStatus = ref.watch(accountStatusProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'KYC Verification',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(
            LineAwesomeIcons.arrow_left_solid,
            color: Colors.white,
          ),
        ),
        backgroundColor: const Color(0xFF262A61),
      ),
      body: accountStatus.when(
        data: (status) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(
                      height: 30,
                    ),
                    _buildVerificationItem(
                      title: 'BVN Verification',
                      subtitle: 'Verify your BVN in a few minutes',
                      status: VerificationStatus.VERIFIED,
                      icon: LineAwesomeIcons.shield_alt_solid,
                    ),
                    const SizedBox(height: 10),
                    _buildVerificationItem(
                      title: 'Address Verification',
                      subtitle: _getStatusText(accountStatus.value!),
                      status: accountStatus.value!,
                      icon: LineAwesomeIcons.map_marked_alt_solid,
                      onTap: 
                      // accountStatus.value == VerificationStatus.PENDING
                      //     ? () {
                      //         showDialog(
                      //           context: context,
                      //           builder: (BuildContext context) {
                      //             return Dialog(
                      //               child: Container(
                      //                 padding: EdgeInsets.symmetric(
                      //                     horizontal: 16.0, vertical: 28),
                      //                 child: Column(
                      //                   mainAxisSize: MainAxisSize.min,
                      //                   children: [
                      //                     Container(
                      //                       padding: EdgeInsets.all(14.0),
                      //                       decoration: BoxDecoration(
                      //                         color: Color(0xFFDC9704)
                      //                             .withValues(alpha: 0.2),
                      //                         borderRadius:
                      //                             BorderRadius.circular(50.0),
                      //                       ),
                      //                       child: Icon(
                      //                         CupertinoIcons.hourglass,
                      //                         color: Color(0xFFDC9704),
                      //                         size: 40,
                      //                       ),
                      //                     ),
                      //                     const SizedBox(height: 16),
                      //                     Text('Verification in progress',
                      //                         style: TextStyle(
                      //                             fontSize: 20,
                      //                             fontWeight: FontWeight.bold,
                      //                             color: Colors.grey[900])),
                      //                     const SizedBox(height: 12),
                      //                     Text(
                      //                         textAlign: TextAlign.center,
                      //                         style:
                      //                             TextStyle(color: Colors.grey),
                      //                         'Your address is currently being processed. Please wait fo the verification to complete.')
                      //                   ],
                      //                 ),
                      //               ),
                      //             );
                      //           },
                      //         );
                      //       }
                      //     : 
                          () => _startVerification(context),
                    ),
                    const SizedBox(height: 10),
                    _buildVerificationItem(
                      title: 'Biometrics Verification',
                      subtitle: 'Fingerprint, Face recognition',
                      status: VerificationStatus.VERIFIED,
                      icon: LineAwesomeIcons.fingerprint_solid,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading verification status: $error',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(accountStatusProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

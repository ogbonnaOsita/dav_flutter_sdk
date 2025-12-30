import 'package:fintech_app/providers/supabase_user_provider.dart';
import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/services/supabase_auth_service.dart';
import 'package:fintech_app/ui/screens/start_screen.dart';
import 'package:fintech_app/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AccountSettingsScreen extends ConsumerWidget {
  AccountSettingsScreen({super.key});
  final SupabaseAuthService _supabaseAuthService = SupabaseAuthService();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(currentUserProvider);
    return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          forceMaterialTransparency: true,
          title: const Text(
            'Account Settings',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: authState.when(
            data: (user) {
              return SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Column(
                        children: [
                          Stack(
                            children: [
                              CircleAvatar(
                                radius: 50,
                                backgroundColor:
                                    context.customColors.lightBackground,
                                backgroundImage: AssetImage(
                                    user?.gender == 'Male'
                                        ? 'assets/images/male.png'
                                        : 'assets/images/female.png'),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: CircleAvatar(
                                  radius: 18,
                                  backgroundColor: Constants.kPrimaryColor,
                                  child: const Icon(
                                    Icons.edit,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '${user?.firstName} ${user?.lastName}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            user?.email ?? '',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Account Details
                      _buildDetailItem(
                          'Account Number', user?.accountNumber ?? '', context),
                      _buildDetailItem(
                          'Username', user?.username ?? '', context),
                      _buildDetailItem('Email', user?.email ?? '', context),
                      _buildDetailItem(
                          'Mobile Phone', user?.phoneNumber ?? '', context),
                      _buildDetailItem('Address',
                          '${user?.houseNumber} ${user?.streetName}', context),

                      const SizedBox(height: 20),

                      _buildDetailItem('L.G.A', user?.lga ?? '', context),
                      _buildDetailItem('State', user?.state ?? '', context),

                      Column(
                        children: [
                          TextButton(
                            onPressed: () async {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                    builder: (ctx) => StartScreen()),
                                (route) => false,
                              );
                              await _supabaseAuthService.signOut();
                            },
                            child: const Text('Logout'),
                          ),
                          TextButton(
                            onPressed: () async {
                              Fluttertoast.showToast(
                                msg: "Cannot delete account at the moment",
                                toastLength: Toast.LENGTH_LONG,
                              );
                              // showDialog(
                              //   context: context,
                              //   builder: (ctx) => AlertDialog(
                              //     title: const Text('Delete Account'),
                              //     content: const Text(
                              //       'Are you sure you want to delete your account? This action cannot be undone.',
                              //     ),
                              //     actions: [
                              //       TextButton(
                              //         onPressed: () => Navigator.pop(context),
                              //         child: const Text('Cancel'),
                              //       ),
                              //       TextButton(
                              //         onPressed: () async {
                              //           try {
                              //             await _supabaseAuthService
                              //                 .deleteAccount();
                              //             await _supabaseAuthService.signOut();
                              //             Navigator.of(context)
                              //                 .pushAndRemoveUntil(
                              //               MaterialPageRoute(
                              //                   builder: (ctx) =>
                              //                       StartScreen()),
                              //               (route) => false,
                              //             );
                              //           } catch (e) {
                              //             print("Error from delete: $e");
                              //             Fluttertoast.showToast(
                              //               msg:
                              //                   "An error occured, try again later",
                              //               toastLength: Toast.LENGTH_LONG,
                              //             );
                              //           }
                              //         },
                              //         child: const Text(
                              //           'Delete',
                              //           style: TextStyle(color: Colors.red),
                              //         ),
                              //       ),
                              //     ],
                              //   ),
                              // );
                            },
                            child: const Text(
                              'Delete Account',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              );
            },
            loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
            error: (error, stack) => Center(
                  child: Text("No user data found"),
                )));
  }

  Widget _buildDetailItem(String label, String value, BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: context.customColors.lightBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: context.customColors.primaryText,
              fontSize: 16,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: context.customColors.secondaryText,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';

import 'package:dav_flutter_sdk/dav_flutter_sdk.dart';
import 'package:fintech_app/providers/account_status_provider.dart';
import 'package:fintech_app/providers/theme_provider.dart';
import 'package:fintech_app/providers/supabase_user_provider.dart';
import 'package:fintech_app/utils/constants.dart';
import 'package:fintech_app/utils/dav_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;

class Homescreen extends ConsumerStatefulWidget {
  const Homescreen({super.key});

  @override
  ConsumerState<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends ConsumerState<Homescreen>
    with WidgetsBindingObserver {
  StreamSubscription<Map<String, dynamic>>? _verificationSubscription;
  StreamSubscription<AccountResponse>? _statusSubscription;
  Map<String, dynamic>? _latestVerificationUpdate;
  VerificationStatus? _currentStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupVerificationStreams();

    // Load initial status from provider (non-blocking - uses cached value)
    _loadInitialStatus();

    // Initialize and refresh in background without blocking UI
    Future(() async {
      await _ensureDavInitialized();
      _refreshStatusInBackground();
    });
  }

  /// Load initial status from provider without waiting for API call
  void _loadInitialStatus() {
    final providerStatus = ref.read(accountStatusProvider);
    providerStatus.whenData((status) {
      if (mounted && status != null) {
        setState(() {
          _currentStatus = status;
        });
      }
    });
  }

  void _setupVerificationStreams() {
    // Listen to verification progress updates
    _verificationSubscription = DavFlutterSdk.verificationUpdates.listen(
      (update) {
        if (mounted) {
          setState(() {
            _latestVerificationUpdate = update;
          });
          debugPrint('Verification update: $update');
        }
      },
      onError: (error) {
        debugPrint('Error in verification updates stream: $error');
      },
    );

    // Listen to account status updates - this is our single source of truth
    _statusSubscription = DavFlutterSdk.accountStatusUpdates.listen(
      (account) {
        if (mounted) {
          debugPrint('Account status updated: ${account.status}');

          setState(() {
            _currentStatus = account.status;

            // Clear verification update when verification completes, fails, or stops
            if (account.status == VerificationStatus.VERIFIED ||
                account.status == VerificationStatus.FAILED ||
                account.status == VerificationStatus.NOT_STARTED) {
              _latestVerificationUpdate = null;
            }
          });

          // Also update the provider for other parts of the app
          ref.read(accountStatusProvider.notifier).checkStatus();
        }
      },
      onError: (error) {
        debugPrint('Error in account status stream: $error');
      },
    );
  }

  @override
  void dispose() {
    _verificationSubscription?.cancel();
    _statusSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Non-blocking: ensure DAV is initialized and refresh in background
      Future(() async {
        await _ensureDavInitialized();
        _refreshStatusInBackground();
      });
    }
  }

  /// Refresh status in background without blocking UI
  /// This is fire-and-forget - UI updates via streams
  void _refreshStatusInBackground() {
    final davConfig = ref.read(davConfigProvider);
    if (davConfig.isInitialized) {
      // Trigger background refresh - don't await it
      ref.read(accountStatusProvider.notifier).checkStatus().then((_) {
        // Optionally update local state when done (stream will also update it)
        if (mounted) {
          final providerStatus = ref.read(accountStatusProvider);
          providerStatus.whenData((status) {
            if (status != null && _currentStatus != status) {
              setState(() {
                _currentStatus = status;
              });
            }
          });
        }
      }).catchError((error) {
        debugPrint('Background status refresh failed: $error');
        // Don't block UI on error - stream will continue working
      });
    }
  }

  /// Refresh status for pull-to-refresh (can block UI briefly with loading indicator)
  Future<void> _refreshStatus() async {
    final davConfig = ref.read(davConfigProvider);
    if (davConfig.isInitialized) {
      try {
        // This shows loading indicator in RefreshIndicator
        await ref.read(accountStatusProvider.notifier).checkStatus();

        // Update local state from provider
        if (mounted) {
          final providerStatus = ref.read(accountStatusProvider);
          providerStatus.whenData((status) {
            if (status != null) {
              setState(() {
                _currentStatus = status;
              });
            }
          });
        }
      } catch (e) {
        debugPrint('Error refreshing status: $e');
        // Don't rethrow - RefreshIndicator will show error briefly
      }
    }
  }

  Future<void> _ensureDavInitialized() async {
    final user = await ref.read(currentUserProvider.future);
    if (user != null) {
      final davConfig = ref.read(davConfigProvider);
      if (!davConfig.isInitialized) {
        try {
          debugPrint('Initializing DAV SDK with user: ${user.userRefId}');
          final initSuccess = await davConfig.initializeWithUser(
            userRefId: user.userRefId,
            firstName: user.firstName,
            lastName: user.lastName,
            email: user.email,
            phoneNumber: user.phoneNumber,
          );

          if (initSuccess) {
            debugPrint('DAV SDK initialization successful');
          } else {
            debugPrint('DAV SDK initialization failed');
          }
        } catch (e) {
          debugPrint('Error initializing DAV SDK: $e');
        }
      } else {
        debugPrint('DAV SDK already initialized');
      }
    } else {
      debugPrint('Cannot initialize DAV SDK: User is null');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = provider.Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    final authState = ref.watch(currentUserProvider);
    final davConfig = ref.watch(davConfigProvider);

    // Use local state from stream for immediate updates, fall back to provider for initial load
    final effectiveStatus =
        _currentStatus ?? ref.watch(accountStatusProvider).value;

    // Show the verification card whenever the status is pending
    final showVerificationCard =
        (effectiveStatus == VerificationStatus.PENDING);

    return Scaffold(
      body: authState.when(
        data: (user) {
          return RefreshIndicator(
            onRefresh: _refreshStatus,
            child: SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // App Bar
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor:
                                    isDarkMode ? Colors.grey[700] : Colors.grey,
                                backgroundImage: AssetImage(
                                    user!.gender == 'Male'
                                        ? 'assets/images/male.png'
                                        : 'assets/images/female.png'),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${user.firstName} ${user.lastName}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isDarkMode ? Colors.white : Colors.black,
                                ),
                              ),
                              const SizedBox(width: 4),
                              if (effectiveStatus ==
                                  VerificationStatus.VERIFIED)
                                const Icon(
                                  Icons.verified,
                                  size: 16,
                                  color: Colors.blue,
                                ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: Icon(
                                  Icons.hexagon_outlined,
                                  color:
                                      isDarkMode ? Colors.white : Colors.black,
                                ),
                                onPressed: () {},
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.notifications_outlined,
                                  color:
                                      isDarkMode ? Colors.white : Colors.black,
                                ),
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Balance Card
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDarkMode
                              ? Constants.kPrimaryColor
                              : context.customColors.primaryDarkColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Total balance',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '₦23,000',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildActionButton(Icons.download, 'Add Money'),
                                _buildActionButton(
                                    Icons.swap_horiz, 'Transfer'),
                                _buildActionButton(
                                    Icons.upload, 'Request Money'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Real-time Verification Status Card
                    if (showVerificationCard)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blue.shade400,
                                Colors.blue.shade600,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.blue.withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.verified_user,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Address Verification',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'In Progress',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(
                                          Icons.circle,
                                          color: Colors.greenAccent,
                                          size: 12,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'LIVE',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (_latestVerificationUpdate != null) ...[
                                const SizedBox(height: 16),
                                const Divider(
                                    color: Colors.white24, thickness: 1),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _buildVerificationStat(
                                      icon: Icons.timer_outlined,
                                      label: 'Duration',
                                      value: _formatDuration(
                                          _latestVerificationUpdate!['duration']
                                              as int? ?? 0),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 40,
                                      color: Colors.white24,
                                    ),
                                    _buildVerificationStat(
                                      icon: Icons.location_on_outlined,
                                      label: 'Status',
                                      value: _latestVerificationUpdate![
                                                  'inBuffer'] ==
                                              true
                                          ? 'In Zone'
                                          : 'Outside',
                                      valueColor: _latestVerificationUpdate![
                                                  'inBuffer'] ==
                                              true
                                          ? Colors.greenAccent
                                          : Colors.orangeAccent,
                                    ),
                                    Container(
                                      width: 1,
                                      height: 40,
                                      color: Colors.white24,
                                    ),
                                    _buildVerificationStat(
                                      icon: Icons.access_time,
                                      label: 'Elapsed',
                                      value: _formatDuration(
                                          _latestVerificationUpdate![
                                                  'elapsedTime'] as int? ??
                                              0),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                    // Payments Section
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Row(
                        children: [
                          Text(
                            'Payments',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDarkMode ? Colors.white : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Payment Options Grid
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: GridView.count(
                        shrinkWrap: true,
                        crossAxisCount: 4,
                        mainAxisSpacing: 20,
                        crossAxisSpacing: 20,
                        children: [
                          _buildPaymentOption(
                              Icons.phone_android, 'Airtime', isDarkMode),
                          _buildPaymentOption(
                              Icons.data_usage, 'Data', isDarkMode),
                          _buildPaymentOption(Icons.tv, 'TV', isDarkMode),
                          _buildPaymentOption(
                              Icons.wifi, 'Internet', isDarkMode),
                          _buildPaymentOption(
                              Icons.electric_bolt, 'Electricity', isDarkMode),
                          _buildPaymentOption(
                              Icons.local_offer, 'Deals', isDarkMode),
                          _buildPaymentOption(Icons.games, 'Games', isDarkMode),
                          _buildPaymentOption(
                              Icons.more_horiz, 'More', isDarkMode),
                        ],
                      ),
                    ),

                    // KYC Upgrade Banner
                    if (effectiveStatus != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDarkMode
                                ? Colors.grey[800]
                                : Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: GestureDetector(
                            onTap: () async {
                              final initSuccess =
                                  await davConfig.initializeWithUser(
                                userRefId: user.userRefId,
                                firstName: user.firstName,
                                lastName: user.lastName,
                                email: user.email,
                                phoneNumber: user.phoneNumber,
                              );

                              if (!initSuccess) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Unable to start verification. Please try again later.'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                                return;
                              }

                              if (true
                                  // accountStatus.value == VerificationStatus.NOT_STARTED ||
                                  //     accountStatus.value == VerificationStatus.FAILED ||
                                  //     accountStatus.value == VerificationStatus.VERIFIED
                                  ) {
                                try {
                                  final result = await DavFlutterSdk()
                                      .startScreen(context);
                                  if (result != null) {
                                    debugPrint(
                                        'Screen completed with result: $result');
                                    await _refreshStatus();
                                  } else {
                                    debugPrint('Screen was cancelled');
                                  }
                                } catch (e) {
                                  debugPrint('Error: $e');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Error: ${e.toString()}'),
                                      backgroundColor: Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            child: VerificationStatusWidget(
                              status: effectiveStatus,
                              isDarkMode: isDarkMode,
                            ),
                          ),
                        ),
                      ),

                    // Refer & Earn Banner
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color:
                              isDarkMode ? Colors.pink[900] : Colors.pink[50],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.campaign, color: Colors.pink),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Get ₦500 bonus for each user you...',
                                style: TextStyle(
                                  color:
                                      isDarkMode ? Colors.white : Colors.black,
                                ),
                              ),
                            ),
                            Icon(Icons.close,
                                color: isDarkMode
                                    ? Colors.white
                                    : Colors.grey[600]),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        loading: () => const Center(
          child: Center(
            child: CircularProgressIndicator(),
          ),
        ),
        error: (error, stack) => Center(
          child: Text('Error: Something went wrong'),
        ),
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentOption(IconData icon, String label, bool isDarkMode) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDarkMode
                ? Constants.kIconBgDark
                : Constants.kPrimaryColor.withAlpha(40),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Constants.kPrimaryColor),
        ),
        const SizedBox(height: 4),
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationStat({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.white70,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  String _formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${hours}h ${minutes}m';
    } else if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    } else {
      return '${seconds}s';
    }
  }
}

class VerificationStatusWidget extends StatelessWidget {
  final VerificationStatus status;
  final bool isDarkMode;

  const VerificationStatusWidget({
    Key? key,
    required this.status,
    required this.isDarkMode,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case VerificationStatus.NOT_STARTED:
        return Row(
          children: [
            Icon(Icons.verified_user,
                color: isDarkMode ? Colors.white : Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Complete KYC verification to unlock full features',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ),
            Icon(Icons.chevron_right,
                color: isDarkMode ? Colors.white : Colors.grey[600]),
          ],
        );

      case VerificationStatus.PENDING:
        return Row(
          children: [
            Icon(Icons.pending_outlined,
                color: isDarkMode ? Colors.amber[300] : Colors.amber),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'KYC verification in progress...',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ),
            // SizedBox(
            //   width: 20,
            //   height: 20,
            //   child: CircularProgressIndicator(
            //     strokeWidth: 2,
            //     valueColor: AlwaysStoppedAnimation<Color>(
            //       isDarkMode ? Colors.amber[300]! : Colors.amber,
            //     ),
            //   ),
            // ),
          ],
        );

      case VerificationStatus.VERIFIED:
        return Row(
          children: [
            Icon(Icons.verified,
                color: isDarkMode ? Colors.green[300] : Colors.green),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'KYC verification completed successfully',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ),
            Icon(Icons.check_circle,
                color: isDarkMode ? Colors.green[300] : Colors.green),
          ],
        );

      case VerificationStatus.FAILED:
        return Row(
          children: [
            Icon(Icons.error_outline,
                color: isDarkMode ? Colors.red[300] : Colors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'KYC verification failed. Tap to retry',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                ),
              ),
            ),
            Icon(Icons.refresh,
                color: isDarkMode ? Colors.red[300] : Colors.red),
          ],
        );
    }
  }
}

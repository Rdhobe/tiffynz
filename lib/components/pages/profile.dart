import 'package:flutter/material.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/services/subscription_service.dart';
import 'package:tiffynz/services/profile_services.dart';
import 'package:tiffynz/services/stats_service.dart';
import 'package:tiffynz/models/user_profile.dart';
import 'package:tiffynz/models/user_stats.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tiffynz/components/pages/authentication/login_page.dart';
import 'package:tiffynz/components/pages/chooseplan.dart';
import 'package:tiffynz/components/pages/edit_profile.dart';
import 'package:tiffynz/components/pages/wallet.dart';
import 'package:tiffynz/components/pages/settings.dart';
import 'package:tiffynz/components/pages/help_support.dart';
import 'package:tiffynz/components/widgets/plan_upgrade_card.dart';
import 'package:tiffynz/components/pages/address_page.dart';
class ProfileSummaryPage extends StatefulWidget {
  const ProfileSummaryPage({super.key});

  @override
  State<ProfileSummaryPage> createState() => _ProfileSummaryPageState();
}

class _ProfileSummaryPageState extends State<ProfileSummaryPage> {
  UserProfile? profile;
  UserStats? stats;
  bool loading = true;
  String errorMessage = '';
  late List<SubscriptionPlan> plans = <SubscriptionPlan>[];
  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadPlans();
  }
  Future<void> _loadPlans() async {
  try {
    final fetchedPlans = await SubscriptionService().getSubscriptionPlans();
    setState(() {
      plans = fetchedPlans;
    });
  } catch (e) {
    print('Error loading plans: $e');
  }
}
  Future<void> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        print('Loading profile for UID: ${user.id}');

        // Load profile
        final userProfile = await ProfileService().getUserProfile(user.id);

        // Load stats
        var userStats = await StatsService().getUserStats(user.id);

        // Initialize stats if they don't exist
        if (userStats == null) {
          print('Stats not found, initializing for UID: ${user.id}');
          await StatsService().initializeUserStats(user.id);
          userStats = await StatsService().getUserStats(user.id);
        }

        if (mounted) {
          setState(() {
            profile = userProfile;
            stats = userStats;
            loading = false;
          });
          print('Profile loaded: ${userProfile?.toMap()}');
          print('Stats loaded: ${userStats?.toMap()}');
        }
      } else {
        if (mounted) {
          setState(() {
            errorMessage = 'User not authenticated';
            loading = false;
          });
        }
      }
    } catch (e) {
      print('Error loading profile: $e');
      if (mounted) {
        setState(() {
          errorMessage = 'Error loading profile: $e';
          loading = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    try {
      await Supabase.instance.client.auth.signOut();
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginPage()),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
    }
  }

  bool _hasActivePlan() {
    final planType = stats?.planType?.trim().toLowerCase() ?? '';
    return planType.isNotEmpty && planType != 'n/a' && planType != 'none';
  }

  Widget _buildPlanStatusBadge() {
    final isActive = _hasActivePlan();
    final color = isActive ? Colors.green : Colors.grey;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            isActive ? "Active" : "Inactive",
            style: TextStyle(
              color: isActive ? Colors.green.shade700 : Colors.grey.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Profile"),
          backgroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Profile"),
          backgroundColor: Colors.white,
        ),
        body: Center(child: Text(errorMessage)),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Profile"),
        backgroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            /// Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                    const CircleAvatar(child: Icon(Icons.person)),
                    const SizedBox(width: 4),
                    Column(
                      children: [
                        Text(profile?.name ?? 'N/A'),
                        Text(profile?.phoneNumber ?? 'N/A')
                      ],
                    ),
                    Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                            splashColor: Colors.greenAccent,
                            splashRadius: 24,
                            color: Colors.green,
                            onPressed: (){
                            Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const WalletPage()),
                          );
                            },
                             icon: Icon(Icons.wallet)),
                            Text(
                              '\u20B9${stats?.walletBalance.toStringAsFixed(0) ?? '0'}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],),
                  const Divider(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${stats?.mealsOrdered ?? 0}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                          const Text('Meals'),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            stats?.planType ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          const Text('Plan'),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            '${stats?.mealsSkipped ?? 0}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          const Text('Skipped'),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            // Dynamic Plan Upgrade Card
            if (plans.isNotEmpty)
              PlanUpgradeCard(
                stats: stats,
                plans: plans,
                onUpgradeTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ChoosePlanPage(),
                    ),
                  ).then((_) {
                    // Refresh data when returning from plan selection
                    _loadProfile();
                    _loadPlans();
                  });
                },
              ),

            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  children: [
                    ListTile(
                      title: const Text("Edit Profile"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              EditProfilePage(profile: profile),
                        ),
                      );

                      // Refresh profile data if changes were made
                      if (updated == true) {
                        _loadProfile();
                      }
                    },
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text("My Plan"),
                    trailing: _buildPlanStatusBadge(),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ChoosePlanPage(),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text("Settings"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SettingsPage()),
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text("Help & Support"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const HelpSupportPage()),
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    title: const Text("My Address"),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const AddressPage()),
                      );
                    },
                  ),
                ],
              ),
            ),

            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: _logout,
                style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.all(
                    Colors.red.shade50,
                  ),
                  padding: MaterialStateProperty.all(
                    const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                child: const Text(
                  "Log Out",
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

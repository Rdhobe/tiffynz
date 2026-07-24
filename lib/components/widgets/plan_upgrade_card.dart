import 'package:flutter/material.dart';
import 'package:tiffynz/models/subscription_plan.dart';
import 'package:tiffynz/models/user_stats.dart';

class PlanUpgradeCard extends StatelessWidget {
  final UserStats? stats;
  final List<SubscriptionPlan> plans;
  final VoidCallback onUpgradeTap;

  const PlanUpgradeCard({
    super.key,
    required this.stats,
    required this.plans,
    required this.onUpgradeTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasActivePlan = _hasActivePlan();
    final currentPlan = hasActivePlan ? _getCurrentPlanDetails() : null;
    final upgradePlan = _getRecommendedUpgradePlan(currentPlan);
    final savings = _calculateSavings(upgradePlan);

    if (!hasActivePlan) {
      return _buildNoPlanCard(context, upgradePlan);
    } else if (currentPlan != null && upgradePlan != null) {
      return _buildUpgradeCard(context, upgradePlan, savings);
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget _buildNoPlanCard(
    BuildContext context,
    SubscriptionPlan? upgradePlan,
  ) {
    final recommendedPlan = upgradePlan ?? _getCheapestPlan();

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.orange,
          padding: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onUpgradeTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.star_border_outlined,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Subscribe to a Plan",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (recommendedPlan != null)
                    Text(
                      "Start from ${_formatPrice(recommendedPlan.price)} - Save up to ${_getDiscountPercentage(recommendedPlan)}%",
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpgradeCard(
    BuildContext context,
    SubscriptionPlan upgradePlan,
    double savings,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.green.shade600,
          padding: const EdgeInsets.all(14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: onUpgradeTap,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.trending_up,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Upgrade to ${upgradePlan.title}",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Save up to ${_formatPrice(savings)}",
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  bool _hasActivePlan() {
    final planType = _normalize(stats?.planType);
    return planType.isNotEmpty && planType != 'n/a' && planType != 'none';
  }

  SubscriptionPlan? _getCurrentPlanDetails() {
    final subscriptionPlanId = _normalize(stats?.subscriptionPlanId);
    final currentPlanType = _normalize(stats?.planType);
    final currentPlanKey = _planKey(stats?.planType);

    for (var plan in plans) {
      if (subscriptionPlanId.isNotEmpty && _normalize(plan.id) == subscriptionPlanId) {
        return plan;
      }
    }

    for (var plan in plans) {
      final planTitle = _normalize(plan.title);
      final planPeriod = _normalize(plan.period);
      final planKey = _planKey(plan.title);

      if (planTitle == currentPlanType ||
          planPeriod == currentPlanType ||
          planKey == currentPlanKey ||
          currentPlanType.contains(planTitle) ||
          planTitle.contains(currentPlanType)) {
        return plan;
      }
    }

    return null;
  }

  SubscriptionPlan? _getRecommendedUpgradePlan(SubscriptionPlan? currentPlan) {
    if (plans.isEmpty) return null;

    if (!_hasActivePlan()) {
      return _getCheapestPlan();
    }

    if (currentPlan == null) return null;

    final currentMonths = _getDurationInMonths(currentPlan);
    final longerPlans = List<SubscriptionPlan>.from(plans)
      ..removeWhere((plan) => _getDurationInMonths(plan) <= currentMonths)
      ..sort((a, b) {
        final monthsCompare =
            _getDurationInMonths(a).compareTo(_getDurationInMonths(b));
        if (monthsCompare != 0) return monthsCompare;
        return a.price.compareTo(b.price);
      });

    return longerPlans.isEmpty ? null : longerPlans.first;
  }

  SubscriptionPlan? _getCheapestPlan() {
    if (plans.isEmpty) return null;

    return plans.reduce((a, b) => a.price < b.price ? a : b);
  }

  double _calculateSavings(SubscriptionPlan? upgradePlan) {
    if (upgradePlan == null) return 0;

    final monthlyPlan = _getShortestPlan();
    if (monthlyPlan == null) return 0;

    final totalSavings = (_getMonthlyPrice(monthlyPlan) *
            _getDurationInMonths(upgradePlan)) -
        upgradePlan.price;

    return totalSavings > 0 ? totalSavings : 0;
  }

  double _getMonthlyPrice(SubscriptionPlan plan) {
    double totalPrice = plan.price;
    int months = _getDurationInMonths(plan);

    if (months == 0) return totalPrice;
    return totalPrice / months;
  }

  int _getDurationInMonths(SubscriptionPlan plan) {
    final period = plan.period.toLowerCase();
    if (period.contains('yearly') ||
        period.contains('annual') ||
        period.contains('12 months') ||
        period.contains('12 month')) {
      return 12;
    }
    if (period.contains('6 months') || period.contains('6 month')) return 6;
    if (period.contains('3 months') || period.contains('3 month')) return 3;
    if (period.contains('monthly') ||
        period.contains('1 months') ||
        period.contains('1 month')) {
      return 1;
    }
    return 1;
  }

  int _getDiscountPercentage(SubscriptionPlan plan) {
    final monthlyPlan = _getShortestPlan() ?? plan;

    if (monthlyPlan.price == 0) return 0;

    double monthlyPrice = monthlyPlan.price;
    double actualMonthlyPrice = _getMonthlyPrice(plan);

    if (monthlyPrice == 0) return 0;

    double discount = ((monthlyPrice - actualMonthlyPrice) / monthlyPrice) * 100;
    return discount.toInt();
  }

  SubscriptionPlan? _getShortestPlan() {
    if (plans.isEmpty) return null;

    final sortedPlans = List<SubscriptionPlan>.from(plans)
      ..sort((a, b) {
        final monthsCompare =
            _getDurationInMonths(a).compareTo(_getDurationInMonths(b));
        if (monthsCompare != 0) return monthsCompare;
        return a.price.compareTo(b.price);
      });

    return sortedPlans.first;
  }

  String _normalize(String? value) {
    return value?.trim().toLowerCase() ?? '';
  }

  String _planKey(String? value) {
    return _normalize(value).replaceAll(' plan', '').trim();
  }

  String _formatPrice(double price) {
    return '\u20B9${price.round()}';
  }
}
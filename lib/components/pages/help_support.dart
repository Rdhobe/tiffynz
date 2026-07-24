import 'package:flutter/material.dart';

class HelpSupportPage extends StatelessWidget {
  const HelpSupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Help & Support"),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "How can we help you?",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Contact us through any of these channels",
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),

            /// Contact Cards
            Row(
              children: [
                _buildContactCard(
                  icon: Icons.chat_bubble_outline,
                  label: "Chat",
                  color: Colors.green,
                ),
                const SizedBox(width: 12),
                _buildContactCard(
                  icon: Icons.call_outlined,
                  label: "Call",
                  color: Colors.blue,
                ),
                const SizedBox(width: 12),
                _buildContactCard(
                  icon: Icons.email_outlined,
                  label: "Email",
                  color: Colors.orange,
                ),
              ],
            ),

            const SizedBox(height: 32),

            /// FAQs
            const Text(
              "Frequently Asked Questions",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            _buildFaqItem(
              "How do I skip a meal?",
              "You can skip any meal from the Calendar page. Simply tap on the date and select 'Skip Meal' before 10 PM of the previous day.",
            ),
            _buildFaqItem(
              "What are the delivery timings?",
              "Lunch is delivered between 12:30 PM - 1:30 PM. Dinner is delivered between 7:30 PM - 8:30 PM.",
            ),
            _buildFaqItem(
              "Can I change my delivery address?",
              "Yes, go to Profile > Edit Profile to update your hostel/PG and room number.",
            ),
            _buildFaqItem(
              "How do I cancel my subscription?",
              "Subscriptions can be cancelled from the 'My Plan' section. Refunds are processed within 5-7 working days.",
            ),

            const SizedBox(height: 32),
            
            /// Still need help?
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green.shade600,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.support_agent, color: Colors.white, size: 40),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Still need help?",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          "Our support team is available 24/7",
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard({required IconData icon, required String label, required Color color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              answer,
              style: TextStyle(color: Colors.grey.shade600, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}

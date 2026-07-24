import 'package:flutter/material.dart';
import 'package:tiffynz/services/profile_services.dart';
import 'package:tiffynz/models/user_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:core';

class EditProfilePage extends StatefulWidget {
  final UserProfile? profile;

  const EditProfilePage({super.key, this.profile});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late TextEditingController nameController;
  late TextEditingController emailController;
  late TextEditingController phoneController;
  late TextEditingController dobController;
  late TextEditingController genderController;
  bool clusterActive = false;
  bool loading = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.profile?.name ?? '');
    // FIX: Initialize email controller with profile email or fetch from auth
    emailController = TextEditingController(text: widget.profile?.email ?? '');
    phoneController = TextEditingController(
      text: widget.profile?.phoneNumber ?? '',
    );
    dobController = TextEditingController(
      text: widget.profile?.dob?.toString() ?? '',
    );
    genderController = TextEditingController(
      text: widget.profile?.gender ?? 'Female',
    );
    clusterActive = widget.profile?.clusterActive ?? false;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    dobController.dispose();
    genderController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('User not authenticated')));
      return;
    }

    // Validate required fields
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter your name')));
      return;
    }

    setState(() => loading = true);

    try {
      final updates = {
        'name': nameController.text.trim(),
        'email': emailController.text.trim(), // FIX: Include email in updates
        'gender': genderController.text.trim(),
        'phone_number': phoneController.text.trim(),
        'cluster_active': clusterActive,
        'dob': dobController.text.isNotEmpty ? dobController.text : null,
      };

      print('Saving profile updates: $updates for UID: ${user.id}');

      // Update profile in Supabase
      await ProfileService().updateUserProfile(user.id, updates);

      if (!mounted) return;

      // Verify data was saved by fetching it back
      final updatedProfile = await ProfileService().getUserProfile(user.id);

      if (updatedProfile != null) {
        print('Profile saved successfully: ${updatedProfile.toMap()}');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated successfully'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context, true);
      } else {
        throw Exception('Failed to verify saved data');
      }
    } on Exception catch (e) {
      print('Error updating profile: $e');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating profile: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text("Edit Profile"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            /// Profile Image
            Stack(
              children: [
                const CircleAvatar(
                  radius: 45,
                  child: Icon(Icons.person, size: 45),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.green,
                    child: const Icon(
                      Icons.edit,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text("Change Photo"),

            const SizedBox(height: 15),

            /// Personal Info
            sectionCard(
              child: Column(
                children: [
                  input("Full Name", nameController),
                  input("Email", emailController),
                  input("Phone Number", phoneController, enabled: false),

                  /// Gender dropdown
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField(
                          value: genderController.text.isNotEmpty
                              ? genderController.text
                              : "Female",
                          items: ["Male", "Female", "Other"]
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                          onChanged: (val) {
                            setState(
                              () => genderController.text = val.toString(),
                            );
                          },
                          decoration: const InputDecoration(
                            labelText: "Gender",
                          ),
                        ),
                      ),
                      // date of birth
                      Expanded(
                        child: TextField(
                          controller: dobController,
                          readOnly: true,

                          decoration: InputDecoration(
                            hintText: "Select DOB",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            suffixIcon: const Icon(Icons.calendar_month),
                          ),

                          onTap: () async {
                            DateTime? pickedDate = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(1900),
                              lastDate: DateTime.now(),
                            );

                            if (pickedDate != null) {
                              dobController.text =
                                  "${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}";
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            /// Cluster Active Checkbox
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: clusterActive,
                    onChanged: (val) {
                      setState(() => clusterActive = val ?? false);
                    },
                  ),
                  const Expanded(
                    child: Text(
                      "Activate Cluster\n(Get discounts when ordering with neighbors)",
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 15),

            /// Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                onPressed: loading ? null : _saveChanges,
                child: loading
                    ? const CircularProgressIndicator()
                    : const Text("Save Changes"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget input(
    String label,
    TextEditingController controller, {
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        enabled: enabled,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  Widget sectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green),
      ),
      child: child,
    );
  }
}

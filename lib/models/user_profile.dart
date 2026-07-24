class UserProfile {
  final String uid;
  final String phoneNumber;
  final String name;
  final String? email;  // Add this field
  final String? gender;
  final DateTime? dob;
  final bool clusterActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.uid,
    required this.phoneNumber,
    required this.name,
    this.email,  // Add this parameter
    required this.gender,
    required this.dob,
    required this.clusterActive,
    required this.createdAt,
    required this.updatedAt,
  });

  // Convert to Map for Supabase
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'phone_number': phoneNumber,
      'name': name,
      'email': email,  // Add this
      'gender': gender,
      'dob': dob?.toIso8601String(),
      'cluster_active': clusterActive,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  // Create from Supabase Map
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'],
      phoneNumber: map['phone_number'],
      name: map['name'],
      email: map['email'],  // Add this
      gender: map['gender'],
      dob: map['dob'] != null ? DateTime.parse(map['dob']) : null,
      clusterActive: map['cluster_active'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
      updatedAt: DateTime.parse(map['updated_at']),
    );
  }
}
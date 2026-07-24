class ClusterMember {
  final String id;
  final String clusterId;
  final String userId;
  final String? addressId;
  final String status; // 'applied' | 'paid'
  final DateTime createdAt;

  ClusterMember({
    required this.id,
    required this.clusterId,
    required this.userId,
    this.addressId,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'cluster_id': clusterId,
      'user_id': userId,
      'address_id': addressId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory ClusterMember.fromMap(Map<String, dynamic> map) {
    return ClusterMember(
      id: map['id']?.toString() ?? '',
      clusterId: map['cluster_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      addressId: map['address_id']?.toString(),
      status: map['status']?.toString() ?? 'applied',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
    );
  }
}
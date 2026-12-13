import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';
import 'package:pgpulse/data/models/staff_member.dart';

List<Complaint> complaintsForRole({
  required List<Complaint> complaints,
  required UserRole? role,
  String? tenantId,
  String? pgId,
  String? wardenId,
  Set<String>? ownerPgIds,
}) {
  return switch (role) {
    UserRole.tenant =>
      tenantId == null || pgId == null
          ? <Complaint>[]
          : [
              for (final complaint in complaints)
                if (complaint.tenantId == tenantId && complaint.pgId == pgId)
                  complaint,
            ],
    UserRole.warden =>
      pgId == null || wardenId == null
          ? <Complaint>[]
          : [
              for (final complaint in complaints)
                if (complaint.pgId == pgId &&
                    complaint.assignedWardenId == wardenId)
                  complaint,
            ],
    UserRole.owner =>
      ownerPgIds == null
          ? <Complaint>[]
          : [
              for (final complaint in complaints)
                if (ownerPgIds.contains(complaint.pgId)) complaint,
            ],
    UserRole.admin => [...complaints],
    null => <Complaint>[],
  };
}

List<Complaint> complaintsForOwnerTenant({
  required List<Complaint> complaints,
  required String tenantId,
  required String tenantPhone,
  required String pgId,
}) {
  return [
    for (final complaint in complaints)
      if (complaint.pgId == pgId &&
          (complaint.tenantId == tenantId || complaint.tenantId == tenantPhone))
        complaint,
  ];
}

StaffMember? assignedWardenForPg(List<StaffMember> staff, String? pgId) {
  if (pgId == null) return null;
  return staff
      .where(
        (member) => member.pgId == pgId && member.active && member.registered,
      )
      .firstOrNull;
}

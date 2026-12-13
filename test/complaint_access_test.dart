import 'package:flutter_test/flutter_test.dart';
import 'package:pgpulse/data/complaint_access.dart';
import 'package:pgpulse/data/models/complaint.dart';
import 'package:pgpulse/data/models/enums.dart';

void main() {
  final complaints = [
    _complaint(
      id: 'cmp_a',
      pgId: 'pg_a',
      tenantId: 'tenant_a_phone',
      roomId: 'room_a',
      assignedWardenId: 'warden_a',
    ),
    _complaint(
      id: 'cmp_b',
      pgId: 'pg_b',
      tenantId: 'tenant_b_phone',
      roomId: 'room_b',
      assignedWardenId: 'warden_b',
    ),
  ];

  test('tenant sees only their complaint in their active PG', () {
    final visible = complaintsForRole(
      complaints: complaints,
      role: UserRole.tenant,
      tenantId: 'tenant_a_phone',
      pgId: 'pg_a',
    );

    expect(visible.map((item) => item.id), ['cmp_a']);
  });

  test('warden sees only complaints assigned to their PG and warden', () {
    final visible = complaintsForRole(
      complaints: complaints,
      role: UserRole.warden,
      pgId: 'pg_b',
      wardenId: 'warden_b',
    );

    expect(visible.map((item) => item.id), ['cmp_b']);
  });

  test('owner sees complaints from owned PGs only', () {
    final visible = complaintsForRole(
      complaints: complaints,
      role: UserRole.owner,
      ownerPgIds: {'pg_a', 'pg_c'},
    );

    expect(visible.map((item) => item.id), ['cmp_a']);
  });

  test('admin receives platform-wide complaints', () {
    final visible = complaintsForRole(
      complaints: complaints,
      role: UserRole.admin,
    );

    expect(visible.map((item) => item.id), ['cmp_a', 'cmp_b']);
  });
}

Complaint _complaint({
  required String id,
  required String pgId,
  required String tenantId,
  required String roomId,
  required String assignedWardenId,
}) {
  return Complaint(
    id: id,
    pgId: pgId,
    tenantId: tenantId,
    tenantName: 'Tenant',
    roomId: roomId,
    roomNumber: roomId,
    assignedWardenId: assignedWardenId,
    category: ComplaintCategory.general,
    title: 'Issue',
    detail: 'Details',
    status: ComplaintStatus.open,
    createdAt: DateTime(2026, 12, 13),
  );
}

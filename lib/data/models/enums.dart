enum UserRole { owner, tenant, warden, admin }

const publicSignupRoles = [UserRole.tenant, UserRole.owner];

extension UserRoleX on UserRole {
  String get label => switch (this) {
    UserRole.owner => 'Owner',
    UserRole.tenant => 'Tenant',
    UserRole.warden => 'Warden',
    UserRole.admin => 'Admin',
  };
}

enum BedStatus { paid, due, notice, vacant }

extension BedStatusX on BedStatus {
  String get label => switch (this) {
    BedStatus.paid => 'Paid',
    BedStatus.due => 'Due',
    BedStatus.notice => 'Notice period',
    BedStatus.vacant => 'Vacant',
  };
}

enum SharingType { one, two, three, four }

extension SharingTypeX on SharingType {
  String get label => switch (this) {
    SharingType.one => '1 sharing',
    SharingType.two => '2 sharing',
    SharingType.three => '3 sharing',
    SharingType.four => '4 sharing',
  };

  String get cardLabel => switch (this) {
    SharingType.one => '1 Sharing',
    SharingType.two => '2 Sharing',
    SharingType.three => '3 Sharing',
    SharingType.four => '4 Sharing',
  };

  String get chipLabel => switch (this) {
    SharingType.one => '1',
    SharingType.two => '2',
    SharingType.three => '3',
    SharingType.four => '4',
  };
}

enum PgGender { men, women }

extension PgGenderX on PgGender {
  String get label => switch (this) {
    PgGender.men => 'Men',
    PgGender.women => 'Women',
  };
}

enum ComplaintStatus { open, inProgress, resolved }

extension ComplaintStatusX on ComplaintStatus {
  String get label => switch (this) {
    ComplaintStatus.open => 'Pending',
    ComplaintStatus.inProgress => 'In progress',
    ComplaintStatus.resolved => 'Resolved',
  };
}

enum ComplaintCategory { general, maintenance, security, billing, other }

extension ComplaintCategoryX on ComplaintCategory {
  String get label => switch (this) {
    ComplaintCategory.general => 'General',
    ComplaintCategory.maintenance => 'Maintenance',
    ComplaintCategory.security => 'Security',
    ComplaintCategory.billing => 'Billing',
    ComplaintCategory.other => 'Other',
  };
}

enum BookingStatus { requested, confirmed, cancelled }

extension BookingStatusX on BookingStatus {
  String get label => switch (this) {
    BookingStatus.requested => 'Requested',
    BookingStatus.confirmed => 'Confirmed',
    BookingStatus.cancelled => 'Cancelled',
  };
}

enum RentCollectionStatus { paid, pending, dueOn25 }

extension RentCollectionStatusX on RentCollectionStatus {
  String get label => switch (this) {
    RentCollectionStatus.paid => 'Paid',
    RentCollectionStatus.pending => 'Pending',
    RentCollectionStatus.dueOn25 => 'Due on 25th',
  };
}

enum PayLaterStatus { pending, approved, rejected }

extension PayLaterStatusX on PayLaterStatus {
  String get label => switch (this) {
    PayLaterStatus.pending => 'Pending',
    PayLaterStatus.approved => 'Approved',
    PayLaterStatus.rejected => 'Rejected',
  };
}

enum LeaveRequestStatus { pending, approved, rejected, cancelled, completed }

extension LeaveRequestStatusX on LeaveRequestStatus {
  String get label => switch (this) {
    LeaveRequestStatus.pending => 'Pending',
    LeaveRequestStatus.approved => 'Approved',
    LeaveRequestStatus.rejected => 'Rejected',
    LeaveRequestStatus.cancelled => 'Cancelled',
    LeaveRequestStatus.completed => 'Completed',
  };
}

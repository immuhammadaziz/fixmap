import '../models/issue.dart';
import 'geo.dart';

bool canTransition(IssueStatus from, IssueStatus to, UserRole role) {
  if (role == UserRole.citizen) {
    return (from == IssueStatus.fixed || from == IssueStatus.closed) &&
        to == IssueStatus.reopened;
  }
  if (role == UserRole.fieldWorker) {
    return (from == IssueStatus.assigned && to == IssueStatus.inProgress) ||
        ((from == IssueStatus.assigned || from == IssueStatus.inProgress) &&
            to == IssueStatus.fixed);
  }
  // Dispatcher, Manager, Admin
  if (from == to) return false;
  return true;
}

bool isAfterPhotoWithinRange({
  required double issueLat,
  required double issueLng,
  required double photoLat,
  required double photoLng,
  double maxMeters = 50,
}) {
  return distanceMeters(issueLat, issueLng, photoLat, photoLng) <= maxMeters;
}

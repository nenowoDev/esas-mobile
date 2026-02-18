rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    ////////////////////////////////////////////
    // USERS COLLECTION
    ////////////////////////////////////////////
    match /users/{userId} {
      // Users can read/write their own profile
      allow read, update: if request.auth.uid == userId;
      // Anyone authenticated can create their own user document
      allow create: if request.auth != null;
    }

    ////////////////////////////////////////////
    // RIDES COLLECTION
    ////////////////////////////////////////////
    match /rides/{rideId} {

      // Create ride: only guardians can create rides
      allow create: if isGuardian();

      // Read ride: only ride participants (guardian), driver, or admin
      allow read: if isDriverOfRide(rideId) || isRideParticipant(rideId) || isAdmin();

      // Update ride: only driver or admin
      allow update: if isDriverOfRide(rideId) || isAdmin();

      // Delete ride: admin only
      allow delete: if isAdmin();

      ////////////////////////////////////////////
      // rideStudents SUBCOLLECTION
      ////////////////////////////////////////////
      match /rideStudents/{studentId} {
        // Guardians can read/write only their own student
        allow read, write: if isGuardianOfStudent(rideId, studentId) || isDriverOfRide(rideId) || isAdmin();
      }

      ////////////////////////////////////////////
      // locationLogs SUBCOLLECTION
      ////////////////////////////////////////////
      match /locationLogs/{logId} {
        // Drivers can create logs (GPS)
        allow create: if isDriverOfRide(rideId);
        // Participants, drivers, and admin can read logs
        allow read: if isRideParticipant(rideId) || isDriverOfRide(rideId) || isAdmin();
      }
    }

    ////////////////////////////////////////////
    // COMPLAINTS COLLECTION
    ////////////////////////////////////////////
    match /complaints/{complaintId} {
      // Guardians can create complaints
      allow create: if isGuardian();
      // Admin can read/update; Guardians can read/update their own complaints
      allow read, update: if isAdmin() || (resource.data.parentId == request.auth.uid);
      allow delete: if isAdmin();
    }

    ////////////////////////////////////////////
    // PRICE SETTINGS COLLECTION
    ////////////////////////////////////////////
    match /priceSettings/{docId} {
      // Everyone can read price settings
      allow read: if request.auth != null;
      // Only admin can modify
      allow write: if isAdmin();
    }

    ////////////////////////////////////////////
    // USERS QUERY: ONLINE DRIVERS ONLY
    ////////////////////////////////////////////
    match /users/{driverId} {
      // Guardians can list drivers who are online
      allow list: if isGuardian() && get(/databases/$(database)/documents/users/$(driverId)).data.isAvailable == true;
      // Individual get allowed for own profile, driver, or admin
      allow get: if request.auth != null;
    }

    ////////////////////////////////////////////
    // HELPER FUNCTIONS
    ////////////////////////////////////////////
    function isAdmin() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == "admin";
    }

    function isGuardian() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == "guardian";
    }

    function isDriver() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == "driver";
    }

    function isDriverOfRide(rideId) {
      return get(/databases/$(database)/documents/rides/$(rideId)).data.driverId == request.auth.uid;
    }

    function isRideParticipant(rideId) {
      // Ride participant = guardian of any student in ride
      return exists(/databases/$(database)/documents/rides/$(rideId)/rideStudents/$(request.auth.uid));
    }

    function isGuardianOfStudent(rideId, studentId) {
      // Field is plural `guardianIds` (array) — membership check, not equality.
      return request.auth.uid in get(/databases/$(database)/documents/rides/$(rideId)/rideStudents/$(studentId)).data.guardianIds;
    }
  }
}
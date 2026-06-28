import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:esas_mobile/shared/data/models/location_model.dart';
import 'package:esas_mobile/shared/data/models/ride_student_model.dart';
import 'package:esas_mobile/shared/data/models/route_stop_model.dart';
import 'package:esas_mobile/shared/domain/entities/ride.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;

import '../../../../shared/data/models/ride_model.dart';

enum LocationStreamMode { firebaseOnly, websocket }

const LocationStreamMode kLocationStreamMode = LocationStreamMode.websocket;

const int kFirebaseHeartbeatSeconds = 30;

const String _kVpsHost    = 'esas-server.nenowo.dev';
const String _kVpsBaseUrl = 'https://$_kVpsHost';

abstract class RideManagementRemoteDataSource {
  Stream<RideModel> watchActiveRide(String rideId);
  Stream<List<RideStudentModel>> watchRideStudents(String rideId);

  Future<void> acceptRideStudent({
    required String rideId,
    required String studentId,
    required int currentPassengerCount,
    required int seatCapacity,
  });

  Future<void> rejectRideStudent({
    required String rideId,
    required String studentId,
  });

  Future<Map<String, String?>> requestStreamUrls({
    required String rideId,
    required String driverId,
  });

  Future<void> startRide({
    required String rideId,
    required String driverId,
    required List<RideStudentModel> acceptedStudents,
    required double driverLat,
    required double driverLng,
    required String watchableUrl,
    String? hlsUrl,
  });

  Future<void> stopStream(String rideId, {String? broadcastId});

  Future<void> pushLocationLog({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  });

  Future<void> connectLocationSocket(String rideId);
  Future<void> disconnectLocationSocket(String rideId);

  Future<void> confirmPayment({
    required String rideId,
    required String studentId,
  });

  Future<void> markStudentPickedUp({
    required String rideId,
    required String studentId,
  });

  Future<void> markStudentDroppedOff({
    required String rideId,
    required String studentId,
  });

  Future<void> cancelRideStudent({
    required String rideId,
    required String studentId,
  });

  Future<void> completeRide({required String rideId, required String driverId});

  Future<void> completeRouteStop({
    required String rideId,
    required int sequenceOrder,
    required List<String> studentIds,
  });

  Future<void> recalculateStopOrder({
    required String rideId,
    String? addedStudentId,
    String? cancelledStudentId,
  });
}

class RideManagementRemoteDataSourceImpl
    implements RideManagementRemoteDataSource {
  final fb_auth.FirebaseAuth firebaseAuth;
  final FirebaseFirestore firestore;
  final http.Client httpClient;

  RideManagementRemoteDataSourceImpl({
    required this.firebaseAuth,
    required this.firestore,
    required this.httpClient,
  });

  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  String? _wsRideId;

  final List<_LocationEntry> _locationBuffer = [];
  DateTime? _lastHeartbeat;

  Future<String> _getIdToken() async {
    final user = firebaseAuth.currentUser;
    if (user == null) throw Exception('No authenticated user');
    return await user.getIdToken(false) ?? (throw Exception('Token was null'));
  }

  CollectionReference get _rides => firestore.collection('rides');
  DocumentReference get _appConfig =>
      firestore.collection('appConfig').doc('default');

  DocumentReference _rideDoc(String id) => _rides.doc(id);
  CollectionReference _rideStudents(String id) =>
      _rideDoc(id).collection('rideStudents');
  CollectionReference _locationLogs(String id) =>
      _rideDoc(id).collection('locationLogs');
  DocumentReference _studentDoc(String id) =>
      firestore.collection('students').doc(id);
  DocumentReference _userDoc(String uid) =>
      firestore.collection('users').doc(uid);

  @override
  Stream<RideModel> watchActiveRide(String rideId) {
    return _rideDoc(rideId).snapshots().map((snap) {
      if (!snap.exists) throw Exception('Ride not found: $rideId');
      return RideModel.fromFirestore(snap);
    });
  }

  @override
  Stream<List<RideStudentModel>> watchRideStudents(String rideId) {
    return _rideStudents(rideId).snapshots().map(
      (snap) =>
          snap.docs.map((d) => RideStudentModel.fromFirestore(d)).toList(),
    );
  }

  @override
  Future<void> acceptRideStudent({
    required String rideId,
    required String studentId,
    required int currentPassengerCount,
    required int seatCapacity,
  }) async {
    final newCount = currentPassengerCount + 1;
    final isFull = newCount >= seatCapacity;
    final batch = firestore.batch();

    batch.update(_rideStudents(rideId).doc(studentId), {
      'studentStatus': StudentRideStatus.accepted.name,
    });
    batch.update(_rideDoc(rideId), {
      'passengerCount': newCount,
      if (isFull) 'rideStatus': RideStatus.full.name,
    });
    batch.update(_studentDoc(studentId), {'activeRideId': rideId});

    await batch.commit();
  }

  @override
  Future<void> rejectRideStudent({
    required String rideId,
    required String studentId,
  }) async {
    // Mark the student rejected and release them from this ride so they're free
    // to book again (mirrors cancelRideStudent / markStudentDroppedOff).
    final batch = firestore.batch();
    batch.update(_rideStudents(rideId).doc(studentId), {
      'studentStatus': StudentRideStatus.rejected.name,
    });
    batch.update(_studentDoc(studentId), {'activeRideId': null});
    await batch.commit();

    // If no live passenger remains, tear the ride down and release the driver —
    // otherwise a driver whose only/last request is rejected stays bound to a
    // zombie pending ride.
    final studentsSnap = await _rideStudents(rideId).get();
    final hasLivePassenger = studentsSnap.docs.any((d) {
      final status =
          (d.data() as Map<String, dynamic>)['studentStatus'] as String?;
      return status == StudentRideStatus.pending.name ||
          status == StudentRideStatus.accepted.name ||
          status == StudentRideStatus.pickedUp.name;
    });
    if (hasLivePassenger) return;

    // Only auto-tear-down a ride that never started. A live (open/full) ride is
    // owned by completeRide; we never delete one out from under the driver.
    final rideSnap = await _rideDoc(rideId).get();
    final rideData = rideSnap.data() as Map<String, dynamic>?;
    if (rideData == null) return;
    if (rideData['rideStatus'] != RideStatus.pending.name) return;

    final driverId = rideData['driverId'] as String?;
    final teardown = firestore.batch();
    if (driverId != null) {
      teardown.update(_userDoc(driverId), {'activeRideId': null});
    }
    for (final doc in studentsSnap.docs) {
      teardown.delete(doc.reference);
    }
    teardown.delete(_rideDoc(rideId));
    await teardown.commit();
  }

  @override
  Future<Map<String, String?>> requestStreamUrls({
    required String rideId,
    required String driverId,
  }) async {
    debugPrint('[VPS] POST /stream/start — rideId=$rideId driverId=$driverId');
    final token = await _getIdToken();
    final res = await httpClient.post(
      Uri.parse('$_kVpsBaseUrl/stream/start'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'rideId': rideId, 'driverId': driverId}),
    );
    debugPrint('[VPS] /stream/start → ${res.statusCode} body=${res.body}');
    if (res.statusCode != 200) {
      throw Exception(
        'VPS /stream/start failed ${res.statusCode}: ${res.body}',
      );
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final result = {
      'rtmpUrl': data['rtmpUrl'] as String?,
      'watchableUrl': data['watchableUrl'] as String?,
      'hlsUrl': data['hlsUrl'] as String?,
    };
    debugPrint('[VPS] Stream URLs — rtmp=${result['rtmpUrl']} hls=${result['hlsUrl']} watchable=${result['watchableUrl']}');
    return result;
  }

  @override
  Future<void> stopStream(String rideId, {String? broadcastId}) async {
    final token = await _getIdToken();
    final res = await httpClient.post(
      Uri.parse('$_kVpsBaseUrl/stream/stop'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'rideId': rideId,
        'broadcastId': ?broadcastId,
      }),
    );
    if (res.statusCode != 200) {
      throw Exception('VPS /stream/stop failed ${res.statusCode}: ${res.body}');
    }
  }

  @override
  Future<void> startRide({
    required String rideId,
    required String driverId,
    required List<RideStudentModel> acceptedStudents,
    required double driverLat,
    required double driverLng,
    required String watchableUrl,
    String? hlsUrl,
  }) async {
    final appConfigSnap = await _appConfig.get();
    final appConfigData = appConfigSnap.data() as Map<String, dynamic>;
    final school = appConfigData['schoolLocation'] as GeoPoint;
    final String schoolAddress = appConfigData['schoolAddress'] ?? 'School';

    final stopOrder = _buildStopOrder(
      students: acceptedStudents,
      driverLat: driverLat,
      driverLng: driverLng,
      schoolLat: school.latitude,
      schoolLng: school.longitude,
      schoolAddress: schoolAddress,
    );

    final List<Map<String, dynamic>> stopMaps =
        stopOrder.map((stop) => RouteStopModel.toMap(stop)).toList();

    await _rideDoc(rideId).update({
      'rideStatus': RideStatus.open.name,
      'youtubeUrl': watchableUrl,
      'hlsUrl': ?hlsUrl,
      'rideStartedAt': FieldValue.serverTimestamp(),
      'stopOrder': stopMaps,
    });
  }

  @override
  Future<void> connectLocationSocket(String rideId) async {
    if (kLocationStreamMode == LocationStreamMode.firebaseOnly) {
      debugPrint('[WS] Mode=firebaseOnly — skipping WebSocket connection');
      return;
    }

    if (_wsChannel != null && _wsRideId == rideId) {
      debugPrint('[WS] Already connected to rideId=$rideId — skipping');
      return;
    }

    if (_wsChannel != null) {
      debugPrint('[WS] Tearing down stale connection for rideId=$_wsRideId');
      await _wsChannel?.sink.close(ws_status.goingAway);
      await _wsSubscription?.cancel();
      _wsChannel = null;
      _wsSubscription = null;
    }

    _wsRideId = rideId;
    _locationBuffer.clear();
    _lastHeartbeat = null;

    final token = await _getIdToken();
    final uri = Uri(
      scheme: 'wss',
      host: _kVpsHost,
      port: 443,
      path: '/location/driver/$rideId',
      queryParameters: {'token': token},
    );
    debugPrint('[WS] Connecting → wss://$_kVpsHost:443/location/driver/$rideId');

    try {
      _wsChannel = WebSocketChannel.connect(uri);
      debugPrint('[WS] WebSocketChannel created — awaiting server handshake');
    } catch (e) {
      debugPrint('[WS] WebSocketChannel.connect threw: $e');
      rethrow;
    }

    _wsSubscription = _wsChannel!.stream.listen(
      _onWsMessage,
      onError: _onWsError,
      onDone: _onWsDone,
      cancelOnError: false,
    );
    debugPrint('[WS] Subscribed to stream');
  }

  @override
  Future<void> disconnectLocationSocket(String rideId) async {
    if (kLocationStreamMode == LocationStreamMode.firebaseOnly) return;
    if (_wsChannel == null) return;

    _wsSend({'type': 'end'});
    await Future.delayed(const Duration(seconds: 3));
    await _wsChannel?.sink.close(ws_status.goingAway);
    await _wsSubscription?.cancel();
    _wsChannel = null;
    _wsSubscription = null;
  }

  void _onWsMessage(dynamic raw) {
    debugPrint('[WS] ← received: $raw');
    try {
      final msg = jsonDecode(raw as String) as Map<String, dynamic>;
      switch (msg['type']) {
        case 'saved':
          _locationBuffer.clear();
          debugPrint('[WS] Server saved ${msg['logCount']} location logs. Buffer cleared.');
        case 'connected':
          debugPrint('[WS] Connected to location room. Server bufferedCount=${msg['bufferedCount']}');
        case 'reconnected':
          debugPrint('[WS] Reconnected. server bufferedCount=${msg['bufferedCount']}, local bufferedCount=${_locationBuffer.length}');
        case 'error':
          debugPrint('[WS] Server error: ${msg['message']}');
        default:
          debugPrint('[WS] Unknown message type: ${msg['type']}');
      }
    } catch (e) {
      debugPrint('[WS] Failed to parse message: $e  raw=$raw');
    }
  }

  void _onWsError(Object error) {
    debugPrint('[WS] ❌ WebSocket error: $error — flushing ${_locationBuffer.length} buffered entries to Firestore');
    _flushBufferToFirestore();
    _teardownDeadSocket();
  }

  void _onWsDone() {
    debugPrint('[WS] Connection closed. bufferedCount=${_locationBuffer.length}');
    if (_locationBuffer.isNotEmpty) {
      debugPrint('[WS] Flushing buffer to Firestore on close');
      _flushBufferToFirestore();
    }
    _teardownDeadSocket();
  }

  void _teardownDeadSocket() {
    _wsSubscription?.cancel();
    _wsSubscription = null;
    _wsChannel = null;
    _wsRideId = null;
  }

  void _wsSend(Map<String, dynamic> payload) {
    if (_wsChannel == null) {
      debugPrint('[WS] ⚠️  _wsSend called but _wsChannel is null — payload=${jsonEncode(payload)}');
      return;
    }
    try {
      final encoded = jsonEncode(payload);
      debugPrint('[WS] → sending: $encoded');
      _wsChannel!.sink.add(encoded);
    } catch (e) {
      debugPrint('[WS] ❌ _wsSend failed: $e');
    }
  }

  Future<void> _flushBufferToFirestore() async {
    if (_wsRideId == null || _locationBuffer.isEmpty) return;

    debugPrintWs(
      'Flushing ${_locationBuffer.length} buffered entries to Firestore.',
    );

    const int segmentSize = 10000;
    final logsRef = _locationLogs(_wsRideId!);
    int segmentIndex = 0;

    for (var i = 0; i < _locationBuffer.length; i += segmentSize) {
      final chunk = _locationBuffer.sublist(
        i,
        (i + segmentSize).clamp(0, _locationBuffer.length),
      );

      final entries = chunk
          .map(
            (e) => {
              'lat': e.lat,
              'lng': e.lng,
              'heading': e.heading,
              'speed': e.speed,
              'timestamp': e.timestamp,
            },
          )
          .toList();

      await logsRef.doc().set({
        'segmentIndex': segmentIndex,
        'entries': entries,
        'count': entries.length,
        'createdAt': FieldValue.serverTimestamp(),
      });

      segmentIndex++;
    }

    debugPrintWs('Flushed $segmentIndex segment(s) to Firestore.');
    _locationBuffer.clear();
  }

  @override
  Future<void> pushLocationLog({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  }) async {
    switch (kLocationStreamMode) {
      case LocationStreamMode.firebaseOnly:
        await _pushToFirebase(
          rideId: rideId,
          lat: lat,
          lng: lng,
          heading: heading,
          speed: speed,
        );
      case LocationStreamMode.websocket:
        await _pushToWebSocket(
          rideId: rideId,
          lat: lat,
          lng: lng,
          heading: heading,
          speed: speed,
        );
    }
  }

  Future<void> _pushToFirebase({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  }) async {
    final geoPoint = GeoPoint(lat, lng);
    final batch = firestore.batch();

    batch.set(_locationLogs(rideId).doc(), {
      'location': geoPoint,
      'heading': heading,
      'speed': speed,
      'logTimestamp': FieldValue.serverTimestamp(),
    });
    batch.update(_rideDoc(rideId), {
      'currentLocation': geoPoint,
      'currentHeading': heading,
    });

    await batch.commit();
  }

  Future<void> _pushToWebSocket({
    required String rideId,
    required double lat,
    required double lng,
    required double heading,
    required double speed,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    if (_wsChannel == null) {
      debugPrint('[GPS] ⚠️  _pushToWebSocket called but _wsChannel is null for rideId=$rideId — attempting reconnect');
      await connectLocationSocket(rideId);
    }

    _wsSend({
      'type': 'location',
      'lat': lat,
      'lng': lng,
      'heading': heading,
      'speed': speed,
      'timestamp': now,
    });

    _locationBuffer.add(
      _LocationEntry(
        lat: lat,
        lng: lng,
        heading: heading,
        speed: speed,
        timestamp: now,
      ),
    );
    debugPrint('[GPS] tick — lat=$lat lng=$lng heading=$heading speed=$speed bufferSize=${_locationBuffer.length}');

    final shouldHeartbeat =
        _lastHeartbeat == null ||
        DateTime.now().difference(_lastHeartbeat!).inSeconds >=
            kFirebaseHeartbeatSeconds;

    if (shouldHeartbeat) {
      _lastHeartbeat = DateTime.now();
      debugPrint('[GPS] Firestore heartbeat — updating currentLocation');
      _rideDoc(rideId)
          .update({
            'currentLocation': GeoPoint(lat, lng),
            'currentHeading': heading,
          })
          .catchError((e) => debugPrint('[GPS] Firestore heartbeat failed: $e'));
    }
  }

  @override
  Future<void> confirmPayment({
    required String rideId,
    required String studentId,
  }) async {
    await _rideStudents(rideId).doc(studentId).update({
      'payment.status': PaymentStatus.paid.name,
      'payment.paymentTime': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> markStudentPickedUp({
    required String rideId,
    required String studentId,
  }) async {
    await firestore.runTransaction((transaction) async {
      transaction.update(_rideStudents(rideId).doc(studentId), {
        'studentStatus': StudentRideStatus.pickedUp.name,
        'pickupTime': FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<void> markStudentDroppedOff({
    required String rideId,
    required String studentId,
  }) async {
    await firestore.runTransaction((transaction) async {
      transaction.update(_rideStudents(rideId).doc(studentId), {
        'studentStatus': StudentRideStatus.droppedOff.name,
        'dropOffTime': FieldValue.serverTimestamp(),
      });
      transaction.update(_studentDoc(studentId), {'activeRideId': null});
    });
  }

  @override
  Future<void> cancelRideStudent({
    required String rideId,
    required String studentId,
  }) async {
    final batch = firestore.batch();
    batch.update(_rideStudents(rideId).doc(studentId), {
      'studentStatus': StudentRideStatus.cancelled.name,
    });
    batch.update(_studentDoc(studentId), {'activeRideId': null});
    await batch.commit();
  }

  @override
  Future<void> completeRouteStop({
    required String rideId,
    required int sequenceOrder,
    required List<String> studentIds,
  }) async {
    final rideRef = _rideDoc(rideId);

    await firestore.runTransaction((transaction) async {
      final rideSnap = await transaction.get(rideRef);
      if (!rideSnap.exists) {
        throw Exception('Active ride session not found: $rideId');
      }

      final rideData = rideSnap.data() as Map<String, dynamic>;
      final List<dynamic> rawStopOrder = rideData['stopOrder'] ?? [];

      final List<RouteStopModel> stopOrder = rawStopOrder
          .map((m) => RouteStopModel.fromMap(m as Map<String, dynamic>))
          .toList();

      final targetIndex = stopOrder.indexWhere(
        (stop) => stop.sequenceOrder == sequenceOrder,
      );

      if (targetIndex != -1) {
        final current = stopOrder[targetIndex];
        stopOrder[targetIndex] = RouteStopModel(
          studentIds: current.studentIds,
          type: current.type,
          addressLabel: current.addressLabel,
          location: current.location,
          sequenceOrder: current.sequenceOrder,
          plannedArrivalTime: current.plannedArrivalTime,
          tripDirection: current.tripDirection,
          stopTarget: current.stopTarget,
          completedAt: DateTime.now(),
        );
      }

      final isPickup = targetIndex != -1
          ? stopOrder[targetIndex].type == StopType.pickup
          : true;

      for (final studentId in studentIds) {
        final studentRef = _rideStudents(rideId).doc(studentId);

        if (isPickup) {
          transaction.update(studentRef, {
            'studentStatus': StudentRideStatus.pickedUp.name,
            'pickupTime': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.update(studentRef, {
            'studentStatus': StudentRideStatus.droppedOff.name,
            'dropOffTime': FieldValue.serverTimestamp(),
          });
          transaction.update(_studentDoc(studentId), {'activeRideId': null});
        }
      }

      transaction.update(rideRef, {
        'stopOrder': stopOrder.map((s) => RouteStopModel.toMap(s)).toList(),
      });
    });
  }

  @override
  Future<void> completeRide({
    required String rideId,
    required String driverId,
  }) async {
    final rideSnap = await _rideDoc(rideId).get();
    final broadcastId =
        (rideSnap.data() as Map<String, dynamic>?)?['broadcastId'] as String?;

    final pendingSnap = await _rideStudents(rideId)
        .where('studentStatus', isEqualTo: StudentRideStatus.pending.name)
        .get();

    final batch = firestore.batch();
    batch.update(_rideDoc(rideId), {
      'rideStatus': RideStatus.completed.name,
      'endedAt': FieldValue.serverTimestamp(),
    });
    batch.update(_userDoc(driverId), {
      'activeRideId': null,
      'isAvailable': false,
    });
    for (final doc in pendingSnap.docs) {
      batch.update(doc.reference, {
        'studentStatus': StudentRideStatus.rejected.name,
      });
      batch.update(_studentDoc(doc.id), {'activeRideId': null});
    }
    await batch.commit();

    disconnectLocationSocket(rideId).catchError((_) {});
    stopStream(rideId, broadcastId: broadcastId).catchError((_) {});
  }

  @override
  Future<void> recalculateStopOrder({
    required String rideId,
    String? addedStudentId,
    String? cancelledStudentId,
  }) async {
    assert(
      addedStudentId != null || cancelledStudentId != null,
      'Exactly one of addedStudentId / cancelledStudentId must be provided',
    );

    final rideRef = _rideDoc(rideId);

    await firestore.runTransaction((transaction) async {
      final rideSnap = await transaction.get(rideRef);
      if (!rideSnap.exists) throw Exception('Ride not found: $rideId');
      final rideData = rideSnap.data() as Map<String, dynamic>;

      final List<RouteStopModel> currentStops =
          (rideData['stopOrder'] as List<dynamic>)
              .map((m) => RouteStopModel.fromMap(m as Map<String, dynamic>))
              .toList();

      final completedStops =
          currentStops.where((s) => s.completedAt != null).toList();
      final nextSeq = completedStops.length;

      RideStudentModel? addedStudent;
      if (addedStudentId != null) {
        final studentSnap = await transaction.get(
          _rideStudents(rideId).doc(addedStudentId),
        );
        if (!studentSnap.exists) {
          throw Exception('rideStudent not found: $addedStudentId');
        }
        addedStudent = RideStudentModel.fromFirestore(studentSnap);
      }

      final studentsSnap = await _rideStudents(rideId)
          .where('studentStatus', whereIn: [
            StudentRideStatus.accepted.name,
            StudentRideStatus.pickedUp.name,
          ])
          .get();

      List<RideStudentModel> activeStudents = studentsSnap.docs
          .map((d) => RideStudentModel.fromFirestore(d))
          .toList();

      if (addedStudent != null &&
          !activeStudents.any((s) => s.studentId == addedStudentId)) {
        activeStudents = [...activeStudents, addedStudent];
      }
      if (cancelledStudentId != null) {
        activeStudents =
            activeStudents
                .where((s) => s.studentId != cancelledStudentId)
                .toList();
      }

      if (activeStudents.isEmpty) {
        transaction.update(rideRef, {
          'stopOrder':
              completedStops.map((s) => RouteStopModel.toMap(s)).toList(),
        });
        return;
      }

      final appConfigSnap = await _appConfig.get();
      final appConfigData = appConfigSnap.data() as Map<String, dynamic>;
      final school = appConfigData['schoolLocation'] as GeoPoint;
      final schoolAddress =
          appConfigData['schoolAddress'] as String? ?? 'School';

      double anchorLat;
      double anchorLng;
      if (completedStops.isNotEmpty) {
        final lastCompleted = completedStops.last;
        anchorLat = lastCompleted.location.latitude;
        anchorLng = lastCompleted.location.longitude;
      } else {
        final currentLoc = rideData['currentLocation'] as GeoPoint?;
        anchorLat = currentLoc?.latitude ?? school.latitude;
        anchorLng = currentLoc?.longitude ?? school.longitude;
      }

      final needsPickup = activeStudents
          .where((s) => s.studentStatus == StudentRideStatus.accepted)
          .toList();
      final alreadyPickedUp = activeStudents
          .where((s) => s.studentStatus == StudentRideStatus.pickedUp)
          .toList();

      final newStops = _buildRemainingStops(
        needsPickup: needsPickup,
        alreadyPickedUp: alreadyPickedUp,
        anchorLat: anchorLat,
        anchorLng: anchorLng,
        schoolLat: school.latitude,
        schoolLng: school.longitude,
        schoolAddress: schoolAddress,
        startingSeq: nextSeq,
        tripDirection: activeStudents.first.tripDirection,
      );

      final updatedStopOrder = [
        ...completedStops,
        ...newStops,
      ];

      transaction.update(rideRef, {
        'stopOrder':
            updatedStopOrder.map((s) => RouteStopModel.toMap(s)).toList(),
      });
    });
  }

  List<RouteStopModel> _buildStopOrder({
    required List<RideStudentModel> students,
    required double driverLat,
    required double driverLng,
    required double schoolLat,
    required double schoolLng,
    required String schoolAddress,
  }) {
    if (students.isEmpty) return [];

    return _buildRemainingStops(
      needsPickup: students,
      alreadyPickedUp: const [],
      anchorLat: driverLat,
      anchorLng: driverLng,
      schoolLat: schoolLat,
      schoolLng: schoolLng,
      schoolAddress: schoolAddress,
      startingSeq: 0,
      tripDirection: students.first.tripDirection,
    );
  }

  List<RouteStopModel> _buildRemainingStops({
    required List<RideStudentModel> needsPickup,
    required List<RideStudentModel> alreadyPickedUp,
    required double anchorLat,
    required double anchorLng,
    required double schoolLat,
    required double schoolLng,
    required String schoolAddress,
    required int startingSeq,
    required TripDirection tripDirection,
  }) {
    final allActive = [...needsPickup, ...alreadyPickedUp];
    if (allActive.isEmpty) return [];

    final isToSchool = tripDirection == TripDirection.toSchool;
    final stops = <RouteStopModel>[];
    var seq = startingSeq;

    if (isToSchool) {
      final sortedPickups = List<RideStudentModel>.from(needsPickup)
        ..sort((a, b) {
          final dA = _haversine(
            anchorLat, anchorLng,
            a.pickupLocation.latitude, a.pickupLocation.longitude,
          );
          final dB = _haversine(
            anchorLat, anchorLng,
            b.pickupLocation.latitude, b.pickupLocation.longitude,
          );
          return dA.compareTo(dB);
        });

      for (final s in sortedPickups) {
        stops.add(_pickupStop(s, seq++, tripDirection));
      }

      stops.add(
        RouteStopModel(
          studentIds: allActive.map((s) => s.studentId).toList(),
          type: StopType.dropoff,
          addressLabel: schoolAddress,
          location: LocationModel(latitude: schoolLat, longitude: schoolLng),
          sequenceOrder: seq++,
          plannedArrivalTime: DateTime.now(),
          tripDirection: tripDirection,
          stopTarget: StopTarget.school,
          completedAt: null,
        ),
      );
    } else {
      final schoolPickupCompleted = alreadyPickedUp.isNotEmpty;
      if (!schoolPickupCompleted && needsPickup.isNotEmpty) {
        stops.add(
          RouteStopModel(
            studentIds: allActive.map((s) => s.studentId).toList(),
            type: StopType.pickup,
            addressLabel: schoolAddress,
            location: LocationModel(latitude: schoolLat, longitude: schoolLng),
            sequenceOrder: seq++,
            plannedArrivalTime: DateTime.now(),
            tripDirection: tripDirection,
            stopTarget: StopTarget.school,
            completedAt: null,
          ),
        );
      }

      final sortedDropoffs = List<RideStudentModel>.from(allActive)
        ..sort((a, b) {
          final dA = _haversine(
            anchorLat, anchorLng,
            a.dropOffLocation.latitude, a.dropOffLocation.longitude,
          );
          final dB = _haversine(
            anchorLat, anchorLng,
            b.dropOffLocation.latitude, b.dropOffLocation.longitude,
          );
          return dA.compareTo(dB);
        });

      for (final s in sortedDropoffs) {
        stops.add(_dropoffStop(s, seq++, tripDirection));
      }
    }

    return stops;
  }

  RouteStopModel _pickupStop(
    RideStudentModel s,
    int seq,
    TripDirection direction,
  ) =>
      RouteStopModel(
        studentIds: [s.studentId],
        type: StopType.pickup,
        addressLabel: s.pickupAddress,
        location: LocationModel(
          latitude: s.pickupLocation.latitude,
          longitude: s.pickupLocation.longitude,
        ),
        sequenceOrder: seq,
        plannedArrivalTime: DateTime.now(),
        tripDirection: direction,
        stopTarget: StopTarget.home,
        completedAt: null,
      );

  RouteStopModel _dropoffStop(
    RideStudentModel s,
    int seq,
    TripDirection direction,
  ) =>
      RouteStopModel(
        studentIds: [s.studentId],
        type: StopType.dropoff,
        addressLabel: s.dropOffAddress,
        location: LocationModel(
          latitude: s.dropOffLocation.latitude,
          longitude: s.dropOffLocation.longitude,
        ),
        sequenceOrder: seq,
        plannedArrivalTime: DateTime.now(),
        tripDirection: direction,
        stopTarget: StopTarget.home,
        completedAt: null,
      );

  double _haversine(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371.0;
    final dL = _rad(lat2 - lat1);
    final dG = _rad(lng2 - lng1);
    final a =
        sin(dL / 2) * sin(dL / 2) +
        cos(_rad(lat1)) * cos(_rad(lat2)) * sin(dG / 2) * sin(dG / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _rad(double deg) => deg * pi / 180;

  // ignore: avoid_print
  void debugPrintWs(String msg) => print('[WS-LocationStream] $msg');
}

class _LocationEntry {
  final double lat;
  final double lng;
  final double heading;
  final double speed;
  final int timestamp;

  const _LocationEntry({
    required this.lat,
    required this.lng,
    required this.heading,
    required this.speed,
    required this.timestamp,
  });
}

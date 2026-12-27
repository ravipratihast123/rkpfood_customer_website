// Data models for the live delivery tracking snapshot, GPS fixes and route.

double _toDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse('${value ?? ''}') ?? fallback;
}

double? _toNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

DateTime? _toDate(dynamic value) =>
    value == null ? null : DateTime.tryParse(value.toString())?.toLocal();

class TrackingLocation {
  final double lat;
  final double lng;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final DateTime? recordedAt;
  final DateTime? receivedAt;
  final bool isStale;
  final bool isActive;

  const TrackingLocation({
    required this.lat,
    required this.lng,
    this.accuracy,
    this.speed,
    this.heading,
    this.recordedAt,
    this.receivedAt,
    this.isStale = false,
    this.isActive = true,
  });

  factory TrackingLocation.fromJson(Map<String, dynamic> json) => TrackingLocation(
        lat: _toDouble(json['lat']),
        lng: _toDouble(json['lng']),
        accuracy: _toNullableDouble(json['accuracy']),
        speed: _toNullableDouble(json['speed']),
        heading: _toNullableDouble(json['heading']),
        recordedAt: _toDate(json['recordedAt']),
        receivedAt: _toDate(json['receivedAt']),
        isStale: json['isStale'] == true,
        isActive: json['isActive'] != false,
      );

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'speed': speed,
        'heading': heading,
        'recordedAt': recordedAt?.toUtc().toIso8601String(),
        'receivedAt': receivedAt?.toUtc().toIso8601String(),
        'isStale': isStale,
        'isActive': isActive,
      };

  TrackingLocation copyWith({bool? isStale}) => TrackingLocation(
        lat: lat,
        lng: lng,
        accuracy: accuracy,
        speed: speed,
        heading: heading,
        recordedAt: recordedAt,
        receivedAt: receivedAt,
        isStale: isStale ?? this.isStale,
        isActive: isActive,
      );
}

class TrackingPartner {
  final String id;
  final String name;
  final String? phone;
  final String? vehicleType;
  final String? vehicleNumber;
  final String? photoUrl;

  const TrackingPartner({
    required this.id,
    required this.name,
    this.phone,
    this.vehicleType,
    this.vehicleNumber,
    this.photoUrl,
  });

  factory TrackingPartner.fromJson(Map<String, dynamic> json) => TrackingPartner(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        name: (json['name'] ?? 'Delivery partner').toString(),
        phone: json['phone']?.toString(),
        vehicleType: json['vehicleType']?.toString(),
        vehicleNumber: json['vehicleNumber']?.toString(),
        photoUrl: json['photoUrl']?.toString(),
      );
}

class TrackingDestination {
  final String? name;
  final String? phone;
  final String? street;
  final String? landmark;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;
  final String fullAddress;

  const TrackingDestination({
    this.name,
    this.phone,
    this.street,
    this.landmark,
    this.city,
    this.state,
    this.pincode,
    this.country,
    this.fullAddress = '',
  });

  factory TrackingDestination.fromJson(Map<String, dynamic> json) => TrackingDestination(
        name: json['name']?.toString(),
        phone: json['phone']?.toString(),
        street: json['street']?.toString(),
        landmark: json['landmark']?.toString(),
        city: json['city']?.toString(),
        state: json['state']?.toString(),
        pincode: json['pincode']?.toString(),
        country: json['country']?.toString(),
        fullAddress: (json['fullAddress'] ?? '').toString(),
      );
}

class TrackingShipment {
  final String subOrderId;
  final String? subOrderLabel;
  final String deliveryStatus;
  final String? orderStatus;
  final bool trackingActive;
  final bool closed;
  final TrackingPartner? partner;
  final TrackingDestination? destination;
  final TrackingLocation? location;

  const TrackingShipment({
    required this.subOrderId,
    this.subOrderLabel,
    this.deliveryStatus = 'unassigned',
    this.orderStatus,
    this.trackingActive = false,
    this.closed = false,
    this.partner,
    this.destination,
    this.location,
  });

  factory TrackingShipment.fromJson(Map<String, dynamic> json) => TrackingShipment(
        subOrderId: (json['subOrderId'] ?? '').toString(),
        subOrderLabel: json['subOrderLabel']?.toString(),
        deliveryStatus: (json['deliveryStatus'] ?? 'unassigned').toString(),
        orderStatus: json['orderStatus']?.toString(),
        trackingActive: json['trackingActive'] == true,
        closed: json['closed'] == true,
        partner: json['partner'] is Map
            ? TrackingPartner.fromJson(Map<String, dynamic>.from(json['partner'] as Map))
            : null,
        destination: json['destination'] is Map
            ? TrackingDestination.fromJson(
                Map<String, dynamic>.from(json['destination'] as Map))
            : null,
        location: json['location'] is Map
            ? TrackingLocation.fromJson(Map<String, dynamic>.from(json['location'] as Map))
            : null,
      );

  Map<String, dynamic> toJson() => {
        'subOrderId': subOrderId,
        'subOrderLabel': subOrderLabel,
        'deliveryStatus': deliveryStatus,
        'orderStatus': orderStatus,
        'trackingActive': trackingActive,
        'closed': closed,
        'partner': partner == null
            ? null
            : {
                'id': partner!.id,
                'name': partner!.name,
                'phone': partner!.phone,
                'vehicleType': partner!.vehicleType,
                'vehicleNumber': partner!.vehicleNumber,
                'photoUrl': partner!.photoUrl,
              },
        'destination': destination == null
            ? null
            : {
                'name': destination!.name,
                'phone': destination!.phone,
                'street': destination!.street,
                'landmark': destination!.landmark,
                'city': destination!.city,
                'state': destination!.state,
                'pincode': destination!.pincode,
                'country': destination!.country,
                'fullAddress': destination!.fullAddress,
              },
        'location': location?.toJson(),
      };

  TrackingShipment copyWith({
    String? deliveryStatus,
    bool? trackingActive,
    bool? closed,
    TrackingLocation? location,
  }) =>
      TrackingShipment(
        subOrderId: subOrderId,
        subOrderLabel: subOrderLabel,
        deliveryStatus: deliveryStatus ?? this.deliveryStatus,
        orderStatus: orderStatus,
        trackingActive: trackingActive ?? this.trackingActive,
        closed: closed ?? this.closed,
        partner: partner,
        destination: destination,
        location: location ?? this.location,
      );
}

class DeliveryTrackingSnapshot {
  final String orderId;
  final String? orderLabel;
  final String orderStatus;
  final String scope;
  final int staleAfterSec;
  final DateTime? serverTime;
  final List<TrackingShipment> shipments;

  const DeliveryTrackingSnapshot({
    required this.orderId,
    this.orderLabel,
    this.orderStatus = 'pending',
    this.scope = 'customer',
    this.staleAfterSec = 90,
    this.serverTime,
    this.shipments = const [],
  });

  factory DeliveryTrackingSnapshot.fromJson(Map<String, dynamic> json) => DeliveryTrackingSnapshot(
        orderId: (json['orderId'] ?? '').toString(),
        orderLabel: json['orderLabel']?.toString(),
        orderStatus: (json['orderStatus'] ?? 'pending').toString(),
        scope: (json['scope'] ?? 'customer').toString(),
        staleAfterSec: (json['staleAfterSec'] is num)
            ? (json['staleAfterSec'] as num).toInt()
            : int.tryParse('${json['staleAfterSec'] ?? 90}') ?? 90,
        serverTime: _toDate(json['serverTime']),
        shipments: (json['shipments'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => TrackingShipment.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  DeliveryTrackingSnapshot copyWithShipment(TrackingShipment updated) => DeliveryTrackingSnapshot(
        orderId: orderId,
        orderLabel: orderLabel,
        orderStatus: orderStatus,
        scope: scope,
        staleAfterSec: staleAfterSec,
        serverTime: serverTime,
        shipments: shipments
            .map((s) => s.subOrderId == updated.subOrderId ? updated : s)
            .toList(),
      );
}

class TrackingRoute {
  final String orderId;
  final String subOrderId;
  final double originLat;
  final double originLng;
  final double destinationLat;
  final double destinationLng;
  final String destinationAddress;
  final String? polyline;
  final int distanceMeters;
  final int durationSeconds;
  final DateTime? etaAt;
  final String provider;
  final DateTime? fetchedAt;

  const TrackingRoute({
    required this.orderId,
    required this.subOrderId,
    required this.originLat,
    required this.originLng,
    required this.destinationLat,
    required this.destinationLng,
    this.destinationAddress = '',
    this.polyline,
    this.distanceMeters = 0,
    this.durationSeconds = 0,
    this.etaAt,
    this.provider = 'google_directions',
    this.fetchedAt,
  });

  factory TrackingRoute.fromJson(Map<String, dynamic> json) {
    final origin = json['origin'] is Map ? Map<String, dynamic>.from(json['origin'] as Map) : const {};
    final dest = json['destination'] is Map ? Map<String, dynamic>.from(json['destination'] as Map) : const {};
    return TrackingRoute(
      orderId: (json['orderId'] ?? '').toString(),
      subOrderId: (json['subOrderId'] ?? '').toString(),
      originLat: _toDouble(origin['lat']),
      originLng: _toDouble(origin['lng']),
      destinationLat: _toDouble(dest['lat']),
      destinationLng: _toDouble(dest['lng']),
      destinationAddress: (dest['address'] ?? '').toString(),
      polyline: json['polyline']?.toString(),
      distanceMeters: (json['distanceMeters'] is num)
          ? (json['distanceMeters'] as num).toInt()
          : int.tryParse('${json['distanceMeters'] ?? 0}') ?? 0,
      durationSeconds: (json['durationSeconds'] is num)
          ? (json['durationSeconds'] as num).toInt()
          : int.tryParse('${json['durationSeconds'] ?? 0}') ?? 0,
      etaAt: _toDate(json['etaAt']),
      provider: (json['provider'] ?? 'google_directions').toString(),
      fetchedAt: _toDate(json['fetchedAt']),
    );
  }

  /// Decodes a Google encoded polyline into `[lat, lng]` pairs.
  List<List<double>> decodedPolyline() {
    final encoded = polyline;
    if (encoded == null || encoded.isEmpty) return const [];
    final points = <List<double>>[];
    int index = 0;
    int lat = 0;
    int lng = 0;
    while (index < encoded.length) {
      int shift = 0;
      int result = 0;
      int b;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20 && index < encoded.length);
      lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);

      points.add([lat / 1e5, lng / 1e5]);
    }
    return points;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:fud_core/fud_core.dart';

void main() {
  group('Shared JSON Models', () {
    test('deserializes TripModel with biker-charged kobo fields and motion trail', () {
      final trip = TripModel.fromJson({
        'id': 'trip_001',
        'status': 'IN_PROGRESS',
        'pickupLabel': 'Faculty of Computing',
        'pickupLat': 11.7104,
        'pickupLng': 9.3826,
        'dropoffLabel': 'Faculty of Education',
        'dropoffLat': 11.7131,
        'dropoffLng': 9.3852,
        'originZoneId': 'z_comp',
        'destinationZoneId': 'z_edu',
        'fareKobo': 15000,
        'appFeeKobo': 1000,
        'bikerNetWalletKobo': 14000,
        'estMinutes': 4,
        'paymentMethod': 'WALLET',
        'pinCode': '4829',
        'createdAt': '2026-12-22T05:00:00.000Z',
        'motionTrail': [
          {
            'lat': 11.7105,
            'lng': 9.3827,
            'headingDeg': 45.0,
            'speedMps': 6.2,
            'motionState': 'MOVING',
            'recordedAt': '2026-12-22T05:01:00.000Z',
          }
        ],
      });

      expect(trip.status, TripStatus.inProgress);
      expect(trip.isActive, isTrue);
      expect(trip.fareKobo, 15000);
      expect(trip.bikerNetWalletKobo, 14000);
      expect(trip.pinCode, '4829');
      expect(trip.motionTrail.length, 1);
      expect(trip.motionTrail.first.lat, 11.7105);
    });

    test('deserializes WalletSummary and CampusPlace accurately', () {
      final wallet = WalletSummary.fromJson({
        'accountId': 'acc_1',
        'accountType': 'BIKER_WALLET',
        'balanceKobo': 42000,
        'minOnlineBalanceKobo': 10000,
        'canGoOnlineByWallet': true,
        'appFeePerRideKobo': 1000,
        'todayWalletEarningsKobo': 345000,
        'transactions': [],
      });
      expect(wallet.canGoOnlineByWallet, isTrue);
      expect(NairaFormatter.formatKobo(wallet.balanceKobo), '₦420');

      final place = CampusPlace.fromJson({
        'id': 'p_1',
        'zoneId': 'z_comp',
        'name': 'Faculty of Computing',
        'category': 'FACULTY',
        'lat': 11.7104,
        'lng': 9.3826,
        'aliases': ['CS', 'IT'],
        'isQuickPick': true,
      });
      expect(place.aliases, contains('CS'));
      expect(place.isQuickPick, isTrue);
    });
  });
}

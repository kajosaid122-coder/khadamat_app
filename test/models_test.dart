import 'package:flutter_test/flutter_test.dart';
import 'package:khadamat/models/deal.dart';
import 'package:khadamat/models/payment_models.dart';

Deal _deal({bool buyerPaid = false, bool sellerPending = false}) => Deal(
      id: 'd1',
      chatId: 'c1',
      listingId: 'l1',
      listingTitle: 'مثقاب',
      buyerId: 'b',
      sellerId: 's',
      buyerName: 'مشتري',
      sellerName: 'بائع',
      proposedBy: 'b',
      price: 1000,
      buyerFee: 30,
      sellerFee: 30,
      buyerFeePaid: buyerPaid,
      sellerFeePaid: false,
      sellerPending: sellerPending,
      status: DealStatus.accepted,
      contacts: const {},
    );

void main() {
  group('Deal', () {
    test('roles', () {
      final d = _deal();
      expect(d.isBuyer('b'), isTrue);
      expect(d.isBuyer('s'), isFalse);
      expect(d.otherId('b'), 's');
      expect(d.otherName('s'), 'مشتري');
      expect(d.feeOf('b'), 30);
    });

    test('paid / pending are per side', () {
      final d = _deal(buyerPaid: true, sellerPending: true);
      expect(d.paidBy('b'), isTrue);
      expect(d.paidBy('s'), isFalse);
      expect(d.pendingBy('s'), isTrue);
      expect(d.pendingBy('b'), isFalse);
    });
  });

  group('PaymentInfo', () {
    test('missing document means nothing is available', () {
      expect(PaymentInfo.fromMap(null).anyMethod, isFalse);
      expect(const PaymentInfo().anyMethod, isFalse);
    });

    test('reads methods and trims text', () {
      final i = PaymentInfo.fromMap({
        'instapayAddress': ' name@instapay ',
        'walletNumber': ' 01012345678 ',
        'walletName': ' Name ',
      });
      expect(i.instapayAddress, 'name@instapay');
      expect(i.walletNumber, '01012345678');
      expect(i.walletName, 'Name');
      expect(i.hasInstapay, isTrue);
      expect(i.hasWallet, isTrue);
      expect(i.anyMethod, isTrue);
    });

    test('ignores wrong types', () {
      final i = PaymentInfo.fromMap({
        'instapayAddress': 5,
        'walletNumber': 123,
        'walletName': true,
      });
      expect(i.instapayAddress, '');
      expect(i.walletNumber, '');
      expect(i.walletName, '');
      expect(i.hasInstapay, isFalse);
      expect(i.hasWallet, isFalse);
      expect(i.anyMethod, isFalse);
    });
  });
}

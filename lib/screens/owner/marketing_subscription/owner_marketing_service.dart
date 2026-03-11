import 'package:turf/screens/admin/templates/marketing_subscription_template.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OwnerMarketingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String cTurfs = 'Turfs';
  static const String cMarketingSubscription = 'MarketingSubscription';
  static const String dbOwnerEmail = 'owner_email';
  static const String dbIsSubscriptionActivated = 'is_subscription_activated';
  static const String dbActivedAt = 'actived_at';

  Future<List<MarketingSubscriptionTemplate>> getSubscriptionData() async {
    try {
      final QuerySnapshot snapshot =
          await _firestore.collection(cMarketingSubscription).get();

      if (snapshot.docs.isEmpty) {
        print("Firestore collection is empty!");
        return [];
      }

      final dataList = snapshot.docs.map((doc) {
        print("Fetched Document: ${doc.data()}");
        return MarketingSubscriptionTemplate.fromFirestore(doc);
      }).toList();

      return dataList;
    } catch (e) {
      print("Error fetching data: $e");
      return [];
    }
  }

//  Future<void> createOwnerMarketingSubscription({
//   required String turfDocId,
//     required String subsName,
//     required String ownerEmail,
//  }) async {
//   try{
//     await _firestore.collection(cTurfs).doc(turfDocId).collection(cMarketingSubscription).doc().set({
//       MarketingSubscriptionTemplate.dbSubsName : subsName,
//       dbOwnerEmail : ownerEmail,
//       dbIsSubscriptionActivated : true,
//       dbActivedAt : FieldValue.serverTimestamp(),
//     });
//   }catch(e){
//     print("Error creating subscription: $e");
//   }
//  }

//  Future<void> updateOwnerMarketingSubscription({
//   required String turfDocId,
//   required String marketingSubsDocId
//  }) async {
//    try{
//     await _firestore.collection(cTurfs).doc(turfDocId).collection(cMarketingSubscription).doc(marketingSubsDocId).update({
//       dbIsSubscriptionActivated : true,
//       dbActivedAt : FieldValue.serverTimestamp(),
//     });
//    }catch(e){
//     print("Error updating subscription: $e");
//    }
//  }

  Future<bool> validateIsSubscription({
    required String turfDocId,
    required String ownerEmail,
    required String subsName,
  }) async {
    try {
      final collectionRef = _firestore
          .collection(cTurfs)
          .doc(turfDocId)
          .collection(cMarketingSubscription);
      final querySnapshot = await collectionRef
          .where(dbOwnerEmail, isEqualTo: ownerEmail)
          .where(MarketingSubscriptionTemplate.dbSubsName, isEqualTo: subsName)
          .get();
      var doc = querySnapshot.docs.isNotEmpty ? querySnapshot.docs.first : null;
      if (doc != null) {
        bool isActivated = doc[dbIsSubscriptionActivated] ?? false;
        return isActivated;
      }
      return false;
    } catch (e) {
      print("Error validating subscription: $e");
      return false;
    }
  }

  Future<void> createOrUpdateOwnerMarketingSubscription({
    required String turfDocId,
    required String subsName,
    required String ownerEmail,
  }) async {
    try {
      var collectionRef = _firestore
          .collection(cTurfs)
          .doc(turfDocId)
          .collection(cMarketingSubscription);

      var querySnapshot = await collectionRef
          .where(dbOwnerEmail, isEqualTo: ownerEmail)
          .where(MarketingSubscriptionTemplate.dbSubsName, isEqualTo: subsName)
          .get();

      var doc = querySnapshot.docs.isNotEmpty ? querySnapshot.docs.first : null;

      if (doc != null) {
        bool isActivated = doc[dbIsSubscriptionActivated] ?? false;

        if (!isActivated) {
          await collectionRef.doc(doc.id).update({
            dbIsSubscriptionActivated: true,
            dbActivedAt: FieldValue.serverTimestamp(),
          });
          print("Subscription updated successfully.");
        } else {
          print("Subscription is already activated. No action taken.");
        }
      } else {
        await collectionRef.doc().set({
          MarketingSubscriptionTemplate.dbSubsName: subsName,
          dbOwnerEmail: ownerEmail,
          dbIsSubscriptionActivated: true,
          dbActivedAt: FieldValue.serverTimestamp(),
        });
        print("New subscription created successfully.");
      }
    } catch (e) {
      print("Error creating or updating subscription: $e");
    }
  }
}

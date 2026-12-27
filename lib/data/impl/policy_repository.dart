import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

typedef PolicyDocument =
    ({
      String title,
      String date,
      List<({String title, String content})> sections,
      bool cached,
    });

class PolicyRepository {
  const PolicyRepository(this.store);
  final FirebaseFirestore store;

  Future<PolicyDocument?> load(PolicyType type, String language) async {
    final source =
        type == PolicyType.privacyPolicy
            ? AppDataType.privacyPolicy
            : AppDataType.termsOfUse;
    final snapshot =
        await store.collection(source.collectionName).limit(1).get();
    final data = snapshot.docs.firstOrNull?.data();
    if (data == null) return null;
    return decode(data, type, language, cached: snapshot.metadata.isFromCache);
  }

  static PolicyDocument? decode(
    Map<String, dynamic> data,
    PolicyType type,
    String language, {
    bool cached = false,
  }) {
    final locales =
        type == PolicyType.privacyPolicy
            ? data
            : data['terms_of_use'] as Map<String, dynamic>?;
    final value = locales?[language];
    if (value == null) return null;
    if (type == PolicyType.privacyPolicy) {
      final doc = LocalizedPrivacyPolicy.fromJson(value);
      return (
        title: doc.title,
        date: doc.effectiveDate,
        cached: cached,
        sections: [
          for (final s in doc.sections) (title: s.title, content: s.content),
        ],
      );
    }
    final doc = LocalizedTerms.fromJson(value);
    return (
      title: doc.title,
      date: doc.effectiveDate,
      cached: cached,
      sections: [
        for (final s in doc.sections) (title: s.title, content: s.content),
      ],
    );
  }
}

abstract final class AnomalyStrings {
  static const overview = 'Overview';
  static const anomalyDetection = 'Anomaly Detection';

  static const notEnoughTitle = 'Not enough data yet';
  static const notEnoughBody =
      'Add a few more expenses and we will start checking for unusual spending.';

  static const normalTitle = 'Your spending looks normal.';
  static const normalBody = 'Your spending looks normal.';

  static const unusualTitle = 'Unusual spending detected';

  static String foundHeader(int n) =>
      n == 1 ? '1 unusual expense found' : '$n unusual expenses found';

  static String unusualBody({
    required String category,
    required String amount,
    required int percent,
    required String average,
  }) {
    return 'Your $category expense ($amount OMR) is $percent% higher than your usual $average OMR.';
  }

  static const category = 'Category';
  static const expense = 'Expense';
  static const usual = 'Usual';
  static const difference = 'Difference';
  static const date = 'Date';

  static const signedInRequired = 'You must be signed in.';
  static const loadError = 'Could not load spending insights.';
}

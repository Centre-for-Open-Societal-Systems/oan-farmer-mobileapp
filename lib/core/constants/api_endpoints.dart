/// Gateway host and paths. Override the host with `--dart-define=API_BASE_URL=...`.
abstract final class ApiEndpoints {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://a2c-develop-gateway.oanstaging.com',
  );

  static const String register = '/v1/auth/register';
  static const String login = '/v1/auth/login';

  /// Farmer service that starts National ID sign-in. Override with
  /// `--dart-define=IAM_BASE_URL=...`.
  static const String iamBaseUrl = String.fromEnvironment(
    'IAM_BASE_URL',
    defaultValue: 'https://farmer-app-service.development.oanstaging.com',
  );

  static const String iamProviders = '/v1/auth/iam/providers';
  static const String iamLogin = '/v1/auth/iam/login';
  static const String iamToken = '/v1/auth/iam/token';
  static const String authMe = '/v1/auth/me';
  static const String catalogProducts = '/v1/catalog/products';
  static const String applications = '/v1/applications';
  static const String notifications = '/v1/notifications';
  static const String markNotificationsRead = '/v1/notifications/read';
  static const String faqChat = '/api/chat';

  /// Loan catalog used by Browse Offers.
  /// Override with `--dart-define=CATALOG_API_BASE_URL=...`.
  static const String catalogBaseUrl = String.fromEnvironment(
    'CATALOG_API_BASE_URL',
    defaultValue: 'https://a2c.development.oanstaging.com',
  );

  /// Consent proxy. Separate from the gateway host.
  static const String consentBaseUrl = String.fromEnvironment(
    'CONSENT_API_BASE_URL',
    defaultValue: 'https://a2c-development.oanstaging.com',
  );

  /// Grievance proxy. Separate from the gateway and consent hosts.
  static const String grievanceBaseUrl = String.fromEnvironment(
    'GRIEVANCE_API_BASE_URL',
    defaultValue: 'https://grievance.development.oanstaging.com',
  );

  /// Farmer service that lists, files, and tracks grievances.
  static const String grievanceServiceBaseUrl = String.fromEnvironment(
    'GRIEVANCE_SERVICE_BASE_URL',
    defaultValue: 'https://farmer-app-service.development.oanstaging.com',
  );

  static const String grievanceVersion = String.fromEnvironment(
    'GRIEVANCE_API_VERSION',
    defaultValue: 'v1',
  );

  /// Market prices. Same farmer service as grievances unless overridden.
  static const String marketplaceBaseUrl = String.fromEnvironment(
    'MARKETPLACE_API_BASE_URL',
    defaultValue: 'https://farmer-app-service.development.oanstaging.com',
  );

  static const String marketplaceVersion = String.fromEnvironment(
    'MARKETPLACE_API_VERSION',
    defaultValue: 'v1',
  );

  static String get marketCommodities =>
      '/marketplace/$marketplaceVersion/market-prices/commodities';

  static String get marketMarkets =>
      '/marketplace/$marketplaceVersion/market-prices/markets';

  static String get marketMarketsNearby =>
      '/marketplace/$marketplaceVersion/market-prices/markets/nearby';

  static String get marketMarketplaces =>
      '/marketplace/$marketplaceVersion/market-prices/marketplaces';

  static const String grievanceOptions = '/api/proxy/api/v1/grievances/options';

  static String get grievanceTickets =>
      '/grievance/$grievanceVersion/grievances';

  static String grievanceTimeline(String ticket) =>
      '/grievance/$grievanceVersion/grievances/${Uri.encodeComponent(ticket)}/timeline';

  /// Farmer consent list. Same farmer service as market prices unless overridden.
  static const String consentServiceBaseUrl = String.fromEnvironment(
    'CONSENT_SERVICE_BASE_URL',
    defaultValue: 'https://farmer-app-service.development.oanstaging.com',
  );

  static const String consentVersion = String.fromEnvironment(
    'CONSENT_API_VERSION',
    defaultValue: 'v1',
  );

  static String get consents => '/consent/$consentVersion/consents';

  static const String consentFarmers = '/api/proxy/v1/consent/farmers';
  static const String consentOtp = '/api/proxy/v1/consent/otp';
  static const String consentOtpVerify = '/api/proxy/v1/consent/otp/verify';
  static const String consentReasons = '/api/proxy/v1/consent/reasons';
  static const String consentAllowedFields =
      '/api/proxy/v1/consent/allowed-fields';
  static const String consentRequests = '/api/proxy/v1/consent/requests';
  static const String authLogin = '/api/auth/login';
  static const String authRefresh = '/api/auth/refresh';
  static const String proxyApplications = '/api/proxy/v1/applications';
  static const String proxyProfile = '/api/proxy/v1/me/profile';
  static const String proxyDashboard = '/api/proxy/v1/me/dashboard';
  static const String proxyPassword = '/api/proxy/v1/me/password';
  static const String proxyCatalogProducts = '/api/proxy/v1/catalog/products';
  static const String loanMetadata = '/api/proxy/v1/loan-applications/metadata';
  static const String loanBasicProfile =
      '/api/proxy/v1/loan-applications/basic-profile';

  static String bankProduct(String productId) =>
      '/api/proxy/v1/banks/me/products/${Uri.encodeComponent(productId)}';

  static String consentRequest(String id) =>
      '/api/proxy/v1/consent/requests/${Uri.encodeComponent(id)}';

  static String consentRequestVerify(String id) =>
      '${consentRequest(id)}/verify-otp';

  static String consentRequestResend(String id) =>
      '${consentRequest(id)}/resend-otp';

  static String consentRequestFarmerData(String id) =>
      '${consentRequest(id)}/farmer-data';
  static const String grievances = '/api/proxy/api/v1/grievances';
  static const String administrativeAreas =
      '/api/proxy/api/v1/administrative-areas';
  static const String serviceProviders = '/api/proxy/api/v1/service-providers';
}

class ApiEndpoints {
  /// Produção, a menos que o build aponte para outro lugar:
  /// `--dart-define=VIBESTER_API=http://localhost:8787` (ver
  /// `tool/api_local.py`).
  static const String baseUrl = String.fromEnvironment(
    'VIBESTER_API',
    defaultValue: 'https://api.vibester.com.br',
  );

  // Auth
  static String register() => '$baseUrl/auth/register';
  static String login() => '$baseUrl/auth/login';
  static String verifyEmail() => '$baseUrl/auth/verify-email';
  // Sessão: troca o refresh token por um par novo / encerra a do aparelho.
  static String refreshSession() => '$baseUrl/auth/refresh';
  static String logout() => '$baseUrl/auth/logout';
  static String forgotPassword() => '$baseUrl/auth/password/forgot';
  static String resetPassword() => '$baseUrl/auth/password/reset';
  // DELETE autenticado: o accountId vem do JWT, a senha vai no corpo.
  static String deleteAccount() => '$baseUrl/auth/account';

  // Safety (user-service): bloqueio e denúncia, sempre em nome do JWT.
  static String blocks() => '$baseUrl/user/users/blocks';
  static String block(String accountId) =>
      '$baseUrl/user/users/blocks/$accountId';
  static String blockStatus(String accountId) =>
      '$baseUrl/user/users/blocks/$accountId/status';
  static String reports() => '$baseUrl/user/users/reports';

  // User
  static String createProfile() => '$baseUrl/api/users/profile';
  static String getProfileById(String id) => '$baseUrl/user/users/profile/$id';
  static String updateInfo() => '$baseUrl/user/users/profile/info';
  static String updateBio() => '$baseUrl/user/users/profile/bio';
  static String updateTaste() => '$baseUrl/user/users/profile/taste';
  static String updateAvatar() => '$baseUrl/user/users/profile/avatar';
  static String increaseFollowers() =>
      '$baseUrl/user/users/profile/followers/increase';
  static String decreaseFollowers() =>
      '$baseUrl/user/users/profile/followers/decrease';
  static String checkFollowing(String followerId, String followingId) =>
      '$baseUrl/user/users/$followerId/follows/$followingId';
  // Listagens de gente do perfil. Paginadas por cursor (`nextCursor` =
  // `followedAt` do último item) — os parâmetros `limit`/`cursor` vão em
  // `queryParameters`, como na listagem de bloqueados.
  static String followers(String accountId) =>
      '$baseUrl/user/users/$accountId/followers';
  static String following(String accountId) =>
      '$baseUrl/user/users/$accountId/following';
  static String generateShareLink() => '$baseUrl/user/users/share';
  static String resolveShareLink(String token) =>
      '$baseUrl/user/users/share/$token';

  // Events
  static String events() => '$baseUrl/event/events';
  static String eventsFeatured() => '$baseUrl/event/events/featured';
  static String eventNearby() => '$baseUrl/event/events/nearby';
  static String eventDetail(String eventId) => '$baseUrl/event/events/$eventId';
  static String eventsWeek(String date) =>
      '$baseUrl/event/events/week?date=$date';
  static String eventCheckin(String eventId) =>
      '$baseUrl/event/events/$eventId/checkin';
  static String eventCheckinStatus(String eventId, String userId) =>
      '$baseUrl/event/events/$eventId/checkin/$userId';
  static String eventCheckins(String userId) =>
      '$baseUrl/event/events/checkins/$userId';
  static String eventsByEstablishment(String establishmentId) =>
      '$baseUrl/event/events/establishment/$establishmentId';
  static String establishmentsNearby({
    required double latitude,
    required double longitude,
    int radiusKm = 7,
  }) =>
      '$baseUrl/establishment/establishments/nearby?latitude=$latitude&longitude=$longitude&radiusKm=$radiusKm';

  // Establishments
  static String establishments() => '$baseUrl/establishment/establishments';
  static String establishmentsByCategory(String category) =>
      '$baseUrl/establishment/establishments?category=$category';
  static String establishmentDetail(String establishmentId) =>
      '$baseUrl/establishment/establishments/$establishmentId';
  static String openEstablishments() =>
      '$baseUrl/establishment/establishments/open';
  static String rateEstablishment(String establishmentId) =>
      '$baseUrl/establishment/establishments/$establishmentId/rating';

  // Payment
  static String checkout() => '$baseUrl/payment/checkout';

  // Highlights
  static String userPosts(String accountId) =>
      '$baseUrl/post/users/$accountId/posts';
  static String establishmentPosts(String establishmentId) =>
      '$baseUrl/post/establishments/$establishmentId/posts';

  //Post
  static String posts() => '$baseUrl/post/posts';
  static String post(String postId) => '$baseUrl/post/posts/$postId';
  static String postsUploadUrl() => '$baseUrl/post/posts/upload-url';
  static String likePost(String postId) => '$baseUrl/post/posts/$postId/likes';

  //Feed
  static String feed(String userId) => '$baseUrl/feed/feed/$userId';

  // Interactions — telemetria do feed (impressão, atenção, skip).
  // Prefixo /interaction: ver a regra do Traefik em
  // apps/services/k8s/traefik/ingressroute.yaml, que tira o prefixo antes de
  // repassar ao interaction-service, cuja rota interna é POST /interactions.
  static String interactions() => '$baseUrl/interaction/interactions';

  // Search
  static String searchUsers(String q, {int limit = 10, int page = 1}) =>
      '$baseUrl/user/users/search?q=${Uri.encodeComponent(q)}&limit=$limit&page=$page';

  // Notifications
  static String notifications(String userId, {int? limit, DateTime? before}) {
    final params = <String, String>{};
    if (limit != null) params['limit'] = '$limit';
    if (before != null) {
      params['before'] = before.toUtc().toIso8601String();
    }

    if (params.isEmpty) {
      return '$baseUrl/notification/notifications/$userId';
    }

    final query = params.entries
        .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
        .join('&');
    return '$baseUrl/notification/notifications/$userId?$query';
  }

  static String notificationsUnreadCount(String userId) =>
      '$baseUrl/notification/notifications/$userId/unread-count';

  static String notificationsMarkRead(String userId) =>
      '$baseUrl/notification/notifications/$userId/read';
}

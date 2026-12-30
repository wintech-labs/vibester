class AppRoutes {
  //EVENTS
  static const eventDetail = '/event-detail';
  static const eventList = '/event-list';
  static const favoritesEvents = '/favorites-events';

  //PLACES
  static const favoritesPlaces = '/favorites-places';
  static const placeDetail = '/place-detail';
  static const hotPlaces = '/hot-places';

  //HOME
  static const home = '/home';
  static const initialScreen = '/initial';

  //ONBOARDING
  // As tres telas vivem dentro de uma rota so (PageView), entao existe
  // apenas um nome aqui.
  static const onboarding = '/onboarding';

  //REGISTER
  static const emailConfirm = '/email-confirm';
  static const login = '/login';
  static const recoverPassword = '/recover-password';
  static const register = '/register';
  static const resetPassword = '/reset-password';

  //SEARCH
  static const search = '/search';

  //SETTINGS
  static const settings = '/settings';
  static const personalInformationSettings = '/personal-information-settings';
  static const blockedAccounts = '/blocked-accounts';
  static const deleteAccount = '/delete-account';

  //USER
  static const profile = '/profile';
  static const profileEditing = '/profile-edit';
  static const userInterests = '/user-interests';

  // Mesma tela dos interesses, dentro do cadastro. Existe como nome próprio
  // porque `initialRoute` do MaterialApp é só uma string e não carrega
  // `arguments`: retomando o cadastro pelo boot, a tela chegaria como edição
  // avulsa e daria `pop` numa pilha vazia.
  static const userInterestsSetup = '/user-interests-setup';
  static const otherProfile = '/other-profile';

  // Seguidores / seguindo de um perfil, abertos pelos contadores.
  static const followList = '/follow-list';

  //NOTIFICATIONS
  static const notifications = '/notifications';

  //SAVED
  static const saved = '/saved';

  //FEED
  static const feed = '/feed';
  static const newPublication = '/new-publication';
  static const postDetail = '/post-detail';

  // Posts abertos pela foto ou pela fileira do mesmo lugar, no feed.
  static const placePublications = '/place-publications';
}
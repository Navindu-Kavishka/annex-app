import '../data/remote/api_client.dart';
import '../data/remote/auth_api.dart';
import '../data/remote/houses_api.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/house_repository.dart';
import '../services/session_store.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/house_view_model.dart';

// build app dependencies
class AppServices {
  // private constructor
  AppServices._({
    required this.api,
    required this.session,
    required this.auth,
    required this.houses,
  });

  // shared services and viewmodels
  final ApiClient api;
  final SessionStore session;
  final AuthViewModel auth;
  final HouseViewModel houses;

  // set up storage and client
  static Future<AppServices> start() async {
    // load saved session
    final SessionStore session = SessionStore();
    await session.load();

    // api client with token
    final ApiClient api = ApiClient()..useToken(() => session.token);

    // build repositories
    final AuthRepository authRepository = AuthRepository(
      api: AuthApi(api),
      session: session,
    );
    final HouseRepository houseRepository = HouseRepository(
      api: HousesApi(api),
      session: session,
    );

    // create the viewmodels
    return AppServices._(
      api: api,
      session: session,
      auth: AuthViewModel(authRepository),
      houses: HouseViewModel(houseRepository),
    );
  }

  // start network work
  Future<void> boot() async {
    // restore login and load houses
    await auth.restore();
    await houses.load();
  }

  // clean up viewmodels
  void dispose() {
    houses.dispose();
    auth.dispose();
  }
}

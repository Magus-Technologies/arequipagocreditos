import 'package:arequipagocreditos/core/errors/failures.dart';
import 'package:arequipagocreditos/core/utils/either.dart';
import 'package:arequipagocreditos/domain/entities/conductor_entity.dart';
import 'package:arequipagocreditos/domain/repositories/auth_repository.dart';
import 'package:arequipagocreditos/domain/usecases/auth_usecases.dart';
import 'package:arequipagocreditos/main.dart';
import 'package:arequipagocreditos/presentation/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 3-dic (Yessenia): «no puede adquirir» → «Error: No se pudo obtener el ID del conductor» en «Cálculo de Pago». Tras 15 minutos en
// segundo plano el app cerraba la sesión pero dejaba abierta la pantalla en la que estaba la persona, ya sin usuario.

class _RepoFalso implements AuthRepository {
  @override
  Future<Either<Failure, ConductorEntity>> login(String nroDocumento, String password) async => Either.right(_conductor);

  @override
  Future<Either<Failure, void>> logout() async => Either.right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

const _conductor = ConductorEntity(
  idConductor: 304,
  nombres: 'CONDUCTOR DE PRUEBA',
  nroDocumento: '72856944',
  telefono: '959000000',
  direccion: 'Arequipa',
  correo: 'x@example.com',
  flag: 0,
  tipo: 1,
  fotoPerfilCambiada: false,
);

AuthProvider _provider() {
  final repo = _RepoFalso();

  return AuthProvider(
    loginUseCase: LoginUseCase(repo),
    logoutUseCase: LogoutUseCase(repo),
    getLoggedUserUseCase: GetLoggedUserUseCase(repo),
    changePasswordUseCase: ChangePasswordUseCase(repo),
    validateDniForPasswordRecoveryUseCase: ValidateDniForPasswordRecoveryUseCase(repo),
    updateVehicleDataUseCase: UpdateVehicleDataUseCase(repo),
    refreshUserDataUseCase: RefreshUserDataUseCase(repo),
    preRegisterUseCase: PreRegisterUseCase(repo),
    conductorPreRegisterUseCase: ConductorPreRegisterUseCase(repo),
    deleteAccountUseCase: DeleteAccountUseCase(repo),
  );
}

/// El app en chico: la raíz pinta según la sesión (como AppWrapper) y encima se abren pantallas.
Future<GlobalKey<NavigatorState>> _montar(WidgetTester tester, AuthProvider auth) async {
  final navegador = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: navegador,
      home: ListenableBuilder(
        listenable: auth,
        builder: (context, _) => Text(auth.isAuthenticated ? 'INICIO' : 'BIENVENIDA'),
      ),
    ),
  );

  return navegador;
}

Future<void> _abrir(WidgetTester tester, GlobalKey<NavigatorState> navegador, String titulo) async {
  navegador.currentState!.push(MaterialPageRoute<void>(builder: (_) => Scaffold(body: Text(titulo))));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('con la sesión vencida se cierran las pantallas abiertas y queda la bienvenida: nadie se queda en «Cálculo de Pago» sin usuario',
      (tester) async {
    final auth = _provider();
    await tester.runAsync(() => auth.login('72856944', 'clave'));
    final navegador = await _montar(tester, auth);
    // Quien entró con su contraseña tiene el inicio apilado sobre la raíz y, encima, la pantalla del cálculo.
    await _abrir(tester, navegador, 'INICIO APILADO');
    await _abrir(tester, navegador, 'CÁLCULO DE PAGO');
    expect(find.text('CÁLCULO DE PAGO'), findsOneWidget);

    await tester.runAsync(() => cerrarSesionPorInactividad(auth, navegador.currentState));
    await tester.pumpAndSettle();

    expect(auth.currentUser, isNull);
    expect(find.text('CÁLCULO DE PAGO'), findsNothing);
    expect(find.text('INICIO APILADO'), findsNothing);
    expect(find.text('BIENVENIDA'), findsOneWidget);
    expect(navegador.currentState!.canPop(), isFalse);
  });

  testWidgets('quien todavía no entró (a mitad del registro) no pierde su pantalla', (tester) async {
    final auth = _provider();
    final navegador = await _montar(tester, auth);
    await _abrir(tester, navegador, 'REGISTRO DE CONDUCTOR');

    await tester.runAsync(() => cerrarSesionPorInactividad(auth, navegador.currentState));
    await tester.pumpAndSettle();

    expect(find.text('REGISTRO DE CONDUCTOR'), findsOneWidget);
  });
}

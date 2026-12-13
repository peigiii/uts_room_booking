import 'dart:io';
import 'dart:async';

import 'package:flutter/material.dart';

import 'features/booking/screens/booking_qr_screen.dart';

import 'core/navigation/app_navigation.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/theme/app_theme.dart';
import 'core/widgets/offline_banner.dart';
import 'core/widgets/app_shell.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/assistant_repository.dart';
import 'data/repositories/supabase_assistant_repository.dart';
import 'data/repositories/supabase_auth_repository.dart';
import 'data/repositories/room_repository.dart';
import 'data/repositories/supabase_room_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/supabase_booking_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/supabase_notification_repository.dart';
import 'data/repositories/report_repository.dart';
import 'data/repositories/supabase_report_repository.dart';
import 'data/repositories/report_image_source.dart';
import 'data/cache/app_cache.dart';
import 'data/cache/cache_context.dart';
import 'data/cache/cached_repositories.dart';
import 'features/connectivity/connectivity_cubit.dart';
import 'features/notifications/services/local_notification_coordinator.dart';
import 'features/notifications/screens/notifications_screen.dart';
import 'features/authentication/bloc/auth_bloc.dart';
import 'features/authentication/screens/login_screen.dart';
import 'features/location/campus_centre.dart';
import 'features/location/location_bloc.dart';
import 'features/location/location_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  final uri = Uri.tryParse(url);
  if (key.isEmpty || uri == null || uri.host.isEmpty || !['https', 'http'].contains(uri.scheme)) {
    runApp(const UtsSmartRoomApp());
    return;
  }
  try {
    await Supabase.initialize(url: url, publishableKey: key);
    final client = Supabase.instance.client;
    final connectivity = ConnectivityCubit(
      probe: () async {
        final http = HttpClient()..connectionTimeout = const Duration(seconds: 3);
        try {
          final request = await http
              .getUrl(Uri.parse(url).resolve('/auth/v1/health'))
              .timeout(const Duration(seconds: 5));
          request.headers.set('apikey', key);
          final response = await request.close().timeout(const Duration(seconds: 5));
          await response.drain<void>().timeout(const Duration(seconds: 5));
          return response.statusCode == HttpStatus.ok;
        } finally {
          http.close(force: true);
        }
      },
    );
    final cacheContext = CacheContext(AppCache(), connectivity, () => client.auth.currentUser?.id);
    runApp(
      UtsSmartRoomApp(
        repository: CachedAuthRepository(SupabaseAuthRepository(client), cacheContext),
        roomRepository: CachedRoomRepository(SupabaseRoomRepository(client), cacheContext),
        bookingRepository: CachedBookingRepository(SupabaseBookingRepository(client), cacheContext),
        notificationRepository: CachedNotificationRepository(SupabaseNotificationRepository(client), cacheContext),
        reportRepository: CachedReportRepository(SupabaseReportRepository(client), cacheContext),
        cacheContext: cacheContext,
      ),
    );
  } catch (_) {
    runApp(
      const UtsSmartRoomApp(
        setupError: 'Unable to initialize Supabase. Check your configuration and connection, then restart the app.',
      ),
    );
  }
}

class UtsSmartRoomApp extends StatelessWidget {
  const UtsSmartRoomApp({
    super.key,
    this.repository,
    this.roomRepository,
    this.bookingRepository,
    this.notificationRepository,
    this.reportRepository,
    this.reportImageSource,
    this.setupError,
    this.locationService,
    this.cacheContext,
    this.assistantRepository,
  });
  final AuthRepository? repository;
  final RoomRepository? roomRepository;
  final BookingRepository? bookingRepository;
  final NotificationRepository? notificationRepository;
  final ReportRepository? reportRepository;
  final ReportImageSource? reportImageSource;
  final String? setupError;
  final LocationService? locationService;
  final CacheContext? cacheContext;
  final AssistantRepository? assistantRepository;

  @override
  Widget build(BuildContext context) {
    if (repository == null) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: AppBar(title: const Text('UTS SmartRoom setup')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                setupError ??
                    'Supabase configuration is missing or invalid.\n'
                        'Copy env.example.json to env.json and fill in SUPABASE_URL and SUPABASE_ANON_KEY.\n'
                        'Run: flutter run --dart-define-from-file=env.json',
              ),
            ),
          ),
        ),
      );
    }
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => AppNavigationController(), dispose: (navigation) => navigation.dispose()),
        RepositoryProvider<AssistantRepository>(
          create: (_) =>
              assistantRepository ??
              (const bool.fromEnvironment('ROOM_AI_ENABLED')
                  ? SupabaseAssistantRepository(Supabase.instance.client)
                  : const BasicAssistantRepository()),
        ),
        RepositoryProvider<RoomRepository>.value(
          value: roomRepository ?? SupabaseRoomRepository(Supabase.instance.client),
        ),
        if (cacheContext != null) RepositoryProvider<CacheContext>.value(value: cacheContext!),
        RepositoryProvider<LocationService>.value(value: locationService ?? GeolocatorLocationService()),
        RepositoryProvider<BookingRepository>(
          create: (_) => bookingRepository ?? SupabaseBookingRepository(Supabase.instance.client),
        ),
        RepositoryProvider<NotificationRepository>(
          create: (_) => notificationRepository ?? SupabaseNotificationRepository(Supabase.instance.client),
        ),
        RepositoryProvider<ReportRepository>(
          create: (_) => reportRepository ?? SupabaseReportRepository(Supabase.instance.client),
        ),
        RepositoryProvider<ReportImageSource>.value(value: reportImageSource ?? ImagePickerReportSource()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthBloc(repository!)..add(const AuthCheckRequested())),
          BlocProvider(create: (context) => LocationBloc(context.read<LocationService>(), defaultCampusCentre)),
          if (cacheContext != null) BlocProvider<ConnectivityCubit>.value(value: cacheContext!.connectivity),
        ],
        child: _AuthenticatedApp(cacheContext: cacheContext),
      ),
    );
  }
}

class _AuthenticatedApp extends StatefulWidget {
  const _AuthenticatedApp({this.cacheContext});
  final CacheContext? cacheContext;
  @override
  State<_AuthenticatedApp> createState() => _AuthenticatedAppState();
}

class _AuthenticatedAppState extends State<_AuthenticatedApp> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  String? _visibleUserId;
  LocalNotificationCoordinator? _localNotifications;
  StreamSubscription<String>? _cacheUpdates;
  StreamSubscription<Reachability>? _reachabilityUpdates;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final cache = widget.cacheContext;
    if (cache != null) {
      final auth = context.read<AuthBloc>();
      _cacheUpdates = cache.updates.stream
          .where((kind) => kind == 'profiles')
          .listen((_) => auth.add(const AuthSessionChanged()));
      _reachabilityUpdates = cache.connectivity.stream
          .where((state) => state == Reachability.online)
          .listen((_) => auth.add(const AuthSessionChanged()));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.cacheContext?.connectivity.check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cacheUpdates?.cancel();
    _reachabilityUpdates?.cancel();
    _localNotifications?.stop(cancelReminders: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'UTS SmartRoom',
    debugShowCheckedModeBanner: false,
    navigatorKey: _navigatorKey,
    scaffoldMessengerKey: _messengerKey,
    theme: AppTheme.lightTheme,
    builder: (context, child) => BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) => previous != current,
      listener: (context, state) {
        final userId = state.profile?.id;
        if (_visibleUserId != userId || (state.status == AuthStatus.unauthenticated && state.message != null)) {
          _visibleUserId = userId;
          context.read<AppNavigationController>().reset();
          _localNotifications?.stop();
          _localNotifications = null;
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
          if (userId != null && Platform.isAndroid) {
            _localNotifications = LocalNotificationCoordinator(
              context.read<NotificationRepository>(),
              context.read<BookingRepository>(),
              () => _navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              userId: userId,
              openBooking: (id) {
                if (mounted && context.read<AuthBloc>().state.profile?.id == userId) {
                  _navigatorKey.currentState?.push(MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: id)));
                }
              },
            )..start();
          }
        }
        if (state.message != null) {
          _messengerKey.currentState?.hideCurrentSnackBar();
          _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(state.message!)));
        }
      },
      child: ColoredBox(
        color: AppColors.background,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: widget.cacheContext == null
                ? child!
                : BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, auth) => Column(
                      children: [
                        BlocBuilder<ConnectivityCubit, Reachability>(
                          builder: (context, reachability) => StreamBuilder<String>(
                            stream: widget.cacheContext!.updates.stream,
                            builder: (context, _) {
                              if (auth.profile == null ||
                                  (reachability != Reachability.offline && !widget.cacheContext!.stale)) {
                                return const SizedBox.shrink();
                              }
                              return OfflineBanner(
                                message: reachability == Reachability.offline
                                    ? 'You are offline. Showing saved data.'
                                    : 'Unable to refresh. Showing saved data.',
                              );
                            },
                          ),
                        ),
                        Expanded(child: child!),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    ),
    home: BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state.profile != null) return const AppShell();
        if (state.status == AuthStatus.checking) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return const LoginScreen();
      },
    ),
  );
}

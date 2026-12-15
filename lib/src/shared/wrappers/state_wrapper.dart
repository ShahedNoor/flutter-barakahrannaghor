import '../../imports/imports.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/presentation/providers/session_bloc.dart';
import '../../features/rannaghor/data/repositories/rannaghor_repository_impl.dart';
import '../../features/rannaghor/presentation/bloc/rannaghor_cubit.dart';

/// Initializes global BLoC providers for Barakah Rannaghor.
class StateWrapper extends StatelessWidget {
  final Widget child;

  const StateWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionBloc>(
          create: (_) => SessionBloc(repository: AuthRepositoryImpl()),
        ),
        BlocProvider<RannaghorCubit>(
          create: (_) => RannaghorCubit(repository: RannaghorRepositoryImpl()),
        ),
      ],
      child: child,
    );
  }
}

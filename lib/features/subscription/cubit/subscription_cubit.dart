import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/models/subscription_plan_model.dart';
import '../../../data/repositories/subscription_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

abstract class SubscriptionState extends Equatable {
  const SubscriptionState();
  @override
  List<Object?> get props => [];
}

class SubscriptionInitial extends SubscriptionState {
  const SubscriptionInitial();
}

class SubscriptionLoading extends SubscriptionState {
  const SubscriptionLoading();
}

class SubscriptionLoaded extends SubscriptionState {
  final LandlordSubscriptionModel subscription;
  final List<SubscriptionPlanModel> plans;

  const SubscriptionLoaded({
    required this.subscription,
    required this.plans,
  });

  bool hasFeature(String key) => subscription.hasFeature(key);
  String get planSlug => subscription.planSlug;

  @override
  List<Object?> get props => [subscription, plans];
}

class SubscriptionError extends SubscriptionState {
  final String message;
  const SubscriptionError(this.message);
  @override
  List<Object?> get props => [message];
}

// ── Cubit ──────────────────────────────────────────────────────────────────────

class SubscriptionCubit extends Cubit<SubscriptionState> {
  final SubscriptionRepository _repo;

  SubscriptionCubit({SubscriptionRepository? repo})
      : _repo = repo ?? SubscriptionRepository(),
        super(const SubscriptionInitial());

  Future<void> load(String landlordId) async {
    emit(const SubscriptionLoading());
    try {
      final results = await Future.wait([
        _repo.getMySubscription(landlordId),
        _repo.getPlans(),
      ]);
      final sub = results[0] as LandlordSubscriptionModel?;
      final plans = results[1] as List<SubscriptionPlanModel>;
      if (sub == null) {
        emit(const SubscriptionError('No subscription found.'));
        return;
      }
      emit(SubscriptionLoaded(subscription: sub, plans: plans));
    } catch (e) {
      emit(SubscriptionError(e.toString()));
    }
  }

  bool hasFeature(String key) {
    final s = state;
    if (s is SubscriptionLoaded) return s.hasFeature(key);
    return false;
  }
}

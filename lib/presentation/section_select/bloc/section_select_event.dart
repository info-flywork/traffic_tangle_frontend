import 'package:equatable/equatable.dart';

sealed class SectionSelectEvent extends Equatable {
  const SectionSelectEvent();

  @override
  List<Object?> get props => [];
}

final class SectionSelectStarted extends SectionSelectEvent {
  const SectionSelectStarted();
}

/// Kullanıcı dünyalar arasında kaydırdı (0 tabanlı sayfa).
final class SectionSelectWorldChanged extends SectionSelectEvent {
  const SectionSelectWorldChanged(this.worldIndex);

  final int worldIndex;

  @override
  List<Object?> get props => [worldIndex];
}

final class SectionSelectLevelTapped extends SectionSelectEvent {
  const SectionSelectLevelTapped(this.level);

  final int level;

  @override
  List<Object?> get props => [level];
}

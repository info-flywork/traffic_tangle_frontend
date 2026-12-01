enum RoutePaths {
  game('/game', 'game'),
  levelComplete('/level-complete', 'levelComplete'),
  sectionSelect('/levels', 'sectionSelect'),
  settings('/settings', 'settings'),
  splash('/splash', 'splash'),
  store('/store', 'store');

  const RoutePaths(this.path, this.name);

  final String path;
  final String name;
}

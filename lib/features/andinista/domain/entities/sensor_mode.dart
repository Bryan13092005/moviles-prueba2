enum SensorMode {
  real,
  simulator;

  bool get isSimulator => this == SensorMode.simulator;

  String get label => isSimulator ? 'SIMULADA' : 'REAL';
}

class MontoParCentavos {
  final int uyuCentavos;
  final int usdCentavos;

  const MontoParCentavos({this.uyuCentavos = 0, this.usdCentavos = 0});

  double get uyu => uyuCentavos / 100.0;
  double get usd => usdCentavos / 100.0;

  MontoParCentavos operator +(MontoParCentavos other) {
    return MontoParCentavos(
      uyuCentavos: uyuCentavos + other.uyuCentavos,
      usdCentavos: usdCentavos + other.usdCentavos,
    );
  }

  MontoParCentavos operator -(MontoParCentavos other) {
    return MontoParCentavos(
      uyuCentavos: uyuCentavos - other.uyuCentavos,
      usdCentavos: usdCentavos - other.usdCentavos,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MontoParCentavos &&
          runtimeType == other.runtimeType &&
          uyuCentavos == other.uyuCentavos &&
          usdCentavos == other.usdCentavos;

  @override
  int get hashCode => uyuCentavos.hashCode ^ usdCentavos.hashCode;

  @override
  String toString() => 'MontoParCentavos(uyu: $uyu, usd: $usd)';
}

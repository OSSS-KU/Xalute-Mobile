import 'dart:math';

/// 5-knot restricted cubic spline으로 적합한 log-hazard 곡선 f(x) (HCS 명세 4.3).
class RcsModel {
  final List<double> knots; // 오름차순
  final List<double> betas; // β0 ... β(k-1)
  /// 분모 (t_k - t_1)^2 정규화 여부. 연구팀 적합 소프트웨어 설정과 일치해야 한다.
  final bool normalize;

  const RcsModel({required this.knots, required this.betas, required this.normalize});

  factory RcsModel.fromJson(Map<String, dynamic> j) => RcsModel(
        knots: (j['knots'] as List).map((e) => (e as num).toDouble()).toList(),
        betas: (j['betas'] as List).map((e) => (e as num).toDouble()).toList(),
        normalize: j['normalize'] as bool? ?? true,
      );

  double f(double x) {
    final t = knots;
    final k = t.length;
    double p3(double u) {
      final v = max(0.0, u);
      return v * v * v;
    }

    final norm = normalize ? pow(t[k - 1] - t[0], 2).toDouble() : 1.0;
    var y = betas[0] + betas[1] * x;
    for (var j = 0; j < k - 2; j++) {
      final h = p3(x - t[j]) -
          p3(x - t[k - 2]) * (t[k - 1] - t[j]) / (t[k - 1] - t[k - 2]) +
          p3(x - t[k - 1]) * (t[k - 2] - t[j]) / (t[k - 1] - t[k - 2]);
      y += betas[j + 2] * h / norm;
    }
    return y;
  }
}
